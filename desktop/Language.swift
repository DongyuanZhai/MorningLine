import Foundation

enum ReaderLanguage:String,CaseIterable,Identifiable {
    case zh = "zh-Hans", en = "en"
    var id:String { rawValue }
    var name:String { self == .zh ? "简体中文":"English" }
    var other:Self { self == .zh ? .en:.zh }
    static let preference = "morning.language"
    static func load(from prefs:UserDefaults?)->Self {
        Self(rawValue:prefs?.string(forKey:preference) ?? "") ?? .zh
    }
    func callAsFunction(_ chinese:String,_ english:String)->String {
        self == .zh ? chinese:english
    }
    func count(_ n:Int,_ noun:String)->String { "\(n) "+noun+(n==1 ? "":"s") }

    // The collector's tag names are stable identifiers. Translate only their presentation.
    private static let names = [
        "AI 编程":"AI coding","智能体":"Agents","开源工具":"Open source","论文复现":"Replication",
        "模型训练":"Training","多模态":"Multimodal","端侧 AI":"On-device AI","机器人":"Robotics",
        "行业动态":"Industry","开发工具":"Developer tools","视频生成":"Video generation","视觉":"Vision",
        "语音":"Speech","基准评测":"Benchmarks","推理":"Reasoning","隐私":"Privacy","硬件":"Hardware",
        "开源模型":"Open models","研究":"Research","大模型":"LLMs","IT之家":"IT Home",
        "模型实验室":"Model Lab","研究手记":"Research Notes","开源周刊":"Open Weekly",
        "工具箱":"Toolbox","设计观察":"Design Review"
    ]
    func label(_ key:String)->String { self == .en ? Self.names[key] ?? key:key }

    func schedule(_ status:String)->String {
        guard self == .en else {return status}
        switch status {
        case "正在检查":return "Checking schedule…"
        case "每天 08:15 自动更新已启用":return "Scheduled daily at 08:15"
        case "自动更新未启用":return "Automatic updates are off"
        case "未找到更新组件","未找到定时更新工具":return "Update helper unavailable"
        default:return status.contains("登录项") ? "Allow MorningLine in Login Items & Extensions.":status
        }
    }
}

extension String {
    var hasHan:Bool { unicodeScalars.contains{(0x3400...0x9fff).contains($0.value)} }
}

// Keep source text separate from editorial notes. Never write translations into the library.
struct StoryCopy {
    let title:String
    let text:String
    let alternateTitle:String?
    let alternateText:String?
    let secondaryIsSource:Bool
    let translated:Bool

    init(_ item:Article,language:ReaderLanguage,translations:[String:String]=[:],detail:Bool=false) {
        func present(_ text:String?)->String? {
            guard let text,!text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else {return nil}
            return text
        }
        let sourceTitle=item.title
        let sourceText=(detail ? present(item.abstract):nil) ?? present(item.summary) ?? present(item.abstract) ?? ""
        let noteTitle=present(item.headline)
        let noteText=present(item.brief)
        let zhTitle=noteTitle ?? (sourceTitle.hasHan ? sourceTitle:translations[sourceTitle])
        let zhText=noteText ?? (sourceText.hasHan ? sourceText:translations[sourceText])
        let enTitle=sourceTitle.hasHan ? translations[sourceTitle]:sourceTitle
        let enText=sourceText.hasHan ? translations[sourceText]:present(sourceText) ?? noteText.flatMap{translations[$0]}
        let zh=language == .zh
        let primaryTitle=(zh ? zhTitle:enTitle) ?? sourceTitle
        let primaryText=(zh ? zhText:enText) ?? present(sourceText) ?? noteText ?? ""
        let otherTitle=zh ? (enTitle ?? sourceTitle):zhTitle
        let otherText=zh ? (enText ?? sourceText):zhText
        title=primaryTitle
        text=primaryText
        alternateTitle=otherTitle != primaryTitle ? present(otherTitle):nil
        alternateText=otherText != primaryText ? present(otherText):nil
        secondaryIsSource=alternateText != nil ? alternateText == sourceText:alternateTitle == sourceTitle
        translated = [primaryTitle,primaryText,alternateTitle,alternateText].compactMap{$0}.contains {
            $0 != sourceTitle && $0 != sourceText && $0 != noteTitle && $0 != noteText
        }
    }
    var hasAlternate:Bool { alternateTitle != nil || alternateText != nil }
}

// Translate public text only. Never include a search query, reading history or interests.
struct TranslationPlan:Equatable {
    private var english=[String]()
    private var chinese=[String]()
    private var seen=Set<String>()
    var isEmpty:Bool { english.isEmpty && chinese.isEmpty }
    func strings(for language:ReaderLanguage)->[String] {language == .zh ? chinese:english}
    mutating func add(_ value:String?,target:ReaderLanguage) {
        guard let text=value,!text.isEmpty,text.count<=2400,text.hasHan == (target == .en),
              seen.count<160,seen.insert(text).inserted else {return}
        if target == .en {english.append(text)} else {chinese.append(text)}
    }
    mutating func include(_ article:Article,language:ReaderLanguage,compare:Bool=false,detail:Bool=false) {
        let text=[detail ? article.abstract:nil,article.summary,article.abstract].compactMap{$0}.first{!$0.isEmpty}
        if language == .en || compare {
            add(article.title,target:.en)
            add(text ?? article.brief,target:.en)
        }
        if language == .zh || compare {
            if article.headline == nil && article.kind != "code" {add(article.title,target:.zh)}
            if article.brief == nil {add(text,target:.zh)}
        }
        if detail && language == .en, let note=article.insight {
            for field in [note.angle,note.method,note.practice] {add(field,target:.en)}
        }
    }
}
