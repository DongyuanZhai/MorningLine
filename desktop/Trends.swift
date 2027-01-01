import SwiftUI

struct WeeklyChart:View {
    @EnvironmentObject var model:Reader
    let days:[TopicDay]
    let name:String
    @Binding var selection:String?
    var interactive=true
    @Environment(\.accessibilityReduceMotion) var reduced

    private var current:TopicDay? { days.first{$0.id==selection} ?? days.last }
    private var sampleSize:Int { days.filter{$0.count != nil}.count }

    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            HStack(alignment:.firstTextBaseline,spacing:9) {
                Text(model.ui.label(name)).symbol(17,.semibold).foregroundStyle(Color.ink).lineLimit(1)
                Text(model.ui("近 7 天","7 days")).symbol(12,.medium).foregroundStyle(Color.note)
                Spacer(minLength:0)
                if let point=current, let value=point.count {
                    Text(point.label).symbol(12).foregroundStyle(Color.note)
                    Text(model.ui("\(value) 条","\(model.ui.count(value,"item"))")).symbol(16,.semibold).monospacedDigit().foregroundStyle(Color.sea)
                }
            }
            GeometryReader { geo in
                let w=geo.size.width/CGFloat(max(1,days.count))
                let h=geo.size.height-32
                let peak=CGFloat(max(1,days.compactMap(\.count).max() ?? 0))
                ZStack(alignment:.topLeading) {
                    Canvas { ctx, size in
                        for i in 0...3 {
                            var grid=Path()
                            let y=24+(h-24)*CGFloat(i)/3
                            grid.move(to:.init(x:3,y:y));grid.addLine(to:.init(x:size.width-3,y:y))
                            ctx.stroke(grid,with:.color(Color.rule),style:StrokeStyle(lineWidth:0.8,dash:[3,4]))
                        }
                        var last:CGPoint?
                        for (i,day) in days.enumerated() {
                            guard let v=day.count else {last=nil;continue}
                            let next=CGPoint(x:(CGFloat(i)+0.5)*w,y:h-(h-24)*CGFloat(v)/peak)
                            if let start=last {
                                var path=Path()
                                path.move(to:start);path.addLine(to:next)
                                var fill=path
                                fill.addLine(to:.init(x:next.x,y:h));fill.addLine(to:.init(x:start.x,y:h))
                                fill.closeSubpath()
                                ctx.fill(fill,with:.linearGradient(Gradient(colors:[Color.sea.opacity(0.17),Color.sea.opacity(0.01)]),
                                                                  startPoint:.init(x:0,y:22),endPoint:.init(x:0,y:h)))
                                ctx.stroke(path,with:.color(.sea),style:StrokeStyle(lineWidth:2.3,lineCap:.round))
                            }
                            last=next
                        }
                    }.accessibilityHidden(true)
                    HStack(spacing:0) {
                        ForEach(days){ day in
                            let focus=day.id==current?.id
                            let y=h-(h-24)*CGFloat(day.count ?? 0)/peak
                            Button{selection=day.id} label:{
                                ZStack(alignment:.top) {
                                    if let value=day.count {
                                        Text(String(value)).symbol(11.5,.semibold)
                                            .foregroundStyle(focus ? Color.sea:Color.quiet).offset(y:y-21)
                                        Circle().fill(focus ? Color.sea:Color.tile)
                                            .overlay(Circle().stroke(Color.sea,lineWidth:1.8))
                                            .frame(width:7,height:7).offset(y:y-3.5)
                                    } else {
                                        Text("–").symbol(13).foregroundStyle(Color.note).offset(y:h-11)
                                    }
                                    Text(day.label).symbol(11,focus ? .semibold:.regular).monospacedDigit()
                                        .foregroundStyle(focus ? Color.sea:Color.note).offset(y:h+11)
                                }.frame(width:w,height:h+32,alignment:.top)
                                    .background(focus ? Color.sea.opacity(0.055):Color.clear,in:RoundedRectangle(cornerRadius:9))
                            }.buttonStyle(Press()).disabled(day.count==nil || !interactive)
                                .accessibilityLabel(day.id+" "+(day.count.map{model.ui("\($0) 条","\(model.ui.count($0,"item"))")} ?? model.ui("没有记录","No data")))
                                .accessibilityAddTraits(focus ? .isSelected:[])
                        }
                    }
                }
            }.frame(height:interactive ? 152:110)
            Text(sampleSize < days.count ? model.ui("已收录 \(sampleSize) 天，短横线表示当天没有采集记录。","Data for \(model.ui.count(sampleSize,"day")). A dash marks missing data.") : model.ui("仅统计成功更新的来源，同一篇文章可属于多个主题。","Counts include refreshed feeds only. One article may match several topics."))
                .symbol(12,.regular).foregroundStyle(Color.note).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
        }.padding(18).animation(reduced ? nil:.easeInOut(duration:0.16),value:selection)
    }
}

struct TopicGraph:View {
    @EnvironmentObject var model:Reader
    let topics:[Topic]
    let active:String
    let pick:(String)->Void
    var body:some View {
        let peak=CGFloat(max(1,topics.map(\.count).max() ?? 0))
        VStack(alignment:.leading,spacing:3) {
            Text(model.ui("本期高频主题","Top topics")).symbol(16.5,.semibold).foregroundStyle(Color.ink)
                .padding(.horizontal,9).padding(.bottom,8)
            ForEach(topics) { topic in
                let selected=active==topic.name
                Button{pick(topic.name)} label:{
                    VStack(spacing:7) {
                        HStack(spacing:8) {
                            Text(model.ui.label(topic.name)).symbol(13,selected ? .semibold:.medium)
                                .foregroundStyle(selected ? Color.sea:Color.ink)
                            Spacer(minLength:0)
                            Text(model.ui("\(topic.count) 条","\(topic.count)")).symbol(12,.regular).foregroundStyle(Color.quiet)
                            if let previous=topic.previous {
                                let difference=topic.count-previous
                                Text(difference>0 ? "+\(difference)":"\(difference)").symbol(11.5,.medium)
                                    .monospacedDigit().foregroundStyle(difference>0 ? Color.active:Color.note)
                                    .frame(minWidth:21,alignment:.trailing)
                            }
                        }
                        GeometryReader{geo in
                            Capsule().fill(Color.sea.opacity(0.08)).overlay(alignment:.leading){
                                Capsule().fill(Color.sea.opacity(selected ? 0.94:0.42))
                                    .frame(width:geo.size.width*CGFloat(topic.count)/peak)
                            }
                        }.frame(height:4)
                    }.padding(9).background(selected ? Color.sea.opacity(0.075):.clear,in:RoundedRectangle(cornerRadius:9))
                }.buttonStyle(Press()).accessibilityAddTraits(selected ? .isSelected:[])
            }
            Text(topics.first?.previous == nil ? model.ui("选择主题查看相关文章。","Select a topic to see its articles."):model.ui("数字显示与上期相比的条目变化。","Changes are relative to the previous edition."))
                .symbol(12,.regular).lineSpacing(3).foregroundStyle(Color.note).padding(9)
        }.padding(10).padding(.top,7).panel()
    }
}

struct SignalPage:View {
    @EnvironmentObject var model:Reader
    let issue:Edition
    let width:CGFloat
    @ViewState private var filter:String?
    @ViewState private var selectedDay:String?
    private func select(_ tag:String) {
        filter=tag
        selectedDay=nil
    }
    var body:some View {
        let signals=issue.signals ?? []
        let topics=issue.rankedTopics
        let name=filter ?? topics.first?.name
        let days=name.map{model.library.week(ending:issue.day,topic:$0)} ?? []
        let point=days.first{$0.id==selectedDay} ?? days.last
        let wide=width>=800
        HStack(alignment:.top,spacing:18) {
            VStack(alignment:.leading,spacing:16) {
                if let name {
                    if !wide {
                        ScrollView(.horizontal,showsIndicators:false) {
                            HStack(spacing:8) {
                                ForEach(topics) { topic in
                                    Button{select(topic.name)} label:{
                                        HStack(spacing:5) {
                                            Text(model.ui.label(topic.name)).symbol(12.5,.medium)
                                            Text("\(topic.count)").symbol(11.5)
                                            if let old=topic.previous {
                                                let diff=topic.count-old
                                                Text(diff>0 ? "+\(diff)":"\(diff)").symbol(11.5)
                                            }
                                        }.padding(.horizontal,12).padding(.vertical,7)
                                            .foregroundStyle(topic.name==name ? Color.sea:Color.quiet)
                                            .background(topic.name==name ? Color.pale:Color.tile,in:Capsule())
                                    }.buttonStyle(Press())
                                }
                            }
                        }
                    }
                    WeeklyChart(days:days,name:name,selection:$selectedDay).panel()
                }
                if filter != nil || selectedDay != nil {
                    let entries=point?.matches ?? []
                    HStack {
                        Text((point?.label ?? "")+" · "+model.ui.label(name ?? "")+model.ui(" · \(entries.count) 条"," · \(model.ui.count(entries.count,"item"))")).symbol(16,.semibold).foregroundStyle(Color.ink)
                        Spacer()
                        ActionButton(title:model.ui("返回趋势观察","Back to trends"),icon:"arrow.uturn.backward") {filter=nil;selectedDay=nil}
                    }
                    NewsList(items:entries,pool:entries)
                    if entries.isEmpty {
                        NoItems(symbol:"tray",title:model.ui("当日没有这个主题的文章","No articles for this day"),note:model.ui("可以切换日期或选择其他主题。","Choose a different date or topic.")).panel()
                    }
                } else {
                    if signals.isEmpty {
                        NoItems(symbol:"chart.line.uptrend.xyaxis",title:model.ui("本期暂无综合观察","No trend notes this time"),note:model.ui("材料不足或分析未完成时，保留本机主题统计。","Local topic counts are available even when analysis is incomplete.")).panel()
                    }
                    ForEach(Array(signals.enumerated()),id:\.offset){ j,s in
                        SignalCard(issue:issue,signal:s,position:j+1).id(s.id)
                    }
                }
            }.frame(maxWidth:.infinity)
            if wide, let name {
                TopicGraph(topics:topics,active:name,pick:select).frame(width:min(width*0.31,312))
            }
        }
    }
}
