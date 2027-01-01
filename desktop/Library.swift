import Foundation

enum SectionID: String, CaseIterable, Identifiable {
    case today, picks, saved, history, news, paper, code, tools, recommended, trends, preferences
    var id: String { rawValue }
    var title: String {
        switch self {
        case .today: "今日简报"
        case .picks: "AI 选读"
        case .saved: "我的收藏"
        case .history: "往期简报"
        case .news: "AI 动态"
        case .paper: "前沿论文"
        case .code: "开源项目"
        case .tools: "新工具"
        case .recommended: "为你推荐"
        case .trends: "趋势观察"
        case .preferences: "设置"
        }
    }
    var icon: String {
        switch self {
        case .today: "sun.horizon"
        case .picks: "sparkles"
        case .saved: "bookmark"
        case .history: "calendar"
        case .news: "newspaper"
        case .paper: "doc.text"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .tools: "square.grid.2x2"
        case .recommended: "scope"
        case .trends: "chart.line.uptrend.xyaxis"
        case .preferences: "gearshape"
        }
    }
}

struct Article: Codable, Identifiable, Hashable {
    var id, title, kind, url, source, stamp: String
    var tags: [String]
    var headline, brief, summary, lang, ref: String?
    var votes, stars: Int?
    var ai: Bool?
    var origin,abstract:String?
    var insight:Insight?
    var displayTitle: String { headline ?? title }
    var body: String { brief ?? summary ?? "" }
    var section: SectionID { SectionID(rawValue:kind) ?? .news }
    var sourceTitle: String {
        ["news":"IT之家","gh":"GitHub","hf":"Hugging Face Papers","hug":"Hugging Face",
         "deeplearn":"Google DeepMind","openai":"OpenAI","tools":"Product Hunt"][source] ?? source
    }
    var link: URL? {
        guard let valid = URL(string:url), valid.scheme?.lowercased()=="https",
              let domain = valid.host, !domain.isEmpty, valid.user == nil, valid.password == nil else {return nil}
        return valid
    }
    var searchText: String {
        var fields = [title, displayTitle, body, summary ?? "", lang ?? "", ref ?? "", sourceTitle, section.title, stamp.prefix(10).description]
        fields += tags
        if let info=insight {fields += [info.angle,info.method,info.practice]}
        return fields.joined(separator:" ")
    }
    var shortTime: String { String(stamp.dropFirst(5).prefix(11)).replacingOccurrences(of:"T",with:"  ").replacingOccurrences(of:"-",with:"/") }
}
struct Source: Codable, Identifiable {
    var key, name, url: String
    var ok: Bool
    var time: String?
    var count: Int
    var id: String { key }
}
struct Edition: Codable, Identifiable {
    var day, stamp: String
    var sources: [Source]
    var items: [Article]
    var lead, api: String?
    var picks: [String]?
    var signals:[Signal]?
    var topics:[Topic]?
    var analysis:Report?
    var coverage:Coverage?
    var id: String { day }
    var front: Article? { items.first{ $0.id == lead } ?? items.first }
    var selected: [Article] { (picks ?? []).compactMap { key in items.first { $0.id == key } } }
    var dateTitle: String {
        guard let date = DateFormatter.issue.date(from:day) else { return day }
        return DateFormatter.longDay.string(from:date)
    }
    var time: String { String(stamp.dropFirst(11).prefix(5)) }
    var localToday: Bool { day == DateFormatter.issue.string(from:Date()) }
    var count: Int { sources.filter(\.ok).count }
    var status: String {
        switch api {
        case "partial": "部分分析已保存，后续请求已停止"
        case "budget": "已到本机用量保护线，后续请求已停止"
        case "unapproved": "未启用分批分析"
        case "ok": analysis == nil ? "已生成 \(selected.count) 条中文导读" : "精选 \(selected.count) 条资讯，归纳 \(signals?.count ?? 0) 条趋势"
        case "skipped": "本期请求未完成，已保留本地版"
        case "paused": "本期已暂停中文导读"
        case "reserved": "本日已记录请求，不重复调用"
        case "late": "临近 UTC 换日，已跳过本次请求"
        case "large": "资料超出长度限制，已跳过"
        case "empty": "本次没有合适的导读素材"
        default: "本期使用本地整理"
        }
    }
    func category(_ category: SectionID) -> [Article] {
        let content = items.filter { $0.kind == category.rawValue }
        switch category {
        case .code: return content.sorted{ ($0.stars ?? 0) > ($1.stars ?? 0) }
        case .paper: return content.sorted{ ($0.votes ?? 0) > ($1.votes ?? 0) }
        default: return content
        }
    }
    var mixed: [Article] {
        var featured = selected
        if featured.isEmpty, let front { featured = [front] }
        let pinned = Set(featured.map(\.id))
        let buckets: [[Article]] = [SectionID.news, .paper, .tools, .code].map {
            category($0).filter{!pinned.contains($0.id)}
        }
        for i in 0..<(buckets.map(\.count).max() ?? 0) {
            for group in buckets where i < group.count { featured.append(group[i]) }
        }
        return featured
    }
}
extension DateFormatter {
    static let issue = { let f=DateFormatter(); f.locale=Locale(identifier:"en_US_POSIX"); f.dateFormat="yyyy-MM-dd"; return f }()
    static let longDay = { let f=DateFormatter(); f.locale=Locale(identifier:"zh_CN"); f.dateFormat="yyyy 年 M 月 d 日   EEEE"; return f }()
}
struct Library: Codable {
    var issues: [Edition]
    static func read(_ url: URL) throws -> Library {
        try JSONDecoder().decode(Library.self, from:Data(contentsOf:url))
    }
    func matching(_ query:String, saved:[Article]) -> [Article] {
        let terms = query.split(whereSeparator: { $0.isWhitespace })
        var seen = Set<String>()
        return (issues.flatMap(\.items) + saved).filter { item in
            guard !seen.contains(item.id) else { return false }
            let text = item.searchText
            guard terms.allSatisfy({ text.localizedStandardContains(String($0)) }) else { return false }
            return seen.insert(item.id).inserted
        }
    }
}
struct Reading: Codable {
    var saved = [Article]()
    var read = [String]()
    var interests:[String]?
    func saved(_ a:Article) -> Bool { saved.contains { $0.id == a.id } }
    mutating func toggle(_ a:Article) {
        if saved(a) { saved.removeAll { $0.id == a.id } }
        else { saved.insert(a,at:0) }
    }
    mutating func mark(_ a: Article, read value:Bool) {
        read.removeAll { $0 == a.id }
        if value { read.append(a.id) }
        if read.count > 5000 { read.removeFirst(read.count - 5000) }
    }
    static func load(_ file:URL) throws -> Reading {
        guard FileManager.default.fileExists(atPath:file.path) else { return Reading() }
        return try JSONDecoder().decode(Reading.self, from:Data(contentsOf:file))
    }
    func write(_ file:URL) throws {
        try JSONEncoder().encode(self).write(to:file,options:.atomic)
        try FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:file.path)
    }
}
struct Locations {
    let base:URL
    static let shared = Locations(base:FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/MorningLine"))
    var folder:URL { base.appendingPathComponent("data") }
    var history:URL { folder.appendingPathComponent("history.json") }
    var reading:URL { folder.appendingPathComponent("reading.json") }
    var reminder:URL { folder.appendingPathComponent("notify.on") }
    var flag:URL { folder.appendingPathComponent("enabled") }
    var approval:URL { folder.appendingPathComponent("analysis-mode") }
    var researchApproved:Bool {
        (try? String(contentsOf:approval,encoding:.utf8).trimmingCharacters(in:.whitespacesAndNewlines)) == "shared-mini-v1"
    }
    var paused:URL { folder.appendingPathComponent("digest.paused") }
    var notificationLog:URL { folder.appendingPathComponent("last-notification") }
    var schedule:URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/晨线更新.app") }
    var keys:URL { base.appendingPathComponent("晨线设置.app") }
    func has(_ file:URL)->Bool { FileManager.default.fileExists(atPath:file.path) }
    func set(_ flag:URL,_ value:Bool) throws {
        if value { try Data("1".utf8).write(to:flag,options:.atomic) }
        else if has(flag) { try FileManager.default.removeItem(at:flag) }
    }
}
