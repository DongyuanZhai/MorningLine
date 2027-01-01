import AppKit
import SwiftUI
import UserNotifications

enum ReaderAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id:String { rawValue }
    var title:String {
        switch self { case .system: "跟随系统"; case .light: "浅色"; case .dark: "深色" }
    }
    var icon:String {
        switch self { case .system: "circle.lefthalf.filled"; case .light: "sun.max"; case .dark: "moon.stars" }
    }
    var native:NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named:.aqua)
        case .dark: NSAppearance(named:.darkAqua)
        }
    }
}

@MainActor
final class Reader:ObservableObject {
    let files:Locations
    let preview:Bool
    @Published var library = Library(issues:[])
    @Published var reading = Reading()
    @Published var section = SectionID.today
    @Published var chosenDay:String?
    @Published var query = ""
    @Published var onlyUnread = false
    @Published private(set) var story:Article?
    // Keep the order fixed while reading, including when marking an unread item
    // or removing a bookmark would otherwise remove it from the current list.
    private(set) var queue = [Article]()
    var position:Int? { story.flatMap { queue.firstIndex(of:$0) } }
    @Published var info = false
    @Published var searchFocus = 0
    @Published var signalFocus:String?
    private let prefs: UserDefaults?
    @Published var compact:Bool { didSet { prefs?.set(compact,forKey:"morning.compact") } }
    @Published var collapsed:Bool { didSet { prefs?.set(collapsed,forKey:"morning.collapsed") } }
    @Published var appearance:ReaderAppearance {
        didSet {
            prefs?.set(appearance.rawValue,forKey:"morning.appearance")
            if !preview { NSApp?.appearance=appearance.native }
        }
    }
    @Published var toast:String?
    @Published var trouble:String?
    @Published var autoUpdate = false
    @Published var scheduleNote = "正在检查"
    @Published var apiEnabled = false
    @Published var paused = false
    @Published var reminders = false
    @Published var auth:UNAuthorizationStatus = .notDetermined
    @Published var permissionBusy = false
    @Published var readingError = false
    private var lastChange:Date?
    private var timer:Timer?
    private var toastTask:Task<Void,Never>?
    private var observing = false
    init(files: Locations = .shared, preview:Bool = false) {
        self.files=files
        self.preview=preview
        let settings:UserDefaults? = !preview && files.base == Locations.shared.base ? .standard : nil
        prefs=settings
        compact=settings?.bool(forKey:"morning.compact") ?? false
        collapsed=settings?.bool(forKey:"morning.collapsed") ?? false
        appearance=ReaderAppearance(rawValue:settings?.string(forKey:"morning.appearance") ?? "") ?? .system
        sync()
        do { reading = try Reading.load(files.reading) }
        catch { readingError = true }
    }
    var issue:Edition? {
        if let chosenDay, let i=library.issues.first(where:{$0.day==chosenDay}) {return i}
        return library.issues.first
    }
    var term:String { query.trimmingCharacters(in:.whitespacesAndNewlines) }
    var searching:Bool { !term.isEmpty }
    var interests:[String] { reading.interests ?? Personal.defaults }
    var recommended:[Suggestion] { issue.map {Personal.recommendations($0,reading:reading)} ?? [] }
    func setInterest(_ name:String) {
        var current=interests
        if current.contains(name) {
            if current.count<=1 {show("至少保留一个感兴趣的方向");return}
            current.removeAll{$0==name}
        } else {current.append(name)}
        change{$0.interests=current}
    }
    var articles:[Article] {
        let source:[Article]
        if searching { source=library.matching(term,saved:reading.saved) }
        else {
            switch section {
            case .recommended: source=recommended.map(\.article)
            case .saved: source=reading.saved
            case .picks: source=issue?.selected ?? []
            case .news,.paper,.code,.tools: source=issue?.category(section) ?? []
            default: source=issue?.mixed ?? []
            }
        }
        if !onlyUnread {return source}
        let ids = Set(reading.read)
        return source.filter{!ids.contains($0.id)}
    }
    var isFront:Bool { !searching && (section == .today || (section == .history && chosenDay != nil)) }
    var headline:String {
        if searching {return "搜索结果"}
        if section == .history && chosenDay != nil {return "往期简报"}
        if section == .today, let issue, !issue.localToday {return "最近简报"}
        return section.title
    }
    func sync(force:Bool=false) {
        apiEnabled=files.has(files.flag)
        paused=files.has(files.paused) || !files.researchApproved
        reminders=files.has(files.reminder)
        if let date=try? files.history.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate,
           date==lastChange && !force {return}
        do {
            let library=try Library.read(files.history)
            if let chosenDay, !library.issues.contains(where:{$0.day==chosenDay}) {self.chosenDay=nil}
            self.library=library
            self.lastChange=try? files.history.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate
            trouble=nil
        } catch {
            trouble="暂时无法读取简报，请检查本机数据目录。"
        }
    }
    func start() {
        guard !preview else {return}
        scheduleStatus()
        timer = Timer.scheduledTimer(withTimeInterval:20,repeats:true) { [weak self] _ in
            MainActor.assumeIsolated {
                if NSApp.isActive { self?.sync() }
            }
        }
        Task { await checkPermission(firstLaunch:true) }
    }
    func active() {
        guard !preview else {return}
        sync()
        scheduleStatus()
        Task {await checkPermission()}
    }
    func reload() {
        sync(force:true)
        show(trouble ?? "已同步本机最新简报")
    }
    func show(_ text:String) {
        toastTask?.cancel(); toast=text
        toastTask=Task {
            try? await Task.sleep(nanoseconds:2_300_000_000)
            if !Task.isCancelled {self.toast=nil}
        }
    }
    func navigate(_ target:SectionID, day:String?=nil) {
        endReading();info=false;signalFocus=nil;query="";onlyUnread=false;chosenDay=day
        section=target
        if target == .preferences {active()}
    }
    func search(_ text:String) {
        endReading();info=false;onlyUnread=false;query=text;searchFocus+=1
    }
    func previewArticle(_ a:Article, among items:[Article]?=nil) {
        let pool = items ?? articles
        queue = pool.contains(a) ? pool : [a] + pool.filter { $0.id != a.id }
        selectArticle(a)
    }
    func endReading() {
        story=nil
        queue=[]
    }
    func step(_ offset:Int) {
        guard let i=position, queue.indices.contains(i+offset) else { return }
        selectArticle(queue[i+offset])
    }
    func selectArticle(_ a:Article) {
        story=a
        if !reading.read.contains(a.id) {change{ $0.mark(a,read:true) }}
    }
    func toggle(_ a:Article) {
        let saved=reading.saved(a)
        if change({$0.toggle(a)}) && story==nil {show(saved ? "已取消收藏" : "已加入我的收藏")}
    }
    @discardableResult func change(_ block:(inout Reading)->Void) -> Bool {
        guard !readingError else { show("阅读记录暂时无法读取，原文件已保留");return false }
        var copy=reading
        block(&copy)
        do {
            if !preview {try copy.write(files.reading)}
            reading=copy
            return true
        } catch { show("保存失败，请检查文件夹权限");return false }
    }
    func open(_ url:URL?) {
        guard !preview,let url, url.scheme == "https",url.host != nil, url.user == nil, url.password == nil else {return}
        if !NSWorkspace.shared.open(url) {show("系统未能打开链接")}
    }
    func copyURL(_ url:URL?) {
        guard !preview,let url else {return}
        NSPasteboard.general.clearContents()
        show(NSPasteboard.general.setString(url.absoluteString,forType:.string) ? "已复制原文链接" : "无法复制链接")
    }
    func scheduleStatus() {
        guard !preview, !observing else {return}
        observing=true
        let executable=files.schedule.appendingPathComponent("Contents/MacOS/Schedule")
        Task.detached { [weak self] in
            let p=Process(), pipe=Pipe()
            p.executableURL=executable
            p.arguments=["--status"];p.standardOutput=pipe;p.standardError=FileHandle.nullDevice
            var text = "未找到定时更新工具"
            do {
                try p.run();p.waitUntilExit()
                let data=pipe.fileHandleForReading.readDataToEndOfFile()
                if let s=String(data:data,encoding:.utf8),!s.isEmpty {text=s.trimmingCharacters(in:.whitespacesAndNewlines)}
            } catch {}
            await self?.setSchedule(text)
        }
    }
    private func setSchedule(_ text:String) {
        scheduleNote=text;autoUpdate=text.contains("自动更新已启用")
        observing=false
    }
    func helper(_ url:URL) {
        guard !preview else{return}
        let config=NSWorkspace.OpenConfiguration()
        config.activates=true
        NSWorkspace.shared.openApplication(at:url,configuration:config) { [weak self] _,error in
            if error != nil { Task { @MainActor in self?.show("无法打开设置工具，请检查安装位置") } }
        }
    }
    func changeAI(_ active:Bool) {
        guard !preview else{return}
        guard apiEnabled else {helper(files.keys);return}
        do {
            if active && !files.researchApproved {
                let prompt=NSAlert()
                prompt.messageText="启用每日分批分析？"
                prompt.informativeText="每个 UTC 日最多请求 GPT-5.4 mini 10 次，只发送公开资讯。请先核对项目用量和费用。模型调用可能消耗 API 余额。"
                prompt.addButton(withTitle:"启用分析")
                prompt.addButton(withTitle:"取消")
                guard prompt.runModal() == .alertFirstButtonReturn else {return}
                try Data("shared-mini-v1".utf8).write(to:files.approval,options:.atomic)
            }
            try files.set(files.paused,!active)
            paused = !active
            show(active ? "将在下次更新时生成导读" : "已暂停导读，仍会抓取公开资讯")
        } catch {show("无法保存导读设置")}
    }
    func checkPermission(firstLaunch:Bool=false) async {
        guard !preview,!permissionBusy else{return}
        auth=await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        let key="morning.notifications.offered"
        if firstLaunch && !UserDefaults.standard.bool(forKey:key) {
            UserDefaults.standard.set(true,forKey:key)
            if auth == .notDetermined || auth == .authorized {await changeNotifications(true)}
        }
    }
    var authorized:Bool {auth == .authorized || auth == .provisional}
    func changeNotifications(_ enabled:Bool) async {
        guard !preview,!permissionBusy else {return}
        permissionBusy=true
        defer {permissionBusy=false}
        do {
            if enabled {
                let center=UNUserNotificationCenter.current()
                if auth == .notDetermined {
                    _ = try await center.requestAuthorization(options:[.alert])
                    auth=await center.notificationSettings().authorizationStatus
                }
                if !authorized {
                    show("需要在 macOS 通知设置中允许晨线发送通知")
                    return
                }
            }
            try files.set(files.reminder,enabled)
            reminders=enabled
        } catch {show("未能启用通知，请检查系统设置")}
    }
    func notificationSettings() {
        if !preview, let url=URL(string:"x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=local.MorningLine.Reader") {
            NSWorkspace.shared.open(url)
        }
    }
}
