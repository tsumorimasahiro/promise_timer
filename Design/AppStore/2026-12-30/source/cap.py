"""Seed a disposable simulator with sample data and capture real app screens."""
import subprocess as sp, json, time, sys, uuid, signal, datetime as dt, os
S=os.path.dirname(os.path.abspath(__file__)); U=open(S+'/'+os.environ.get('CAPSIM','udid')).read().strip(); B='max.promise-timer'
def x(*a,**k): return sp.run(['xcrun','simctl',*a],check=k.pop('check',True),capture_output=True,text=True,**k).stdout.strip()
ICON=dict(squats=('スクワット','squat'),pushups=('腕立て伏せ','pushup'))
ICON.update({'strength.crunches':('腹筋','crunch'),'strength.plank':('プランク','plank'),'strength.lunges':('ランジ','lunge'),'strength.gluteBridge':('ヒップリフト','bridge')})
def preset(i,target=10,timed=False):
    t,ic=ICON[i]; return dict(id=i,title=t,iconName=ic,tintName='peach',weeklyTarget=3,category='care',workoutPlan=dict(mode='timed' if timed else 'repetitions',target=target,sets=3))
def logs(days,today):
    out=[]; now=dt.datetime.now(dt.timezone.utc)
    for n,d in enumerate(days):
        when=now-dt.timedelta(days=d,minutes=30)
        if d==0 and not today: continue
        for i in (['squats'],['pushups','squats'],['strength.crunches'],['strength.plank','pushups'])[n%4]:
            p=preset(i,30 if 'plank' in i else 10,'plank' in i)['workoutPlan']
            out.append(dict(id=str(uuid.uuid4()),presetID=i,title=ICON[i][0],completedAt=when.strftime('%Y-%m-%dT%H:%M:%SZ'),timedSessionIDs=[],workouts=[dict(id=str(uuid.uuid4()),plan=p,values=[p['target']])]))
    return out
def group():
    for l in x('get_app_container',U,B,'groups').splitlines():
        g,p=l.split('\t'); 
        if g=='group.com.tsumori.promise_timer': return p+'/Library/Preferences/'+g
def launch(session=None,room='home',days=range(0,60),today=True,coat='kinako',args=(),lead=3.0,tz='Asia/Tokyo'):
    x('terminate',U,B,check=False); G=group()
    now=time.time()-978307200+lead; s=''
    if session: s=json.dumps(dict(id=str(uuid.uuid4()),preset=session,startedAt=now,runningSince=now,accumulatedSeconds=0,completedValues=[],setBaseline=0,awaitingNextSet=False),ensure_ascii=False)
    vals={'pochiTogetherSession.v1':s,'habitLogsStore':json.dumps(logs(list(days),today),ensure_ascii=False),'habitPresetsStore':'','roomTheme':room,'pochiCoat':coat}
    for k in('pochiStrengthProgress.v1','pochiStrengthDays'): x('spawn',U,'defaults','delete',G,k,check=False)
    for k,v in vals.items(): x('spawn',U,'defaults','write',G,k,'-string',v)
    for k in('didSelectInitialPresets','didRequestATT'): x('spawn',U,'defaults','write',B,k,'-bool','YES')
    x('launch',U,B,'-pochi-store-screenshots',*args,env=dict(os.environ,SIMCTL_CHILD_TZ=tz))
def shot(n): x('io',U,'screenshot',f'{S}/shots/{n}.png')
def rec(n,sec):
    p=sp.Popen(['xcrun','simctl','io',U,'recordVideo','--codec','h264','--force',f'{S}/shots/{n}.mov'],stdout=sp.DEVNULL,stderr=sp.DEVNULL); time.sleep(sec); p.send_signal(signal.SIGINT); p.wait()
