import SwiftUI
import AppKit

struct SidebarMaterial:NSViewRepresentable {
    func makeNSView(context:Context)->NSVisualEffectView {
        let view=NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .sidebar
        view.state = .followsWindowActiveState
        return view
    }
    func updateNSView(_ view:NSVisualEffectView,context:Context) {}
}

struct Sidebar:View {
    @EnvironmentObject var model:Reader
    @Environment(\.readerGlass) private var glass
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) var solid
    let short:Bool
    var body:some View {
        let mini=model.collapsed
        // Leave the native window controls inside the rounded edge.
        let inset:CGFloat=glass ? 4:0
        let opaque=solid || contrast == .increased || model.preview
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:5){
                if !mini {
                    Image(nsImage:Artwork.brand).resizable().frame(width:41,height:41)
                    VStack(alignment:.leading,spacing:2){
                        Text(model.ui("晨线","MorningLine")).symbol(model.ui == .zh ? 19:14,.bold).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(Color.ink)
                        Text(model.ui("MorningLine","晨线")).symbol(10.5,.medium).foregroundStyle(Color.note).fixedSize()
                    }
                    Spacer(minLength:0)
                }
                CircleTool(icon:"sidebar.left",name:mini ? model.ui("展开侧边栏  ⌥⌘S","Show sidebar  ⌥⌘S"):model.ui("收起侧边栏  ⌥⌘S","Hide sidebar  ⌥⌘S"),size:28){model.collapsed.toggle()}
            }.padding(.horizontal,mini ? 0:1).frame(maxWidth:.infinity,minHeight:41)
                .padding(.bottom,short ? 10:22)
            group([.today,.recommended,.picks,.trends,.saved,.history])
            if mini {
                Color.rule.frame(height:1).padding(.vertical,short ? 10:18)
            } else {
                Text(model.ui("分类浏览","Browse")).symbol(11.5,.semibold).foregroundStyle(Color.note)
                    .padding(.leading,14).padding(.top,short ? 12:23).padding(.bottom,7)
            }
            group([.news,.paper,.code,.tools])
            Spacer(minLength:8)
            if let issue=model.issue,!issue.items.isEmpty {
                ProgressRow(issue:issue,mini:mini).padding(.bottom,short ? 7:14)
            }
            if !mini && !short {
                Button {model.navigate(.preferences)} label:{
                    HStack(spacing:8) {
                        Circle().fill(model.autoUpdate ? Color.active:Color.note).frame(width:6,height:6)
                        Text(model.autoUpdate ? model.ui("每天 08:15 更新","Daily at 08:15"):(model.scheduleNote=="正在检查" ? model.ui("正在检查","Checking…"):model.ui("未开启自动更新","Schedule off")))
                            .symbol(11.5,.medium).foregroundStyle(Color.note)
                    }.padding(.vertical,10).padding(.leading,13)
                }.buttonStyle(Press()).help(model.ui.schedule(model.scheduleNote))
            }
            Color.rule.frame(height:1).padding(.horizontal,7).padding(.bottom,8)
            NavButton(page:.preferences,short:short)
        }.padding(.top,(short ? 36:43)-inset).padding(.bottom,12-inset)
            .padding(.horizontal,glass ? (mini ? 15:11):(mini ? 17:12))
            .frame(maxHeight:.infinity)
            .readerGlass(glass,in:RoundedRectangle(cornerRadius:14,style:.continuous))
            .padding(.leading,inset).padding(.vertical,inset)
            .background {
                if !glass {
                    ZStack {
                        if !opaque {SidebarMaterial()}
                        Color.side.opacity(opaque ? 1:0.76)
                    }
                }
            }
    }
    func group(_ pages:[SectionID])->some View {
        VStack(spacing:short ? 2:4) {
            ForEach(pages) { page in NavButton(page:page,short:short) }
        }
    }
}

struct ProgressRow:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    let mini:Bool
    var body:some View {
        let total=issue.items.count
        let read=issue.readCount(model.reading)
        let fraction=CGFloat(read)/CGFloat(max(1,total))
        let label=issue.localToday ? model.ui("今日阅读","Today"):model.ui("本期阅读","This edition")
        let note=model.ui("已读 \(read) 条，剩余 \(total-read) 条","\(read) read, \(total-read) unread")
        Button {
            if model.chosenDay != nil {model.navigate(.history,day:issue.day)}
            else {model.navigate(.today)}
            model.onlyUnread=true
        } label:{
            HStack(spacing:11) {
                ZStack{
                    Circle().stroke(Color.note.opacity(0.18),lineWidth:3)
                    Circle().trim(from:0,to:fraction).stroke(Color.sea,style:StrokeStyle(lineWidth:3,lineCap:.round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName:read==total ? "checkmark":"book").symbol(14,.semibold).foregroundStyle(Color.sea)
                }.frame(width:32,height:32)
                if !mini {
                    VStack(alignment:.leading,spacing:4) {
                        Text(label).symbol(12.5,.semibold).foregroundStyle(Color.ink)
                        Text(model.ui("已读 \(read) · 未读 \(total-read)","\(read) read · \(total-read) left")).symbol(11,.medium).monospacedDigit()
                            .foregroundStyle(Color.note).fixedSize()
                    }
                }
            }.padding(.vertical,6).frame(maxWidth:.infinity,alignment:mini ? .center:.leading).padding(.leading,mini ? 0:12)
        }.buttonStyle(Press()).accessibilityLabel(label+note).help(note+model.ui("，点击查看未读",". Show unread articles"))
    }
}

struct NavButton:View {
    @EnvironmentObject var model:Reader
    @Environment(\.readerGlass) private var glass
    let page:SectionID
    let short:Bool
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
        let mini=model.collapsed
        Button {model.navigate(page)} label:{
            HStack(spacing:10){
                Image(systemName:page.icon).symbol(15,active ? .semibold:.medium).frame(width:19)
                    .foregroundStyle(active ? Color.sea:Color.quiet)
                if !mini {
                    Text(page.title(model.ui)).symbol(13.5,active ? .semibold:.medium).lineLimit(1).minimumScaleFactor(0.82).foregroundStyle(active ? Color.sea:Color.ink)
                    Spacer(minLength:1)
                    if let count,count>0 {
                        Text("\(count)").symbol(11.5,.medium).monospacedDigit()
                            .foregroundStyle(active ? Color.sea:Color.note)
                    } else if page == .preferences {
                        Text("⌘,").symbol(12,.medium).foregroundStyle(Color.note)
                    }
                }
            }.padding(.horizontal,mini ? 0:(model.ui == .en ? 8:12)).frame(maxWidth:.infinity).frame(height:short ? 33:36)
                .background(active ? (glass ? Color.sea.opacity(0.13):Color.pale):(hover ? Color.note.opacity(0.08):Color.clear),
                            in:RoundedRectangle(cornerRadius:glass ? 18:9,style:.continuous))
                .animation(.easeOut(duration:0.13),value:hover)
        }.buttonStyle(Press()).onHover{hover=$0}.help(page.title(model.ui)).accessibilityLabel(page.title(model.ui))
            .accessibilityAddTraits(active ? .isSelected:[])
    }
}

struct DisplayMenu:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        Menu {
            Picker(model.ui("界面语言","Language"),selection:$model.ui) {
                ForEach(ReaderLanguage.allCases){ language in Text(language.name).tag(language) }
            }.pickerStyle(.inline)
            Toggle(model.ui("中英对照","Bilingual reading"),isOn:$model.bilingual)
            Divider()
            Picker(model.ui("外观","Appearance"),selection:$model.appearance) {
                ForEach(ReaderAppearance.allCases) { option in
                    Label(option.title(model.ui),systemImage:option.icon).tag(option)
                }
            }.pickerStyle(.inline)
            Divider()
            Picker(model.ui("列表密度","List density"),selection:$model.compact) {
                Text(model.ui("舒适","Roomy")).tag(false)
                Text(model.ui("紧凑","Compact")).tag(true)
            }.pickerStyle(.inline)
            Divider()
            Button(model.collapsed ? model.ui("展开侧边栏","Show sidebar"):model.ui("收起侧边栏","Hide sidebar")){model.collapsed.toggle()}
        } label:{
            Image(systemName:"slider.horizontal.3").symbol(15).foregroundStyle(Color.quiet).frame(width:30,height:32)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help(model.ui("外观与阅读","Appearance & Reading")).accessibilityLabel(model.ui("外观与阅读","Appearance & Reading"))
    }
}
struct ReaderHeader:View {
    @EnvironmentObject var model:Reader
    @Environment(\.readerGlass) private var glass
    @FocusState private var field:Bool
    let small:Bool
    var subtitle:String {
        if model.searching {return model.ui("检索最近 30 期简报与全部收藏","Last 30 editions and all bookmarks")}
        switch model.section {
        case .history where model.chosenDay==nil: return model.ui("共 \(model.library.issues.count) 期   ·   保留最近 30 期","\(model.ui.count(model.library.issues.count,"edition"))   ·   Last 30 kept")
        case .recommended:return model.ui("根据兴趣和收藏，在本机为你挑选   ·   ","Based on your interests and bookmarks   ·   ")+(model.issue?.day ?? "")
        case .trends:return (model.issue?.day ?? "")+model.ui("   ·   近 7 天的主题变化与本期观察","   ·   Topics over 7 days")
        case .saved:return model.ui("\(model.reading.saved.count) 条   ·   保存在这台 Mac","\(model.ui.count(model.reading.saved.count,"item"))   ·   On this Mac")
        case .preferences:return model.ui("管理兴趣、通知、自动更新与项目密钥","Language, reading, updates and API access")
        default:
            guard let issue=model.issue else {return model.ui("等待首次更新","Waiting for the first update")}
            let freshness = issue.localToday || model.chosenDay != nil ? "":model.ui("上次更新   ","Last update   ")
            let numbers = small ? model.ui("   ·   \(issue.items.count) 条资讯","   ·   \(model.ui.count(issue.items.count,"item"))") : model.ui("   ·   \(issue.count) 个来源   ·   \(issue.items.count) 条资讯","   ·   \(model.ui.count(issue.count,"source"))   ·   \(model.ui.count(issue.items.count,"item"))")
            return freshness+issue.dateTitle(model.ui)+"   ·   "+issue.time+model.ui(" 更新","")+numbers
        }
    }
    var body:some View {
        HStack(spacing:12) {
            if model.chosenDay != nil && !model.searching {
                CircleTool(icon:"arrow.left",name:model.ui("返回往期简报","Back to archive"),base:Color.tile){model.navigate(.history,day:model.section == .history ? nil:model.chosenDay)}
            }
            VStack(alignment:.leading,spacing:5){
                Text(model.headline).symbol(24,.bold).lineLimit(1).minimumScaleFactor(0.85).foregroundStyle(Color.ink)
                Text(subtitle).symbol(12.5,.regular).foregroundStyle(Color.note).lineLimit(1).minimumScaleFactor(0.85)
            }
            Spacer(minLength:7)
            HStack(spacing:12) {
                searchBox
                HStack(spacing:3) {
                    Button {model.ui=model.ui.other} label:{
                        Text(model.ui("EN","中文")).symbol(12,.semibold)
                            .foregroundStyle(Color.sea).frame(width:34,height:32)
                    }.buttonStyle(Press()).help(model.ui("Switch to English  ⌥⌘L","切换为中文  ⌥⌘L"))
                        .accessibilityLabel(model.ui("Switch to English","切换为中文"))
                    DisplayMenu()
                    CircleTool(icon:"arrow.clockwise",name:model.ui("同步本机简报  ⌘R","Reload local brief  ⌘R")){model.reload()}
                    if model.issue != nil {
                        CircleTool(icon:"info.circle",name:model.ui("来源与更新","Sources & Updates")){model.info=true}
                    }
                }.toolCapsule(glass)
            }.readerGlassGroup(glass)
        }.padding(.top,20).padding(.bottom,17)
    }

    var searchBox:some View {
        let shape=RoundedRectangle(cornerRadius:glass ? 18:11,style:.continuous)
        return HStack(spacing:8) {
            Image(systemName:"magnifyingglass").symbol(14,.medium)
            TextField(model.ui("搜索全部情报","Search all"),text:$model.query).textFieldStyle(.plain).symbol(13,.regular)
                .foregroundStyle(Color.ink).focused($field)
                .onChange(of:model.query){_,_ in model.onlyUnread=false;model.endReading()}
                .onChange(of:model.story?.id){_,id in if id != nil {field=false}}
                .onExitCommand{model.query="";field=false}
            if !model.query.isEmpty {
                Button{model.query="";field=false} label:{Image(systemName:"xmark.circle.fill").symbol(13)}
                    .buttonStyle(Press()).help(model.ui("清除搜索","Clear search")).accessibilityLabel(model.ui("清除搜索","Clear search"))
            } else if !field {
                Text("⌘F").symbol(11,.medium).padding(.horizontal,4).padding(.vertical,1)
                    .background(Color.wash,in:RoundedRectangle(cornerRadius:4))
            }
        }.padding(.horizontal,glass ? 14:12).frame(width:small ? 172:230,height:glass ? 36:34)
            .foregroundStyle(Color.note)
            .background { if !glass {Color.clear.panel(11)} }
            .readerGlass(glass,in:shape)
            .overlay(shape.strokeBorder(field ? Color.sea:Color.clear,lineWidth:1.4).allowsHitTesting(false))
            .onChange(of:model.searchFocus){_,_ in field=true;DispatchQueue.main.async{NSApp.sendAction(#selector(NSText.selectAll(_:)),to:nil,from:nil)}}
            .onChange(of:model.section){_,_ in field=false}
    }
}

struct ReaderView: View {
    @EnvironmentObject var model:Reader
    @Environment(\.readerGlass) private var glass
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    var scrollKey:String {
        model.section.id + (model.chosenDay ?? "") + (model.searching ? "find":"") + (model.onlyUnread ? "unread":"")
    }
    var body:some View {
        GeometryReader { geo in
            let small=geo.size.width<1060
            let sidebar:CGFloat = model.collapsed ? 88:(small ? 184:198)
            let margins:CGFloat = small ? 20:26
            let width = min(1240,max(450,geo.size.width-sidebar-2*margins-1))
            HStack(spacing:0) {
                Sidebar(short:geo.size.height<733).frame(width:sidebar)
                (glass ? Color.clear:Color.rule).frame(width:1)
                VStack(spacing:0) {
                    ReaderHeader(small:width<860).frame(width:width)
                    ZStack(alignment:.top) {
                        feed(width).opacity(model.story == nil ? 1:0)
                            .accessibilityHidden(model.story != nil).allowsHitTesting(model.story == nil)
                        if let article=model.story {
                            ReadingPane(width:width,item:article)
                                .transition(.opacity)
                        }
                    }.frame(width:width).animation(reduced ? nil:.easeOut(duration:0.16),value:model.story != nil)
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }.frame(width:geo.size.width,height:geo.size.height)
                .background {
                    Color.canvas.padding(.leading,glass ? 0:sidebar)
                    if glass && scheme == .light {
                        LinearGradient(colors:[Color(hex:0xC5DEFF),Color(hex:0xECEFFD)],
                                       startPoint:.top,endPoint:.bottom)
                            .mask(LinearGradient(colors:[.white,.clear],startPoint:.leading,endPoint:UnitPoint(x:0.4,y:0.5)))
                    }
                }
                .animation(reduced ? nil:.easeInOut(duration:0.2),value:model.collapsed)
        }.ignoresSafeArea().frame(minWidth:915,minHeight:630)
        .overlay(alignment:.bottom) {
            if let message=model.toast {
                Text(message).symbol(13,.medium).padding(.horizontal,17).padding(.vertical,10)
                    .foregroundStyle(Color.tile).background(Color.ink,in:Capsule()).padding(.bottom,21)
                    .allowsHitTesting(false)
            }
        }
        .sheet(isPresented:$model.info){ if let issue=model.issue {Information(issue:issue).environmentObject(model)} }
        .tint(Color.sea)
        .environment(\.locale,Locale(identifier:model.ui.rawValue))
        .localTranslation()
    }
    func feed(_ width:CGFloat)->some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing:0) {
                    Color.clear.frame(height:0).id("top")
                    if model.readingError {
                        Text(model.ui("无法读取本机收藏，已保留原文件。","Couldn’t read bookmarks. The original file is intact.")).foregroundStyle(.orange).padding(.bottom,10)
                    }
                    if model.section == .preferences && !model.searching { Preferences() }
                    else if model.section == .history && model.chosenDay==nil && !model.searching {Archive()}
                    else if model.section == .trends && !model.searching,let issue=model.issue {SignalPage(issue:issue,width:width).id(issue.day)}
                    else if model.section == .recommended && !model.searching {SuggestedPage()}
                    else {Shelf(width:width)}
                }.frame(width:width).padding(.bottom,30).frame(maxWidth:.infinity)
            }.onChange(of:scrollKey){_,_ in
                proxy.scrollTo(model.signalFocus ?? "top",anchor:.top)
                model.signalFocus=nil
            }.onChange(of:model.query){_,_ in proxy.scrollTo("top",anchor:.top)}
        }
    }
}
