#!/usr/bin/env python3
"""Check markdown files for broken links."""

import argparse
import json
import os
import re
import sys
import urllib.request
import urllib.error

LINK_RE = re.compile(r'\[([^\]]*)\]\(([^)]+)\)')

def find_md_files(path):
    if os.path.isfile(path):
        return [path]
    files = []
    for root, _, names in os.walk(path):
        for name in names:
            if name.endswith('.md') or name.endswith('.markdown'):
                files.append(os.path.join(root, name))
    return sorted(files)

def extract_links(filepath):
    links = []
    with open(filepath) as f:
        for line_num, line in enumerate(f, 1):
            for match in LINK_RE.finditer(line):
                text = match.group(1)
                url = match.group(2)
                # Skip anchor-only links and mailto
                if url.startswith('#') or url.startswith('mailto:'):
                    continue
                links.append({
                    'file': filepath,
                    'line': line_num,
                    'text': text,
                    'url': url,
                })
    return links

def check_local(link):
    url = link['url']
    # Strip anchor from URL
    path = url.split('#')[0]
    if not path:
        return {'status': 'ok', 'detail': 'Anchor only'}
    base_dir = os.path.dirname(link['file'])
    full_path = os.path.normpath(os.path.join(base_dir, path))
    if os.path.exists(full_path):
        return {'status': 'ok', 'detail': 'Exists'}
    return {'status': 'broken', 'detail': 'File not found'}

def check_remote(link, timeout):
    url = link['url']
    try:
        req = urllib.request.Request(url, method='HEAD', headers={'User-Agent': 'md-link-checker/0.1'})
        resp = urllib.request.urlopen(req, timeout=timeout)
        return {'status': 'ok', 'detail': f'HTTP {resp.status}'}
    except urllib.error.HTTPError as e:
        return {'status': 'broken', 'detail': f'HTTP {e.code}'}
    except urllib.error.URLError as e:
        return {'status': 'broken', 'detail': str(e.reason)[:50]}
    except Exception as e:
        return {'status': 'broken', 'detail': str(e)[:50]}

def is_remote(url):
    return url.startswith('http://') or url.startswith('https://')

def check_link(link, local_only, timeout):
    if is_remote(link['url']):
        if local_only:
            return {'status': 'skipped', 'detail': 'Remote (skipped)'}
        return check_remote(link, timeout)
    return check_local(link)

def format_text(results):
    lines = []
    for r in results:
        status = r['result']['status'].upper()
        tag = "BROKEN" if status == "BROKEN" else ("SKIP" if status == "SKIPPED" else "OK")
        lines.append(f"{r['file']}:{r['line']:<4} {tag:<8} {r['url']:<40} {r['result']['detail']}")
    broken = sum(1 for r in results if r['result']['status'] == 'broken')
    ok = sum(1 for r in results if r['result']['status'] == 'ok')
    skipped = sum(1 for r in results if r['result']['status'] == 'skipped')
    lines.append("")
    summary = f"Summary: {len(results)} links checked, {broken} broken, {ok} ok"
    if skipped:
        summary += f", {skipped} skipped"
    lines.append(summary)
    return "\n".join(lines)

def format_json(results):
    broken = sum(1 for r in results if r['result']['status'] == 'broken')
    ok = sum(1 for r in results if r['result']['status'] == 'ok')
    return json.dumps({
        'links': [{
            'file': r['file'],
            'line': r['line'],
            'url': r['url'],
            'status': r['result']['status'],
            'detail': r['result']['detail']
        } for r in results],
        'summary': {'total': len(results), 'broken': broken, 'ok': ok}
    }, indent=2)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('target')
    parser.add_argument('--local-only', action='store_true')
    parser.add_argument('--format', choices=['text', 'json'], default='text')
    parser.add_argument('--timeout', type=int, default=10)
    args = parser.parse_args()

    files = find_md_files(args.target)
    if not files:
        print("No markdown files found.", file=sys.stderr)
        sys.exit(0)

    all_links = []
    for f in files:
        all_links.extend(extract_links(f))

    results = []
    for link in all_links:
        result = check_link(link, args.local_only, args.timeout)
        results.append({**link, 'result': result})

    if args.format == 'json':
        print(format_json(results))
    else:
        print(format_text(results))

    has_broken = any(r['result']['status'] == 'broken' for r in results)
    sys.exit(1 if has_broken else 0)

if __name__ == '__main__':
    main()
