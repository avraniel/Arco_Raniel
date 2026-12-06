#!/usr/bin/env python3
import json, os, time, glob
from pathlib import Path

STATE = Path(os.environ.get('XDG_RUNTIME_DIR', '/tmp')) / 'raniel-island-sysstats.json'

def read(p, default=''):
    try: return Path(p).read_text().strip()
    except Exception: return default

def cpu_times():
    a=read('/proc/stat').splitlines()[0].split()[1:]
    v=[int(x) for x in a]; idle=v[3]+(v[4] if len(v)>4 else 0); return sum(v), idle

def mem():
    d={}
    for l in read('/proc/meminfo').splitlines():
        if ':' in l:
            k,v=l.split(':',1); d[k]=int(v.strip().split()[0])
    total=d.get('MemTotal',0); avail=d.get('MemAvailable',0); used=max(0,total-avail)
    return used/1048576, total/1048576, (used*100/total if total else 0)

def disk():
    s=os.statvfs('/'); total=s.f_blocks*s.f_frsize; free=s.f_bavail*s.f_frsize; used=total-free
    return used/1073741824,total/1073741824,(used*100/total if total else 0)

def gpu():
    # AMDGPU exposes gpu_busy_percent; use first active card that has it.
    for p in glob.glob('/sys/class/drm/card*/device/gpu_busy_percent'):
        try: return float(read(p)), Path(p).parts[-4]
        except Exception: pass
    return -1,''

def temperature():
    best=[]
    for h in glob.glob('/sys/class/hwmon/hwmon*'):
        name=read(h+'/name').lower()
        for t in glob.glob(h+'/temp*_input'):
            try:
                c=float(read(t))/1000.0
                label=read(t.replace('_input','_label')) or name
                if 0 < c < 130: best.append((0 if name in ('k10temp','zenpower') else 1,c,label))
            except Exception: pass
    if not best: return -1,''
    best.sort(key=lambda x:(x[0],-x[1])); return best[0][1],best[0][2]

def net_bytes():
    rx=tx=0; iface=''
    for l in read('/proc/net/dev').splitlines()[2:]:
        if ':' not in l: continue
        n,data=l.split(':',1); n=n.strip(); vals=data.split()
        if n=='lo': continue
        try:
            r=int(vals[0]); t=int(vals[8]); rx+=r; tx+=t
            if not iface and (r or t): iface=n
        except Exception: pass
    return rx,tx,iface

def battery():
    bats=glob.glob('/sys/class/power_supply/BAT*')
    if not bats: return -1,'',False
    b=bats[0]
    try: pct=float(read(b+'/capacity'))
    except Exception: pct=-1
    st=read(b+'/status','Unknown'); return pct,st,True

def main():
    now=time.time(); total,idle=cpu_times(); rx,tx,iface=net_bytes()
    prev={}
    try: prev=json.loads(STATE.read_text())
    except Exception: pass
    dt=max(.05, now-float(prev.get('time',now)))
    dticks=total-int(prev.get('cpu_total',total)); didle=idle-int(prev.get('cpu_idle',idle))
    cpu=(100*(dticks-didle)/dticks) if dticks>0 else 0
    down=max(0,(rx-int(prev.get('rx',rx)))/dt); up=max(0,(tx-int(prev.get('tx',tx)))/dt)
    try: STATE.write_text(json.dumps({'time':now,'cpu_total':total,'cpu_idle':idle,'rx':rx,'tx':tx}))
    except Exception: pass
    ru,rt,rp=mem(); du,dtot,dp=disk(); gp,gcard=gpu(); temp,tlabel=temperature(); bp,bs,bpresent=battery()
    out={'cpu':round(cpu,1),'ram_used':round(ru,2),'ram_total':round(rt,2),'ram_pct':round(rp,1),
         'disk_pct':round(dp,1),'disk_used':round(du,1),'disk_total':round(dtot,1),'disk_label':'/',
         'gpu':round(gp,1),'gpu_card':gcard,'temp':round(temp,1),'temp_label':tlabel,
         'net_down':round(down,1),'net_up':round(up,1),'net_iface':iface,
         'battery':round(bp,1),'battery_status':bs,'battery_present':bpresent,'watts':-1}
    print(json.dumps(out,separators=(',',':')))
if __name__=='__main__': main()
