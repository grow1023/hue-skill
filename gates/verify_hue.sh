#!/bin/bash
# verify_hue.sh: HARD gate for the hue skill. Exit 0 = pass. Each failure prints FAIL[name].
set -u
D="$(cd "$(dirname "$0")/.." && pwd)"; rc=0
fail() { echo "FAIL[$1]"; rc=1; }
bash -n "$D/bin/hue" || fail syntax
bash -n "$D/bin/hue-signal" || fail signal_syntax
"$D/bin/hue-signal" bogus x 2>/dev/null; [ $? = 2 ] || fail signal_usage
h=$((10#$(date +%H))); lg=$(mktemp)
for q in 0-24 "$h-$(( (h+23)%24 ))"; do
  HUE_QUIET=$q HUE_SIGNAL_LOG=$lg HUE_ROUTE=none-test "$D/bin/hue-signal" done x || fail signal_quiet
done
[ "$(grep -c 'skipped: quiet hours' "$lg")" = 2 ] || fail signal_quiet_log; rm -f "$lg"
[ -x "$D/bin/hue" ] || fail executable
"$D/bin/hue" selftest >/dev/null || fail selftest
r=$("$D/bin/hue" route); case "$r" in local|relay|none) ;; *) fail route ;; esac
"$D/bin/hue" mcp-config | python3 -c 'import json,sys; c=json.load(sys.stdin)["mcpServers"]["hue"]; assert c["args"]==["mcp"] and c["command"].endswith("/bin/hue")' || fail mcp_config
head -1 "$D/SKILL.md" | grep -qx -- '---' || fail frontmatter
grep -q '^name: hue$' "$D/SKILL.md" || fail name
# No bridge key or config copy may live in the skill folder.
n=$(grep -rIlE '(key|clientkey|username)[": ]+[A-Za-z0-9-]{24,}' "$D" | wc -l | tr -d ' ')
[ "$n" = 0 ] || fail secrets
[ $rc -eq 0 ] && echo "PASS verify_hue (route=$r)"
exit $rc
