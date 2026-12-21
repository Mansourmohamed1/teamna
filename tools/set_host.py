#!/usr/bin/env python3
"""Change the share-link host everywhere in one go.
Usage:  python tools/set_host.py NEW_HOST          (e.g. teamna.web.app or links.mydomain.com)
Updates: lib/core/constants/app_links.dart and android/app/src/main/AndroidManifest.xml
Then redeploy the landing page (firebase deploy --only hosting) and update assetlinks.json if the package changed.
"""
import re, sys, pathlib
if len(sys.argv) != 2:
    sys.exit(__doc__)
new = sys.argv[1].strip().lower()
files = {
    'lib/core/constants/app_links.dart': r"(defaultValue:\s*')[^']+(')",
    'android/app/src/main/AndroidManifest.xml': r'(android:scheme="https"\s+android:host=")[^"]+(")',
}
for f, pat in files.items():
    p = pathlib.Path(f)
    text = p.read_text(encoding='utf-8')
    out, n = re.subn(pat, lambda m: m.group(1) + new + m.group(2), text, count=1)
    if n != 1:
        sys.exit(f'Could not find host in {f}')
    p.write_text(out, encoding='utf-8')
    print('updated', f)
print('Done. Old links on the previous host will stop opening the app.')
