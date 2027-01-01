import SwiftUI

struct LaunchTile:View {
    let page:SectionID
    let count:Int
    let headline:String
    let action:()->Void
    @ViewState private var hover=false
    var body:some View {
        let tint:Color = page == .trends ? SectionID.code.tint : .sea
        Button(action:action){
            HStack(spacing:11){
                Image(systemName:page.icon).symbol(17,.semibold).foregroundStyle(tint)
                    .frame(width:36,height:36).background(tint.opacity(0.10),in:RoundedRectangle(cornerRadius:11))
                VStack(alignment:.leading,spacing:4){
                    HStack(spacing:8){
                        Text(page.title).symbol(14.5,.semibold).foregroundStyle(hover ? tint:.ink)
                        Text("\(count)").symbol(11.5,.semibold).foregroundStyle(tint)
                    }
                    Text(verbatim:headline).symbol(12.5,.regular).foregroundStyle(Color.quiet).lineLimit(1)
                }.frame(maxWidth:.infinity,alignment:.leading)
                Image(systemName:"chevron.right").symbol(11,.semibold).foregroundStyle(tint)
            }.padding(.horizontal,15).padding(.vertical,13).panel(13)
        }.buttonStyle(Press()).onHover{hover=$0}
    }
}
struct DiscoveryLinks:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    var body:some View {
        let personal=model.recommended
        let signals=issue.signals ?? []
        HStack(spacing:15){
            if let first=personal.first {
                LaunchTile(page:.recommended,count:personal.count,headline:first.article.displayTitle) {
                    model.navigate(.recommended,day:model.chosenDay)
                }
            }
            if let first=signals.first {
                LaunchTile(page:.trends,count:signals.count,headline:first.name) {
                    model.navigate(.trends,day:model.chosenDay)
                }
            }
        }
    }
}
struct Interests:View {
    @EnvironmentObject var model:Reader
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            HStack{
                Text("关注方向").symbol(15,.semibold).foregroundStyle(Color.ink)
                Spacer()
                Button("恢复默认"){model.change{$0.interests=nil}}.buttonStyle(Press()).foregroundStyle(Color.sea).symbol(12)
            }
            LazyVGrid(columns:[GridItem(.adaptive(minimum:113),spacing:9)],alignment:.leading,spacing:9) {
                ForEach(Personal.options,id:\.self){ interest in
                    let selected=model.interests.contains(interest)
                    Button {model.setInterest(interest)} label:{
                        HStack(spacing:5){
                            Image(systemName:selected ? "checkmark.circle.fill":"plus.circle").symbol(12)
                            Text(interest).symbol(13,.medium)
                        }.foregroundStyle(selected ? Color.sea:Color.quiet)
                            .frame(maxWidth:.infinity,minHeight:33)
                            .background(selected ? Color.pale:Color.wash,in:RoundedRectangle(cornerRadius:9))
                    }.buttonStyle(Press()).accessibilityAddTraits(selected ? .isSelected:[])
                }
            }
            Text("根据兴趣、收藏主题和已读记录在 Mac 上排序。修改后立即生效，不会把你的偏好发给模型。")
                .symbol(12.5,.regular).lineSpacing(3).foregroundStyle(Color.note).fixedSize(horizontal:false,vertical:true)
        }.padding(18).panel()
    }
}
struct SuggestedPage:View {
    @EnvironmentObject var model:Reader
    @ViewState private var choose=false
    var body:some View {
        let recommendations=model.recommended
        let visible=recommendations.filter{!model.onlyUnread || !model.reading.read.contains($0.id)}
        VStack(alignment:.leading,spacing:15){
            HStack {
                Button {choose.toggle()} label:{
                    HStack(spacing:7){
                        Image(systemName:"slider.horizontal.3")
                        Text(choose ? "收起偏好":"调整兴趣").symbol(13.5,.semibold)
                        Image(systemName:choose ? "chevron.up":"chevron.down").symbol(10)
                    }.foregroundStyle(Color.sea)
                }.buttonStyle(Press())
                if !choose { Text(model.interests.joined(separator:" · ")).lineLimit(1).symbol(12.5,.regular).foregroundStyle(Color.note).padding(.leading,8) }
                Spacer()
                Toggle("只看未读",isOn:$model.onlyUnread).toggleStyle(.switch).controlSize(.small)
                    .symbol(12.5,.regular).foregroundStyle(Color.quiet)
            }.frame(height:27)
            if choose {Interests()}
            if visible.isEmpty {
                NoItems(symbol:"scope",title:model.onlyUnread ? "已经读完本期推荐":"本期没有匹配的内容",note:"可以调整兴趣或浏览分类列表。").panel()
            }
            ForEach(visible){ suggestion in
                VStack(alignment:.leading,spacing:0){
                    HStack(spacing:6){
                        Image(systemName:"scope").symbol(12,.medium)
                        Text(suggestion.reason).symbol(12.5,.semibold).lineLimit(1)
                    }.foregroundStyle(Color.sea).padding(.horizontal,19).padding(.top,14)
                    NewsRow(article:suggestion.article)
                }.panel()
            }
        }
    }
}
struct SignalCard:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    let signal:Signal
    let position:Int
    var body:some View {
        let evidence=signal.refs.compactMap{id in issue.items.first{ $0.id==id }}
        VStack(alignment:.leading,spacing:13){
            HStack(spacing:12){
                Text(String(format:"%02d",position)).font(.system(size:13,weight:.bold,design:.rounded))
                    .foregroundStyle(Color.sea).frame(width:31,height:31).background(Color.sea.opacity(0.09),in:Circle())
                Text(verbatim:signal.name).symbol(18,.semibold).foregroundStyle(Color.ink)
            }
            Text(verbatim:signal.analysis).symbol(14.5,.regular).foregroundStyle(Color.quiet)
                .lineSpacing(6).fixedSize(horizontal:false,vertical:true).textSelection(.enabled)
            Divider().opacity(0.6)
            Text("关联材料 · \(evidence.count) 条").symbol(12,.semibold).foregroundStyle(Color.note)
            VStack(alignment:.leading,spacing:8) {
                ForEach(evidence){ item in
                    Button {model.previewArticle(item)} label:{
                        HStack(spacing:9){
                            Image(systemName:item.section.icon).symbol(12).frame(width:16).foregroundStyle(item.section.tint)
                            Text(verbatim:item.displayTitle).symbol(13.5,.medium).foregroundStyle(Color.sea).lineLimit(1)
                            Spacer(minLength:10)
                            Text(item.sourceTitle).symbol(11.5,.regular).foregroundStyle(Color.note).lineLimit(1)
                            Image(systemName:"chevron.right").symbol(10).foregroundStyle(Color.note)
                        }.frame(height:21)
                    }.buttonStyle(Press())
                }
            }
        }.padding(21).panel()
    }
}
struct TopicGraph:View {
    @EnvironmentObject var model:Reader
    let topics:[Topic]
    var body:some View {
        let maxCount=max(1,topics.map(\.count).max() ?? 0)
        VStack(alignment:.leading,spacing:16) {
            Text("本期高频主题").symbol(16.5,.semibold).foregroundStyle(Color.ink)
            ForEach(topics) { topic in
                Button{model.search(topic.name)} label:{
                    VStack(spacing:6){
                        HStack {
                            Text(topic.name).symbol(13,.medium).foregroundStyle(Color.ink)
                            Spacer()
                            Text("\(topic.count) 条").symbol(12,.regular).foregroundStyle(Color.note)
                            if let previous=topic.previous {
                                let difference=topic.count-previous
                                Text(difference>0 ? "+\(difference)":"\(difference)").symbol(11.5,.medium)
                                    .monospacedDigit().foregroundStyle(difference>0 ? Color.active:Color.note)
                                    .frame(minWidth:22,alignment:.trailing)
                            }
                        }
                        GeometryReader{geo in
                            Capsule().fill(Color.sea.opacity(0.08))
                                .overlay(alignment:.leading){
                                    Capsule().fill(Color.sea.opacity(0.80))
                                        .frame(width:geo.size.width*CGFloat(topic.count)/CGFloat(maxCount))
                                }
                        }.frame(height:5)
                    }
                }.buttonStyle(Press())
            }
            Text(topics.first?.previous == nil ? "按本期成功采集的条目计数，一条可有多个主题。下一期开始显示与上期的差值。":"右侧数字为相对上期的条目数变化。来源和样本变化也会影响结果。")
                .symbol(12,.regular).lineSpacing(3).foregroundStyle(Color.note).fixedSize(horizontal:false,vertical:true)
        }.padding(18).panel()
    }
}
struct SignalPage:View {
    let issue:Edition
    let width:CGFloat
    var body: some View {
        let signals=issue.signals ?? []
        let topics=issue.topics ?? []
        HStack(alignment:.top,spacing:18) {
            VStack(alignment:.leading,spacing:15) {
                if signals.isEmpty {
                    NoItems(symbol:"chart.line.uptrend.xyaxis",title:"本期暂无综合观察",note:"材料不足或分析未完成时，保留本机主题统计。").panel()
                }
                ForEach(Array(signals.enumerated()),id:\.offset){ j,s in
                    SignalCard(issue:issue,signal:s,position:j+1)
                }
                if width<805 && !topics.isEmpty {TopicGraph(topics:topics)}
            }.frame(maxWidth:.infinity)
            if width>=805 && !topics.isEmpty {TopicGraph(topics:topics).frame(width:min(width*0.30,305))}
        }
    }
}
struct Explanation:View {
    let item:Article
    let insight:Insight
    var body:some View {
        let paper=item.kind == "paper"
        VStack(alignment:.leading,spacing:13){
            point(paper ? "研究问题与新意":"适用场景",insight.angle,"lightbulb")
            Divider().opacity(0.6)
            point(paper ? "研究方法":"技术栈",insight.method,paper ? "doc.text":"curlybraces")
            Divider().opacity(0.6)
            point(paper ? "复现建议":"可借鉴的设计",insight.practice,"checklist")
        }.padding(17).background(item.section.tint.opacity(0.065),in:RoundedRectangle(cornerRadius:13))
    }
    func point(_ name:String,_ text:String,_ icon:String)->some View {
        HStack(alignment:.top,spacing:12){
            Image(systemName:icon).symbol(14.5).frame(width:18).foregroundStyle(item.section.tint)
            VStack(alignment:.leading,spacing:4) {
                Text(name).symbol(12.5,.semibold).foregroundStyle(item.section.tint)
                Text(verbatim:text).symbol(14,.regular).foregroundStyle(Color.ink).lineSpacing(4).fixedSize(horizontal:false,vertical:true)
            }
        }
    }
}
