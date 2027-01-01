import Foundation
import AppKit
@main enum TestReader {
    @MainActor static func main() throws {
        let fm=FileManager.default
        let temp=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let loc=Locations(base: temp)
        try fm.createDirectory(at:loc.folder,withIntermediateDirectories:true)
        defer { try? fm.removeItem(at:temp) }
        let a=Article(id:"101",title:"Robots in laboratories",kind:"paper",url:"https://example.org/paper",
                      source:"hf",stamp:"2027-01-02T08:01+08:00",tags:["视觉"],headline:"机器人论文",brief:"测试摘要",votes:40,ai:true)
        var b=a;b.id="102";b.title="tool";b.source="gh";b.kind="code";b.headline="本地开发工具";b.ai=false;b.tags=["开源"]
        var c=a;c.id="103";c.headline="旧版简报";c.title="Review";c.ai=false;c.tags=["记忆"]
        let current=Edition(day:"2027-01-02",stamp:"2027-01-02T08:15+08:00",sources:[],items:[b,a],lead:a.id,api:"ok",picks:[a.id])
        let past=Edition(day:"2027-01-01",stamp:"2027-01-01T08:15+08:00",sources:[],items:[a,c],lead:c.id)
        let lib=Library(issues:[current,past])
        try JSONEncoder().encode(lib).write(to:loc.history)
        let reader=Reader(files:loc)
        try checkLanguages(loc,article:a,edition:current)
        checkTerminology()
        precondition(reader.articles.map(\.id)==[a.id,b.id])
        precondition(reader.issue?.front == a)
        precondition(reader.issue?.selected==[a])
        reader.query="robots 视觉"
        precondition(reader.articles==[a])
        reader.query="记忆"
        precondition(reader.articles==[c])
        reader.navigate(.history,day:past.day)
        precondition(reader.issue?.front==c)
        reader.navigate(.code)
        precondition(reader.articles==[b])
        reader.navigate(.picks)
        precondition(reader.articles==[a])
        print("PASS: editions, categories, deduplication, multilingual search and selections")
        var demo=current
        demo.items[1].insight=Insight(angle:"新问题",method:"递归网络",practice:"保留相同环境做对照")
        let revision=Library(issues:[demo])
        let byMethod=revision.matching("递归网络",saved:[])
        precondition(byMethod.count==1 && byMethod.first?.id==a.id)
        let choices=Personal.recommendations(demo,reading:Reading())
        precondition(choices.count==2 && Set(choices.map(\.id)).count==2)
        precondition(choices.first(where:{$0.id==a.id})?.reason.contains("论文复现")==true)
        var interest=Reading()
        interest.saved=[a]; interest.interests=["行业动态"]
        precondition(Personal.recommendations(demo,reading:interest).first?.reason=="与你收藏的「视觉」相关")
        var first=demo
        first.sources=[Source(key:"hf",name:"测试",url:"https://example.org/",ok:true,count:1),
                       Source(key:"gh",name:"缓存",url:"https://example.org/",ok:false,count:1)]
        first.items[1].tags=["视觉","视觉"]
        let tag=first.rankedTopics
        precondition(tag.count==1 && tag[0].count==1 && tag[0].name=="视觉")
        var third=first; third.day="2026-12-31"; third.items[1].tags=[]
        var fourth=first; fourth.day="2026-12-30"; fourth.sources[0].ok=false
        let calendar=Library(issues:[first,third,fourth])
        let week=calendar.week(ending:first.day,topic:"视觉")
        precondition(week.map(\.count)==[nil,nil,nil,nil,0,nil,1])
        precondition(week.first?.id=="2026-12-27" && week.last?.matches?.first?.id==a.id)
        precondition(calendar.week(ending:third.day,topic:"视觉").last?.count==0)
        precondition(calendar.week(ending:first.day,topic:"开源").last?.count==0)
        precondition(calendar.week(ending:"bad",topic:"视觉").isEmpty)
        print("PASS: exact topic counts, stale sources, missing dates, zero, cross-year and archived weeks")
        let sandbox=Reader(files:loc,preview:true)
        sandbox.onlyUnread=true
        sandbox.previewArticle(a)
        precondition(sandbox.queue==[a,b] && sandbox.articles==[b] && sandbox.position==0)
        sandbox.step(-1)
        precondition(sandbox.story==a)
        sandbox.step(1)
        sandbox.step(1)
        precondition(sandbox.story==b && sandbox.articles.isEmpty && current.readCount(sandbox.reading)==2)
        sandbox.navigate(.saved)
        precondition(sandbox.story==nil && sandbox.queue.isEmpty)
        sandbox.toggle(a)
        sandbox.previewArticle(a)
        sandbox.toggle(a)
        precondition(sandbox.articles.isEmpty && sandbox.queue==[a])
        sandbox.previewArticle(c,among:[b,c])
        sandbox.step(-1)
        precondition(sandbox.story==b)
        sandbox.search("paper")
        precondition(sandbox.story==nil && sandbox.queue.isEmpty)
        precondition(!loc.has(loc.reading))
        print("PASS: selection stability, navigation, local progress, session cleanup and preview isolation")
        reader.setInterest("AI 编程")
        reader.setInterest("智能体")
        reader.setInterest("开源工具")
        reader.setInterest("论文复现")
        precondition(reader.interests==["论文复现"])
        let local=try Reading.load(loc.reading)
        precondition(local.interests==reader.interests)
        let onlyPapers=Personal.recommendations(demo,reading:local)
        precondition(onlyPapers.count==1 && onlyPapers[0].article.kind=="paper")
        reader.navigate(.recommended)
        precondition(reader.articles==[a])
        print("PASS: analysis search, private preference persistence, recommendation reasons and uniqueness")
        reader.previewArticle(a)
        reader.toggle(a)
        reader.navigate(.today)
        reader.onlyUnread=true
        precondition(reader.articles==[b])
        try JSONEncoder().encode(Library(issues:[])).write(to:loc.history,options:.atomic)
        let reopened=Reader(files:loc)
        reopened.navigate(.saved)
        precondition(reopened.articles==[a] && reopened.reading.read.contains(a.id))
        reopened.query="机器人"
        precondition(reopened.articles==[a])
        reopened.toggle(a)
        let final=try Reading.load(loc.reading)
        precondition(final.saved.isEmpty)
        try Data("bad".utf8).write(to:loc.history)
        reader.sync(force:true)
        precondition(reader.issue?.day==current.day && reader.trouble != nil)
        var invalid=b
        for bad in ["file:///tmp/x","javascript:alert()","https://name@site.example","http://example.org"] {
            invalid.url=bad;precondition(invalid.link==nil)
        }
        precondition(a.link != nil)
        print("PASS: bookmarks and read state persist beyond history, unread filter, stale data, link checks")
        try loc.set(loc.flag,true)
        reader.sync()
        precondition(reader.paused && !loc.researchApproved)
        try Data("shared-mini-v1".utf8).write(to:loc.approval)
        reader.sync()
        precondition(!reader.paused && loc.researchApproved)
        reader.changeAI(false)
        precondition(loc.has(loc.paused) && loc.has(loc.flag))
        reader.changeAI(true)
        precondition(!loc.has(loc.paused) && loc.has(loc.flag))
        let morning=Calendar.current.date(bySettingHour:8,minute:15,second:0,of: DateFormatter.issue.date(from:current.day)!)!
        precondition(BriefNotice.make(issue:current,now:morning,last:nil)?.text==a.displayTitle)
        precondition(BriefNotice.make(issue:current,now:morning,last:current.day)==nil)
        precondition(BriefNotice.make(issue:current,now:morning.addingTimeInterval(-1),last:nil)==nil)
        precondition(BriefNotice.make(issue:past,now:morning,last:nil)==nil)
        print("PASS: session-independent pause and resume, notification day, time, headline and deduplication")
    }

    static func checkTerminology() {
        // Fixtures are pairs of source and device output. No language packs or network needed.
        func check(_ lang:ReaderLanguage, _ source:String, _ system:String, _ expected:String?=nil) {
            let result=AITerminology.refine(system,from:source,to:lang)
            precondition(result == (expected ?? system), "Unexpected terminology for \(source) → \(result)")
            precondition(AITerminology.refine(result,from:source,to:lang)==result, "Not idempotent: \(source)")
        }
        check(.zh,"The new model uses 30% less memory and can run offline.",
              "新型号的内存减少了30%，并且可以离线运行。","新模型的内存占用减少了30%，并且可以离线运行。")
        check(.zh,"Model weights for Model-X v2.0","Model-X v2.0 的模型砝码","Model-X v2.0 的模型权重")
        check(.zh,"The transformer uses self-attention and a mixture of experts (MoE).",
              "变压器使用自我关注和专家（MoE）的混合。","Transformer使用自注意力和混合专家（MoE）。")
        check(.zh,"Prompt engineering and in-context learning for LLMs",
              "为法学硕士提供及时的工程和语境内学习","为大语言模型提供提示词工程和上下文学习")
        check(.zh,"The coding agent uses a system prompt.","编码代理使用系统提示。","编程智能体使用系统提示词。")
        check(.zh,"The API token is private. The context window supports 128K tokens.",
              "API令牌是私密的。 上下文窗口支持128K令牌。","API令牌是私密的。 上下文窗口支持128K词元。")
        check(.zh,"The model was trained on 7B tokens.","该模型在70亿个代币上训练。","该模型在70亿个词元上训练。")
        check(.zh,"Low-rank adaptation (LoRA) for open-weight LLMs","开放重量LLM的低等级适应性（LoRA）","开放权重LLM的低秩适配（LoRA）")
        check(.zh,"A camera model uses 30% less memory.","相机型号的内存减少了30%。")
        check(.zh,"The model number is AI-42.","型号是AI-42。")
        check(.zh,"An agent inspected the power transformer model.","代理人检查了电力变压器的型号。")
        check(.zh,"The law student with an LLM studies AI.","这名拥有法学硕士学位的学生研究人工智能。")
        check(.zh,"AI agents must not reveal access tokens.","AI 智能体不得泄露访问令牌。")
        check(.zh,"The model generates crypto tokens.","该模型生成加密代币。")
        check(.zh,"AI agents. Store the credentials.","代理保存凭据。")
        check(.zh,"Model weights in `example.bin`","模型重量在 `example.bin` 中")
        check(.zh,"AI agents at https://example.org/test","AI代理位于 https://example.org/test")
        check(.en,"团队开放了模型权重。","The team opened the model weight.","The team released the model weights.")
        check(.en,"发布基座模型，并已开放权重。","Released the base model and has opened the weight.",
              "Released the foundation model and made the model weights available.")
        check(.en,"开源 AI 基座模型","Open source AI base model","Open source AI foundation model")
        check(.en,"推理模型的推理延迟降低了 35%。","The reasoning model reduced reasoning delay by 35%.",
              "The reasoning model reduced inference latency by 35%.")
        check(.en,"这款编程智能体支持工具调用和检索增强生成。",
              "This programming intelligence supports tool call and retrieval enhancement generation.",
              "This coding agent supports tool calling and retrieval-augmented generation.")
        check(.en,"新一代多智能体系统采用强化学习和监督微调。",
              "The new multi-intelligent system uses intensive learning and supervision fine-tuning.",
              "The new multi-agent system uses reinforcement learning and supervised fine-tuning.")
        check(.en,"通过量化降低模型推理延迟和显存占用。",
              "Reduce the delay of model reasoning and memory occupancy by quantifying.",
              "Reduce the model inference latency and GPU memory usage through quantization.")
        check(.en,"首先。智能体使用分词器。","First. Intelligent bodies use word dividers.","First. Agents use tokenizers.")
        check(.en,"推理小说的逻辑推理能力","Logical reasoning ability in detective novels")
        check(.en,"数学推理速度","Mathematical reasoning speed")
        check(.en,"该团队称量了模型的重量。","The team checked the model weight.")
        check(.en,"仅调整了一个模型权重。","Only one model weight was adjusted.")
        check(.en,"模型权重","Model weights")
        check(.en,"","")
        print("PASS: local AI terminology, context, punctuation, numbers, exclusions and idempotence")
    }

    @MainActor static func checkLanguages(_ parent:Locations,article:Article,edition:Edition) throws {
        let files=Locations(base:parent.base.appendingPathComponent("languages"))
        try FileManager.default.createDirectory(at:files.folder,withIntermediateDirectories:true)
        try FileManager.default.copyItem(at:parent.history,to:files.history)
        var article=article
        article.summary="Robots can help in a lab."
        article.abstract="Robots can help in a lab. The authors compare three tasks."
        let chinese=StoryCopy(article,language:.zh,detail:true)
        let english=StoryCopy(article,language:.en,detail:true)
        precondition(chinese.title==article.headline && english.title==article.title)
        precondition(chinese.text==article.brief && english.text==article.abstract)
        precondition(chinese.alternateText==english.text && english.alternateText==chinese.text)
        precondition(chinese.secondaryIsSource && !english.secondaryIsSource && !english.translated)
        precondition(StoryCopy(article,language:.en).text==article.summary)
        var source=article
        source.headline=nil;source.brief=nil;source.abstract=nil
        precondition(!StoryCopy(source,language:.zh).hasAlternate)
        let local=StoryCopy(source,language:.en,translations:[source.title:"实验室机器人"])
        precondition(local.translated && local.alternateTitle=="实验室机器人")
        source.title="实验室机器人";source.summary="视觉"
        precondition(!StoryCopy(source,language:.en).hasAlternate)
        let translated=StoryCopy(source,language:.en,translations:[source.title:"Lab robots","视觉":"Vision"])
        precondition(translated.translated && translated.title=="Lab robots" && translated.alternateText=="视觉")
        precondition(translated.secondaryIsSource)
        var plan=TranslationPlan()
        plan.include(article,language:.en,compare:true)
        precondition(plan.isEmpty)
        plan.include(source,language:.en)
        plan.include(source,language:.en)
        precondition(plan.strings(for:.en)==[source.title,"视觉"] && plan.strings(for:.zh).isEmpty)
        let suite="MorningLine.tests."+UUID().uuidString
        let prefs=UserDefaults(suiteName:suite)!
        defer {prefs.removePersistentDomain(forName:suite)}
        let sample=Reader(files:files,preferences:prefs)
        precondition(sample.ui == .zh && sample.bilingual && !sample.useTranslation)
        sample.previewArticle(article,among:[article])
        let queue=sample.queue
        sample.ui = .en
        sample.bilingual=false
        precondition(sample.queue==queue && sample.story==article && sample.translationPlan.isEmpty)
        let second=Reader(files:files,preferences:prefs)
        precondition(second.ui == .en && !second.bilingual)
        second.search("Vision papers")
        precondition(second.articles.map(\.id)==[article.id])
        let preview=Reader(files:files,preview:true,preferences:prefs)
        preview.useTranslation=true
        precondition(preview.ui == .zh && preview.bilingual && preview.translationPlan.isEmpty)
        precondition(!SectionID.allCases.contains{$0.title(.en).hasHan})
        precondition(!Personal.options.contains{ReaderLanguage.en.label($0).hasHan})
        let en=Personal.recommendations(edition,reading:Reading(),ui:.en)
        precondition(en.map(\.id)==Personal.recommendations(edition,reading:Reading()).map(\.id))
        precondition(en.allSatisfy{!$0.reason.hasHan})
        let signal=Signal(name:"视觉趋势",analysis:"示例",refs:[article.id])
        precondition(sample.heading(for:signal,in:edition)=="Vision")
        let morning=DateFormatter.issue.date(from:edition.day)!.addingTimeInterval(10*3600)
        let notification=BriefNotice.make(issue:edition,now:morning,last:nil,ui:.en)
        precondition(notification?.text==article.title && notification?.title.hasHan==false)
        print("PASS: language persistence, original excerpts, offline fallback, bilingual search, ranking and alerts")
    }
}
