import SwiftUI
#if compiler(>=6.2) && canImport(Translation)
import Translation

// This is the only view allowed to ask macOS to install language resources.
// Opening an article never presents a download prompt.
@available(macOS 26.0, *)
struct TranslationPreference:View {
    @EnvironmentObject var model:Reader
    @ViewState private var request:TranslationSession.Configuration?

    var body:some View {
        let detail=model.ui("在本机补译并校正常见 AI 术语。首次使用可能需下载语言包，不调用 OpenAI。",
                            "Translate missing text and check AI terms locally. Language packs may be required. No OpenAI requests.")
        let error=model.ui("本机翻译暂不可用，仍可阅读已有内容。可重新开启以检查语言包。",
                           "Local translation is unavailable. Turn it on again to check language packs.")
        PrefRow(icon:"character.bubble",label:model.ui("本机翻译","On-device translation"),
                detail:model.translationUnavailable ? error:detail) {
            if request != nil {
                ProgressView().controlSize(.small)
            } else {
                Toggle(model.ui("本机翻译","On-device translation"),isOn:Binding(
                    get:{model.useTranslation},
                    set:{ enabled in
                        model.translationUnavailable=false
                        if !enabled {model.useTranslation=false}
                        else if !model.preview {
                            request = .init(source:Locale.Language(identifier:"zh-Hans"),
                                            target:Locale.Language(identifier:"en"))
                        }
                    }
                )).toggleStyle(.switch).labelsHidden().disabled(model.preview)
            }
        }.translationTask(request) { session in
            defer {request=nil}
            do {
                try await session.prepareTranslation()
                guard !Task.isCancelled else {return}
                model.useTranslation=true
            } catch {
                if !Task.isCancelled {model.translationUnavailable=true}
            }
        }
    }
}

@available(macOS 26.0, *)
private struct LocalTranslation:ViewModifier {
    @EnvironmentObject var model:Reader
    func body(content:Content)->some View {
        let plan=model.translationPlan
        content.task(id:plan) {
            guard !plan.isEmpty else {return}
            do {
                for language in ReaderLanguage.allCases {
                    let texts=plan.strings(for:language).filter{model.translations[$0] == nil}
                    guard !texts.isEmpty else {continue}
                    let session=TranslationSession(installedSource:Locale.Language(identifier:language.other.rawValue),
                                                   target:Locale.Language(identifier:language.rawValue))
                    guard !session.canRequestDownloads, await session.isReady else {
                        if !Task.isCancelled {model.translationUnavailable=true}
                        return
                    }
                    for index in stride(from:0,to:texts.count,by:12) {
                        try Task.checkCancellation()
                        let batch=texts[index...].prefix(12).map { TranslationSession.Request(sourceText:$0) }
                        let result=try await session.translations(from:batch)
                        try Task.checkCancellation()
                        guard model.useTranslation else {return}
                        var cache=model.translations
                        if cache.count>1200 {cache.removeAll(keepingCapacity:true)}
                        for response in result where !response.targetText.isEmpty {
                            cache[response.sourceText] = AITerminology.refine(
                                response.targetText, from:response.sourceText, to:language)
                        }
                        model.translations=cache
                    }
                }
                if !Task.isCancelled {model.translationUnavailable=false}
            } catch {
                if !Task.isCancelled {model.translationUnavailable=true}
            }
        }
    }
}
#endif

extension View {
    @ViewBuilder func localTranslation()->some View {
        #if compiler(>=6.2) && canImport(Translation)
        if #available(macOS 26.0, *) { modifier(LocalTranslation()) } else { self }
        #else
        self
        #endif
    }
}
