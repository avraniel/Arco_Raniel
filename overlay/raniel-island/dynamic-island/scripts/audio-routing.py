#!/usr/bin/env python3
import json, subprocess, sys

def run(*args):
    return subprocess.run(args, text=True, capture_output=True).stdout.strip()

def sinks():
    default = run('pactl','get-default-sink')
    raw = run('pactl','-f','json','list','sinks')
    try: data=json.loads(raw)
    except Exception: data=[]
    found=[]
    for s in data:
        name=s.get('name',''); desc=s.get('description','') or name
        low=(name+' '+desc).lower()
        found.append({'name':name,'description':desc,'low':low,'active':name==default})
    # Map the user's four logical outputs. HDMI endpoints are assigned in pactl order.
    used=set(); out=[]
    def take(label, pred, icon):
        for x in found:
            if x['name'] not in used and pred(x['low']):
                used.add(x['name']); out.append({'label':label,'icon':icon,'name':x['name'],'description':x['description'],'active':x['active'],'available':True}); return
        out.append({'label':label,'icon':icon,'name':'','description':'Not detected','active':False,'available':False})
    take('Topping DX1 DAC', lambda x:'dx1' in x or 'topping' in x, '🎧')
    take('Speakers', lambda x:any(k in x for k in ('analog','speaker','line out','line-out')) and 'hdmi' not in x, '🔊')
    hdmi=[x for x in found if x['name'] not in used and any(k in x['low'] for k in ('hdmi','displayport','display port'))]
    for label,icon in [('TV','📺'),('Monitor','🖥')]:
        if hdmi:
            x=hdmi.pop(0); used.add(x['name']); out.append({'label':label,'icon':icon,'name':x['name'],'description':x['description'],'active':x['active'],'available':True})
        else: out.append({'label':label,'icon':icon,'name':'','description':'Not detected','active':False,'available':False})
    # Keep requested display order.
    order={'Speakers':0,'Topping DX1 DAC':1,'TV':2,'Monitor':3}
    out.sort(key=lambda x: order[x['label']])
    return out

def switch(name):
    if not name: return 2
    subprocess.run(['pactl','set-default-sink',name], check=True)
    # Move currently playing streams so the change is immediate.
    ids=run('pactl','list','short','sink-inputs').splitlines()
    for line in ids:
        if line.strip(): subprocess.run(['pactl','move-sink-input',line.split()[0],name], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return 0

if __name__=='__main__':
    if len(sys.argv)>2 and sys.argv[1]=='switch': sys.exit(switch(sys.argv[2]))
    print(json.dumps(sinks(), ensure_ascii=False))
