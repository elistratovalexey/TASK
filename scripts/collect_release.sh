#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p release
python3 - <<'PY'
import json, os, urllib.request
api = 'https://api.github.com/repos/elistratovalexey/TASK/releases/latest'
j = json.load(urllib.request.urlopen(api))
os.makedirs('release', exist_ok=True)
for a in j.get('assets', []):
    name = a['name']; url = a['browser_download_url']
    print('download', name)
    urllib.request.urlretrieve(url, os.path.join('release', name))
print('release dir ready:', os.path.abspath('release'))
PY
