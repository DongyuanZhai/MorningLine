'use strict';
const $=s=>document.getElementById(s),issues=JSON.parse($('issues').textContent);
const icons={
 search:'<circle cx="10" cy="10" r="7"/><path d="m15 15 6 6"/>',
 info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 7v.5"/>',
 x:'<path d="m6 6 12 12M6 18 18 6"/>',
 book:'<path d="M6 4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v17l-6-4-6 4Z"/>',
 go:'<path d="M3 12h17m-6-6 6 6-6 6"/>',
 star:'<path d="M12 2 15 9l7 .2-5.6 5 2 7L12 17l-6.4 4.2 2-7-5.6-5L9 9Z"/>',
 git:'<path d="M8 20v-3c-4 1-4-2-6-2m14 5v-4c0-1-.5-1.5-1-2 3-.4 5-1.6 5-5a5 5 0 0 0-1.4-3.7c.3-1.3.3-2.4-.2-3.3-1.4 0-3 .8-4 1.4a13 13 0 0 0-5 0C8.4 2.8 7 2 5.6 2c-.5.9-.5 2-.2 3.3A5 5 0 0 0 4 9c0 3.4 2 4.6 5 5-.5.5-1 1-1 2v4"/>',
 paper:'<path d="M5 2h10l4 4v16H5ZM14 2v5h5M9 12h6m-6 4h4"/>',
 bright:'<path d="m10 4 2.1 6.1L18 12l-5.9 1.9L10 20l-2-6.1L2 12l6-1.9ZM19 2v6m-3-3h6"/>',
 hash:'<path d="M5 8h16M3 16h16M10 3 6 21M18 3l-4 18"/>'
};
function icon(k){return '<svg viewBox="0 0 24 24" class="icon" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">'+icons[k]+'</svg>'}
document.querySelectorAll('[data-icon]').forEach(el=>el.innerHTML=icon(el.dataset.icon));
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const href=u=>/^https:\/\/[a-z0-9.-]+\//i.test(u)?esc(u):'#';
const labels={all:'全部',news:'AI 动态',paper:'前沿论文',code:'开源项目',tools:'新工具'};
const dayname=d=>['星期日','星期一','星期二','星期三','星期四','星期五','星期六'][new Date(d+'T12:00:00').getDay()];
const date=d=>d.split('-')[0]+' 年 '+Number(d.slice(5,7))+' 月 '+Number(d.slice(8,10))+' 日';
const fmt=d=>d?d.slice(5,10).replace('-','/')+' '+d.slice(11,16):'暂未获取';
const readStore=(key,def)=>{try{return JSON.parse(localStorage.getItem('dawn.v1.'+key))??def}catch(e){return def}};
let toastTimer;
function toast(msg){$('toast').textContent=msg;$('toast').hidden=false;clearTimeout(toastTimer);toastTimer=setTimeout(()=>$('toast').hidden=true,2100)}
function store(k,v){try{localStorage.setItem('dawn.v1.'+k,JSON.stringify(v));return true}catch(e){toast('浏览器未允许本地存储，操作只在本页有效');return false}}
let mode='day',index=0,category='all',only=false,limit=10,openID='',filter='';
let bookmarks=readStore('bookmarks',{}),read=new Set(readStore('read',[]));
const issue=()=>issues[index];
const name=i=>issue().sources.find(s=>s.key===i.source)?.name||i.source;
const ttl=i=>esc(i.headline||i.title),lead=i=>esc(i.brief||i.summary||'');
const brief=i=>lead(i)||esc(i.tags.join(' · '));
const all=()=>mode==='saved'?Object.values(bookmarks).reverse():issue().items;
const get=id=>issue().items.find(i=>i.id===id)||bookmarks[id];
function savebutton(i){
 const on=!!bookmarks[i.id], action=on?'取消收藏':'收藏';
 return '<button class="save round '+(on?'on':'')+'" data-save="'+i.id+'" aria-label="'+action+'" title="'+action+'" aria-pressed="'+on+'">'+icon('book')+'</button>'
}
function meta(i){
 const isCache=!issue().sources.find(s=>s.key===i.source)?.ok;
 return '<span class="meta"><span class="tag '+i.kind+'">'+labels[i.kind]+'</span><span>'+esc(name(i))+'</span>· <span>'+(i.kind==='code'?'采集于 ':'')+fmt(i.stamp)+'</span>'+(i.ai?'<span>AI 选读</span>':'')+(isCache&&mode!=='saved'?'<span>缓存</span>':'')+'</span>'
}
function side(items,kind,title,symbol,count){
 return '<div class="line"><h2>'+icon(symbol)+title+'</h2><button data-jump="'+kind+'">全部 ↗</button></div>'+
 items.slice(0,count).map((i,n)=>'<button class="rank '+kind+'" data-open="'+i.id+'"><span class="id">0'+(n+1)+'</span><span class="rc"><span class="rn"><strong>'+ttl(i)+'</strong>'+(Number.isInteger(i.stars)?'<em title="今日新增星标">+'+i.stars.toLocaleString()+' '+icon('star')+'</em>':'')+'</span><span class="sub">'+(kind==='paper'?'arXiv · '+esc(i.ref)+'　'+(Number(i.votes)||0)+' 票':brief(i))+'</span></span></button>').join('')+
 (!items.length?'<p class="empty">这个来源暂时没有数据</p>':'')
}
function draw(){
 const cur=issue(),past=mode==='archive',saved=mode==='saved',home=mode==='day';
 $('archive').hidden=!past;$('page').hidden=past;
 $('nSaved').textContent=Object.keys(bookmarks).length||'';
 document.querySelectorAll('nav button').forEach(el=>el.classList.toggle('active',el.dataset.page===(mode==='history'?'archive':mode)));
 $('date').textContent=past?'往期简报':saved?'我的收藏':date(cur.day);
 $('weekday').textContent=cur.mode==='demo'&&home?'演示 · 虚构内容':past?(issues.length+' 期'):saved?'保存在此浏览器':dayname(cur.day);
 const stale=cur.sources.filter(s=>!s.ok).length, updated=cur.stamp.slice(11,16);
 $('stamp').textContent=home?updated+' 更新　·　'+(cur.sources.length-stale)+' 个来源'+(stale?'　'+stale+' 个未更新':''):mode==='history'?'← 返回往期':'来源与更新';
 $('stamp').classList.toggle('stale',!!stale || (Date.now()-new Date(cur.stamp))>86400000);
 if(past){
 $('archive').innerHTML=issues.map((d,j)=>'<button class="past" data-day="'+j+'"><time>'+date(d.day)+'</time><strong>'+ttl(d.items.find(i=>i.id===d.lead))+'</strong><span class="small">'+d.items.length+' 条</span>'+icon('go')+'</button>').join('')+(issues.length===1?'<p class="empty">这是第一期。之后会自动保留最近 30 期。</p>':'');
 return;
 }
 const focus=get(cur.lead);
 const showHero=!saved&&!filter&&!only&&category==='all';
 $('hero').hidden=!showHero;
 if(showHero)$('heroCopy').innerHTML='<div class="kicker">'+icon('bright')+(focus.ai?' AI 选读':' 本期焦点')+' <small>FOCUS</small></div><h1><button data-open="'+focus.id+'">'+ttl(focus)+'</button></h1><p>'+brief(focus)+'</p><div class="bottomActions"><button class="cta" data-open="'+focus.id+'">阅读简报 '+icon('go')+'</button>'+savebutton(focus)+'</div>';
 $('heading').textContent=saved?'已收藏':filter?'搜索结果':'情报流';
 $('unread').setAttribute('aria-pressed',String(only));
 let base=all().filter(i=>(!only||!read.has(i.id))&&(!filter||[i.title,i.headline,i.brief,i.summary,i.ref,...Object.values(i.insight||{}),...i.tags,name(i),i.lang,labels[i.kind]].join(' ').toLowerCase().includes(filter.toLowerCase())));
 if(category==='all'&&!saved&&!filter){
   const buckets=['news','paper','tools','code'].map(k=>base.filter(i=>i.kind===k));
   const picks=(cur.picks||[]).map(id=>base.find(i=>i.id===id)).filter(Boolean);
   const mixed=[...picks];for(let pos=0;pos<base.length;pos++)for(const bucket of buckets){if(bucket[pos]&&!picks.includes(bucket[pos]))mixed.push(bucket[pos])}
   base=mixed;
 }
 const visible=base.filter(i=>(category==='all'||i.kind===category)&&(!showHero||i.id!==focus.id));
 $('filters').innerHTML=Object.entries(labels).map(([k,n])=>'<button class="pill '+(k===category?'active':'')+'" data-filter="'+k+'">'+n+'<small>'+(k==='all'?base.length:base.filter(i=>i.kind===k).length)+'</small></button>').join('');
 $('list').innerHTML=visible.slice(0,limit).map(i=>'<article class="entry '+(read.has(i.id)?'read':'')+'"><button class="rowcopy" data-open="'+i.id+'">'+meta(i)+'<strong>'+ttl(i)+'</strong><span class="summary">'+brief(i)+'</span></button>'+savebutton(i)+'</article>').join('')+
 (visible.length>limit?'<button class="load" data-more>显示更多 · 还有 '+(visible.length-limit)+' 条 ↓</button>':visible.length?'':'<div class="empty">'+(saved&&!all().length?'点击情报旁的书签图标，就能留在这里。':'当前条件下没有情报。<br><button data-reset>清除筛选</button>')+'</div>');
 const gh=cur.items.filter(i=>i.kind==='code').sort((a,b)=>b.stars-a.stars);
 const observations=(cur.signals||[]).map(s=>'<button class="rank" data-open="'+esc(s.refs[0])+'"><span class="rc"><strong>'+esc(s.name)+'</strong><span class="sub">'+esc(s.analysis)+'</span></span></button>').join('');
 $('trends').innerHTML=(observations?'<div class="line"><h2>今日趋势</h2></div>'+observations:'')+side(gh,'code','GitHub 趋势','git',5);
 const papers=cur.items.filter(i=>i.kind==='paper').sort((a,b)=>b.votes-a.votes);
 $('research').innerHTML=side(papers,'paper','论文精选','paper',3);
 const topics={};for(const i of all())for(const t of i.tags)topics[t]=(topics[t]||0)+1;
 $('topics').innerHTML='<div class="line"><h2>'+icon('hash')+'主题索引</h2></div><div class="pills">'+Object.keys(topics).sort((a,b)=>topics[b]-topics[a]).slice(0,9).map(t=>'<button data-topic="'+esc(t)+'" class="pill">'+esc(t)+' <small>'+topics[t]+'</small></button>').join('')+'</div>';
 $('topics').hidden=!Object.keys(topics).length;
}
function modal(caption,html){
 $('caption').textContent=caption;$('drawer').innerHTML=html;
 if(!$('modal').open)$('modal').showModal();
 $('modal').scrollTop=0;
}
function detail(id){
 const item=get(id);if(!item)return;openID=id;read.add(id);store('read',Array.from(read).slice(-3000));
 let h=meta(item)+'<h2>'+ttl(item)+'</h2>';
 if(item.ai||item.origin==='model')h+='<div class="small">AI 辅助导读 · 请核对原文</div>';if(item.headline)h+='<p class="small">'+esc(item.title)+'</p>';
 if(lead(item))h+='<p>'+lead(item)+'</p>';
 if(item.brief&&item.summary&&item.kind!=='news')h+='<h3>原文摘录</h3><p lang="en">'+esc(item.summary)+'</p>';
 if(item.insight){
  const labels=item.kind==='paper'?['研究问题与新意','研究方法','复现建议']:['适用场景','技术栈','可借鉴的设计'];
  ['angle','method','practice'].forEach((k,n)=>{h+='<h3>'+labels[n]+'</h3><p>'+esc(item.insight[k])+'</p>'})
 }
 if(item.kind==='code')h+='<p>趋势榜采集时'+(item.lang?' · '+esc(item.lang):'')+(Number.isInteger(item.stars)?' · 当日新增 '+item.stars.toLocaleString()+' stars':'')+'</p>';
 if(item.kind==='paper')h+='<p>arXiv '+esc(item.ref)+' · 预印本，尚需核实同行评审情况。</p>';
 h+='<div class="pills">'+item.tags.map(t=>'<button class="pill" data-topic="'+esc(t)+'">'+esc(t)+'</button>').join('')+'</div>';
 h+='<div class="bottomActions"><a class="cta" href="'+href(item.url)+'" target="_blank" rel="noreferrer noopener">打开原文 '+icon('go')+'</a>'+savebutton(item)+'<button data-read="'+id+'" class="small">标为未读</button></div>';
 modal('情报详情',h)
}
function about(){
 openID='';const cur=issue();
 let h='<h2>来源与更新</h2><p>本期采集于 '+date(cur.day)+' '+cur.stamp.slice(11,16)+'。按本机时间每天 08:15 采集，保留最近 30 期。数据源异常时会保留旧内容，请留意采集时间。</p>';
 h+='<h3>本期资料</h3>'+cur.sources.map(s=>'<div class="line"><a target="_blank" rel="noreferrer" href="'+href(s.url)+'">'+esc(s.name)+'</a><span class="small">'+s.count+' 条　'+(s.ok?'':'未更新 · ')+fmt(s.time)+'</span></div>').join('');
 h+='<h3>如何阅读</h3><p>新闻和工具按发布日期排列，论文日期来自 Hugging Face，票数是社区投票。GitHub 展示采集当天的新增星标。趋势和论文按热度排列。点击书签可在当前浏览器收藏。</p>';
 h+='<h3>费用与隐私</h3><p>'+(cur.mode==='demo'?'本期是离线演示。资讯、统计与分析均为虚构示例。':cur.mode==='local'?'本期显示本地整理的资讯，未翻译的条目保留原文。':'本期含模型辅助生成的中文导读，请以来源为准。')+' 收藏与已读记录保存在当前浏览器中，清除数据会丢失记录。</p>';
 if(cur.analysis)h+='<p>本期请求 '+esc(cur.analysis.attempts)+' 次，完成 '+esc(cur.analysis.successful)+' 次（每个 UTC 日最多 10 次），'+(cur.analysis.completeUsage?'共':'已知 ')+esc(cur.analysis.tokens)+' tokens。赠送用量以平台为准。</p>';
 const status={partial:'部分完成，已停止后续请求',paused:'已暂停',budget:'已达到本机预算保护线',unapproved:'尚未启用分批处理',ok:'今日导读已生成',skipped:'本日请求未完成，已使用本地版',reserved:'本日已预留请求，不重复调用',off:'未启用 API，使用本地版',late:'即将跨日，已跳过',large:'材料过长，已跳过'};h+='<p class="small">'+(status[cur.api||'off']||'本地整理')+'</p>';modal('晨线　/　信息说明',h)
}
function reset(){only=false;filter='';$('query').value='';category='all';limit=10;}
function page(mode1,n=0){mode=mode1;index=n;reset();draw();window.scrollTo(0,0)}
$('stamp').onclick=()=>mode==='history'?page('archive'):about();
$('details').onclick=$('about').onclick=about;
$('close').onclick=()=>$('modal').close();
$('modal').addEventListener('close',()=>{openID='';draw()});
$('modal').addEventListener('click',e=>{if(e.target===$('modal')){const b=e.target.getBoundingClientRect();if(e.clientX<b.x||e.clientX>b.right||e.clientY<b.y||e.clientY>b.bottom)e.target.close()}});
$('query').oninput=e=>{if(mode==='archive')mode='day';filter=e.target.value.trim();limit=10;draw()};
$('unread').onclick=()=>{only=!only;limit=10;draw()};
document.addEventListener('keydown',e=>{if(e.key==='/'&&e.target!==$('query')&&!$('modal').open){e.preventDefault();$('query').focus()}});
document.addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;
 const d=b.dataset;
 if(d.page)page(d.page);
 if(d.day!=null)page(+d.day?'history':'day',+d.day);
 if(d.open)detail(d.open);
 if(d.read){read.delete(d.read);store('read',Array.from(read));$('modal').close()}
 if(d.save){const i=get(d.save);if(!i)return;
 if(bookmarks[i.id])delete bookmarks[i.id];else bookmarks[i.id]=i;
 const ok=store('bookmarks',bookmarks);if(ok&&!openID)toast(bookmarks[i.id]?'已加入收藏':'已取消收藏');
 if(openID&&get(openID))detail(openID);else if(openID)$('modal').close();draw()}
 if(d.filter){category=d.filter;limit=10;draw();$('filters').scrollIntoView({block:'nearest'})}
 if(d.jump||d.topic){if($('modal').open)$('modal').close();if(d.jump&&mode==='saved')mode='day';reset();category=d.jump||'all';filter=d.topic||'';$('query').value=filter;draw();$('feed').scrollIntoView({block:'start'})}
 if(d.more!=null){limit+=12;draw()}
 if(d.reset!=null){reset();draw()}
});
draw();
