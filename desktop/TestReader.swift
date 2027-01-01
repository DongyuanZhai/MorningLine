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
}
