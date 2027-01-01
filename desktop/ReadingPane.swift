import SwiftUI

struct ReadingPane:View {
    @EnvironmentObject var model:Reader
    let width:CGFloat
    let item:Article
    var body:some View {
        HStack(alignment:.top,spacing:16) {
            if width>=840 {
                QueueList().frame(width:min(382,max(292,width*0.34)))
            }
            Detail(item:item).frame(maxWidth:.infinity,maxHeight:.infinity)
                .clipShape(RoundedRectangle(cornerRadius:15,style:.continuous)).panel()
        }.frame(width:width).padding(.bottom,20)
    }
}

struct QueueList:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        VStack(alignment:.leading,spacing:8) {
            Button{model.endReading()} label:{
                HStack(spacing:8) {
                    Image(systemName:"chevron.left").symbol(11,.semibold)
                    Text("返回列表").symbol(13,.medium)
                    Spacer()
                    Text("\(model.queue.count) 条").symbol(12).foregroundStyle(Color.note)
                }.foregroundStyle(Color.sea).padding(.horizontal,10).frame(height:29)
            }.buttonStyle(Press())
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing:3) {
                        ForEach(model.queue){ article in
                            QueueRow(article:article).id(article.id)
                        }
                    }.padding(.trailing,3)
                }.onAppear {
                    if let id=model.story?.id {proxy.scrollTo(id,anchor:.center)}
                }.onChange(of:model.story?.id){_,id in
                    if let id {proxy.scrollTo(id)}
                }
            }
        }
    }
}

struct QueueRow:View {
    @EnvironmentObject var model:Reader
    @ViewState private var hover=false
    let article:Article
    var body:some View {
        let selected=article.id==model.story?.id
        let read=model.reading.read.contains(article.id)
        Button {model.selectArticle(article)} label:{
            VStack(alignment:.leading,spacing:7) {
                HStack(spacing:7) {
                    Image(systemName:article.section.icon).symbol(12).foregroundStyle(article.section.tint)
                    Text(verbatim:article.sourceTitle).lineLimit(1)
                    Spacer()
                    if model.reading.saved(article) {
                        Image(systemName:"bookmark.fill").foregroundStyle(Color.sea).accessibilityLabel("已收藏")
                    }
                    Text(article.shortTime).monospacedDigit()
                }.symbol(11.5).foregroundStyle(Color.note)
                Text(verbatim:article.displayTitle).symbol(14.5,.medium)
                    .foregroundStyle(selected ? Color.sea:(read ? Color.quiet:Color.ink))
                    .lineLimit(3).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                if !model.compact && !article.body.isEmpty {
                    Text(verbatim:article.body).symbol(12.5,.regular).foregroundStyle(Color.quiet)
                        .lineLimit(2).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                }
            }.multilineTextAlignment(.leading).padding(13).frame(maxWidth:.infinity,alignment:.leading)
                .background(selected ? Color.pale:(hover ? Color.note.opacity(0.08):Color.clear),
                            in:RoundedRectangle(cornerRadius:12,style:.continuous))
        }.buttonStyle(Press()).onHover{hover=$0}.accessibilityAddTraits(selected ? .isSelected:[])
    }
}

struct Detail:View {
    @EnvironmentObject var model:Reader
    @Environment(\.readerGlass) private var glass
    let item:Article
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:4) {
                HStack(spacing:4) {
                    CircleTool(icon:"chevron.left",name:"上一篇  ⌘["){model.step(-1)}.disabled((model.position ?? 0)==0)
                    Text("\((model.position ?? 0)+1) / \(max(1,model.queue.count))").monospacedDigit()
                        .symbol(12,.medium).foregroundStyle(Color.note)
                    CircleTool(icon:"chevron.right",name:"下一篇  ⌘]"){model.step(1)}
                        .disabled((model.position ?? 0)+1>=model.queue.count)
                }.toolCapsule(glass)
                Spacer()
                HStack(spacing:4) {
                    Bookmark(item:item)
                    CircleTool(icon:"link",name:"复制原文链接"){model.copyURL(item.link)}.disabled(item.link==nil)
                    CircleTool(icon:"xmark",name:"返回列表  Esc"){model.endReading()}
                }.toolCapsule(glass)
            }.readerGlassGroup(glass).padding(.horizontal,15).padding(.vertical,glass ? 12:10)
            Color.rule.frame(height:0.7)
            ScrollView {
                VStack(alignment:.leading,spacing:17) {
                    InfoLine(item:item)
                    Text(verbatim:item.displayTitle).symbol(23,.semibold).lineSpacing(4).foregroundStyle(Color.ink)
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
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:95),spacing:6)],alignment:.leading,spacing:7) {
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
                }.textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(25)
            }
            .id(item.id)
            Color.rule.frame(height:0.7)
            HStack {
                Button("标为未读") {
                    if model.change({$0.mark(item,read:false)}) {model.endReading()}
                }.buttonStyle(Press()).foregroundStyle(Color.quiet)
                Spacer()
                ActionButton(title:"打开原文",icon:"arrow.up.right",main:true){model.open(item.link)}.disabled(item.link==nil)
            }.padding(.horizontal,24).padding(.vertical,14)
        }.background(Color.tile)
    }
}
