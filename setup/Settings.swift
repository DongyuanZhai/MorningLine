import Foundation
import AppKit
import Security
import LocalAuthentication

let home = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/MorningLine")
let flag = home.appendingPathComponent("data/enabled")
let approval = home.appendingPathComponent("data/analysis-mode")
let paused = home.appendingPathComponent("data/digest.paused")
let identity:[String:Any] = [
    kSecClass as String:kSecClassGenericPassword,
    kSecAttrService as String:"local.MorningLine.project-key",
    kSecAttrAccount as String:"daily-brief"
]
func saveSecret(_ key:String) -> Bool {
    var value=identity
    value[kSecAttrLabel as String]="晨线 · OpenAI"
    value[kSecValueData as String]=Data(key.utf8)
    let result=SecItemAdd(value as CFDictionary,nil)
    if result == errSecDuplicateItem {
        return SecItemUpdate(identity as CFDictionary,[kSecValueData as String:Data(key.utf8)] as CFDictionary)==errSecSuccess
    }
    return result==errSecSuccess
}

func readSecret()->String? {
    var item=identity
    item[kSecReturnData as String]=true
    item[kSecMatchLimit as String]=kSecMatchLimitOne
    let context=LAContext()
    context.interactionNotAllowed=true
    item[kSecUseAuthenticationContext as String]=context
    var result:CFTypeRef?
    guard SecItemCopyMatching(item as CFDictionary,&result)==errSecSuccess,let data=result as? Data else{return nil}
    return String(data:data,encoding:.utf8)
}
final class RedirectGuard:NSObject, URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping(URLRequest?)->Void){completionHandler(nil)}
}
func digest() {
    guard FileManager.default.fileExists(atPath:flag.path),
          !FileManager.default.fileExists(atPath:paused.path),
          (try? String(contentsOf:approval,encoding:.utf8).trimmingCharacters(in:.whitespacesAndNewlines))=="shared-mini-v1",
          let data=try? FileHandle.standardInput.read(upToCount:4801),data.count<=4800,
          let obj=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
          obj["model"] as? String=="gpt-5.4-mini-2026-03-17",
          obj["max_output_tokens"] as? Int==850,
          obj["store"] as? Bool==false,
          (obj["tools"] as? [Any])?.isEmpty==true,
          let secret=readSecret() else{exit(3)}
    let config=URLSessionConfiguration.ephemeral
    config.urlCache=nil
    config.urlCredentialStorage=nil
    config.timeoutIntervalForResource=65
    config.httpShouldSetCookies=false
    let session=URLSession(configuration:config,delegate:RedirectGuard(),delegateQueue:nil)
    var req=URLRequest(url:URL(string:"https://api.openai.com/v1/responses")!)
    req.httpMethod="POST"
    req.httpBody=data
    req.setValue("application/json",forHTTPHeaderField:"Content-Type")
    req.setValue("Bearer "+secret,forHTTPHeaderField:"Authorization")
    session.dataTask(with:req) { bytes,reply,error in
        guard error==nil, let bytes=bytes,(reply as? HTTPURLResponse)?.statusCode==200 else { exit(4) }
        FileHandle.standardOutput.write(bytes)
        exit(0)
    }.resume()
    dispatchMain()
}

func alert(_ heading:String,_ detail:String) {
    let a=NSAlert()
    a.messageText=heading
    a.informativeText=detail
    a.addButton(withTitle:"好")
    a.runModal()
}
@MainActor func settings(){
    let app=NSApplication.shared
    app.setActivationPolicy(.regular)
    app.activate(ignoringOtherApps:true)
    let enabled=FileManager.default.fileExists(atPath:flag.path)
    let prompt=NSAlert()
    prompt.messageText=enabled ? "晨线 · 已启用每日导读" : "晨线 · 开启每日中文导读"
    prompt.informativeText="采集公开资讯无需密钥。启用分析后，晨线通常每天请求 GPT-5.4 mini 5～10 次，每个 UTC 日最多 10 次，只发送公开资讯。\n\nAPI 调用可能收费。请先核对项目费用和密钥消费上限。若你选择向 OpenAI 共享数据，共享内容可能用于训练。密钥只保存在本机登录钥匙串。\n\n输入专用的项目密钥"
    let saveButton=prompt.addButton(withTitle:enabled ? "更换密钥" : "保存并启用")
    prompt.addButton(withTitle:"取消")
    if enabled {prompt.addButton(withTitle:"关闭导读并移除密钥")}
    let entry=KeyEntry(saveButton:saveButton)
    prompt.accessoryView=entry
    prompt.window.initialFirstResponder=entry.field
    let previousMenu=app.mainMenu
    app.mainMenu=entry.makeMenu()
    let response=prompt.runModal()
    app.mainMenu=previousMenu
    if enabled && response == .alertThirdButtonReturn {
        do {try FileManager.default.removeItem(at:flag)}
        catch {alert("无法关闭导读","未能移除启用标记，请检查用户目录权限。");return}
        try? FileManager.default.removeItem(at:approval)
        let result=SecItemDelete(identity as CFDictionary)
        alert("已关闭导读",result==errSecSuccess || result==errSecItemNotFound ? "已移除晨线保存的本机密钥。公开资讯仍会每日更新。" : "本机已停止调用。钥匙串条目没有删除，请手动检查。")
    }
    guard response == .alertFirstButtonReturn else{return}
    guard let value=entry.takeValue() else {
        alert("没有保存","请使用 OpenAI 的项目密钥。保持原设置。");return
    }
    guard saveSecret(value) else{alert("钥匙串未授权","没有写入密钥。请检查本机钥匙串是否已解锁。");return}
    do {
        try Data("shared-mini-v1".utf8).write(to:approval,options:.atomic)
        try Data("1".utf8).write(to:flag,options:.atomic)
        if FileManager.default.fileExists(atPath:paused.path) {
            alert("已保存密钥","分析仍处于暂停状态。可在晨线的设置中打开「启用 AI 分析」。")
            return
        }
        let run=Process()
        run.executableURL=URL(fileURLWithPath:"/usr/bin/python3")
        run.arguments=["-I",home.appendingPathComponent("site/update.py").path,"--daily"]
        run.standardOutput=FileHandle.nullDevice
        run.standardError=FileHandle.nullDevice
        try run.run()
        alert("已启用每日导读","密钥已存入登录钥匙串。每天只处理一批，已处理过的简报不会重复请求。按 ⌘I 在晨线中查看分析结果和用量。")
    } catch {alert("设置未完成","密钥已保存，请检查晨线的安装目录。")}
}
@main
enum MorningLineSettings {
    static func main() {
        switch CommandLine.arguments.dropFirst().first {
        case "--digest": digest()
        case "--check": print(FileManager.default.fileExists(atPath:flag.path) ? "enabled" : "local")
        default: settings()
        }
    }
}
