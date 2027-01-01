"""Read-only public feeds. Uses the macOS system TLS store, no cookies or credentials."""
import concurrent.futures
import datetime as dt
import email.utils
import html
import json
import re
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path
from urllib.parse import urlsplit

SOURCES = {
    'news': ('IT之家', 'https://www.ithome.com/rss/'),
    'openai': ('OpenAI', 'https://openai.com/news/rss.xml'),
    'deeplearn': ('Google DeepMind', 'https://deepmind.google/blog/rss.xml'),
    'hug': ('Hugging Face Blog', 'https://huggingface.co/blog/feed.xml'),
    'hf': ('Hugging Face Papers', 'https://huggingface.co/api/daily_papers?limit=35'),
    'gh': ('GitHub Trending', 'https://github.com/trending?since=daily'),
    'tools': ('Product Hunt', 'https://www.producthunt.com/feed'),
}
TOPIC = re.compile(r'(?<![a-z])AI(?![a-z])|OpenAI|大模型|人工智能|机器人|Anthropic|Claude|ChatGPT|Gemini|Grok|智能体|DeepSeek|智谱|千问|通义|Kimi|豆包|Codex|Mistral|GPT-|英伟达|具身智能|推理模型|NVIDIA|硅基流动', re.I)
TECH = re.compile(r'\bAI\b|agent|LLM|GPT|robot|ChatGPT|Claude|codex|models?|machine learning|copilot|vision.language|generati(?:on|ve)|neural|deep learning|inference|RAG\b|embeddings?|MCP\b|multimodal|coding assist|research|automation|text.to|diffusion', re.I)
TAGS = [
 ('智能体',r'智能体|agent|computer.use|agentic|GUI|copilot'),('机器人',r'机器人|robot|embodied|具身'),
 ('开发工具',r'编码|编程|coding|developer|software|debug|code\b|github|codex|cli\b'),
 ('视频生成',r'video|视频|动画|animating'),('视觉',r'视觉|vision|image|diffusion|图像'),
 ('语音',r'speech|audio|sound|voice|语音|音频'),('多模态',r'多模态|omni.modal|multi.modal|multimodal'),
 ('基准评测',r'benchmark|evaluation|bench\b|评测'),('推理',r'推理|inference|reasoning|memory'),
 ('隐私',r'隐私|privacy|用户数据'),('硬件',r'芯片|算力|nvidia|gpu|英伟达'),
 ('开源模型',r'open.source|open.weight|开源|weights'),('研究',r'研究|science|mathematics|physics|math'),
 ('大模型',r'LLM|GPT|OpenAI|Gemini|Grok|大模型|Claude|千问|人工智能')
]
SKIP = re.compile(r'0security|Firecrawl People Search|安全漏洞利用|pentest|cryptanalys|doxxing|exploit toolkit|malware|hacking tool|password cracking|广告|京东|领券|直降|预售|抢购|炒股|股票|股价|暴涨|投资建议',re.I)
def plain(x):
    return re.sub(r'\s+', ' ',html.unescape(re.sub(r'<[^>]*>', ' ',str(x or '')))).strip()
def trim(x,n):
    return x if len(x)<=n else x[:n].rstrip()+'…'
def summary(x):
    x=plain(x)
    x=re.sub(r'^IT之家\s*\d+\s*月\s*\d+\s*日消息[，,：: ]*','',x)
    x=re.split(r'Discussion\s*\||Read more|Continue reading',x,1)[0].strip()
    if re.search('[\u4e00-\u9fff]',x):
        return trim(re.split(r'(?<=。)',x)[0],105)
    words=x.split()
    return trim(' '.join(words[:23])+('…' if len(words)>23 else ''),200)
def datestamp(x):
    if not x: return ''
    try: d=dt.datetime.fromisoformat(x.replace('Z','+00:00'))
    except ValueError: d=email.utils.parsedate_to_datetime(x)
    return d.astimezone().isoformat(timespec='minutes')
def story(source,kind,title,url,desc,published,**kwargs):
    title=plain(title)
    url=url.strip()
    link=urlsplit(url)
    if not title or link.scheme!='https' or not link.hostname or link.username or not published: return
    if SKIP.search(title+' '+desc): return
    tags=[title_ for title_,p in TAGS if re.search(p,title+' '+desc,re.I)][:2]
    return dict(source=source,kind=kind,title=title,url=url,summary=desc,stamp=published,tags=tags,**kwargs)
def rss(k,data,now):
    if b'<!ENTITY' in data.upper() or b'<!DOCTYPE' in data.upper(): raise ValueError('Not a feed')
    root=ET.fromstring(data)
    for item in root.findall('.//item') or root.findall('.//{*}entry'):
        title=item.findtext('{*}title') or ''
        href=item.find('{*}link')
        if href is None: continue
        url=(href.get('href') or href.text or '').strip()
        desc=summary(item.findtext('{*}description') or item.findtext('{*}content') or item.findtext('{*}summary'))
        try: date=datestamp(item.findtext('{*}pubDate') or item.findtext('{*}published') or item.findtext('{*}updated'))
        except (ValueError,TypeError): continue
        if k=='news' and not TOPIC.search(title): continue
        if k=='tools' and not TECH.search(title+' '+desc): continue
        if k=='hug' and not desc: desc=''
        yield story(k,'tools' if k=='tools' else 'news',title,url,desc,date)
def repo(data,now):
    for card in re.findall(r'<article[^>]*Box-row[\s\S]*?</article>',data.decode('utf-8','replace')):
        def find(p):
            match=re.search(p,card,re.S)
            return plain(match.group(1)) if match else ''
        slug=find(r'href="/([\w.-]+/[\w.-]+)/stargazers"')
        desc=summary(find(r'<p\b[^>]*>(.*?)</p>'))
        stars=find(r'([\d,]+)\s+stars?\s+today').replace(',','')
        lang=find(r'itemprop="programmingLanguage">([^<]+)<')
        if not slug or not TECH.search(slug+' '+desc):continue
        yield story('gh','code',slug,'https://github.com/'+slug,desc,now.isoformat(timespec='minutes'),stars=int(stars) if stars.isdigit() else None,lang=lang)
def papers(data,now):
    for p in sorted(json.loads(data),key=lambda r:r['paper'].get('upvotes',0),reverse=True):
        meta=p['paper']
        if not re.fullmatch(r'\d{4}\.\d{4,6}(v\d+)?',meta['id']): continue
        abstract=trim(plain(p.get('summary') or meta.get('summary')),1900)
        yield story('hf','paper',p['title'],'https://arxiv.org/abs/'+meta['id'],summary(abstract),datestamp(p['publishedAt']),votes=meta.get('upvotes',0),ref=meta['id'],abstract=abstract)
def parse(k,data,now):
    items=(repo(data,now) if k=='gh' else papers(data,now) if k=='hf' else rss(k,data,now))
    out=[];seen=set()
    for item in items:
        if not item or item['url'] in seen or not item['stamp']:continue
        age=(now-dt.datetime.fromisoformat(item['stamp'])).total_seconds()
        if age < -3600 or age > 40*86400: continue
        seen.add(item['url']); out.append(item)
    if k=='gh':out.sort(key=lambda i:-(i.get('stars') or 0))
    elif k!='hf':out.sort(key=lambda i:i['stamp'],reverse=True)
    return out[:{'hf':10,'gh':9,'news':10,'tools':9}.get(k,3)]
def download(k):
    return subprocess.run(['/usr/bin/curl','-q','--proto','=https','--proto-redir','=https','-fsSL','--connect-timeout','8','--max-time','25','--max-filesize','8000000','--max-redirs','3',SOURCES[k][1]],capture_output=True,check=True,timeout=31).stdout
def collect(now,previous,fixtures=None):
    def one(k):
        try:
            data=download(k) if fixtures is None else (Path(fixtures)/k).read_bytes()
            items=parse(k,data,now)
            if not items:raise ValueError('No matching entries')
            return (k,{'name':SOURCES[k][0],'time':now.isoformat(timespec='minutes'),'ok':True,'items':items})
        except Exception as e:
            old=previous.get(k,{})
            print(k, type(e).__name__, 'kept',len(old.get('items',[])))
            return (k,{'name':SOURCES[k][0],'time':old.get('time'),'ok':False,'items':old.get('items',[])})
    with concurrent.futures.ThreadPoolExecutor(max_workers=7) as pool:return dict(pool.map(one,SOURCES))
