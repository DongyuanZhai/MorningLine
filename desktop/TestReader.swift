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
