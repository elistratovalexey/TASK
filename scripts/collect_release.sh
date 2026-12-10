#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p release
python3 - <<'PY'
import json, os, sys, urllib.request, urllib.error
api = 'https://api.github.com/repos/elistratovalexey/TASK/releases/latest'
try:
    j = json.load(urllib.request.urlopen(api))
except urllib.error.HTTPError as e:
    if e.code == 404:
        print('Релиз ещё не опубликован (404).')
        print('Дождитесь завершения job publish в workflow Release:')
        print('  gh run list --workflow=release.yml --limit 3')
        print('  gh run watch <run_id>')
        sys.exit(0)
    raise
for a in j.get('assets', []):
    print('download', a['name'])
    urllib.request.urlretrieve(a['browser_download_url'], os.path.join('release', a['name']))
print('ready:', os.path.abspath('release'))
PY
