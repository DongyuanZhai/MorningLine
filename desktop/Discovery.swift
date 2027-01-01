import Foundation

struct Insight:Codable,Hashable {
    var angle,method,practice:String
}
struct Signal:Codable,Identifiable {
    var name,analysis:String
    var refs:[String]
    var id:String {name+refs.joined()}

    // A topic label is useful even if the Chinese commentary has no translation.
    func topicLabel(in issue:Edition)->String {
        let related=refs.compactMap { key in issue.items.first{$0.id == key} }
        var counts=[String:Int]()
        for article in related {
            for tag in Set(article.tags) {counts[tag,default:0]+=1}
        }
        let ordered=counts.keys.sorted{
            counts[$0] == counts[$1] ? $0 < $1:counts[$0,default:0] > counts[$1,default:0]
        }
        let labels=ordered.map(ReaderLanguage.en.label).filter{!$0.hasHan}
        let title=labels.prefix(2).joined(separator:" · ")
        return title.isEmpty ? ReaderLanguage.en.count(related.count,"related article"):title
    }
}
struct Topic:Codable,Identifiable {
    var name:String
    var count:Int
    var previous:Int?
    var id:String {name}
}
struct Coverage:Codable {
    var english,chinese,papers,projects:Int
    func text(_ ui:ReaderLanguage)->String { ui("英文资讯已配中文摘要 \(chinese)/\(english)   ·   论文解读 \(papers) 篇   ·   项目分析 \(projects) 个","Chinese summaries \(chinese)/\(english)   ·   Papers \(papers)   ·   Projects \(projects)") }
}
struct Report:Codable {
    var attempts,successful,planned,tokens:Int
    var completeUsage:Bool
    func label(_ ui:ReaderLanguage)->String {
        let amount=(completeUsage ? "" : ui("已知 ","at least "))+tokens.formatted()+" tokens"
        return ui("本期 \(attempts) 次请求，\(successful) 次完成   ·   ","\(successful) of \(ui.count(attempts,"request")) completed   ·   ")+amount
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
    static func recommendations(_ edition:Edition,reading:Reading,ui:ReaderLanguage = .zh)->[Suggestion] {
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
            var reasons=[String]()
            if !matches.isEmpty {
                let topics=matches.prefix(2).map(ui.label)
                reasons.append(ui("因为你关注"+topics.map{"「"+$0+"」"}.joined(separator:"和"),
                                  "You follow "+topics.joined(separator:" and ")))
            }
            if let affinity, !matches.prefix(2).contains(affinity) {
                reasons.append(ui("与你收藏的「"+affinity+"」相关","Related to your saved articles on "+ui.label(affinity)))
            }
            let points=matches.count*5 + (affinity != nil ? 3:0) + (a.insight != nil ? 2:0)
                + (valid.contains(a.source) ? 4:0) - (read.contains(a.id) ? 3:0) - (saved.contains(a.id) ? 4:0)
            let suggestion=Suggestion(article:a,reason:reasons.joined(separator:ui("，"," · ")))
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

// Use the same source and tag rules as briefing.topics, even for tags outside
// an earlier edition's top eight. Missing editions never contribute a zero.
struct TopicDay: Identifiable {
    let id: String
    let matches: [Article]?
    var count: Int? { matches?.count }
    var label: String { String(id.suffix(5)).replacingOccurrences(of:"-",with:"/") }
}

extension Edition {
    var freshItems: [Article] {
        let keys = Set(sources.filter(\.ok).map(\.key))
        return items.filter { keys.contains($0.source) }
    }

    var rankedTopics: [Topic] {
        if let topics, !topics.isEmpty { return topics }
        var totals = [String:Int]()
        for article in freshItems {
            for tag in Set(article.tags) { totals[tag,default:0] += 1 }
        }
        return totals.map { Topic(name:$0.key,count:$0.value) }.sorted {
            $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count
        }.prefix(8).map { $0 }
    }

    func readCount(_ reading:Reading) -> Int {
        let ids = Set(reading.read)
        return items.filter { ids.contains($0.id) }.count
    }
}

extension Library {
    func week(ending day:String, topic:String) -> [TopicDay] {
        let format = DateFormatter.issue
        guard let end = format.date(from:day) else { return [] }
        var calendar = Calendar(identifier:.gregorian)
        calendar.timeZone = format.timeZone
        return (-6...0).compactMap { offset in
            guard let date = calendar.date(byAdding:.day,value:offset,to:end) else { return nil }
            let id = format.string(from:date)
            guard let edition = issues.first(where:{$0.day == id}), edition.count > 0 else {
                return TopicDay(id:id,matches:nil)
            }
            return TopicDay(id:id,matches:edition.freshItems.filter { $0.tags.contains(topic) })
        }
    }
}
