import datetime as dt
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parent/'site'))
import ai,collect,update,briefing,copy
NOW=dt.datetime(2027,1,1,8,15,tzinfo=dt.timezone(dt.timedelta(hours=8)))
def demo(title='One'):
    return (f'<rss><channel><item><title>AI {title}</title><link>https://www.ithome.com/a</link><description>text</description><pubDate>Fri, 01 Jan 2027 00:00:00 GMT</pubDate></item></channel></rss>').encode()
def make():
    feeds={'news':{'items':collect.parse('news',demo(),NOW),'name':'IT之家','ok':True,'time':NOW.isoformat()}}
    return update.build_issue(NOW,feeds)
def fake(data):
    req=json.loads(data)
    typ=req['text']['format']['name']
    rows=json.loads(req['input'])
    if typ=='trends':
        msg=dict(picks=[0,1,2,1234],signals=[dict(name='工具趋势',analysis='两项公开观察。',refs=[0,1,1234])])
    else:
        entries=[dict(n=row[0],title='题目',brief='要点') for row in rows]
        if typ in ('projects','papers'):
            for item in entries:item.update(angle='问题',method='方法',practice='可验证思路')
        msg=dict(entries=entries)
    return json.dumps(dict(status='completed',usage=dict(total_tokens=1000),output=[dict(content=[dict(type='output_text',text=json.dumps(msg))])]))
def lots():
    i=make()
    seed=i['items'][0]
    i['items']=[]
    for kind,size in [('tools',9),('news',9),('paper',10),('code',8)]:
        for j in range(size):
            i['items'].append(dict(seed,kind=kind,id=kind+str(j),title='AI news',summary='Evidence '*50,tags=['topic'],private='DO_NOT_SEND'))
    return i
class Checks(unittest.TestCase):
    def setUp(self):
        t=tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.p=Path(t.name)
    def enable(self):
        (self.p/'enabled').touch()
        (self.p/'analysis-mode').write_text(ai.APPROVAL)
    def test_requires_batch_approval(self):
        (self.p/'enabled').touch()
        self.assertEqual(ai.enhance(make(),self.p,lambda b:self.fail(),NOW),'unapproved')
    def test_strict_opt_in(self):
        self.assertEqual(ai.enhance(make(),self.p,lambda b:self.fail(),NOW),'off')
    def test_paused_never_calls_or_reserves(self):
        (self.p/'enabled').touch()
        (self.p/'digest.paused').touch()
        self.assertEqual(ai.enhance(make(),self.p,lambda b:self.fail(),NOW),'paused')
        self.assertFalse(list(self.p.glob('call-*')))
        self.assertTrue((self.p/'enabled').is_file())
    def test_notification_after_commit_only(self):
        def delivered(home):
            self.assertTrue((home/update.TITLE).is_file())
            self.assertEqual(json.loads((home/'history.json').read_text())['issues'][0]['day'],'2027-01-01')
        data=self.p/'data'
        (self.p/'site').symlink_to(update.ROOT, target_is_directory=True)
        with patch.object(update,'ROOT',self.p/'site'),patch.object(update,'notify',side_effect=delivered) as send:
            with patch.object(collect,'download',return_value=demo()):
                self.assertTrue(update.generate(data,now=NOW,again=True))
                self.assertTrue(update.generate(data,now=NOW,again=True))
            with patch.object(collect,'download',side_effect=OSError()):
                self.assertFalse(update.generate(data,now=NOW.replace(day=2),again=True))
            send.assert_called_once_with(data)
    def test_notification_off_and_unavailable(self):
        with patch.object(update.subprocess,'run') as run:
            update.notify(self.p)
            run.assert_not_called()
            (self.p/'notify.on').touch()
            run.side_effect=TimeoutError()
            with patch.object(Path,'is_file',return_value=True):
                update.notify(self.p)
            self.assertEqual(run.call_args.args[0][-1],'--notify')
    def test_reserve_and_cache(self):
        self.enable()
        calls=[]
        def send(x):calls.append(x);return fake(x)
        for _ in range(3):
            i=make();self.assertEqual(ai.enhance(i,self.p,send,NOW),'ok')
            self.assertEqual(i['items'][0]['brief'],'要点')
            self.assertEqual(len(i['picks']),1)
        self.assertEqual(len(calls),2)
        cfg=json.loads(calls[0]);self.assertEqual(cfg['tools'],[])
        self.assertFalse(cfg['store']);self.assertEqual(cfg['max_output_tokens'],850)
        self.assertEqual(cfg['model'],'gpt-5.4-mini-2026-03-17')
    def test_fail_closed(self):
        self.enable();calls=[]
        def fail(x):calls.append(1);raise TimeoutError()
        for n in [1,1,2,2]:
            d=NOW.replace(day=n)
            i=make();i['day']=d.date().isoformat()
            self.assertEqual(ai.enhance(i,self.p,fail,d),'skipped')
        self.assertEqual(len(calls),2)
    def test_no_reissue_when_corrupt(self):
        self.enable();(self.p/'call-2027-01-01.json').touch()
        self.assertEqual(ai.enhance(make(),self.p,lambda b:self.fail(),NOW),'reserved')
    def test_input_limit(self):
        it=make()['items'][0]
        it.update(title='文'*4000,summary='文'*800)
        self.assertLessEqual(len(briefing.build('summaries',[it]*8)),4800)
    def test_full_and_cached(self):
        self.enable()
        for first in (True,False):
            calls=[]
            def send(request):
                self.assertLessEqual(len(request),4800)
                self.assertNotIn(b'DO_NOT_SEND',request)
                calls.append(json.loads(request)['text']['format']['name'])
                return fake(request)
            issue=lots()
            self.assertEqual(ai.enhance(issue,self.p,send,NOW),'ok')
            self.assertEqual(len(calls),9 if first else 0)
            self.assertEqual(len(issue['signals'][0]['refs']),2)
            self.assertEqual(len(issue['picks']),3)
            self.assertEqual(briefing.coverage(issue),dict(english=36,chinese=36,papers=10,projects=8))
            self.assertEqual(issue['analysis']['attempts'],9)
            self.assertEqual(issue['analysis']['tokens'],9000)
    def test_full_capacity_and_repeat(self):
        self.enable()
        issue=lots()
        issue['items'].extend(dict(issue['items'][0],id='extra'+str(n)) for n in range(6))
        self.assertEqual(ai.enhance(issue,self.p,fake,NOW),'ok')
        self.assertEqual(issue['analysis']['attempts'],10)
        self.assertEqual(issue['analysis']['tokens'],10000)
        self.assertEqual(ai.enhance(issue,self.p,lambda b:self.fail(),NOW),'ok')
    def test_no_padding(self):
        for n in range(1,37):
            issue=lots()
            issue['items']=issue['items'][:n]
            jobs=briefing.groups(issue)
            self.assertGreaterEqual(len(jobs),min(5,n+1))
            self.assertLessEqual(len(jobs),10)
            flat=[i['id'] for _,batch in jobs[:-1] for i in batch]
            self.assertEqual(len(set(flat)),n)
            self.assertEqual(len(flat),n)
    def test_stop_on_error(self):
        self.enable()
        calls=[]
        def send(req):
            calls.append(1)
            if len(calls)==2:raise TimeoutError()
            return fake(req)
        for j in range(2):
            issue=lots()
            self.assertEqual(ai.enhance(issue,self.p,send,NOW),'partial')
            self.assertEqual(issue['analysis']['attempts'],2)
            self.assertEqual(issue['analysis']['successful'],1)
        self.assertEqual(len(calls),2)
    def test_midrun_pause(self):
        self.enable()
        def send(req):
            (self.p/'digest.paused').touch()
            return fake(req)
        issue=lots()
        self.assertEqual(ai.enhance(issue,self.p,send,NOW),'paused')
        self.assertEqual(issue['analysis']['attempts'],1)
    def test_token_limit(self):
        self.enable()
        issue=lots()
        def send(req):
            raw=json.loads(fake(req));raw['usage']['total_tokens']=5100
            return json.dumps(raw)
        self.assertEqual(ai.enhance(issue,self.p,send,NOW),'budget')
        self.assertLessEqual(issue['analysis']['tokens'],25000)
    def test_midrun_utc_and_day(self):
        self.enable()
        ticks=iter([NOW,NOW,NOW+dt.timedelta(days=1)])
        issue=lots()
        self.assertEqual(ai.enhance(issue,self.p,fake,clock=lambda:next(ticks)),'old')
        self.assertEqual(issue['analysis']['attempts'],1)
    def test_incomplete_never_retried(self):
        self.enable()
        reqs=[]
        def send(req):
            reqs.append(1)
            return '{"status":"incomplete","usage":{"total_tokens":850}}'
        for _ in range(2):self.assertEqual(ai.enhance(lots(),self.p,send,NOW),'skipped')
        self.assertEqual(len(reqs),1)
    def test_interrupted_batch_stays_reserved(self):
        self.enable()
        class InterruptedErrorForTest(BaseException):pass
        def crash(req):raise InterruptedErrorForTest
        with self.assertRaises(InterruptedErrorForTest):
            ai.enhance(lots(),self.p,crash,NOW)
        file=self.p/'analysis-2027-01-01.json'
        saved=json.loads(file.read_text())
        self.assertEqual([c['state'] for c in saved['calls']],['reserved'])
        self.assertEqual(ai.enhance(lots(),self.p,lambda x:self.fail(),NOW),'reserved')
        file.write_text('{')
        self.assertEqual(ai.enhance(lots(),self.p,lambda x:self.fail(),NOW),'reserved')
    def test_new_day_and_hourly_wake(self):
        self.enable()
        day=NOW
        calls=[]
        def simulate(issue,folder):
            def send(req):
                calls.append(day.date())
                return fake(req)
            return ai.enhance(issue,folder,send,day)
        def load(now,prior,fixtures):
            feeds=collect.parse('news',demo(),now)
            return {'news':dict(name='IT之家',ok=True,time=now.isoformat(),
                items=[dict(feeds[0],url='https://example.org/'+a['id'],kind=a['kind'],tags=a['tags'])
                       for a in lots()['items']])}
        with patch.object(update,'collect',side_effect=load) as fetch,patch.object(update,'enhance',side_effect=simulate):
            for day in [NOW,NOW+dt.timedelta(days=1)]:
                for wake in (day,day+dt.timedelta(hours=1),day+dt.timedelta(hours=9)):
                    self.assertTrue(update.generate(self.p,now=wake,again=True))
                self.assertEqual(calls.count(day.date()),9)
            self.assertEqual(fetch.call_count,2)
        history=json.loads((self.p/'history.json').read_text())['issues']
        self.assertEqual([d['analysis']['attempts'] for d in history],[9,9])
        self.assertEqual(history[0]['topics'],[dict(name='topic',count=36,previous=36)])
    def test_topic_comparison(self):
        issue=lots()
        self.assertIsNone(briefing.topics(issue)[0]['previous'])
        prev=copy.deepcopy(issue)
        prev['items']=prev['items'][:6]
        self.assertEqual(briefing.topics(issue,prev)[0],dict(name='topic',count=36,previous=6))
    def test_script_escaping(self):
        i=make()
        i['items'][0]['title']='</script><img onerror="bad">'
        self.assertNotIn('</script><img',update.render([i]))
    def test_invalid_url(self):
        self.assertFalse(collect.parse('news',demo().replace(b'https://',b'javascript://'),NOW))
    def test_offline_retention(self):
        with patch.object(collect,'download',return_value=demo()):
            self.assertTrue(update.generate(self.p,now=NOW))
        first=(self.p/update.TITLE).read_bytes()
        with patch.object(collect,'download',side_effect=OSError()):
            self.assertFalse(update.generate(self.p,now=NOW))
            self.assertEqual(first,(self.p/update.TITLE).read_bytes())
    def test_no_network_daily_after_success(self):
        with patch.object(collect,'download',return_value=demo()):
            update.generate(self.p,now=NOW)
        with patch.object(update,'collect',side_effect=AssertionError()):
            self.assertTrue(update.generate(self.p,now=NOW,again=True))
    def test_history(self):
        with patch.object(collect,'download',return_value=demo()):
            for day in [1,1,2,3]:update.generate(self.p,now=NOW.replace(day=day))
            self.assertEqual(len(json.loads((self.p/'history.json').read_text())['issues']),3)
    def test_arxiv(self):
        f={'paper':{'id':'2612.12345','upvotes':9},'publishedAt':'2026-12-30T21:00:00Z','title':'Robots'}
        self.assertEqual(collect.parse('hf',json.dumps([f]),NOW)[0]['url'],'https://arxiv.org/abs/2612.12345')
if __name__=='__main__':unittest.main()
