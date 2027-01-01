"""Build a fictional edition for screenshots and offline browsing. No user data or network."""
import datetime as dt
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'site'))
from update import publish, TITLE

# Labels and articles are invented examples. Every link points to a reserved domain.
ROWS = [
    ('news', '模型实验室', '小模型如何在笔记本上读懂长文档', '把段落索引保留在本机，只在提问时检索原文。用三篇技术手册，看看速度、内存和引用质量如何取舍。', '端侧 AI  大模型'),
    ('paper', '研究手记', '让代码助手学会何时提问', '先识别需求中的歧义，再决定是否请开发者补充信息。实验比较首轮通过率和返工次数。', '智能体  开发工具'),
    ('code', '开源周刊', '可回放的智能体调试工具', '逐步记录工具调用和返回值，方便开发者在本地重放一次失败的任务。', '开发工具  智能体'),
    ('tools', '工具箱', '把论文批注变成复现实验清单', '从方法章节提取数据集、环境和变量，为每个实验保留原文引用。', '研究  开发工具'),
    ('news', '模型实验室', '模型评测引入首次响应时间', '在准确率之外，评测还记录第一行答案出现前的等待时间和峰值内存。', '端侧 AI  基准评测'),
    ('paper', '研究手记', '离线检索中的段落边界', '相同的分块长度下，把小标题保留下来，能否帮助模型找到跨页答案？', '端侧 AI  研究'),
    ('code', '开源周刊', '在设备上搜索自己的研究笔记', '把 Markdown 文件编入本地索引，点击命中结果直接定位到原段落。', '端侧 AI  开发工具'),
    ('tools', '工具箱', '给每次代码修改留一张测试卡', '并排展示两次运行的耗时和错误信息，帮助定位回归。', '开发工具  基准评测'),
    ('paper', '研究手记', '交互式代码生成的成本', '把用户澄清问题的时间纳入评测，比较一次生成和分步协作。', '智能体  基准评测'),
    ('code', '开源周刊', '面向桌面应用的界面快照测试', '以统一的窗口尺寸渲染深浅外观，逐页查看布局变化。', '开发工具  视觉'),
    ('news', '设计观察', '语音笔记开始支持本机转写', '录音转写和关键词查找都能离线使用，通勤途中也能整理灵感。', '语音  端侧 AI'),
    ('code', '开源周刊', '轻量模型内存监测器', '在不同上下文长度下采集峰值内存，生成可对比的运行报告。', '端侧 AI  基准评测'),
]
# Original source copy for switching languages without translation services.
ORIGINALS = [
    ('How small models read long documents on a laptop',
     'Index paragraphs locally and retrieve them only when asked. Three manuals illustrate the trade-offs in speed, memory and citation accuracy.'),
    ('Teaching coding assistants when to ask questions',
     'The study compares asking for clarification with answering immediately. It measures how often the first solution works and how many revisions follow.'),
    (None, 'Record tool calls and responses to replay a failed agent run locally.'),
    ('Turn paper highlights into a replication checklist',
     'Extract datasets, environments and variables from the methods section. Keep a citation for each experiment.'),
    ('Model benchmarks now measure time to first response',
     'Alongside accuracy, the benchmark tracks the delay before an answer starts and the peak memory it requires.'),
    ('Where to split paragraphs for offline retrieval',
     'When chunks have equal length, do section headings help a model find answers across pages?'),
    (None, 'Search a local index of Markdown notes and jump straight to a matching paragraph.'),
    ('Compare test runs for every change',
     'View timings and errors side by side to spot regressions.'),
    ('The cost of interactive code generation',
     'Compare single-pass and collaborative tasks, including the time developers spend clarifying requirements.'),
    (None, 'Compare screenshots of each page in light and dark mode at the same window size.'),
    ('Voice notes add on-device transcription',
     'Transcribe and search recordings offline while commuting.'),
    (None, 'Compare peak memory use for different context lengths in local models.'),
]
REPOS = iter([('demo/trace-replay', 'Python'), ('demo/paper-shelf', 'Swift'),
              ('demo/pixel-check', 'TypeScript'), ('demo/memory-probe', 'Rust')])


def demo():
    now = dt.datetime.now().replace(hour=8, minute=15, second=0, microsecond=0)
    sources, items = {}, []
    for i, (kind, label, title, brief, tags) in enumerate(ROWS):
        source = sources.setdefault(label, dict(key=label, name=label, ok=True, count=0,
                                               time=now.isoformat(), url='https://example.org/'))
        source['count'] += 1
        item = dict(id=str(i), title=title, headline=title, brief=brief, source=label, kind=kind,
                    stamp=(now - dt.timedelta(minutes=13*i+10)).isoformat(),
                    tags=tags.split("  "), ai=i<3, url='https://example.org/demo/'+str(i))
        original, item['summary'] = ORIGINALS[i]
        if original:
            item['title'] = original
        if kind == 'code':
            item['title'], item['lang'] = next(REPOS)
            item['stars'] = 841 - i*53
        if kind == 'paper':
            item['votes'] = 62 - i*4
        items.append(item)
    items[1]['insight'] = dict(angle='什么时候多问一句可以减少返工？',
        method='将同一批编程题分别交给直接作答和先澄清需求的两组助手。',
        practice='固定模型和测试集，记录每次修订的原因，并比较总用时。')
    items[2]['insight'] = dict(angle='复现并定位智能体任务中的失败步骤。',
        method='Python，使用本地事件日志。', practice='用模拟返回值回放一次失败的调用。')
    signals = [
        dict(name='离线体验开始影响工具选择', refs=['0','5','6'],
             analysis='文档检索、研究笔记和长文问答都在尝试把索引留在本机。比较工具时，可以断开网络，再用同一个问题检查它能否指出原文位置。'),
        dict(name='代码助手开始衡量返工成本', refs=['1','2','8'],
             analysis='单次生成是否成功，只反映了任务的一部分。把需求澄清、调用回放和后续修改放在一起看，更容易找到时间花在哪里。'),
        dict(name='设备性能有了更细的衡量方式', refs=['4','11'],
             analysis='首次响应时间和峰值内存影响同一个模型在不同设备上的使用体验。可以固定提示内容，逐步增加上下文长度再做比较。')]
    return dict(day=now.date().isoformat(), stamp=now.isoformat(), sources=list(sources.values()),
                items=items, lead='0', picks=['0','1','2'], mode='demo', signals=signals)


if __name__ == '__main__':
    os.umask(0o077)
    dest = ROOT / '.cache/demo/data'
    dest.mkdir(parents=True, exist_ok=True)
    publish(dest, demo(), [], {})
    print('Offline sample:', dest / TITLE)
