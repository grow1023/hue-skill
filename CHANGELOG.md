# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/). Versions: [Semantic Versioning](https://semver.org/).

## [0.3.0] - 2026-11-27

### Added
- `bin/hue-signal`: shows a Claude Code state (wait or done) on named lights for 3 seconds, then restores them. Quiet hours (default 23 to 8) skip the signal.

## [0.2.0] - 2026-11-27

### Added
- MCP method: `hue mcp` starts `openhue mcp` on the selected route, and `hue mcp-config` prints the client entry for Claude Desktop or Cursor.
- `HUE_ROUTE=local|relay` forces a route.

### Fixed
- The relay probe read stdin, so `hue mcp` lost the first MCP requests on the relay route. The probe now reads `/dev/null`, and the self-test checks it.
- An unknown `HUE_ROUTE` value now prints an error and stops with exit code 3.

## [0.1.0] - 2026-11-27

### Added
- `bin/hue`: selects the local route or the SSH relay route and passes the arguments to `openhue`.
- `SKILL.md`: the procedure that Claude Code follows.
- `gates/verify_hue.sh`: syntax, self-test, route output, frontmatter and key-string checks.

[0.3.0]: https://github.com/grow1023/hue-skill/commits/main
[0.2.0]: https://github.com/grow1023/hue-skill/commits/main
[0.1.0]: https://github.com/grow1023/hue-skill/commits/main
