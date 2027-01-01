import SwiftUI

struct Sidebar:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:8){
                Image(nsImage:Artwork.brand).resizable().frame(width:47,height:47)
                VStack(alignment:.leading,spacing:2){
                    Text("晨线").symbol(21,.bold).foregroundStyle(Color.ink)
                    Text("AI 情报站").symbol(11.5,.medium).foregroundStyle(Color.note)
                }
            }.padding(.leading,7).padding(.bottom,17)
            VStack(spacing:4) {
                ForEach([SectionID.today,.recommended,.picks,.trends,.saved,.history]) { page in NavButton(page:page) }
            }
            Text("分类浏览").symbol(11.5,.semibold).foregroundStyle(Color.note)
                .padding(.leading,14).padding(.top,19).padding(.bottom,11)
            VStack(spacing:4){
                ForEach([SectionID.news,.paper,.code,.tools]) { category in NavButton(page:category) }
            }
            Spacer(minLength:14)
            Button {model.navigate(.preferences)} label:{
                HStack(spacing:8) {
                    Circle().fill(model.autoUpdate ? Color.active:Color.note).frame(width:7,height:7)
                    Text(model.autoUpdate ? "每天 08:15 更新":(model.scheduleNote=="正在检查" ? "正在检查":"未开启自动更新")).symbol(11.5,.medium)
                        .foregroundStyle(Color.quiet)
                }.padding(.vertical,12).padding(.leading,15)
            }.buttonStyle(Press()).help(model.scheduleNote)
            Divider().opacity(0.7).padding(.horizontal,10).padding(.bottom,9)
            NavButton(page:.preferences)
        }.padding(.top,46).padding(.bottom,16).padding(.horizontal,13)
            .frame(maxHeight:.infinity).background(Color.side)
    }
}
struct NavButton:View {
    @EnvironmentObject var model:Reader
    let page:SectionID
    @ViewState private var hover=false
    var count:Int? {
        switch page {
        case .saved: return model.reading.saved.count
        case .trends: return model.library.issues.first?.signals?.count
        case .recommended: return model.library.issues.first.map{Personal.recommendations($0,reading:model.reading).count}
        case .picks: return model.library.issues.first?.selected.count
        case .news,.paper,.code,.tools: return model.library.issues.first?.items.filter{$0.kind == page.rawValue}.count
        default:return nil
        }
    }
    var body:some View {
        let active=model.section==page && !model.searching
        Button {model.navigate(page)} label:{
            HStack(spacing:11){
                Image(systemName:page.icon).symbol(15,active ? .semibold:.medium).frame(width:19)
                    .foregroundStyle(active ? Color.sea:Color.quiet)
                Text(page.title).symbol(14,active ? .semibold:.medium).lineLimit(1).foregroundStyle(active ? Color.sea:Color.ink)
                Spacer(minLength:1)
                if let count,count>0 {
                    Text("\(count)").symbol(12,.medium).monospacedDigit()
                        .foregroundStyle(active ? Color.sea:Color.note)
                } else if page == .preferences {
                    Text("⌘,").symbol(12,.medium).foregroundStyle(Color.note)
                }
            }.padding(.horizontal,13).frame(height:36)
                .background(active ? Color.pale:(hover ? Color.note.opacity(0.08):Color.clear),in:RoundedRectangle(cornerRadius:10))
        }.buttonStyle(Press()).onHover{hover=$0}
            .accessibilityAddTraits(active ? .isSelected:[])
    }
}
struct ReaderHeader:View {
    @EnvironmentObject var model:Reader
    @FocusState private var field:Bool
    var subtitle:String {
        if model.searching {return "检索最近 30 期简报与全部收藏"}
        switch model.section {
        case .history where model.chosenDay==nil: return "共 \(model.library.issues.count) 期   ·   保留最近 30 期"
        case .recommended:return "根据兴趣和收藏，在本机为你挑选   ·   "+(model.issue?.day ?? "")
        case .trends:return (model.issue?.day ?? "")+"   ·   AI 根据本期公开材料归纳，点击关联材料可核对原文"
        case .saved:return "\(model.reading.saved.count) 条   ·   保存在这台 Mac"
        case .preferences:return "管理兴趣、通知、自动更新与项目密钥"
        default:
            guard let issue=model.issue else {return "等待首次更新"}
            let freshness = issue.localToday || model.chosenDay != nil ? "":"上次更新   "
            return freshness+issue.dateTitle+"    ·    "+issue.time+" 更新    ·    \(issue.count) 个来源"
        }
    }
    var body:some View {
        HStack(spacing:12) {
            if model.chosenDay != nil && !model.searching {
                CircleTool(icon:"arrow.left",name:"返回往期简报",base:Color.tile){model.navigate(.history,day:model.section == .history ? nil:model.chosenDay)}
            }
            VStack(alignment:.leading,spacing:5){
                Text(model.headline).symbol(25,.bold).foregroundStyle(Color.ink)
                Text(subtitle).symbol(12.5,.regular).foregroundStyle(Color.note).lineLimit(1).minimumScaleFactor(0.85)
            }
            Spacer(minLength:7)
            HStack(spacing:8) {
                Image(systemName:"magnifyingglass").symbol(14,.medium)
                TextField("搜索全部情报",text:$model.query).textFieldStyle(.plain).symbol(13,.regular)
                    .foregroundStyle(Color.ink).focused($field)
                    .onChange(of:model.query){_,_ in model.onlyUnread=false}
                    .onExitCommand{model.query="";field=false}
                if !model.query.isEmpty {
                    Button{model.query="";field=false} label:{Image(systemName:"xmark.circle.fill").symbol(13)}
                        .buttonStyle(Press()).help("清除搜索").accessibilityLabel("清除搜索")
                } else if !field {
                    Text("⌘F").symbol(11,.medium).padding(.horizontal,4).padding(.vertical,1)
                        .background(Color.wash,in:RoundedRectangle(cornerRadius:4))
                }
            }.padding(.horizontal,12).frame(minWidth:155,idealWidth:210,maxWidth:230).frame(height:34)
                .foregroundStyle(Color.note).panel(11)
                .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(field ? Color.sea:Color.clear,lineWidth:1.4))
                .onChange(of:model.searchFocus){_,_ in field=true;DispatchQueue.main.async{NSApp.sendAction(#selector(NSText.selectAll(_:)),to:nil,from:nil)}}
                .onChange(of:model.section){_,_ in field=false}
            HStack(spacing:3){
                CircleTool(icon:"arrow.clockwise",name:"同步本机简报  ⌘R"){model.reload()}
                if model.issue != nil {
                    CircleTool(icon:"info.circle",name:"来源与更新"){model.info=true}
                }
            }
        }.padding(.top,22).padding(.bottom,21)
    }
}
struct ReaderView: View {
    @EnvironmentObject var model:Reader
    var scrollKey: String {model.section.id + (model.chosenDay ?? "") + (model.searching ? "find":"") + (model.onlyUnread ? "unread":"")}
    var body:some View {
        GeometryReader { geo in
            let sidebar:CGFloat = geo.size.width<1060 ? 177:198
            let margins:CGFloat = geo.size.width<1060 ? 22:29
            let width = min(1220,max(450,geo.size.width-sidebar-2*margins-1))
            HStack(spacing:0){
                Sidebar().frame(width:sidebar)
                Color.rule.frame(width:1)
                VStack(spacing:0){
                    ReaderHeader().frame(width:width)
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(spacing:0) {
                                Color.clear.frame(height:0).id("top")
                                if model.readingError {
                                    Text("无法读取本机收藏，已保留原文件。").foregroundStyle(.orange).padding(.bottom,10)
                                }
                                if model.section == .preferences && !model.searching { Preferences() }
                                else if model.section == .history && model.chosenDay==nil && !model.searching {Archive()}
                                else if model.section == .trends && !model.searching,let issue=model.issue {SignalPage(issue:issue,width:width)}
                                else if model.section == .recommended && !model.searching {SuggestedPage()}
                                else {Shelf(width:width)}
                            }.frame(width:width).padding(.bottom,30).frame(maxWidth:.infinity)
                        }.onChange(of:scrollKey){_,_ in proxy.scrollTo("top",anchor:.top)}
                          .onChange(of:model.query){_,_ in proxy.scrollTo("top",anchor:.top)}
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }.frame(width:geo.size.width,height:geo.size.height)
                .background(Color.wash)
        }.ignoresSafeArea()
        .frame(minWidth:915,minHeight:630)
        .overlay(alignment:.bottom) {
            if let message=model.toast {
                Text(message).symbol(13,.medium).padding(.horizontal,17).padding(.vertical,10)
                    .foregroundStyle(Color.tile).background(Color.ink,in:Capsule()).padding(.bottom,21)
                    .allowsHitTesting(false)
            }
        }
        .sheet(item:$model.story){ a in Detail(item:a).environmentObject(model) }
        .sheet(isPresented:$model.info){ if let issue=model.issue {Information(issue:issue).environmentObject(model)} }
        .tint(Color.sea)
    }
}
