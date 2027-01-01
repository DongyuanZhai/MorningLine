import SwiftUI

struct NewsList:View {
    let items:[Article]
    var suggestions:[Suggestion]=[]
    var pool:[Article]?=nil
    var body:some View {
        if !items.isEmpty {
            LazyVStack(spacing:0) {
                ForEach(items) { item in
                    if item.id != items.first?.id { Color.rule.frame(height:0.7).padding(.horizontal,19) }
                    NewsRow(article:item,reason:suggestions.first{$0.id==item.id}?.reason,pool:pool)
                }
            }.clipShape(RoundedRectangle(cornerRadius:14,style:.continuous)).panel()
        }
    }
}

struct FeedTitle:View {
    @EnvironmentObject var model:Reader
    let count:Int
    var label:String {
        if model.searching { return model.ui("全部匹配","All matches") }
        if model.isFront { return model.ui("情报流","Latest") }
        return model.section == .saved ? model.ui("最近收藏","Recently saved"):model.ui("本期收录","In this edition")
    }
    var body:some View {
        HStack(spacing:9) {
            Text(label).symbol(17.5,.bold).foregroundStyle(Color.ink)
            Text("\(count)").symbol(12,.medium).foregroundStyle(Color.note).monospacedDigit()
            Spacer()
            Toggle(model.ui("只看未读","Unread only"),isOn:$model.onlyUnread).toggleStyle(.switch).controlSize(.small).tint(Color.sea)
                .symbol(12.5,.regular).foregroundStyle(Color.quiet)
            Color.rule.frame(width:1,height:15).padding(.leading,5)
            CircleTool(icon:model.compact ? "list.bullet.rectangle":"line.3.horizontal",
                       name:model.compact ? model.ui("切换为舒适列表  ⇧⌘L","Use roomy list  ⇧⌘L"):model.ui("切换为紧凑列表  ⇧⌘L","Use compact list  ⇧⌘L"),size:27){model.compact.toggle()}
        }.frame(height:29)
    }
}

struct Shelf: View {
    @EnvironmentObject var model: Reader
    let width:CGFloat
    var body:some View {
        let items=model.articles
        let front=model.isFront && !model.onlyUnread
        let highlights=front ? Array(items.prefix(3)) : []
        let rows=Array(items.dropFirst(highlights.count))
        let split=front && width>=815 && model.issue != nil
        VStack(alignment:.leading,spacing:17) {
            if !highlights.isEmpty { FrontPage(items:highlights,width:width) }
            if let warning=model.trouble { Text(warning).symbol(13).foregroundStyle(Color.orange) }
            HStack(alignment:.top,spacing:18) {
                VStack(alignment:.leading,spacing:11){
                    if !rows.isEmpty || highlights.isEmpty {
                        FeedTitle(count:rows.count)
                        NewsList(items:rows)
                    }
                    if items.isEmpty { empty }
                    if !split && front, let issue=model.issue {
                        SideHighlights(issue:issue)
                    }
                }.frame(maxWidth:.infinity,alignment:.leading)
                if split,let issue=model.issue {
                    SideHighlights(issue:issue).frame(width:min(430,width*0.353))
                }
            }
        }.frame(width:width,alignment:.topLeading)
    }
    @ViewBuilder var empty:some View {
        if model.onlyUnread {
            NoItems(symbol:"checkmark.circle",title:model.ui("没有未读内容","All caught up"),note:model.ui("关闭只看未读，即可查看全部条目。","Turn off Unread only to see every article.")).panel()
        } else if model.searching {
            NoItems(symbol:"magnifyingglass",title:model.ui("没有找到相关内容","No matches"),note:model.ui("搜索覆盖近 30 期和全部收藏，可以换个关键词。","Try another term. Search covers the latest 30 editions and saved articles.")).panel()
        } else if model.section == .saved {
            NoItems(symbol:"bookmark",title:model.ui("还没有收藏","No bookmarks yet"),note:model.ui("点一下条目旁的书签，之后就能在这里找到。","Bookmark an article to keep it here.")).panel()
        } else if model.section == .picks {
            NoItems(symbol:SectionID.picks.icon,title:model.ui("本期暂无 AI 选读","No AI picks in this edition"),note:model.issue?.status(model.ui) ?? model.ui("等待下次更新。","Check back after the next update.")).panel()
        } else {
            NoItems(symbol:"newspaper",title:model.ui("暂无内容","Nothing here yet"),note:model.ui("来源更新后将在这里显示。","Articles will appear after the next update.")).panel()
        }
    }
}

struct SideHighlights: View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    var body:some View {
        VStack(alignment:.leading,spacing:15) {
            Button {model.navigate(.trends,day:model.chosenDay)} label:{
                HStack(spacing:7){
                    Image(systemName:"chart.line.uptrend.xyaxis").symbol(16,.semibold).foregroundStyle(Color.sea)
                    Text(model.ui("趋势观察","Trends")).symbol(17,.bold).foregroundStyle(Color.ink)
                    Spacer()
                    Image(systemName:"arrow.up.right").symbol(12).foregroundStyle(Color.note)
                }.frame(height:29)
            }.buttonStyle(Press())
            if let signals=issue.signals,!signals.isEmpty {
                VStack(spacing:0) {
                    ForEach(Array(signals.prefix(3).enumerated()),id:\.offset) { n,signal in
                        if n>0 {Color.rule.frame(height:0.7)}
                        Button {model.navigate(.trends,day:model.chosenDay);model.signalFocus=signal.id} label:{
                            HStack(spacing:10) {
                                Text(String(format:"%02d",n+1)).font(.system(size:12,weight:.bold,design:.rounded))
                                    .foregroundStyle(Color.sea)
                                Text(verbatim:model.heading(for:signal,in:issue)).symbol(13.5,.medium).foregroundStyle(Color.ink)
                                    .multilineTextAlignment(.leading).lineLimit(2)
                                Spacer(minLength:0)
                                Image(systemName:"chevron.right").symbol(10).foregroundStyle(Color.note)
                            }.padding(.vertical,13)
                        }.buttonStyle(Press())
                    }
                }.padding(.horizontal,16).padding(.vertical,3).panel().padding(.top,-4)
            } else if let topic=issue.rankedTopics.first {
                Button{model.navigate(.trends,day:model.chosenDay)} label:{
                    WeeklyChart(days:model.library.week(ending:issue.day,topic:topic.name),name:topic.name,selection:.constant(nil),interactive:false)
                        .allowsHitTesting(false)
                }.buttonStyle(Press()).panel()
            } else {
                Text(model.ui("等待本期主题统计","Waiting for topic counts")).symbol(13).foregroundStyle(Color.note)
            }
            Rankings(issue:issue,category:.code)
            Rankings(issue:issue,category:.paper)
            if let first=model.recommended.first {
                Button {model.navigate(.recommended,day:model.chosenDay)} label:{
                    VStack(alignment:.leading,spacing:9) {
                        Label(model.ui("为你推荐","For You"),systemImage:"scope").symbol(15,.semibold).foregroundStyle(Color.sea)
                        Text(verbatim:model.copy(for:first.article).title).symbol(14).foregroundStyle(Color.ink).lineLimit(2)
                    }.frame(maxWidth:.infinity,alignment:.leading).multilineTextAlignment(.leading).padding(17).panel()
                }.buttonStyle(Press())
            }
        }
    }
}

struct Archive:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        if model.library.issues.isEmpty {
            NoItems(symbol:"calendar",title:model.ui("暂无存档","No editions yet"),note:model.ui("完成更新后会自动保存最近 30 期简报。","MorningLine keeps your latest 30 editions here.")).panel()
        } else {
            VStack(alignment:.leading,spacing:12){
                ForEach(model.library.issues) { issue in
                    Button{model.navigate(.history,day:issue.day)} label:{
                        HStack(spacing:18){
                            VStack(spacing:4){
                                Text(String(issue.day.suffix(2))).font(.system(size:27,weight:.semibold,design:.rounded))
                                Text(String(issue.day.prefix(7)).replacingOccurrences(of:"-",with:" / ")).symbol(11,.medium)
                            }.foregroundStyle(Color.sea).frame(width:83,height:76).background(Color.sea.opacity(0.07),in:RoundedRectangle(cornerRadius:12))
                            VStack(alignment:.leading,spacing:7){
                                Text(issue.dateTitle(model.ui)).symbol(12.5).foregroundStyle(Color.note)
                                Text(verbatim:issue.front.map{model.copy(for:$0).title} ?? model.ui("本期简报","Daily brief")).symbol(17,.medium).lineLimit(2).foregroundStyle(Color.ink)
                                Text(model.ui("\(issue.items.count) 条资讯   ·   \(issue.count) 个来源   ·   ","\(model.ui.count(issue.items.count,"item"))   ·   \(model.ui.count(issue.count,"source"))   ·   ")+issue.status(model.ui)).symbol(12).foregroundStyle(Color.note)
                            }
                            Spacer()
                            Image(systemName:"chevron.right").foregroundStyle(Color.note)
                        }.padding(19).panel()
                    }.buttonStyle(Press())
                }
            }
        }
    }
}
struct PrefRow<T:View>:View {
    let icon:String
    let label:String
    let detail:String
    @ViewBuilder let controls:()->T
    var body:some View {
        HStack(spacing:16) {
            Image(systemName:icon).symbol(17).foregroundStyle(Color.sea).frame(width:37,height:37)
                .background(Color.sea.opacity(0.08),in:RoundedRectangle(cornerRadius:10))
            VStack(alignment:.leading,spacing:5) {
                Text(label).symbol(14.5,.semibold).foregroundStyle(Color.ink)
                Text(detail).symbol(12.5,.regular).foregroundStyle(Color.note).lineSpacing(3)
                    .fixedSize(horizontal:false,vertical:true)
            }
            Spacer(minLength:10)
            controls().fixedSize()
        }.padding(.horizontal,20).padding(.vertical,17)
    }
}
struct Preferences:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            heading(model.ui("外观与阅读","Appearance & Reading"))
            VStack(spacing:0) {
                PrefRow(icon:"globe",label:model.ui("界面语言","Language"),
                        detail:model.ui("点击顶部的 EN 或按 ⌥⌘L 切换。","Click 中文 in the toolbar or press ⌥⌘L to switch.")) {
                    Picker(model.ui("语言","Language"),selection:$model.ui) {
                        ForEach(ReaderLanguage.allCases){ option in Text(option.name).tag(option) }
                    }.pickerStyle(.segmented).labelsHidden().frame(width:225)
                }
                line
                PrefRow(icon:"book.pages",label:model.ui("中英对照","Bilingual reading"),
                        detail:model.ui("在文章中同时显示中文导读和原文摘录。只有一种文本时，直接显示已有内容。",
                                        "Read the source excerpt alongside the Chinese brief when both are available.")) {
                    Toggle(model.ui("中英对照","Bilingual reading"),isOn:$model.bilingual)
                        .toggleStyle(.switch).labelsHidden()
                }
                line
                #if compiler(>=6.2) && canImport(Translation)
                if #available(macOS 26.0, *) {
                    TranslationPreference()
                    line
                }
                #endif
                PrefRow(icon:"circle.lefthalf.filled",label:model.ui("外观","Appearance"),detail:model.ui("浅色显示日出，深色显示暮景。","Sunrise in light mode, sunset in dark mode.")) {
                    Picker(model.ui("外观","Appearance"),selection:$model.appearance) {
                        ForEach(ReaderAppearance.allCases) { appearance in Text(appearance.title(model.ui)).tag(appearance) }
                    }.pickerStyle(.segmented).labelsHidden().frame(width:225)
                }
                line
                PrefRow(icon:"list.bullet",label:model.ui("列表密度","List density"),detail:model.ui("紧凑模式隐藏列表摘要，保留标题和来源。","Compact rows show titles and sources without summaries.")) {
                    Picker(model.ui("列表密度","List density"),selection:$model.compact) {
                        Text(model.ui("舒适","Roomy")).tag(false)
                        Text(model.ui("紧凑","Compact")).tag(true)
                    }.pickerStyle(.segmented).labelsHidden().frame(width:160)
                }
            }.panel()
            heading(model.ui("更新与通知","Updates & Notifications")).padding(.top,9)
            VStack(spacing:0){
                PrefRow(icon:"clock",label:model.ui("每日更新","Daily update"),detail:model.ui.schedule(model.scheduleNote)) {
                    ActionButton(title:model.ui("定时设置","Schedule")){model.helper(model.files.schedule)}
                }
                line
                PrefRow(icon:"bell",label:model.ui("简报就绪时通知我","Notify me when the brief is ready"),detail:notificationDetail) {
                    if model.auth == .denied {
                        ActionButton(title:model.ui("系统通知设置","Notification Settings"),icon:"arrow.up.right"){model.notificationSettings()}
                    } else {
                        Toggle(model.ui("接收通知","Notifications"),isOn:Binding(get:{model.reminders && model.authorized},set:{v in Task{await model.changeNotifications(v)}}))
                            .labelsHidden().toggleStyle(.switch).tint(Color.sea).disabled(model.permissionBusy)
                    }
                }
            }.panel()
            heading(model.ui("每日分析","Daily Analysis")).padding(.top,9)
            VStack(spacing:0) {
                PrefRow(icon:"cpu",label:model.ui("启用 AI 分析","AI analysis"),detail:model.apiEnabled ? (model.paused ? model.ui("已暂停。保留本机密钥，继续抓取公开资讯。","Paused. Your key stays on this Mac and public feeds still refresh."):model.ui("GPT-5.4 mini 每天通常请求 5～10 次，每个 UTC 日最多 10 次。只发送公开资讯，失败即停。","Usually 5–10 GPT-5.4 mini requests per UTC day, capped at 10. Only public material is sent. Stops on failure.")):model.ui("先配置项目密钥。无需密钥也可以阅读每日资讯。","Add a project key for analysis. Daily news works without a key.")) {
                    Toggle(model.ui("启用导读","Enable analysis"),isOn:Binding(get:{model.apiEnabled && !model.paused},set:model.changeAI))
                        .labelsHidden().toggleStyle(.switch).tint(Color.sea).disabled(!model.apiEnabled)
                }
                line
                if let edition=model.issue, let report=edition.analysis {
                    PrefRow(icon:"chart.bar",label:report.label(model.ui),detail:(edition.coverage?.text(model.ui) ?? "")+model.ui("。"," · ")+edition.status(model.ui)) {
                        ActionButton(title:model.ui("查看详情","Details")){model.info=true}
                    }
                    line
                }
                PrefRow(icon:"key",label:model.ui("OpenAI 项目密钥","OpenAI project key"),detail:(model.apiEnabled ? model.ui("已配置 · ","Configured · "):"")+model.ui("密钥只存入本机登录钥匙串。","Your key stays in the login Keychain on this Mac.")) {
                    ActionButton(title:model.apiEnabled ? model.ui("更换或移除密钥","Change or remove key"):model.ui("设置密钥","Set up key")){model.helper(model.files.keys)}
                }
                line
                PrefRow(icon:"gauge.with.dots.needle.50percent",label:model.ui("API 用量","API usage"),detail:model.ui("API 调用可能收费。请核对所选项目的用量、费用与可用额度。","API requests may incur charges. Check usage, costs and credits for your project.")) {
                    ActionButton(title:model.ui("查看用量","View usage"),icon:"arrow.up.right"){model.open(URL(string:"https://platform.openai.com/usage"))}
                }
            }.panel()
            Interests().padding(.top,9)
            heading(model.ui("本机资料","Local Data")).padding(.top,9)
            VStack(spacing:0){
                PrefRow(icon:"tray.full",label:model.ui("简报与收藏","Briefs and bookmarks"),detail:model.ui("自动保留最近 30 期。App 内的收藏单独保留，和浏览器的收藏各自独立。","The latest 30 editions stay here. App bookmarks are kept separately from browser bookmarks.")) {
                    ActionButton(title:model.ui("打开资料夹","Open folder")){if !model.preview {NSWorkspace.shared.open(model.files.folder)}}
                }
                if let issue=model.issue {
                    line
                    PrefRow(icon:"dot.radiowaves.left.and.right",label:model.ui("来源与更新","Sources & Updates"),detail:issue.dateTitle(model.ui)+"   "+issue.time+"   ·   "+issue.status(model.ui)) {
                        ActionButton(title:model.ui("查看来源","Sources")){model.info=true}
                    }
                }
            }.panel()
            Text(model.ui("晨线   ·   版本 ","MorningLine   ·   Version ")+(Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "3.2.1"))
                .symbol(12,.medium).foregroundStyle(Color.note).frame(maxWidth:.infinity).padding(.vertical,7)
        }
    }
    var line:some View { Divider().padding(.horizontal,20).opacity(0.6) }
    var notificationDetail:String {
        if model.auth == .denied {return model.ui("macOS 未允许通知。允许后可在此开启。","Allow notifications in macOS first.")}
        return model.ui("更新成功后，每天最多推送一条。通知会显示本期头条。","One alert at most per day with the lead story after an update.")
    }
    func heading(_ text:String)->some View { Text(text).symbol(17,.semibold).foregroundStyle(Color.ink) }
}
struct Information:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    var body:some View {
        VStack(alignment:.leading,spacing:15) {
            HStack{ Text(model.ui("来源与更新","Sources & Updates")).symbol(22,.bold);Spacer();CircleTool(icon:"xmark",name:model.ui("关闭","Close")){model.info=false} }
            Text(issue.dateTitle(model.ui)+"   "+issue.time+model.ui(" 更新","")).foregroundStyle(Color.note)
            Text(issue.status(model.ui)).symbol(14,.medium).foregroundStyle(Color.sea)
            if let report=issue.analysis {
                VStack(alignment:.leading,spacing:6) {
                    Text(report.label(model.ui)).symbol(13,.semibold)
                    if let coverage=issue.coverage {Text(coverage.text(model.ui)).symbol(12,.regular)}
                    Text(model.ui("每天最多 10 次。实际费用请查看 OpenAI 用量。","Up to 10 requests per day. Check OpenAI usage for costs.")).symbol(12,.regular).foregroundStyle(Color.note)
                }.frame(maxWidth:.infinity,alignment:.leading).padding(13).panel(12)
            }
            VStack(spacing:0){
                ForEach(issue.sources){ source in
                    HStack{
                        Circle().fill(source.ok ? Color.active:Color.orange).frame(width:7,height:7)
                        Text(verbatim:model.ui.label(source.name)).symbol(13,.medium)
                        Spacer()
                        if !source.ok {Text(model.ui("缓存","Cached")).foregroundStyle(Color.orange)}
                        Text(source.time.map{String($0.dropFirst(5).prefix(11)).replacingOccurrences(of:"T",with:" ")} ?? model.ui("暂无","N/A")).foregroundStyle(Color.note)
                        Text(model.ui("\(source.count) 条","\(source.count)")).frame(width:45,alignment:.trailing).foregroundStyle(Color.note)
                        CircleTool(icon:"arrow.up.right",name:model.ui("打开来源","Open source")){model.open(URL(string:source.url))}
                    }.frame(height:41)
                    if source.key != issue.sources.last?.key {Divider().opacity(0.5)}
                }
            }.padding(.horizontal,14).padding(.vertical,4).panel()
            Text(model.ui("来源不可用时保留已抓取的内容。GitHub 数字为采集当日的新增星标，论文票数来自 Hugging Face。","Cached articles remain available if a feed fails. Stars reflect daily GitHub gains. Paper votes come from Hugging Face.")).foregroundStyle(Color.note).lineSpacing(4)
        }.symbol(13).foregroundStyle(Color.ink).padding(27).frame(width:550).background(Color.canvas)
    }
}
