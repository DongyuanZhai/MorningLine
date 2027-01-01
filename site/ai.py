"""One reserved batch per UTC day. Never retry a failed, interrupted or ambiguous call."""
import datetime as dt
import json
import os
import subprocess
import tempfile
import time
from pathlib import Path
from briefing import MODEL, MAX_CALLS, MAX_BODY, MAX_OUTPUT, TOKEN_BUDGET, groups, build, decode

ROOT=Path(__file__).resolve().parent.parent
HELPER=ROOT/'晨线设置.app/Contents/MacOS/MorningLine'
APPROVAL='shared-mini-v1'

def invoke(request):
    process=subprocess.run([str(HELPER),'--digest'],input=request,capture_output=True,timeout=85,check=True)
    return process.stdout

def permission(folder):
    if not (folder/'enabled').is_file():return 'off'
    if (folder/'digest.paused').exists():return 'paused'
    try:
        if (folder/'analysis-mode').read_text().strip()==APPROVAL:return 'ok'
    except OSError:pass
    return 'unapproved'

def write(file,data,exclusive=False):
    def commit(f):
        json.dump(data,f,ensure_ascii=False)
        f.flush()
        os.fsync(f.fileno())
    if exclusive:
        with file.open('x') as f:commit(f)
    else:
        with tempfile.NamedTemporaryFile(mode='w',dir=file.parent,delete=False) as f:commit(f)
        os.replace(f.name,file)

def apply(issue,record):
    if record.get('day')!=issue['day']:return 'reserved'
    lookup={item['id']:item for item in issue['items']}
    for key,fields in record.get('updates',{}).items():
        if key in lookup:lookup[key].update(fields)
    picks=[key for key in record.get('picks',[]) if key in lookup]
    if picks:
        for item in lookup.values():item.pop('ai',None)
        for key in picks:lookup[key]['ai']=True
        issue.update(picks=picks,lead=picks[0],mode='assisted')
    if record.get('signals'):
        issue['signals']=[s for s in record['signals'] if all(k in lookup for k in s['refs'])]
    if record.get('updates'):issue['mode']='assisted'
    completed=[c for c in record.get('calls',[]) if c['state']=='ok']
    calls=record.get('calls',[])
    issue['analysis']=dict(attempts=len(calls),successful=len(completed),
        planned=record.get('planned',0),tokens=sum(c.get('tokens',0) for c in calls),
        completeUsage=all('tokens' in c for c in calls))
    return record.get('status','reserved')

def acceptable(instant,day,utcday):
    utc=instant.astimezone(dt.timezone.utc)
    if utc.date().isoformat()!=utcday or instant.date().isoformat()!=day:return 'old'
    if (utc.hour==23 and utc.minute>=55) or (instant.hour==23 and instant.minute>=55):return 'late'
    return 'ok'

def enhance(issue,folder,sender=invoke,now=None,*,clock=None):
    read_clock=clock or (lambda:now or dt.datetime.now().astimezone())
    instant=read_clock()
    utcday=instant.astimezone(dt.timezone.utc).date().isoformat()
    file=folder/('analysis-'+utcday+'.json')
    legacy=folder/('call-'+utcday+'.json')
    if file.exists():
        try:return apply(issue,json.loads(file.read_text()))
        except Exception:return 'reserved'
    state=permission(folder)
    if state!='ok':return state
    state=acceptable(instant,issue['day'],utcday)
    if state!='ok':return state
    if legacy.exists():return 'reserved'
    tasks=groups(issue,MAX_CALLS)
    if not tasks:return 'empty'
    record=dict(day=issue['day'],planned=len(tasks),status='reserved',calls=[],updates={})
    try:
        write(file,record,exclusive=True)
    except FileExistsError:return 'reserved'
    used=0
    for kind,items in tasks:
        try:
            if permission(folder)!='ok':
                record['status']='paused'
                break
            tick=read_clock()
            state=acceptable(tick,issue['day'],utcday)
            if state!='ok':
                record['status']=state
                break
            request=build(kind,items)
            # Reserve conservatively using serialized UTF-8 bytes, output cap and headroom.
            # This bounds our own requests; it cannot check organization-wide eligibility.
            if (len(record['calls'])>=MAX_CALLS or len(request)>MAX_BODY or
                used+MAX_BODY+MAX_OUTPUT+512>TOKEN_BUDGET):
                record['status']='budget'
                break
            call=dict(task=kind,items=len(items),state='reserved',at=tick.astimezone(dt.timezone.utc).isoformat())
            record['calls'].append(call)
            write(file,record)
            data=json.loads(sender(request))
            tokens=data['usage']['total_tokens']
            if type(tokens)!=int or not 0<tokens<=MAX_BODY+MAX_OUTPUT+512:raise ValueError('usage')
            used+=tokens
            call['tokens']=tokens
            result=decode(data,kind,items)
            record['updates'].update(result.get('updates',{}))
            for item in items:
                if item['id'] in record['updates']:item.update(record['updates'][item['id']])
            if kind=='trends':record.update(result)
            call['state']='ok'
            write(file,record)
        except Exception:
            if record['calls'] and record['calls'][-1]['state']=='reserved':
                record['calls'][-1]['state']='failed'
            record['status']='partial' if record['updates'] else 'skipped'
            break
        if sender is invoke and kind!='trends':time.sleep(1)
    else:
        record['status']='ok'
    write(file,record)
    return apply(issue,record)
