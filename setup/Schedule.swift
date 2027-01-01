import Foundation
import ServiceManagement
import AppKit

let service=SMAppService.agent(plistName:"local.morningline.digest.plist")
let args=CommandLine.arguments
let root=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/MorningLine")
func status() -> String {
    switch service.status {
    case .enabled: return "每天 08:15 自动更新已启用"
    case .notRegistered: return "自动更新未启用"
    case .requiresApproval: return "请到系统设置的“登录项与扩展”允许晨线更新在后台运行"
    default: return "未找到更新组件"
    }
}
if args.contains("--daily") {
    let parts=Calendar.current.dateComponents([.hour,.minute],from:Date())
    if (parts.hour ?? 0)*60+(parts.minute ?? 0)<495 {exit(0)}
    let p=Process()
    p.executableURL=URL(fileURLWithPath:"/usr/bin/python3")
    p.arguments=["-I",root.appendingPathComponent("site/update.py").path,"--daily"]
    try p.run()
    p.waitUntilExit()
    exit(p.terminationStatus)
} else if args.contains("--register") {
    do {if service.status != .enabled && service.status != .requiresApproval {try service.register()}}
    catch { print(error as NSError);exit(1) }
    print(status())
} else if args.contains("--status") {
    print(status())
} else {
    let app=NSApplication.shared
    app.setActivationPolicy(.regular)
    app.activate(ignoringOtherApps:true)
    func message(_ s:String){let m=NSAlert();m.messageText=s;m.runModal()}
    let m=NSAlert()
    m.messageText="晨线 · 定时更新"
    m.informativeText=status()+"。Mac 睡眠期间错过的更新会在唤醒或下次登录后补做。"
    let state=service.status
    m.addButton(withTitle:state == .enabled ? "暂停定时更新" : state == .requiresApproval ? "打开系统设置" : "启用定时更新")
    m.addButton(withTitle:"关闭")
    if m.runModal() == .alertFirstButtonReturn {
        do {
            if state == .enabled {try service.unregister()}
            else if state == .requiresApproval {SMAppService.openSystemSettingsLoginItems();exit(0)}
            else {try service.register()}
            message(status())
        } catch {message(error.localizedDescription)}
    }
}
