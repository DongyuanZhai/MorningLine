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
            let frame=NSRect(x:0,y:0,width:w,height:h)
            let window=NSWindow(contentRect:frame,styleMask:.borderless,backing:.buffered,defer:false)
            window.isReleasedWhenClosed=false
            window.alphaValue=0
            let host=NSHostingView(rootView:view.environmentObject(model))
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
        try render(ReaderView(),"home",1270,850)
        try render(ReaderView(),"compact",920,655,true)
        try render(Detail(item:a),"detail",645,525)
        model.navigate(.recommended)
        try render(ReaderView(),"personal",1120,780)
        model.navigate(.trends)
        try render(ReaderView(),"signals",1230,830)
        if let paper=model.issue?.items.first(where:{$0.kind=="paper"}) {
            try render(Detail(item:paper),"paper",645,525)
        }
        if let issue=model.issue {
            try render(Information(issue:issue),"info",550,650)
        }
        model.navigate(.preferences)
        try render(ReaderView(),"settings",1060,775)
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
