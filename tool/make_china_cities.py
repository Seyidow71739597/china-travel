"""Natural Earth 10m şehirlerinden Çin'in büyük şehirleri -> assets/geo/cities.json.

Kullanım:
    python tool/make_china_cities.py <ne_10m_populated_places_simple.geojson> assets/geo/cities.json

Kaynak: https://github.com/nvkelso/natural-earth-vector (kamu malı).
Seçim: adm0_a3 CHN/HKG/MAC; önce scalerank (küçük = önemli), sonra nüfus; ilk 60 + eyalet başkentlerinin hepsi (ör. Haikou).
Ad: İngilizce `nameascii` (FIXES ile yazım düzeltmesi). Yiwu Natural Earth'te yok. Koordinatlar WGS-84, 3 ondalık.
"""
import json
import sys

SRC, OUT = sys.argv[1], sys.argv[2]
LIMIT = 60
# Natural Earth yazım hataları (standart pinyin).
FIXES = {'Shenyeng': 'Shenyang'}

with open(SRC, encoding='utf-8') as f:
    feats = json.load(f)['features']

rows = []
for ft in feats:
    p = ft['properties']
    if p.get('adm0_a3') not in ('CHN', 'HKG', 'MAC'):
        continue
    lng, lat = ft['geometry']['coordinates'][:2]
    rows.append({
        'name': FIXES.get(p.get('nameascii') or p['name'], p.get('nameascii') or p['name']),
        'lat': round(lat, 3),
        'lng': round(lng, 3),
        'rank': int(p['scalerank'] if p.get('scalerank') is not None else 10),
        'pop': int(p.get('pop_max') or 0),
        'capital': 'capital' in p.get('featurecla', '').lower(),
    })

rows.sort(key=lambda r: (r['rank'], -r['pop']))
seen, out = set(), []
for r in rows:
    if r['name'] in seen:
        continue
    seen.add(r['name'])
    if len(out) < LIMIT or r.pop('capital'):
        r.pop('capital', None)
        out.append(r)

with open(OUT, 'w', encoding='utf-8') as f:
    json.dump({'source': 'Natural Earth 10m populated places (public domain)', 'cities': out},
              f, ensure_ascii=True, separators=(',', ':'))
print(len(out), 'cities;', ', '.join(r['name'] for r in out))
