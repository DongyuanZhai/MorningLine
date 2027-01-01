import Foundation

struct Insight:Codable,Hashable {
    var angle,method,practice:String
}
struct Signal:Codable,Identifiable {
    var name,analysis:String
    var refs:[String]
    var id:String {name+refs.joined()}
}
struct Topic:Codable,Identifiable {
    var name:String
    var count:Int
    var previous:Int?
    var id:String {name}
}
struct Coverage:Codable {
    var english,chinese,papers,projects:Int
    var text:String { "英文资讯已配中文摘要 \(chinese)/\(english)   ·   论文解读 \(papers) 篇   ·   项目分析 \(projects) 个" }
}
struct Report:Codable {
    var attempts,successful,planned,tokens:Int
    var completeUsage:Bool
    var label:String {
        let amount=(completeUsage ? "" : "已知 ")+tokens.formatted()+" tokens"
        return "本期 \(attempts) 次请求，\(successful) 次完成   ·   "+amount
    }
}
struct Suggestion:Identifiable {
    let article:Article
    let reason:String
    var id:String { article.id }
}
struct Personal {
    static let defaults = ["AI 编程","智能体","开源工具","论文复现"]
    static let options = defaults+["模型训练","多模态","端侧 AI","机器人","行业动态"]
    static func match(_ a:Article,interests:[String])->[String] {
        let text=([a.title,a.headline ?? "",a.summary ?? "",a.brief ?? ""]+a.tags).joined(separator:" ").lowercased()
        func has(_ words:[String])->Bool {words.contains{text.contains($0)}}
        return interests.filter { name in
            switch name {
            case "AI 编程":return has(["codex","coding","编程","编写代码","开发工具","软件开发","代码","开发者","codebase","programming","开发环境","调试","debug","ide 插件"])
            case "智能体":return has(["agent","代理","智能体","助手","mcp","gui","工作流","自动化"])
            case "开源工具":return a.kind=="code" || has(["open source","open-source","开源","github"])
            case "论文复现":return a.kind=="paper"
            case "模型训练":return has(["训练","蒸馏","大模型","quantiz","training","fine-tun","微调","量化","预训练"])
            case "多模态":return has(["视觉","音频","视频","语音","图像","多模态","speech","vision","audio","video","image"])
            case "端侧 AI":return has(["on-device","本地运行","端侧","手机","硬件","mlx","gguf","laptop","locally"])
            case "机器人":return has(["机器人","机械臂","具身","robot","仿真"])
            case "行业动态":return a.kind=="news"
            default:return false
            }
        }
    }
    static func recommendations(_ edition:Edition,reading:Reading)->[Suggestion] {
        let interests=reading.interests ?? defaults
        let read=Set(reading.read)
        let saved=Set(reading.saved.map(\.id))
        let bookmarks=Set(reading.saved.prefix(100).flatMap(\.tags))
        let valid=Set(edition.sources.filter(\.ok).map(\.key))
        var scored:[(index:Int,points:Int,suggestion:Suggestion)]=[]
        for (index,a) in edition.items.enumerated() {
            let matches=match(a,interests:interests)
            let affinity=a.tags.first(where:bookmarks.contains)
            guard !matches.isEmpty || affinity != nil else {continue}
            var reasons=Array(matches.prefix(2))
            if let affinity, !reasons.contains(affinity) {reasons.append("与收藏同主题 · "+affinity)}
            let points=matches.count*5 + (affinity != nil ? 3:0) + (a.insight != nil ? 2:0)
                + (valid.contains(a.source) ? 4:0) - (read.contains(a.id) ? 3:0) - (saved.contains(a.id) ? 4:0)
            let suggestion=Suggestion(article:a,reason:reasons.joined(separator:"  /  "))
            scored.append((index,points,suggestion))
        }
        scored.sort{l,r in l.points == r.points ? l.index<r.index:l.points>r.points}
        var picks=[Suggestion]()
        var counts=[String:Int]()
        // Reserve space for different formats, then fill any remaining slots by score.
        for maxPerCategory in [2,8] {
            for candidate in scored where picks.count<8 {
                let item=candidate.suggestion
                let key=item.article.kind
                if counts[key,default:0]>=maxPerCategory || picks.contains(where:{$0.id==item.id}) {continue}
                picks.append(item)
                counts[key,default:0]+=1
            }
        }
        return picks
    }
}
