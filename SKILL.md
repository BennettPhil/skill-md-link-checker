---
name: md-link-checker
description: Scans markdown files for broken links, checking both local file references and remote URLs.
version: 0.1.0
license: Apache-2.0
---

# Markdown Link Checker

Scans markdown files (or directories of them) for broken links. Checks local file references exist and remote URLs are reachable. Reports broken links with file, line number, and status.

## See It in Action

```bash
# Check a single file
./scripts/run.sh README.md

# Check all markdown files in a directory
./scripts/run.sh docs/

# Skip remote URL checks (local refs only)
./scripts/run.sh --local-only docs/

# Output as JSON
./scripts/run.sh --format json README.md
```

## Options

- `--local-only` — Only check local file references, skip HTTP requests
- `--format text|json` — Output format (default: `text`)
- `--timeout SECONDS` — HTTP request timeout (default: 10)
- `--help` — Show usage

## Output

```
docs/README.md:12  BROKEN  ./missing-file.md         File not found
docs/README.md:25  BROKEN  https://example.com/gone   HTTP 404
docs/guide.md:8    OK      ./setup.md                 Exists
docs/guide.md:15   OK      https://example.com        HTTP 200

Summary: 8 links checked, 2 broken, 6 ok
```

## Exit Codes

- `0` — All links valid
- `1` — One or more broken links found
- `2` — Usage error or invalid arguments
