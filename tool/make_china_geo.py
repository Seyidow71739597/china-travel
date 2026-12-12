"""Natural Earth 10m verisinden Çin sınırı ve eyaletleri üretir -> assets/geo/china.json.

Kullanım (Natural Earth GeoJSON dosyalarının bulunduğu klasörle):
    python tool/make_china_geo.py <ne_klasoru> assets/geo/china.json

Kaynak: https://github.com/nvkelso/natural-earth-vector (kamu malı).
- ne_10m_admin_0_countries: CHN + HKG + MAC birleşimi = dış sınır (Tayvan yok).
- ne_10m_admin_1_states_provinces: adm0_a3 CHN eyaletleri, İngilizce `name_en`.
  Hong Kong ve Macau tek parça (admin_0 şekli).
Koordinatlar WGS-84, [lng, lat], 3 ondalık.
"""
import json
import os
import sys

from shapely.geometry import shape
from shapely.ops import unary_union

SRC, OUT = sys.argv[1], sys.argv[2]
CODES = {'CHN', 'HKG', 'MAC'}
TOL = 0.02  # derece (~2 km): mobilde hızlı çizim için


def rings(geom, min_area=0.002):
    polys = [geom] if geom.geom_type == 'Polygon' else list(geom.geoms)
    out = []
    for p in polys:
        if p.area < min_area:  # minik adacıklar
            continue
        out.append([[round(x, 3), round(y, 3)] for x, y in p.exterior.coords])
    return out


def load(name):
    with open(os.path.join(SRC, name), encoding='utf-8') as f:
        return json.load(f)['features']


countries = {f['properties']['ADM0_A3']: shape(f['geometry']) for f in load('ne_10m_admin_0_countries.geojson')
             if f['properties'].get('ADM0_A3') in CODES}
outline = unary_union(list(countries.values())).simplify(TOL, preserve_topology=True)

provinces = []


def add(name, raw):
    g = raw.simplify(TOL / 4 if raw.area < 0.5 else TOL, preserve_topology=True)
    rs = rings(g, 0.002 if raw.area > 0.05 else 0.00001)
    if not rs:
        return
    label = raw.representative_point()
    provinces.append({
        'name': name,
        'label': [round(label.x, 3), round(label.y, 3)],
        'area': round(raw.area, 3),
        'rings': rs,
    })


for f in load('ne_10m_admin_1_states_provinces.geojson'):
    p = f['properties']
    if p.get('adm0_a3') == 'CHN':
        add(p.get('name_en') or p.get('name'), shape(f['geometry']))
add('Hong Kong', countries['HKG'])
add('Macau', countries['MAC'])

provinces.sort(key=lambda x: -x['area'])
data = {'source': 'Natural Earth 10m (public domain)', 'outline': rings(outline), 'provinces': provinces}
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
    json.dump(data, f, ensure_ascii=False, separators=(',', ':'))
pts = sum(len(r) for r in data['outline']) + sum(len(r) for p in provinces for r in p['rings'])
print(len(provinces), 'provinces,', pts, 'points,', os.path.getsize(OUT), 'bytes')
print(', '.join(p['name'] for p in provinces))
