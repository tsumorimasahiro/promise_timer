import subprocess as sp,sys,os
S=os.path.dirname(os.path.abspath(__file__)); DOG='/Users/tsumori/promise_timer/promise_timer/Assets.xcassets/pochi-coat-shiba-kinako.imageset/dog.png'
only=sys.argv[1:]
for dev in('pad','phone'):
    for l in('en','ko','zh-Hans','zh-Hant','ja'):
        n=f'{dev}-{l}'
        if (dev,l)==('phone','ja') or (only and n not in only): continue
        d=f'{S}/shots/{n}'; o=f'{S}/final/{n}'; os.makedirs(o,exist_ok=True)
        rooms=f'{S}/shots/pad-ja' if dev=='pad' else f'{S}/shots'
        r=sp.run(['nice',S+'/rs2',d,o,DOG,l,dev,rooms,S+'/titles.json'],capture_output=True,text=True); print(n,'stills',r.returncode,r.stderr[-200:])
        t=sp.run([S+'/taptime',d+'/v-record.mov',*(('260','926') if dev=='pad' else ('200','1326'))],capture_output=True,text=True).stdout.strip(); print(n,'tap',t)
        r=sp.run(['nice',S+'/rv2',d,f'{o}/preview.mp4',t,l,dev,S+'/titles.json'],capture_output=True,text=True); print(n,r.returncode,r.stdout,r.stderr[-300:],flush=True)
