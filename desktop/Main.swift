import AppKit
import Combine
import SwiftUI
import UserNotifications

@main enum Morning {
    @MainActor static func main() {
        let args=CommandLine.arguments.dropFirst()
        if args.first == "--notify" || args.first == "--permission" {
            let inspect=args.first == "--permission"
            Task.detached {
                if inspect {
                    let status=await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                    print("authorization", status.rawValue)
                } else {
                    print(await BriefNotice.deliver(.shared))
                }
                exit(0)
            }
            dispatchMain()
        }
        let app=NSApplication.shared
        let delegate=MorningDelegate()
        app.delegate=delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) {app.run()}
    }
}
@MainActor final class MorningDelegate:NSObject,NSApplicationDelegate,UNUserNotificationCenterDelegate,NSMenuItemValidation {
    private var languageChanges:AnyCancellable?
    let model=Reader()
    var window:NSWindow!
    func applicationDidFinishLaunching(_ n:Notification) {
        NSApp.appearance=model.appearance.native
        UNUserNotificationCenter.current().delegate=self
        NSApp.mainMenu=menu()
        languageChanges=model.$ui.dropFirst().receive(on:RunLoop.main).sink { [weak self] language in
            guard let self else {return}
            self.window.title=language("晨线","MorningLine")
            NSApp.mainMenu=self.menu()
        }
        let screen=NSScreen.main?.visibleFrame.size ?? CGSize(width:1440,height:920)
        let size=NSSize(width:min(1270,max(915,screen.width-98)),height:min(858,max(630,screen.height-64)))
        window=NSWindow(contentRect:NSRect(origin:.zero,size:size),styleMask:[.titled,.closable,.resizable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
        window.title=model.ui("晨线","MorningLine")
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent=true
        window.isOpaque=false
        window.isMovableByWindowBackground=true
        window.isReleasedWhenClosed=false
        window.backgroundColor = .clear
        let host=NSHostingView(rootView:ReaderView().environmentObject(model))
        host.sizingOptions=[]
        window.contentView=host
        window.minSize=NSSize(width:915,height:630)
        window.center()
        window.setFrameAutosaveName("MorningLibrary")
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps:true)
        model.start()
    }
    func applicationDidBecomeActive(_ notification:Notification) { if window != nil {model.active()} }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication) -> Bool {true}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows:Bool)->Bool {
        window?.makeKeyAndOrderFront(nil)
        return true
    }
    nonisolated func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,withCompletionHandler completionHandler:@escaping (UNNotificationPresentationOptions)->Void) {
        Task { @MainActor in self.model.sync() }
        completionHandler([.banner,.list])
    }
    nonisolated func userNotificationCenter(_ center:UNUserNotificationCenter,didReceive response:UNNotificationResponse,withCompletionHandler completionHandler:@escaping ()->Void) {
        Task { @MainActor in
            self.model.sync(force:true)
            self.model.navigate(.today)
            self.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps:true)
        }
        completionHandler()
    }
    @objc func destination(_ sender:NSMenuItem) {
        if let s=sender.representedObject as? String,let target=SectionID(rawValue:s){model.navigate(target)}
    }
    @objc func find(){model.search(model.query)}
    @objc func reload(){model.reload()}
    @objc func sources(){if model.issue != nil {model.info=true}}
    @objc func sidebar(){model.collapsed.toggle()}
    @objc func switchLanguage(){model.ui=model.ui.other}
    @objc func density(){model.compact.toggle()}
    @objc func previous(){model.step(-1)}
    @objc func next(){model.step(1)}
    @objc func bookmark(){if let story=model.story {model.toggle(story)}}
    @objc func original(){if let story=model.story {model.open(story.link)}}
    func validateMenuItem(_ item:NSMenuItem)->Bool {
        switch item.action {
        case #selector(previous): return (model.position ?? 0)>0 && !model.info
        case #selector(next): return (model.position ?? 0)+1<model.queue.count && !model.info
        case #selector(bookmark): return model.story != nil && !model.info
        case #selector(original): return model.story?.link != nil && !model.info
        case #selector(cancelReading): return model.story != nil || model.info || model.searching
        case #selector(sources): return model.issue != nil && !model.info
        default: return true
        }
    }
    @objc func cancelReading(){
        if model.info {model.info=false}
        else if model.story != nil {model.endReading()}
        else if model.searching {model.query=""}
    }
    @objc func closeWindow() {
        if model.story != nil || model.info {cancelReading()}
        else { window.performClose(nil) }
    }
    func menu()->NSMenu {
        let root=NSMenu()
        func submenu(_ title:String)->NSMenu {
            let child=NSMenu(title:title)
            root.addItem(withTitle:title,action:nil,keyEquivalent:"").submenu=child
            return child
        }
        func item(_ m:NSMenu,_ name:String,_ sel:Selector,_ key:String,_ target:AnyObject?=nil) {
            m.addItem(withTitle:name,action:sel,keyEquivalent:key).target=target
        }
        func page(_ m:NSMenu,_ p:SectionID,_ key:String) {
            let link=m.addItem(withTitle:p.title(model.ui),action:#selector(destination(_:)),keyEquivalent:key)
            link.target=self
            link.representedObject=p.rawValue
        }
        let app=submenu(model.ui("晨线","MorningLine"))
        item(app,model.ui("关于晨线","About MorningLine"),#selector(NSApplication.orderFrontStandardAboutPanel(_:)),"")
        app.addItem(.separator())
        page(app,.preferences,",")
        item(app,model.ui("Switch to English","切换为中文"),#selector(switchLanguage),"l",self)
        app.items.last?.keyEquivalentModifierMask = [.option,.command]
        app.addItem(.separator())
        item(app,model.ui("隐藏晨线","Hide MorningLine"),#selector(NSApplication.hide(_:)),"h")
        item(app,model.ui("退出晨线","Quit MorningLine"),#selector(NSApplication.terminate(_:)),"q")
        let edit=submenu(model.ui("编辑","Edit"))
        item(edit,model.ui("撤销","Undo"),Selector(("undo:")),"z")
        item(edit,model.ui("重做","Redo"),Selector(("redo:")),"Z")
        edit.addItem(.separator())
        item(edit,model.ui("剪切","Cut"),#selector(NSText.cut(_:)),"x")
        item(edit,model.ui("拷贝","Copy"),#selector(NSText.copy(_:)),"c")
        item(edit,model.ui("粘贴","Paste"),#selector(NSText.paste(_:)),"v")
        item(edit,model.ui("全选","Select All"),#selector(NSText.selectAll(_:)),"a")
        edit.addItem(.separator())
        item(edit,model.ui("搜索全部情报","Search all"),#selector(find),"f",self)
        let go=submenu(model.ui("浏览","Browse"))
        for (n,p) in SectionID.allCases.dropLast().enumerated() {page(go,p,String((n+1)%10))}
        go.addItem(.separator())
        item(go,model.ui("同步本机简报","Reload Local Brief"),#selector(reload),"r",self)
        item(go,model.ui("来源与更新","Sources & Updates"),#selector(sources),"i",self)
        go.addItem(.separator())
        item(go,model.ui("收起或展开侧边栏","Toggle Sidebar"),#selector(sidebar),"s",self)
        go.items.last?.keyEquivalentModifierMask = [.option,.command]
        item(go,model.ui("切换列表密度","Toggle List Density"),#selector(density),"L",self)
        go.items.last?.keyEquivalentModifierMask = [.shift,.command]
        let reading=submenu(model.ui("阅读","Reading"))
        item(reading,model.ui("上一篇","Previous Article"),#selector(previous),"[",self)
        item(reading,model.ui("下一篇","Next Article"),#selector(next),"]",self)
        item(reading,model.ui("收藏或取消收藏","Toggle Bookmark"),#selector(bookmark),"d",self)
        item(reading,model.ui("打开原文","Open Original"),#selector(original),"o",self)
        item(reading,model.ui("返回列表","Back to List"),#selector(cancelReading),"\u{1b}",self)
        reading.items.last?.keyEquivalentModifierMask = []
        let window=submenu(model.ui("窗口","Window"))
        item(window,model.ui("最小化","Minimize"),#selector(NSWindow.performMiniaturize(_:)),"m")
        item(window,model.ui("缩放","Zoom"),#selector(NSWindow.performZoom(_:)),"")
        item(window,model.ui("关闭","Close"),#selector(closeWindow),"w",self)
        window.addItem(.separator())
        NSApp.windowsMenu=window
        return root
    }
}
