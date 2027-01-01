import SwiftUI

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
            NewsList(items:visible.map(\.article),suggestions:visible)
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
                    Button {model.previewArticle(item,among:evidence)} label:{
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
