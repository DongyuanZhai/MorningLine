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
                    Text(model.ui("返回列表","Back to List")).symbol(13,.medium)
                    Spacer()
                    Text(model.ui("\(model.queue.count) 条","\(model.ui.count(model.queue.count,"item"))")).symbol(12).foregroundStyle(Color.note)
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
        let story=model.copy(for:article)
        let selected=article.id==model.story?.id
        let read=model.reading.read.contains(article.id)
        Button {model.selectArticle(article)} label:{
            VStack(alignment:.leading,spacing:7) {
                HStack(spacing:7) {
                    Image(systemName:article.section.icon).symbol(12).foregroundStyle(article.section.tint)
                    Text(verbatim:model.ui.label(article.sourceTitle)).lineLimit(1)
                    Spacer()
                    if model.reading.saved(article) {
                        Image(systemName:"bookmark.fill").foregroundStyle(Color.sea).accessibilityLabel(model.ui("已收藏","Saved"))
                    }
                    Text(article.shortTime).monospacedDigit()
                }.symbol(11.5).foregroundStyle(Color.note)
                Text(verbatim:story.title).symbol(14.5,.medium)
                    .foregroundStyle(selected ? Color.sea:(read ? Color.quiet:Color.ink))
                    .lineLimit(3).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                if !model.compact && !story.text.isEmpty {
                    Text(verbatim:story.text).symbol(12.5,.regular).foregroundStyle(Color.quiet)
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
        let copy=model.copy(for:item,detail:true)
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:4) {
                HStack(spacing:4) {
                    CircleTool(icon:"chevron.left",name:model.ui("上一篇  ⌘[","Previous  ⌘[")){model.step(-1)}.disabled((model.position ?? 0)==0)
                    Text("\((model.position ?? 0)+1) / \(max(1,model.queue.count))").monospacedDigit()
                        .symbol(12,.medium).foregroundStyle(Color.note)
                    CircleTool(icon:"chevron.right",name:model.ui("下一篇  ⌘]","Next  ⌘]")){model.step(1)}
                        .disabled((model.position ?? 0)+1>=model.queue.count)
                }.toolCapsule(glass)
                Spacer()
                if copy.hasAlternate {
                    Toggle(isOn:$model.bilingual) {
                        Label(model.ui("中英对照","Bilingual"),systemImage:"character.bubble")
                            .symbol(12.5,.medium)
                    }.toggleStyle(.button).buttonStyle(.borderless)
                        .foregroundStyle(model.bilingual ? Color.sea:Color.note)
                        .padding(.horizontal,9).padding(.vertical,6)
                        .background(model.bilingual ? Color.sea.opacity(0.1):.clear,in:Capsule())
                }
                HStack(spacing:4) {
                    Bookmark(item:item)
                    CircleTool(icon:"link",name:model.ui("复制原文链接","Copy source link")){model.copyURL(item.link)}.disabled(item.link==nil)
                    CircleTool(icon:"xmark",name:model.ui("返回列表  Esc","Back to list  Esc")){model.endReading()}
                }.toolCapsule(glass)
            }.readerGlassGroup(glass).padding(.horizontal,15).padding(.vertical,glass ? 12:10)
            Color.rule.frame(height:0.7)
            ScrollView {
                VStack(alignment:.leading,spacing:17) {
                    InfoLine(item:item)
                    Text(verbatim:copy.title).symbol(23,.semibold).lineSpacing(4).foregroundStyle(Color.ink)
                    if !copy.text.isEmpty {
                        Text(verbatim:copy.text).symbol(16,.regular).foregroundStyle(Color.ink)
                            .lineSpacing(7).fixedSize(horizontal:false,vertical:true)
                    }
                    if model.bilingual && copy.hasAlternate {
                        VStack(alignment:.leading,spacing:9) {
                            Text(copy.secondaryIsSource ? model.ui("原文摘录","Original excerpt"):
                                    model.ui("英文对照","Chinese brief"))
                                .symbol(12.5,.semibold).foregroundStyle(Color.sea)
                            if let title=copy.alternateTitle {
                                Text(verbatim:title).symbol(16,.semibold).foregroundStyle(Color.ink).lineSpacing(3)
                            }
                            if let text=copy.alternateText {
                                Text(verbatim:text).symbol(14.5,.regular).lineSpacing(5).foregroundStyle(Color.quiet)
                            }
                        }.frame(maxWidth:.infinity,alignment:.leading).padding(16)
                            .background(Color.wash,in:RoundedRectangle(cornerRadius:12))
                    }
                    if copy.translated {
                        Text(model.ui("含本机翻译，请以原文为准。","Includes on-device translations. Check the original for details."))
                            .symbol(12,.regular).foregroundStyle(Color.note)
                    }
                    if let insight=item.insight {
                        let notes=[insight.angle,insight.method,insight.practice]
                        if model.ui == .en && !model.bilingual && notes.contains(where:{model.note($0).hasHan}) {
                            DisclosureGroup("Read notes in Chinese") {
                                Explanation(item:item,insight:insight)
                            }.foregroundStyle(Color.quiet).symbol(13)
                        } else {
                            Explanation(item:item,insight:insight)
                            if model.ui == .en && notes.contains(where:{model.note($0) != $0}) {
                                Text("Notes translated on this Mac").symbol(12).foregroundStyle(Color.note)
                            }
                        }
                    }
                    if let ref=item.ref {Text("arXiv "+ref+model.ui("  ·  预印本","  ·  Preprint")).symbol(13).foregroundStyle(Color.note)}
                    if let lang=item.lang,!lang.isEmpty {Text(model.ui("开发语言  ","Language  ")+lang).symbol(13).foregroundStyle(Color.note)}
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:model.ui == .zh ? 95:143),spacing:6)],alignment:.leading,spacing:7) {
                        ForEach(item.tags,id:\.self) { tag in
                            Button { model.search(model.ui.label(tag)) } label:{
                                Text("# "+model.ui.label(tag)).symbol(12.5).foregroundStyle(Color.sea)
                                    .padding(.horizontal,11).padding(.vertical,6).background(Color.sea.opacity(0.08),in:Capsule())
                            }.buttonStyle(Press())
                        }
                    }
                    if item.ai==true || item.origin=="model" {
                        Text(model.ui("这条导读由 AI 根据公开摘要整理，重要细节请核对原文。","AI notes use public summaries. Check important details in the original.")).symbol(12.5).foregroundStyle(Color.note)
                    }
                }.textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(25)
            }
            .id(item.id)
            Color.rule.frame(height:0.7)
            HStack {
                Button(model.ui("标为未读","Mark as unread")) {
                    if model.change({$0.mark(item,read:false)}) {model.endReading()}
                }.buttonStyle(Press()).foregroundStyle(Color.quiet)
                Spacer()
                ActionButton(title:model.ui("打开原文","Open Original"),icon:"arrow.up.right",main:true){model.open(item.link)}.disabled(item.link==nil)
            }.padding(.horizontal,24).padding(.vertical,14)
        }.background(Color.tile)
    }
}
