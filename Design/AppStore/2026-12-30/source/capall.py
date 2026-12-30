"""capall.py <phone|pad> <lang> [names…]: real screens and clips, each taken only once the scene is drawn."""
import os,sys,time; dev,lang=sys.argv[1:3]; only=set(sys.argv[3:])
os.environ['CAPSIM']='udid' if dev=='phone' else 'udidpad'
import cap; from cap import *
LOC={'ja':'ja_JP','en':'en_US','ko':'ko_KR','zh-Hans':'zh_CN','zh-Hant':'zh_TW'}[lang]
out=f'{S}/shots/{dev}-{lang}'; os.makedirs(out,exist_ok=True)
REG=('48','343','760','560') if dev=='phone' else ('40','310','1500','350')
LEAD=14
def noon():
    # The app paints its sky by the clock: keep every shot around midday, same UTC date.
    h=12-time.gmtime().tm_hour; return f'Etc/GMT{-h:+d}' if h else 'Etc/GMT'
def drawn():
    x('io',cap.U,'screenshot',f'{out}/_.png'); return int(sp.run([S+'/ready',f'{out}/_.png',*REG],capture_output=True,text=True).stdout or 0)>=4
def go(session=None,room='home',args=(),settle=2,at=None,**k):
    for attempt in range(3):
        t0=time.time(); launch(session,room,tz=noon(),args=('-AppleLanguages',f'({lang})','-AppleLocale',LOC,*args),lead=LEAD,**k)
        begin=time.time()+LEAD-1
        while time.time()-t0<60:
            if time.time()-t0>4 and drawn() and (time.sleep(1) or drawn()):
                late=time.time()>begin+(at or 4)
                if session and late and k.get('timed') is None and '-cap-finish' not in args and session['workoutPlan']['mode']=='timed': break
                if session and '-cap-finish' not in args: time.sleep(max(0,begin+1-time.time()))
                if at: time.sleep(max(0,begin+1+at-time.time()))
                else: time.sleep(settle)
                return
            time.sleep(.5)
    raise SystemExit(f'not drawn: {dev} {lang} {session} {room}')
def want(n): return not only or n in only
def shoot(n): x('io',cap.U,'screenshot',f'{out}/{n}.png')
def clip(n,sec): rec(f'{dev}-{lang}/{n}',sec)
D=[0,1,2,4,5,7,8,9,11,12,14,15,16,18,19,21,22,23,25,26,28,29]
P=lambda t:preset('strength.plank',t,True)
t=time.time()
for n,i,r,pose,tg in(('push','pushups','sakura',68,10),('squat','squats','home',62,5),('crunch','strength.crunches','beach',74,10),('lunge','strength.lunges','autumn',82,10),('bridge','strength.gluteBridge','snow',78,10)):
    if want(n): go(preset(i,tg),r,args=('-cap-pose',str(pose))); shoot(n)
if want('plank'): go(P(30),'camp',at=13); shoot('plank')
if want('cal'): go(None,days=D,args=('-cap-tab','1')); shoot('cal')
for n,i,r,tg,sec in(('v-push','pushups','sakura',10,10),('v-squat','squats','home',5,8),('v-lunge','strength.lunges','autumn',10,8)):
    if want(n): go(preset(i,tg),r); clip(n,sec)
if want('v-plank'): go(P(20),'camp',settle=0); clip('v-plank',16.5)
if want('v-record'): go(preset('pushups',10),'sakura',today=False,args=('-cap-finish','10'),settle=0); clip('v-record',20)
for r in('snow','summer','moon'):
    if want('v-room-'+r): go(None,r); clip('v-room-'+r,8)
if dev=='pad' and lang=='ja':
    for r in('sakura','beach','summer','autumn','snow','camp','moon'):
        if want('room-'+r): go(None,r); shoot('room-'+r)
print(dev,lang,'done',round(time.time()-t),flush=True)
