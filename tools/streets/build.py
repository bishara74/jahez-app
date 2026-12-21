import json, math
d = json.load(open('routes.json'))
names = {
 'شارع المدارس': ('Al-Madares Street','شارع المدارس'),
 'Beit Jala': ('Beit Jala Street','شارع بيت جالا'),
 'شارع بيت جالا': ('Beit Jala Street','شارع بيت جالا'),
 'شارع المنشية': ('Al-Manshiyeh Street','شارع المنشية'),
 'Virgin Mary Street': ('Virgin Mary Street','شارع العذراء'),
 'طاليثا قومي': ('Talitha Kumi Road','طريق طاليثا قومي'),
}
oldtown = ('Old Town lanes','أزقة البلدة القديمة')
out = {'source': 'Street geometry © OpenStreetMap contributors (ODbL), routed with OSRM', 'routes': []}
for key, r in d['routes'].items():
    b, a = key.split('>')
    if b != 'bjl-old': continue
    steps = r['steps']
    # fill empty names: inherit previous, or old town for the first ones
    filled = []; prev = None
    for i, (n, dist) in enumerate(steps):
        if n and n in names: prev = names[n]
        elif dist > 150 and prev is not None:
            nxt = next((names[m] for m, _ in steps[i+1:] if m in names), None)
            if nxt: prev = nxt
        filled.append((prev or oldtown, dist))
    streets = []; at = 0
    for nm, dist in filled:
        if not streets or streets[-1]['en'] != nm[0]:
            streets.append({'at': round(at), 'en': nm[0], 'ar': nm[1]})
        at += dist
    pts = [[round(lat,6), round(lng,6)] for lng, lat in r['coords']]
    out['routes'].append({'branchId': b, 'addressId': a, 'metres': round(r['distance']), 'streets': streets, 'points': pts})
    print(key, streets)
json.dump(out, open('beit-jala.json','w'), ensure_ascii=False, separators=(',',':'))
print(json.dumps(d['snapped']))
