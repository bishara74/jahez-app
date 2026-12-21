import json, urllib.request, time
pts = {
 'bjl-old': (31.7151, 35.1873),
 'bth-old': (31.7046, 35.2071),
 'home': (31.7114, 35.1938),
 'work': (31.7108, 35.1972),
 'family': (31.7162, 35.1763),
}
def get(url):
    req = urllib.request.Request(url, headers={'User-Agent':'jahez-portfolio-demo/0.1'})
    return json.load(urllib.request.urlopen(req, timeout=30))
out = {'snapped':{}, 'routes':{}}
for k,(la,lo) in pts.items():
    r = get(f'https://router.project-osrm.org/nearest/v1/driving/{lo},{la}')
    w = r['waypoints'][0]; out['snapped'][k] = {'lat': w['location'][1], 'lng': w['location'][0], 'name': w.get('name'), 'moved_m': round(w['distance'])}
    time.sleep(1)
for b in ['bjl-old','bth-old']:
    for a in ['home','work','family']:
        s, e = out['snapped'][b], out['snapped'][a]
        r = get(f"https://router.project-osrm.org/route/v1/driving/{s['lng']},{s['lat']};{e['lng']},{e['lat']}?overview=full&geometries=geojson&steps=true")
        rt = r['routes'][0]
        steps = [(st['name'], round(st['distance'])) for st in rt['legs'][0]['steps']]
        out['routes'][f'{b}>{a}'] = {'distance': rt['distance'], 'duration': rt['duration'], 'coords': rt['geometry']['coordinates'], 'steps': steps}
        time.sleep(1)
json.dump(out, open('routes.json','w'))
print(json.dumps(out['snapped'], ensure_ascii=False, indent=0))
for k,v in out['routes'].items(): print(k, round(v['distance']), 'm', len(v['coords']), 'pts', v['steps'])
