import SwiftUI
struct Hero:View {
    @EnvironmentObject var model:Reader
    let rows:[Article]
    let width:CGFloat
    var body:some View {
        let index=min(model.heroIndex,rows.count-1)
        let a=rows[index]
        let narrow=width < 790
        let tall:CGFloat=narrow ? 228:min(270,max(234,width*0.245))
        ZStack(alignment:.leading) {
            Image(nsImage:Artwork.banner).resizable().aspectRatio(contentMode:.fill)
                .frame(width:width,height:tall,alignment:.trailing).clipped()
                .overlay {
                    if narrow {
                        LinearGradient(stops:[.init(color:Color(hex:0xE8F2FF),location:0.24),
                            .init(color:Color(hex:0xE8F2FF).opacity(0.72),location:0.48),
                            .init(color:.clear,location:0.63)],startPoint:.leading,endPoint:.trailing)
                    }
                }.background(Color(hex:0xE8F2FF))
            VStack(alignment:.leading,spacing:0) {
                HStack(spacing:7) {
                    Image(systemName:a.ai==true ? "sparkles":"sun.max.fill").symbol(14,.semibold)
                    Text(a.ai==true ? "AI 选读":"本期焦点").symbol(13,.bold)
                    Capsule().fill(Color(hex:0x82A3D5)).frame(width:16,height:1)
                    Text(a.sourceTitle).symbol(12,.medium).foregroundStyle(Color(hex:0x4E6992))
                }.foregroundStyle(Color(hex:0x1D5BC7))
                Spacer(minLength:9)
                Button {model.previewArticle(a)} label:{
                    VStack(alignment:.leading,spacing:10) {
                        Text(verbatim:a.displayTitle).font(.system(size:narrow ? 23:28,weight:.bold)).lineLimit(2)
                            .foregroundStyle(Color(hex:0x112C54)).multilineTextAlignment(.leading).minimumScaleFactor(0.82)
                        Text(verbatim:a.body).symbol(narrow ? 13.5:14.5,.regular).foregroundStyle(Color(hex:0x344F74))
                            .lineLimit(narrow ? 2:3).lineSpacing(3.5).multilineTextAlignment(.leading)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }.buttonStyle(Press())
                Spacer(minLength:13)
                HStack(spacing:10) {
                    ActionButton(title:"阅读简报",icon:"arrow.right",main:true) {model.previewArticle(a)}
                    Bookmark(item:a,onArt:true)
                }
            }
            .frame(width:width*0.52,alignment:.leading)
            .padding(.vertical,narrow ? 20:24).padding(.leading,narrow ? 23:30)
            if rows.count>1 {
                HStack(spacing:9) {
                    arrow("chevron.left","上一条",-1)
                    HStack(spacing:6) {
                        ForEach(rows.indices,id:\.self) { pos in
                            Button{model.heroIndex=pos} label:{
                                Capsule().fill(.white.opacity(index==pos ? 1:0.48))
                                    .frame(width:index==pos ? 15:5,height:5).padding(.vertical,9)
                            }.buttonStyle(Press()).accessibilityLabel("第 \(pos+1) 条")
                        }
                    }
                    arrow("chevron.right","下一条",1)
                }.padding(.horizontal,5).frame(height:32)
                    .background(Color(hex:0x102D59).opacity(0.64),in:Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.2),lineWidth:0.7))
                    .padding(.trailing,20).padding(.bottom,17)
                    .frame(width:width,height:tall,alignment:.bottomTrailing)
            }
        }.frame(width:width,height:tall)
            .clipShape(RoundedRectangle(cornerRadius:19,style:.continuous))
    }
    func arrow(_ symbol:String,_ label:String,_ step:Int)->some View {
        Button{model.heroIndex=(model.heroIndex+step+rows.count)%rows.count} label:{
            Image(systemName:symbol).symbol(11,.bold).foregroundStyle(.white).frame(width:23,height:23)
        }.buttonStyle(Press(accent:true)).help(label).accessibilityLabel(label)
    }
}
struct NewsRow:View {
    @EnvironmentObject var model:Reader
    let article:Article
    @ViewState private var hover=false
    var body:some View {
        let read=model.reading.read.contains(article.id)
        HStack(alignment:.top,spacing:7) {
            Button { model.previewArticle(article) } label:{
                VStack(alignment:.leading,spacing:7) {
                    InfoLine(item:article)
                    Text(verbatim:article.displayTitle).symbol(16.5,.semibold)
                        .foregroundStyle(hover ? Color.sea:(read ? Color.quiet:Color.ink))
                        .lineLimit(2).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                    if article.kind=="code" && article.headline != nil {
                        Text(verbatim:article.title).font(.system(size:12.5,design:.monospaced)).foregroundStyle(article.section.tint).lineLimit(1)
                    }
                    if !article.body.isEmpty {
                        Text(verbatim:article.body).symbol(13.5,.regular).foregroundStyle(Color.quiet)
                            .lineLimit(2).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
                    }
                }.multilineTextAlignment(.leading).padding(.vertical,17).frame(maxWidth:.infinity,alignment:.leading)
                    .opacity(read ? 0.77:1)
            }.buttonStyle(Press()).onHover{hover=$0}
            Bookmark(item:article).padding(.top,10)
        }.padding(.leading,19).padding(.trailing,10)
            .background(hover ? Color.sea.opacity(0.025):.clear)
            .contextMenu {
                Button("阅读详情"){model.previewArticle(article)}
                Button(model.reading.saved(article) ? "取消收藏":"收藏"){model.toggle(article)}
                Button(read ? "标为未读":"标为已读"){model.change{$0.mark(article,read:!read)}}
                Divider()
                Button("在浏览器打开原文"){model.open(article.link)}.disabled(article.link==nil)
                Button("复制原文链接"){model.copyURL(article.link)}.disabled(article.link==nil)
            }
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
                    Text(repos ? "GitHub 趋势":"热门论文").symbol(16,.semibold)
                    Spacer()
                    Button{model.navigate(category)} label:{Image(systemName:"arrow.up.right").symbol(13).foregroundStyle(Color.note).padding(4)}
                        .buttonStyle(Press()).help("查看全部"+category.title).accessibilityLabel("查看全部"+category.title)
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
        Button{model.previewArticle(article)} label:{
            HStack(alignment:.top,spacing:9) {
                Text(String(format:"%02d",place)).font(.system(size:12,weight:.semibold,design:.rounded).monospacedDigit())
                    .foregroundStyle(place<4 ? Color.sea:Color.note).padding(.top,1)
                VStack(alignment:.leading,spacing:6) {
                    Text(verbatim:article.kind=="code" ? article.title:article.displayTitle).symbol(13.5,.semibold).foregroundStyle(over ? Color.sea:Color.ink)
                        .multilineTextAlignment(.leading).lineLimit(2).fixedSize(horizontal:false,vertical:true)
                    HStack(spacing:5) {
                        if article.kind=="code" {
                            if let lang=article.lang,!lang.isEmpty {
                                Circle().fill(Color.adapt(0x7292DD,0x9DBEFF)).frame(width:6,height:6)
                                Text(verbatim:lang).lineLimit(1)
                            }
                            Spacer(minLength:2)
                            if let stars=article.stars {
                                HStack(spacing:3){Image(systemName:"star.fill").symbol(10).foregroundStyle(Color(hex:0xE9A440));Text("+\(stars)")}
                                    .fixedSize().help("采集当天的新增星标")
                            }
                        } else {
                            Text("arXiv").lineLimit(1)
                            Spacer()
                            if let votes=article.votes {Text("\(votes) 票")}
                        }
                    }.foregroundStyle(Color.note).symbol(11.5)
                }.frame(maxWidth:.infinity,alignment:.leading)
            }.padding(.vertical,11)
        }.buttonStyle(Press()).onHover{over=$0}
    }
}
