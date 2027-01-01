#!/usr/bin/python3
"""Build a complete static issue and history. Local mode has no model dependency."""
import argparse,datetime as dt,fcntl,json,os,sys,tempfile,hashlib,re,subprocess
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from collect import collect,SOURCES
from ai import enhance,permission
from briefing import topics,coverage

ROOT=Path(__file__).resolve().parent
TITLE='晨线 · AI 情报站.html'
def notify(home):
    app=Path.home()/'Applications/晨线.app/Contents/MacOS/Morning'
    if not (home/'notify.on').is_file() or not app.is_file():return
    try:
        subprocess.run([str(app),'--notify'],stdin=subprocess.DEVNULL,
                       timeout=12,check=True)
    except (OSError,subprocess.SubprocessError):
        print('Notification unavailable. Edition saved.')

def atom(path,content):
    f=tempfile.NamedTemporaryFile('w',encoding='utf-8',dir=path.parent,delete=False)
    with f:
        f.write(content)
        f.flush()
        os.fsync(f.fileno())
    os.replace(f.name,path)
def build_issue(now,sources):
    items=[]; seen=set()
    counts={}
    for k,source in sources.items():
        counts[k]=0
        for orig in source['items']:
            i=dict(orig)
            if i['url'] in seen:continue
            seen.add(i['url'])
            i['id']=hashlib.sha256(i['url'].encode()).hexdigest()[:18]
            items.append(i)
            counts[k]+=1
    info=[dict(key=k,name=s['name'],url=SOURCES[k][1],ok=s['ok'],time=s['time'],count=counts[k]) for k,s in sources.items()]
    items.sort(key=lambda x:x['stamp'],reverse=True)
    def rank(i):
        freshness=(now-dt.datetime.fromisoformat(i['stamp'])).total_seconds()/86400
        score = 100 if sources[i['source']]['ok'] else 0
        score += 4 if re.search('发布|开源|推出|公布|模型',i['title']) else 0
        return score - freshness*4
    focus=max((i for i in items if i['kind']=='news'),key=rank,default=items[0] if items else None)
    return {'day':now.date().isoformat(),'stamp':now.isoformat(timespec='minutes'),'sources':info,'items':items,'lead':focus['id'] if focus else None,'mode':'local'}
def render(issues):
    data=json.dumps(issues,ensure_ascii=False,separators=(',',':')).replace('<',r'\u003c').replace('>',r'\u003e').replace('&',r'\u0026')
    page=(ROOT/'index.html').read_text()
    for mark,name in [('@STYLE@','style.css'),('@ART@','dawn.svg'),('@APP@','app.js')]:
        page=page.replace(mark,(ROOT/name).read_text())
    return page.replace('@ISSUES@',data)
def publish(home,issue,previous,feeds):
    old=[o for o in previous if o['day']!=issue['day']][:29]
    issue['topics']=topics(issue,old[0] if old else None)
    issue['coverage']=coverage(issue)
    issues=[issue]+old
    html=render(issues)
    atom(home/'history.json',json.dumps({'feeds':feeds,'issues':issues},ensure_ascii=False))
    atom(home/TITLE,html)

def generate(home,fixtures=None,now=None,again=False):
    now=now or dt.datetime.now().astimezone()
    home.mkdir(mode=0o700,parents=True,exist_ok=True)
    db=home/'history.json'
    last=json.loads(db.read_text()) if db.is_file() else {'feeds':{},'issues':[]}
    if again and last['issues'] and last['issues'][0]['day']==now.date().isoformat() and (home/TITLE).is_file() and any(s['ok'] for s in last['issues'][0]['sources']) and not (permission(home)=='ok' and last['issues'][0].get('api','off')=='off'):
        print('Already updated');return True
    sources=collect(now,last['feeds'],fixtures)
    if not any(s['ok'] for s in sources.values()):
        print('Offline. Keeping the previous edition.');return False
    issue=build_issue(now,sources)
    # Keep the most recent analysis when a feed could only supply a cached entry.
    cached={s['key'] for s in issue['sources'] if not s['ok']}
    known={i['id']:i for d in reversed(last['issues']) for i in d['items'] if i.get('origin')=='model'}
    for item in issue['items']:
        if item['source'] in cached and item['id'] in known:
            for key in ('headline','brief','insight','origin'):
                if key in known[item['id']]:item[key]=known[item['id']][key]
    if fixtures is None:
        try:issue['api']=enhance(issue,home)
        except Exception:issue['api']='skipped'
    publish(home,issue,last['issues'],sources)
    if fixtures is None and again and home == ROOT.parent/'data':
        notify(home)
    print(issue['stamp'],len(issue['items']),'items',sum(s['ok'] for s in sources.values()),'sources')
    return True
if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--fixtures',type=Path)
    ap.add_argument('--dest',type=Path,default=ROOT.parent/'data')
    ap.add_argument('--daily',action='store_true')
    args=ap.parse_args()
    os.umask(0o077)
    args.dest.mkdir(mode=0o700,parents=True,exist_ok=True)
    with (args.dest/'update.lock').open('a') as lock:
        try:fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError:sys.exit(0)
        sys.exit(0 if generate(args.dest,args.fixtures,again=args.daily) else 1)
