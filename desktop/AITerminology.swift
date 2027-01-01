import Foundation

/// Correct only known mistranslations, after macOS has translated the full sentence.
/// Neither the source nor an existing editorial brief goes through the substitutions.
enum AITerminology {
    private struct Rule {
        let source, mistranslation: NSRegularExpression
        let context, exclusion: NSRegularExpression?
        let preferred: String

        init(_ source:String, _ mistranslation:String, _ preferred:String,
             context:String?=nil, unless exclusion:String?=nil) {
            // All patterns are constants in the two tables below.
            self.source = pattern(source)
            self.mistranslation = pattern(mistranslation)
            self.preferred = preferred
            self.context = context.map(pattern)
            self.exclusion = exclusion.map(pattern)
        }

        func apply(to text:String, original:String) -> String {
            let range = NSRange(original.startIndex..., in:original)
            func matches(_ regex:NSRegularExpression) -> Bool {
                regex.firstMatch(in:original, range:range) != nil
            }
            guard matches(source), context.map(matches) != false, exclusion.map(matches) != true else {return text}
            let result = mistranslation.stringByReplacingMatches(in:text, range:NSRange(text.startIndex..., in:text),
                                                                withTemplate:preferred)
            if text.first?.isUppercase == true, result.first?.isLowercase == true {
                return result.prefix(1).uppercased() + result.dropFirst()
            }
            return result
        }
    }

    private static func pattern(_ value:String) -> NSRegularExpression {
        try! NSRegularExpression(pattern:value, options:.caseInsensitive)
    }

    private static let ml = #"\b(?:AI|LLMs?|NLP|GPT|language models?|neural|transformers?|train(?:ed|ing)?|fine[- ]tun\w*|inference|quantiz\w*|model weights|benchmarks?|tokens?|context window|embeddings?|diffusion|decoding|attention|MoE|RAG|coding agents?)\b"#
    private static let hardware = #"\b(?:phones?|smartphones?|cameras?|cars?|vehicles?|printers?|(?:laptop|device|hardware|car) models?|model (?:numbers?|names?|ids?)|serial numbers?|fashion|toy|scale model|(?:power|electrical|voltage) transformers?)\b"#

    private static let chinese = [
        // Check for ML context before interpreting model numbers, physical weights or degrees.
        Rule(#"\bmodels?\b"#, "型号", "模型",
             context:ml + #"|\b(?:uses?|requires?) [^.!?]{0,20}less (?:GPU )?memory\b"#, unless:hardware),
        Rule(#"\buses? [^.!?]{0,20}less memory\b"#, "模型的内存(?=减少|降低)", "模型的内存占用", unless:hardware),
        Rule(#"\bLLMs?\b"#, "法学硕士", "大语言模型",
             context:#"\b(?:AI|prompts?|inference|training|learning|models?|tokens?|fine[- ]tuning)\b"#,
             unless:#"\b(?:law|legal|university|degree|graduate|student|lawyer)\b"#),
        Rule(#"\blarge language models?\b"#, "大型语言模型", "大语言模型"),
        Rule(#"\bsmall language models?\b"#, "小语言模型", "小型语言模型"),
        Rule(#"\b(?:model|neural network|pretrained) weights\b"#, "(模型|神经网络)(的)?(?:重量|砝码|重物)", "$1$2权重", unless:hardware),
        Rule(#"\bopen[- ]weights?\b"#, "开放重量", "开放权重", context:ml),
        Rule(#"\btokens?\b"#, "代币|令牌", "词元",
             context:#"\b(?:LLMs?|language models?|neural network|language processing|next token|context|prompts?|training|trained|generates?|generated|token budgets?|tokens? per second|decoding|input tokens?|output tokens?)\b"#,
             unless:#"\b(?:auth\w*|API|access|refresh|security|login|crypto\w*|payment|blockchain|wallet|NFT|JWT)\b"#),
        Rule(#"\bprompt engineering\b"#, "及时的?工程|提示工程", "提示词工程"),
        Rule(#"\b(?:system|text|the|a) prompts?\b"#, "提示(?!词|符|框|音|信息)", "提示词", context:ml + #"|\bagents?\b"#),
        Rule(#"\bin[- ]context learning\b"#, "语境内学习|上下文内学习", "上下文学习"),
        Rule(#"\blong[- ]context\b"#, "长语境", "长上下文", context:ml + #"|\breasoning\b"#),
        Rule(#"\bcoding agents?\b"#, "(?:人工智能|AI)?(?:编码|编程)代理(?:人)?", "编程智能体"),
        Rule(#"\bmulti[- ]agent\b"#, "多代理", "多智能体", context:ml + #"|\bsystems?\b"#, unless:#"\b(?:proxy|network)\b"#),
        Rule(#"\b(?:AI|LLM) agents?\b"#, "(?:人工智能|AI)\\s*代理(?:人)?", "AI 智能体"),
        Rule(#"\bagents?\b"#, "代理(?=使用提示|调用工具)", "智能体", context:#"\b(?:prompts?|tools?)\b"#),
        Rule(#"\btransformers?\b"#, "变压器", "Transformer",
             context:#"\b(?:models?|architecture|attention|neural|encoder|decoder|tokens?|diffusion|MoE|pre[- ]?trained)\b"#,
             unless:#"\b(?:power|voltage|electrical|grid|substation)\b"#),
        Rule(#"\bself[- ]attention\b"#, "自我(?:关注|注意力)|自关注", "自注意力"),
        Rule(#"\bmixture[- ]of[- ]experts\b"#, "专家([（(]MoE[）)])?的混合|专家混合|混合的专家", "混合专家$1", context:ml + #"|\bmodels?\b"#),
        Rule(#"\blow[- ]rank adaptation\b"#, "低等级适应性|低秩适应", "低秩适配"),
        Rule(#"\bself[- ]supervised learning\b"#, "自我监督学习", "自监督学习"),
        Rule(#"\bknowledge distillation\b"#, "知识提炼", "知识蒸馏"),
        Rule(#"\b(?:model|training) checkpoints?\b"#, "(模型|训练)检查站", "$1检查点"),
        Rule(#"\bepochs?\b"#, "(?<=个)(?:训练)?(?:时代|纪元)", "训练轮次", context:ml + #"|\bcheckpoints?\b"#),
        Rule(#"\bvector databases?\b"#, "矢量数据库", "向量数据库"),
        Rule(#"\brerankers?\b"#, "重新排名器", "重排序器"),
        Rule(#"\bspeculative decoding\b"#, "投机解码", "推测解码"),
        Rule(#"\bGPU memory\b"#, #"GPU\s*内存"#, "显存")
    ]

    private static let english = [
        Rule("(?:发布|推出).{0,60}(?:开放|公开)了?(?:模型)?权重",
             #"\band (?:has |have )?opened (?:the )?(?:model )?weights?(?=[.,;]|$)"#, "and made the model weights available"),
        Rule("(?:开放|公开|开源)了?(?:全部|所有)?(?:模型)?权重",
             #"\b(?:opened|disclosed|open[- ]sourced) (?:the )?(?:model )?weights?\b"#, "released the model weights"),
        Rule("开放(?:全部|所有)权重", #"\bthe opening of all weights\b"#, "the release of all model weights"),
        Rule("模型权重", #"\bmodel weight(?=[.,;]|$)"#, "model weights", unless:"单个|一个|矩阵"),
        Rule("模型的权重", #"\bweight of the (open[- ]source )?model has been released\b"#, "weights of the $1model have been released"),
        Rule("(?:AI|人工智能)\\s*基座", #"\b(?:AI|artificial intelligence) base(?: model)?\b"#, "AI foundation model"),
        Rule("基座模型", #"\bbase model(s?)\b"#, "foundation model$1"),
        Rule("大语言模型", #"\blarge model(s?)\b"#, "large language model$1"),
        Rule("视觉语言模型", #"\bvisual language model(s?)\b"#, "vision-language model$1"),
        Rule("多智能体", #"\bmulti[- ]intelligent\b"#, "multi-agent"),
        Rule("自主智能体", #"\bautonomous intelligent(?= are\b)"#, "autonomous agents"),
        Rule("编程智能体", #"\bprogramming intelligent bodies\b"#, "coding agents"),
        Rule("编程智能体", #"\bprogramming (?:intelligent body|intelligence)\b"#, "coding agent"),
        Rule("代码智能体", #"\bcode intelligence\b"#, "coding agent"),
        Rule("智能体", #"\bgeneration of AI intelligence\b"#, "generation of AI agents"),
        Rule("智能体", #"\bAI intelligence\b"#, "AI agent"),
        Rule("智能体", #"\bintelligent bodies\b"#, "agents"),
        Rule("智能体", #"\bintelligent body\b"#, "agent"),
        Rule("检索增强生成", #"\b(?:retrieval|search) (?:enhancement|enhanced|augmented) generation\b"#, "retrieval-augmented generation"),
        Rule("支持工具调用", #"\bsupports tool call\b"#, "supports tool calling"),
        Rule("思维链", #"\bthinking chain\b"#, "chain-of-thought"),
        Rule("混合专家", #"\bhybrid expert(?= (?:architecture|models?)\b)"#, "mixture-of-experts"),
        Rule("词元", #"\bword elements\b"#, "tokens"),
        Rule("分词器", #"\bword divider(s?)\b"#, "tokenizer$1"),
        Rule("模型幻觉", #"\billusion of (?:large )?(?:language )?models\b"#, "model hallucinations"),
        Rule("强化学习", #"\bintensive learning\b"#, "reinforcement learning"),
        Rule("人类反馈强化学习", #"\bhuman feedback reinforcement learning\b"#, "reinforcement learning from human feedback"),
        Rule("监督微调", #"\bsupervision fine[- ]tuning\b"#, "supervised fine-tuning"),
        Rule("量化", #"\bquantification\b"#, "quantization", context:"模型|推理|神经网络|权重|显存"),
        Rule("通过量化", #"\bby quantifying(?=[.,;]|$)"#, "through quantization", context:"模型|推理|神经网络|权重|显存"),
        Rule("显存占用", #"\b(?:graphics )?memory (?:occupancy|occupation)\b"#, "GPU memory usage"),
        // A reasoning model can also have low inference latency.
        Rule("推理(?:成本|吞吐量|服务|延迟|时延|框架|引擎)",
             #"\breasoning (?=cost|throughput|service|latency|delay|framework|engine)"#, "inference "),
        Rule("推理(?:阶段|速度|时间|性能|效率)", #"\breasoning (?=stage|speed|time|performance|efficiency)"#,
             "inference ", context:"模型|显存|部署|硬件|GPU|CPU|芯片|吞吐量", unless:"逻辑推理|数学推理"),
        Rule("推理时计算", #"\breasoning calculation\b"#, "inference-time compute"),
        Rule("端侧推理", #"\bend-side reasoning\b"#, "on-device inference"),
        Rule("本地推理", #"\blocal reasoning\b"#, "local inference", context:"模型|部署|框架"),
        Rule("训练和推理", #"\btraining and reasoning\b"#, "training and inference", context:"模型|网络"),
        Rule("推理(?:延迟|时延)", #"\binference delay\b"#, "inference latency"),
        Rule("模型推理(?:延迟|时延)", #"\bdelay of model reasoning\b"#, "model inference latency"),
        Rule("加速.{0,8}模型推理", #"\b(?:the )?reasoning of ((?:large )?(?:language )?)models\b"#, "$1model inference"),
        Rule("(?:执行|加速).{0,8}模型推理", #"\bmodel reasoning\b"#, "model inference"),
        Rule("多模态推理", #"\bmultimodal reasoning\b"#, "multimodal inference", context:"部署|推理引擎|吞吐量")
    ]

    private static let breaks = pattern(#"[。！？!?；;\n]+|\.+(?=\s|$)"#)

    private static func sentences(_ text:String) -> [Range<String.Index>] {
        var ranges = [Range<String.Index>]()
        var start = text.startIndex
        for match in breaks.matches(in:text, range:NSRange(text.startIndex...,in:text)) {
            guard let end = Range(match.range,in:text)?.upperBound else {continue}
            ranges.append(start..<end)
            start=end
        }
        if start < text.endIndex {ranges.append(start..<text.endIndex)}
        return ranges
    }

    static func refine(_ translation:String, from source:String, to language:ReaderLanguage) -> String {
        guard !source.isEmpty, !translation.isEmpty,
              !source.contains("`"), !translation.contains("`") else {return translation}
        let originals = sentences(source)
        // A single sentence may expand into two. Don't guess which of several
        // original sentences supplied the context when macOS changes the count.
        let outputs = originals.count == 1 ? [translation.startIndex..<translation.endIndex]:sentences(translation)
        guard originals.count == outputs.count else {return translation}
        let rules = language == .zh ? chinese:english
        var result = ""
        for (input, output) in zip(originals,outputs) {
            let original = String(source[input])
            let translated = translation[output]
            guard !original.contains("://"), !translated.contains("://") else {result += translated; continue}
            let space = translated.prefix(while: { $0.isWhitespace })
            var text = String(translated.dropFirst(space.count))
            for rule in rules {text = rule.apply(to:text,original:original)}
            result += space
            result += text
        }
        return result
    }
}
