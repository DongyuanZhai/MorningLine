import SwiftUI

struct FrontPage:View {
    let items:[Article]
    let width:CGFloat
    @EnvironmentObject var model:Reader
    var body:some View {
        let gap:CGFloat=width < 810 ? 12:16
        let side=items.count>1 ? min(430,width*0.353) : 0
        let height:CGFloat=model.compact ? 171:(width<800 ? 182:204)
        HStack(spacing:gap) {
            if let lead=items.first {
                Hero(article:lead,width:width-(side>0 ? side+gap:0),height:height)
            }
            if side>0 {
                VStack(spacing:gap-3) {
                    ForEach(items.dropFirst().prefix(2)) { item in
                        Headline(item:item,width:side)
                    }
                }.frame(width:side,height:height)
            }
        }
    }
}

struct Hero:View {
    @EnvironmentObject var model:Reader
    @Environment(\.readerGlass) private var glass
    @Environment(\.colorScheme) var scheme
    @Environment(\.accessibilityReduceMotion) var reduced
    @ViewState private var over=false
    let article:Article
    let width:CGFloat
    let height:CGFloat
    var body:some View {
        let story=model.copy(for:article)
        let narrow = width < 495
        let dark = scheme == .dark
        let pad:CGFloat = narrow ? 18:23
        let vertical:CGFloat = model.compact || narrow ? 15:19
        let fill=Color(hex:dark ? 0x19233D:0xE9F2FF)
        let landscape=max(height*3,min(width,height*3.6))
        ZStack(alignment:.leading) {
            Image(nsImage:dark ? Artwork.sunset:Artwork.banner)
                .resizable().frame(width:landscape,height:landscape/3)
                .frame(width:width,height:height,alignment:.trailing)
                .overlay(LinearGradient(stops:[.init(color:fill,location:0),
                            .init(color:fill.opacity(narrow ? 0.85:0.54),location:0.38),
                            .init(color:.clear,location:narrow ? 0.65:0.68)],startPoint:.leading,endPoint:.trailing))
                .scaleEffect(over && !reduced ? 1.018:1,anchor:.trailing)
                .animation(reduced ? nil:.easeOut(duration:0.32),value:over)
                .accessibilityHidden(true)
            VStack(alignment:.leading,spacing:0) {
                HStack(spacing:7) {
                    Text(article.ai==true ? SectionID.picks.title(model.ui):model.ui("本期焦点","Featured")).symbol(12.5,.semibold).fixedSize()
                    Text("·").foregroundStyle(Color.note)
                    Text(model.ui.label(article.sourceTitle)).symbol(12).foregroundStyle(Color.quiet).lineLimit(1)
                }.foregroundStyle(Color.sea)
                Spacer(minLength:6)
                Text(verbatim:story.title).symbol(narrow ? 19:23,.semibold)
                    .lineLimit(2).minimumScaleFactor(0.85).lineSpacing(2)
                    .foregroundStyle(over ? Color.sea:Color.ink)
                    .fixedSize(horizontal:false,vertical:true).layoutPriority(2)
                if !story.text.isEmpty && !model.compact {
                    Text(verbatim:story.text).symbol(narrow ? 12:13,.regular)
                        .lineLimit(2).lineSpacing(3).foregroundStyle(Color.quiet)
                        .padding(.top,7)
                }
                Spacer(minLength:8)
                HStack(spacing:7) {
                    Text(model.ui("阅读详情","Read more")).symbol(13,.semibold)
                    Image(systemName:"arrow.right").symbol(12,.semibold)
                }.foregroundStyle(.white).frame(width:104,height:34)
                    .actionSurface(primary:true,glass:glass,highlighted:over,interactive:false)
            }.frame(width:width*0.59-pad,alignment:.leading)
                .padding(.vertical,vertical).padding(.leading,pad).accessibilityHidden(true)
            Button {model.previewArticle(article)} label:{Color.clear.contentShape(Rectangle())}
                .buttonStyle(Press()).accessibilityLabel(model.ui("阅读详情，","Read more, ")+story.title+"，"+article.sourceTitle)
                .contextMenu {ArticleMenu(article:article)}
            Bookmark(item:article,onArt:true)
                .padding(.leading,pad+114).padding(.bottom,vertical+1)
                .frame(maxHeight:.infinity,alignment:.bottom)
        }.frame(width:width,height:height,alignment:.leading)
            .readerGlassGroup(glass)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius:16,style:.continuous))
            .onHover{over=$0}
    }
}

struct Headline:View {
    @EnvironmentObject var model:Reader
    @Environment(\.colorScheme) private var scheme
    @ViewState private var over=false
    @Environment(\.accessibilityReduceMotion) var reduced
    let item:Article
    let width:CGFloat
    var body:some View {
        let tint=item.section.tint
        let highlight = over ? 0.12 : (scheme == .light ? 0.055 : 0)
        Button{model.previewArticle(item)} label:{
            VStack(alignment:.leading,spacing:8) {
                HStack(spacing:6) {
                    Image(systemName:item.section.icon).symbol(11.5,.semibold)
                    Text(item.section.title(model.ui)).symbol(11.5,.semibold).fixedSize()
                    Text("·").foregroundStyle(Color.note)
                    Text(model.ui.label(item.sourceTitle)).symbol(11.5,.regular).foregroundStyle(Color.note).lineLimit(1)
                }.foregroundStyle(tint)
                Text(verbatim:model.copy(for:item).title).symbol(width<280 ? 14:15.5,.medium)
                    .lineLimit(2).lineSpacing(2).foregroundStyle(over ? tint:Color.ink)
                    .fixedSize(horizontal:false,vertical:true)
            }.multilineTextAlignment(.leading)
                .padding(.horizontal,width<280 ? 12:17)
                .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading)
                .background(LinearGradient(colors:[Color.tile,tint.opacity(highlight)],startPoint:.leading,endPoint:.trailing))
                .clipShape(RoundedRectangle(cornerRadius:14,style:.continuous)).panel()
        }.buttonStyle(Press()).onHover{over=$0}
            .animation(reduced ? nil:.easeOut(duration:0.18),value:over)
            .contextMenu { ArticleMenu(article:item) }
    }
}

struct ArticleMenu:View {
    @EnvironmentObject var model:Reader
    let article:Article
    var body:some View {
        let read=model.reading.read.contains(article.id)
        Button(model.ui("阅读详情","Read more")){model.previewArticle(article)}
        Button(model.reading.saved(article) ? model.ui("取消收藏","Remove bookmark"):model.ui("收藏","Bookmark")){model.toggle(article)}
        Button(read ? model.ui("标为未读","Mark as unread"):model.ui("标为已读","Mark as read")){model.change{$0.mark(article,read:!read)}}
        Divider()
        Button(model.ui("在浏览器打开原文","Open original in browser")){model.open(article.link)}.disabled(article.link==nil)
        Button(model.ui("复制原文链接","Copy source link")){model.copyURL(article.link)}.disabled(article.link==nil)
    }
}

struct NewsRow:View {
    @EnvironmentObject var model:Reader
    let article:Article
    var reason:String?=nil
    var pool:[Article]?=nil
    @ViewState private var hover=false
    var body:some View {
        let story=model.copy(for:article)
        let read=model.reading.read.contains(article.id)
        let compact=model.compact
        HStack(alignment:.top,spacing:4) {
            Button { model.previewArticle(article,among:pool) } label:{
                VStack(alignment:.leading,spacing:compact ? 5:7) {
                    InfoLine(item:article)
                    Text(verbatim:story.title).symbol(compact ? 15:16.5,.medium)
                        .foregroundStyle(hover ? Color.sea:(read ? Color.note:Color.ink))
                        .lineLimit(2).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                    if !compact && !story.text.isEmpty {
                        Text(verbatim:story.text).symbol(13.5,.regular).foregroundStyle(Color.quiet)
                            .lineLimit(2).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
                    }
                    if let reason {
                        HStack(spacing:5) {
                            Image(systemName:"scope").symbol(11,.semibold)
                            Text(verbatim:reason).symbol(12).lineLimit(2)
                        }.foregroundStyle(Color.sea)
                    } else if !compact && article.kind=="code" && article.title != story.title {
                        Text(verbatim:article.title).font(.system(size:12,design:.monospaced))
                            .foregroundStyle(article.section.tint).lineLimit(1)
                    }
                }.multilineTextAlignment(.leading).padding(.vertical,compact ? 10:15)
                    .frame(maxWidth:.infinity,alignment:.leading)
            }.buttonStyle(Press()).accessibilityValue(read ? model.ui("已读","Read"):model.ui("未读","Unread"))
            Bookmark(item:article).padding(.top,compact ? 4:9)
        }.padding(.leading,19).padding(.trailing,10)
            .background(hover ? Color.sea.opacity(0.048):.clear)
            .contentShape(Rectangle()).onHover{hover=$0}
            .animation(.easeOut(duration:0.13),value:hover)
            .contextMenu { ArticleMenu(article:article) }
    }
}

struct Rankings:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    let category:SectionID
    var body:some View {
        let repos=category == .code
        let rows=Array(issue.category(category).prefix(repos ? 5:3))
        if !rows.isEmpty {
            VStack(alignment:.leading,spacing:0) {
                HStack(spacing:7) {
                    Image(systemName:repos ? "chart.line.uptrend.xyaxis":"doc.text").symbol(15,.semibold).foregroundStyle(Color.sea)
                    Text(repos ? model.ui("GitHub 趋势","Trending on GitHub"):model.ui("热门论文","Top papers")).symbol(16,.semibold)
                    Spacer()
                    Button{model.navigate(category,day:model.chosenDay)} label:{Image(systemName:"arrow.up.right").symbol(13).foregroundStyle(Color.note).padding(4)}
                        .buttonStyle(Press()).help(model.ui("查看全部","View all ")+category.title(model.ui)).accessibilityLabel(model.ui("查看全部","View all ")+category.title(model.ui))
                }.foregroundStyle(Color.ink).padding(.bottom,10)
                ForEach(Array(rows.enumerated()),id:\.element.id) { n,a in
                    if n>0 { Divider().opacity(0.5) }
                    RankRow(article:a,place:n+1)
                }
            }.padding(.horizontal,17).padding(.top,17).padding(.bottom,6).panel()
        }
    }
}
struct RankRow:View {
    @EnvironmentObject var model:Reader
    let article:Article
    let place:Int
    @ViewState private var over=false
    var body:some View {
        Button{model.previewArticle(article,among:model.issue?.category(article.section))} label:{
            HStack(alignment:.top,spacing:9) {
                Text(String(format:"%02d",place)).font(.system(size:12,weight:.semibold,design:.rounded).monospacedDigit())
                    .foregroundStyle(place<4 ? Color.sea:Color.note).padding(.top,1)
                VStack(alignment:.leading,spacing:6) {
                    Text(verbatim:article.kind=="code" ? article.title:model.copy(for:article).title).symbol(13.5,.medium).foregroundStyle(over ? Color.sea:Color.ink)
                        .multilineTextAlignment(.leading).lineLimit(2).fixedSize(horizontal:false,vertical:true)
                    HStack(spacing:5) {
                        if article.kind=="code" {
                            if let lang=article.lang,!lang.isEmpty {
                                Circle().fill(Color.adapt(0x5374CC,0x9DBEFF)).frame(width:6,height:6)
                                Text(verbatim:lang).lineLimit(1)
                            }
                            Spacer(minLength:2)
                            if let stars=article.stars {
                                RepoGain(count:stars)
                            }
                        } else {
                            Text(article.ref != nil ? "arXiv" : model.ui.label(article.sourceTitle)).lineLimit(1)
                            Spacer()
                            if let votes=article.votes {Text(model.ui("\(votes) 票","\(model.ui.count(votes,"vote"))"))}
                        }
                    }.foregroundStyle(Color.note).symbol(11.5)
                }.frame(maxWidth:.infinity,alignment:.leading)
            }.padding(.vertical,10)
        }.buttonStyle(Press()).onHover{over=$0}
    }
}
