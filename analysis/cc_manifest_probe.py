import random, string, sys, json, re
import urllib.request, gzip, io
import xml.etree.ElementTree as ET
from collections import OrderedDict

HEADERS = {
    'X-Adobe-App-Id': 'accc-apps-panel-desktop',
    'User-Agent': 'Adobe Application Manager 2.0',
    'X-Api-Key': 'CC_HD_ESD_1_0',
    'Cookie': 'fg=' + ''.join(random.choice(string.ascii_uppercase + string.digits) for _ in range(26)) + '======',
    'Accept-Encoding': 'gzip, deflate',
}

def get(url, headers=None, timeout=60):
    h = dict(HEADERS)
    if headers: h.update(headers)
    req = urllib.request.Request(url, headers=h)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        data = r.read()
        if r.headers.get('Content-Encoding') == 'gzip' or data[:2] == b'\x1f\x8b':
            data = gzip.decompress(data)
        return r.status, r.headers.get('Content-Type'), data

for ver in ['6', '5', '4']:
    url = f'https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v{ver}/products/all?_type=xml&channel=ccm&channel=sti&platform=win64&productType=Desktop'
    try:
        st, ct, data = get(url)
        print('=== v', ver, 'status', st, 'ctype', ct, 'len', len(data), 'head', data[:60])
        p = f'analysis/_downloads/manifest_v{ver}.xml'
        open(p, 'wb').write(data)
        root = ET.fromstring(data)
        prefix = 'channels/' if ver == '6' else ''
        cdn = root.find(prefix + 'channel/cdn/secure')
        print('cdn:', None if cdn is None else cdn.text)
        plist = root.findall(prefix + 'channel/products/product')
        print('products:', len(plist))
        for prod in plist:
            pid = prod.get('id'); dn = prod.findtext('displayName')
            if (pid or '').upper() in ('KCCC', 'CCD', 'ACCC') or 'creative cloud' in (dn or '').lower() or 'creative' in (pid or '').lower():
                print('  PRODUCT', pid, 'version', prod.get('version'), 'name', dn)
                for pf in prod.findall('platforms/platform'):
                    ls = pf.find('languageSet')
                    print('    platform', pf.get('id'), 'entry', pf.get('entry'), 'baseVersion', None if ls is None else ls.get('baseVersion'), 'buildGuid', None if ls is None else ls.get('buildGuid'))
                    if ls is not None:
                        mu = ls.findtext('urls/manifestURL')
                        if mu: print('      manifestURL', mu)
        # find any product id with cloud in name
        print('candidate product ids:', sorted({pr.get('id') for pr in plist})[:50])
    except Exception as e:
        print('ERR v', ver, type(e).__name__, str(e)[:300])
