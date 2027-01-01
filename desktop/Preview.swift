import SwiftUI
import AppKit
// Render the synthetic demo only. The preview never opens an installed library.
@main enum Preview {
    @MainActor static func main() throws {
        let app=NSApplication.shared
        app.setActivationPolicy(.accessory)
        guard CommandLine.arguments.count == 2 else { exit(2) }
        let staging = URL(fileURLWithPath:FileManager.default.currentDirectoryPath)
            .appendingPathComponent(".cache/demo")
        let model=Reader(files:Locations(base:staging),preview:true)
        model.autoUpdate=true
        model.scheduleNote="每天 08:15 自动更新已启用"
        model.auth = .authorized
        model.reminders=true
        let dest=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
        try FileManager.default.createDirectory(at:dest,withIntermediateDirectories:true)
        func render<V:View>(_ view:V,_ name:String,_ w:CGFloat,_ h:CGFloat,_ dark:Bool=false) throws {
            let frame=NSRect(x:-4000,y:-4000,width:w,height:h)
            let window=NSWindow(contentRect:frame,styleMask:.borderless,backing:.buffered,defer:false)
            window.isReleasedWhenClosed=false
            window.alphaValue=0
            // cacheDisplay draws into a bitmap without the window server's glass pass.
            let host=NSHostingView(rootView:view.environmentObject(model).environment(\.allowsReaderGlass,false))
            window.appearance=NSAppearance(named:dark ? .darkAqua:.aqua)
            host.sizingOptions=[]
            window.contentView=host
            window.orderFront(nil)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until:Date().addingTimeInterval(0.25))
            host.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            let rep=host.bitmapImageRepForCachingDisplay(in:host.bounds)!
            host.cacheDisplay(in:host.bounds,to:rep)
            try rep.representation(using:.png,properties:[:])!.write(to:dest.appendingPathComponent(name+".png"))
            window.orderOut(nil)
            window.close()
        }
        guard let a=model.issue?.front else {print("No edition found");exit(1)}
        // Isolated visual fixtures, including uneven samples and a short archive.
        guard let demo=model.issue, let day=DateFormatter.issue.date(from:demo.day) else { exit(1) }
        model.reading.read=Array(demo.items.suffix(3).map(\.id))
        model.reading.saved=[demo.items.last!]
        try render(ReaderView(),"home",1270,850)
        try render(ReaderView(),"night",1270,850,true)
        model.ui = .en
        try render(ReaderView(),"en-home",1270,850,true)
        try render(ReaderView(),"en-light",1270,850)
        model.ui = .zh
        var long=demo
        for i in long.items.indices.prefix(3) {
            long.items[i].headline="在资源有限的笔记本电脑上运行多模态智能体，如何同时提升速度、准确率和长文档的引用质量？"
            long.items[i].source="Hugging Face Papers"
            long.items[i].brief=String(repeating:demo.items[i].body,count:5)
        }
        model.library.issues[0]=long
        try render(ReaderView(),"long",915,630)
        model.library.issues[0]=demo
        model.compact=true
        try render(ReaderView(),"compact",920,655,true)
        model.ui = .en
        try render(ReaderView(),"en-compact",915,630,true)
        model.ui = .zh
        model.collapsed=true
        try render(ReaderView(),"rail",915,630)
        model.compact=false
        model.collapsed=false
        if let paper=demo.items.first(where:{$0.kind=="paper"}) {
            model.previewArticle(paper)
            try render(ReaderView(),"reader",1270,850)
            try render(ReaderView(),"reader-small",915,630,true)
            model.ui = .en
            try render(ReaderView(),"en-reader",1270,850,true)
            model.bilingual=false
            try render(ReaderView(),"en-single",915,630)
            model.ui = .zh
            model.bilingual=true
            model.endReading()
        }
        try render(Detail(item:a),"detail",645,525)
        model.navigate(.recommended)
        try render(ReaderView(),"personal",1120,780)
        model.navigate(.trends)
        try render(ReaderView(),"one-day",915,630)
        for (n,sample) in [5,7,4,6,4,2].enumerated() {
            var prior=demo
            prior.day=DateFormatter.issue.string(from:Calendar.current.date(byAdding:.day,value:-(n+1),to:day)!)
            prior.items=Array(demo.items.prefix(sample))
            prior.topics=nil
            model.library.issues.append(prior)
        }
        model.library.issues[0].topics=demo.rankedTopics.map { topic in
            var tag=topic
            tag.previous=model.library.issues[1].freshItems.filter{$0.tags.contains(tag.name)}.count
            return tag
        }
        try render(ReaderView(),"signals",1230,830)
        model.library.issues[0].signals=nil
        model.navigate(.today)
        try render(ReaderView(),"offline",1090,720)
        model.library.issues[0]=demo
        if let paper=model.issue?.items.first(where:{$0.kind=="paper"}) {
            try render(Detail(item:paper),"paper",645,525)
        }
        if let issue=model.issue {
            try render(Information(issue:issue),"info",550,650)
        }
        model.navigate(.preferences)
        try render(ReaderView(),"settings",1060,775)
        model.ui = .en
        try render(ReaderView(),"en-settings",915,630,true)
        model.navigate(.trends)
        try render(ReaderView(),"en-trends",1270,850)
        model.navigate(.recommended)
        try render(ReaderView(),"en-personal",915,630)
        if let issue=model.issue {try render(Information(issue:issue),"en-info",550,650)}
        model.ui = .zh
        model.navigate(.history)
        try render(ReaderView(),"history",1050,695)
        model.navigate(.today)
        model.query="AI"
        try render(ReaderView(),"search",992,710)
        model.navigate(.saved)
        model.toggle(a)
        try render(ReaderView(),"saved",940,660)
        print("Rendered all offline previews")
    }
}
