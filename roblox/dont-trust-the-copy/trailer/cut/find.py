import json,csv,sys
def load():
    o={}
    for s in('dev','eval'):
        L={r['fname']:r['labels'] for r in csv.DictReader(open(s+'.csv'))}
        for k,v in json.load(open(f'{s}_clips_info_FSD50K.json')).items():
            if 'publicdomain/zero' in v['license']: o[k]=(s,v['title'],v['tags'],v['uploader'],L.get(k,''),v.get('description',''))
    return o
if __name__=='__main__':
    D=load(); print(len(D))
    for q in sys.argv[1:]:
        ws=q.lower().split('+'); r=[(k,v) for k,v in D.items() if all(w in (v[1]+' '+' '.join(v[2])+' '+v[4]).lower() for w in ws)]
        print('##',q,len(r)); [print('  ',k,v[0],v[1][:60],'|',v[4][:70]) for k,v in r[:45]]
