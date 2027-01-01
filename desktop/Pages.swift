import SwiftUI

struct Shelf: View {
    @EnvironmentObject var model: Reader
    let width:CGFloat
    var body:some View {
        let items=model.articles
        let front=model.isFront && !model.onlyUnread
        let slides=front ? Array(items.prefix(max(1,model.issue?.selected.count ?? 0))) : []
        let current=slides.isEmpty ? nil:slides[min(slides.count-1,model.heroIndex)].id
        let rows=items.filter{$0.id != current}
        let split=front && width>805 && model.issue != nil
        VStack(alignment:.leading,spacing:21) {
            if !slides.isEmpty {Hero(rows:slides,width:width)}
            if front,let issue=model.issue { DiscoveryLinks(issue:issue) }
            if let warning=model.trouble {
                Text(warning).symbol(13).foregroundStyle(Color.orange)
            }
            HStack(alignment:.top,spacing:20) {
                VStack(alignment:.leading,spacing:13){
                    HStack(spacing:8) {
                        Text(model.searching ? "全部匹配":(model.isFront ? "情报流":(model.section == .saved ? "最近收藏":"本期收录"))).symbol(18,.bold)
                        Text("\(items.count)").symbol(12.5,.medium).foregroundStyle(Color.note).monospacedDigit()
                        Spacer(minLength:12)
                        Toggle("只看未读",isOn:$model.onlyUnread).toggleStyle(.switch).controlSize(.small).tint(Color.sea)
                            .symbol(12.5,.regular).foregroundStyle(Color.quiet)
                    }.frame(height:25)
                    if !rows.isEmpty {
                        LazyVStack(spacing:0) {
                            ForEach(rows) { row in
                                if row.id != rows.first?.id { Divider().padding(.horizontal,18).opacity(0.6) }
                                NewsRow(article:row)
                            }
                        }.panel()
                    } else if model.onlyUnread {
                        NoItems(symbol:"checkmark.circle",title:"没有未读内容",note:"关闭只看未读，即可查看全部条目。").panel()
                    } else if model.searching {
                        NoItems(symbol:"magnifyingglass",title:"没有找到相关内容",note:"搜索覆盖近 30 期和全部收藏，可以换个关键词。").panel()
                    } else if model.section == .saved {
                        NoItems(symbol:"bookmark",title:"还没有收藏",note:"点一下条目旁的书签，之后就能在这里找到。").panel()
                    } else if model.section == .picks {
                        NoItems(symbol:"sparkles",title:"本期暂无 AI 选读",note:model.issue?.status ?? "等待下次更新。").panel()
                    } else if items.isEmpty {
                        NoItems(symbol:"newspaper",title:"暂无内容",note:"来源更新后将在这里显示。").panel()
                    }
                }.frame(maxWidth:.infinity,alignment:.leading)
                if split,let issue=model.issue {
                    VStack(spacing:16) {
                        Rankings(issue:issue,category:.code)
                        Rankings(issue:issue,category:.paper)
                    }.frame(width:min(325,width*0.32))
                }
            }
        }.frame(width:width,alignment:.topLeading)
    }
}
struct Archive:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        if model.library.issues.isEmpty {
            NoItems(symbol:"calendar",title:"暂无存档",note:"完成更新后会自动保存最近 30 期简报。").panel()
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
                                Text(issue.dateTitle).symbol(12.5).foregroundStyle(Color.note)
                                Text(verbatim:issue.front?.displayTitle ?? "本期简报").symbol(17,.semibold).lineLimit(2).foregroundStyle(Color.ink)
                                Text("\(issue.items.count) 条资讯   ·   \(issue.count) 个来源   ·   "+issue.status).symbol(12).foregroundStyle(Color.note)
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
            heading("更新与通知")
            VStack(spacing:0){
                PrefRow(icon:"clock",label:"每日更新",detail:model.scheduleNote) {
                    ActionButton(title:"定时设置"){model.helper(model.files.schedule)}
                }
                line
                PrefRow(icon:"bell",label:"简报就绪时通知我",detail:notificationDetail) {
                    if model.auth == .denied {
                        ActionButton(title:"系统通知设置",icon:"arrow.up.right"){model.notificationSettings()}
                    } else {
                        Toggle("接收通知",isOn:Binding(get:{model.reminders && model.authorized},set:{v in Task{await model.changeNotifications(v)}}))
                            .labelsHidden().toggleStyle(.switch).tint(Color.sea).disabled(model.permissionBusy)
                    }
                }
            }.panel()
            heading("每日分析").padding(.top,9)
            VStack(spacing:0) {
                PrefRow(icon:"sparkles",label:"启用 AI 分析",detail:model.apiEnabled ? (model.paused ? "已暂停。保留本机密钥，继续抓取公开资讯。":"GPT-5.4 mini 每天通常请求 5～10 次，每个 UTC 日最多 10 次。只发送公开资讯，失败即停。"):"先配置项目密钥。无需密钥也可以阅读每日资讯。") {
                    Toggle("启用导读",isOn:Binding(get:{model.apiEnabled && !model.paused},set:model.changeAI))
                        .labelsHidden().toggleStyle(.switch).tint(Color.sea).disabled(!model.apiEnabled)
                }
                line
                if let edition=model.issue, let report=edition.analysis {
                    PrefRow(icon:"chart.bar",label:report.label,detail:(edition.coverage?.text ?? "")+"。"+edition.status+"。") {
                        ActionButton(title:"查看详情"){model.info=true}
                    }
                    line
                }
                PrefRow(icon:"key",label:"OpenAI 项目密钥",detail:(model.apiEnabled ? "已配置 · ":"")+"密钥只存入本机登录钥匙串。") {
                    ActionButton(title:model.apiEnabled ? "更换或移除密钥":"设置密钥"){model.helper(model.files.keys)}
                }
                line
                PrefRow(icon:"gauge.with.dots.needle.50percent",label:"API 用量",detail:"API 调用可能收费。请核对所选项目的用量、费用与可用额度。") {
                    ActionButton(title:"查看用量",icon:"arrow.up.right"){model.open(URL(string:"https://platform.openai.com/usage"))}
                }
            }.panel()
            Interests().padding(.top,9)
            heading("本机资料").padding(.top,9)
            VStack(spacing:0){
                PrefRow(icon:"tray.full",label:"简报与收藏",detail:"自动保留最近 30 期。App 内的收藏单独保留，和浏览器的收藏各自独立。") {
                    ActionButton(title:"打开资料夹"){if !model.preview {NSWorkspace.shared.open(model.files.folder)}}
                }
                if let issue=model.issue {
                    line
                    PrefRow(icon:"dot.radiowaves.left.and.right",label:"来源与更新",detail:issue.dateTitle+"   "+issue.time+"   ·   "+issue.status) {
                        ActionButton(title:"查看来源"){model.info=true}
                    }
                }
            }.panel()
            Text("晨线   ·   版本 3.0").symbol(12,.medium).foregroundStyle(Color.note).frame(maxWidth:.infinity).padding(.vertical,7)
        }
    }
    var line:some View { Divider().padding(.horizontal,20).opacity(0.6) }
    var notificationDetail:String {
        if model.auth == .denied {return "macOS 未允许通知。允许后可在此开启。"}
        return "更新成功后，每天最多推送一条。通知会显示本期头条。"
    }
    func heading(_ text:String)->some View { Text(text).symbol(17,.semibold).foregroundStyle(Color.ink) }
}
struct Information:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    var body:some View {
        VStack(alignment:.leading,spacing:15) {
            HStack{ Text("来源与更新").symbol(22,.bold);Spacer();CircleTool(icon:"xmark",name:"关闭"){model.info=false} }
            Text(issue.dateTitle+"   "+issue.time+" 更新").foregroundStyle(Color.note)
            Text(issue.status).symbol(14,.medium).foregroundStyle(Color.sea)
            if let report=issue.analysis {
                VStack(alignment:.leading,spacing:6) {
                    Text(report.label).symbol(13,.semibold)
                    if let coverage=issue.coverage {Text(coverage.text).symbol(12,.regular)}
                    Text("每天最多 10 次。实际费用请查看 OpenAI 用量。").symbol(12,.regular).foregroundStyle(Color.note)
                }.frame(maxWidth:.infinity,alignment:.leading).padding(13).panel(12)
            }
            VStack(spacing:0){
                ForEach(issue.sources){ source in
                    HStack{
                        Circle().fill(source.ok ? Color.active:Color.orange).frame(width:7,height:7)
                        Text(verbatim:source.name).symbol(13,.medium)
                        Spacer()
                        if !source.ok {Text("缓存").foregroundStyle(Color.orange)}
                        Text(source.time.map{String($0.dropFirst(5).prefix(11)).replacingOccurrences(of:"T",with:" ")} ?? "暂无").foregroundStyle(Color.note)
                        Text("\(source.count) 条").frame(width:45,alignment:.trailing).foregroundStyle(Color.note)
                        CircleTool(icon:"arrow.up.right",name:"打开来源"){model.open(URL(string:source.url))}
                    }.frame(height:41)
                    if source.key != issue.sources.last?.key {Divider().opacity(0.5)}
                }
            }.padding(.horizontal,14).padding(.vertical,4).panel()
            Text("来源不可用时保留已抓取的内容。GitHub 数字为采集当日的新增星标，论文票数来自 Hugging Face。").foregroundStyle(Color.note).lineSpacing(4)
        }.symbol(13).foregroundStyle(Color.ink).padding(27).frame(width:550).background(Color.wash)
    }
}
struct Detail:View {
    @EnvironmentObject var model:Reader
    let item:Article
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:7){
                InfoLine(item:item)
                Spacer()
                Bookmark(item:item)
                CircleTool(icon:"link",name:"复制原文链接"){model.copyURL(item.link)}.disabled(item.link==nil)
                CircleTool(icon:"xmark",name:"关闭"){model.story=nil}
            }.padding(.horizontal,24).padding(.vertical,14)
            Divider()
            ScrollView {
                VStack(alignment:.leading,spacing:17) {
                    Text(verbatim:item.displayTitle).symbol(24,.bold).lineSpacing(4).foregroundStyle(Color.ink)
                    if item.headline != nil && item.title != item.headline {
                        Text(verbatim:item.title).symbol(13.5,.regular).lineSpacing(3).foregroundStyle(Color.note)
                    }
                    if !item.body.isEmpty {
                        Text(verbatim:item.body).symbol(16,.regular).foregroundStyle(Color.ink)
                            .lineSpacing(7).fixedSize(horizontal:false,vertical:true)
                    }
                    if let insight=item.insight { Explanation(item:item,insight:insight) }
                    if item.brief != nil,let summary=item.abstract ?? item.summary,!summary.isEmpty,summary != item.brief {
                        VStack(alignment:.leading,spacing:8){
                            Text("原文摘录").symbol(12.5,.semibold).foregroundStyle(Color.sea)
                            Text(verbatim:summary).symbol(14,.regular).lineSpacing(5).foregroundStyle(Color.quiet)
                        }.frame(maxWidth:.infinity,alignment:.leading).padding(16).background(Color.wash,in:RoundedRectangle(cornerRadius:12))
                    }
                    if let ref=item.ref {Text("arXiv "+ref+"  ·  预印本").symbol(13).foregroundStyle(Color.note)}
                    if let lang=item.lang,!lang.isEmpty {Text("开发语言  "+lang).symbol(13).foregroundStyle(Color.note)}
                    HStack(spacing:9) {
                        ForEach(item.tags,id:\.self) { tag in
                            Button { model.search(tag) } label:{
                                Text("# "+tag).symbol(12.5).foregroundStyle(Color.sea)
                                    .padding(.horizontal,11).padding(.vertical,6).background(Color.sea.opacity(0.08),in:Capsule())
                            }.buttonStyle(Press())
                        }
                    }
                    if item.ai==true || item.origin=="model" {
                        Text("这条导读由 AI 根据公开摘要整理，重要细节请核对原文。").symbol(12.5).foregroundStyle(Color.note)
                    }
                }.textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(27)
            }
            Divider()
            HStack {
                Button("标为未读") {model.change{$0.mark(item,read:false)};model.story=nil}
                    .buttonStyle(Press()).foregroundStyle(Color.note)
                Spacer()
                ActionButton(title:"打开原文",icon:"arrow.up.right",main:true){model.open(item.link)}.disabled(item.link==nil)
            }.padding(.horizontal,27).padding(.vertical,16)
        }.background(Color.tile).frame(width:645,height:525)
    }
}
