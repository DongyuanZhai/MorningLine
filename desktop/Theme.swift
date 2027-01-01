import SwiftUI

// Explicitly select the property wrapper on command-line SDKs without SwiftUIMacros.
typealias ViewState<Value> = SwiftUI.State<Value>


extension Color {
    init(hex n:Int) { self.init(.sRGB,red:Double(n>>16 & 255)/255,green:Double(n>>8 & 255)/255,blue:Double(n & 255)/255) }
    static func adapt(_ light:Int,_ dark:Int) -> Color {
        Color(nsColor: NSColor(name:nil) { appearance in
            let n = appearance.bestMatch(from:[.darkAqua,.aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed:CGFloat(n>>16 & 255)/255,green:CGFloat(n>>8 & 255)/255,blue:CGFloat(n & 255)/255,alpha:1)
        })
    }
    static let ink = adapt(0x172237,0xEDF1FB)
    static let note = adapt(0x647087,0xA4AFC6)
    static let quiet = adapt(0x495971,0xBDC7DD)
    static let canvas = adapt(0xF6F8FC,0x000000)
    static let wash = adapt(0xF6F8FC,0x171719)
    static let side = adapt(0xEFF3FA,0x000000)
    static let tile = adapt(0xFFFFFF,0x000000)
    static let rule = adapt(0xE1E7F0,0x454549)
    static let sea = adapt(0x205CDA,0x91BAFF)
    static let pale = adapt(0xDDE9FF,0x253B5F)
    static let active = adapt(0x198567,0x69D4AC)
}
extension SectionID {
    var tint:Color {
        switch self {
        case .paper: .adapt(0x7753C1,0xC0A2FF)
        case .tools: .adapt(0xBB552E,0xFFA379)
        case .code: .adapt(0x0A836E,0x66DBC2)
        default:.sea
        }
    }
}
private struct ReaderGlassAllowed:EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var allowsReaderGlass:Bool {
        get { self[ReaderGlassAllowed.self] }
        set { self[ReaderGlassAllowed.self]=newValue }
    }

    // Use solid controls for accessibility overrides and fall back on older SDKs.
    var readerGlass:Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            return allowsReaderGlass && !accessibilityReduceTransparency && colorSchemeContrast == .standard
        }
        #endif
        return false
    }
}

extension View {
    @ViewBuilder func readerGlass(_ enabled:Bool, in shape:some Shape,
                                  tint:Color?=nil, interactive:Bool=false)->some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *), enabled {
            glassEffect(.regular.tint(tint).interactive(interactive),in:shape)
        } else { self }
        #else
        self
        #endif
    }
    @ViewBuilder func readerGlassGroup(_ enabled:Bool)->some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *), enabled {
            GlassEffectContainer(spacing:6) { self }
        } else { self }
        #else
        self
        #endif
    }
    func toolCapsule(_ glass:Bool)->some View {
        padding(.horizontal,glass ? 5:0).padding(.vertical,glass ? 2:0)
            .readerGlass(glass,in:Capsule())
    }
    func actionSurface(primary:Bool,glass:Bool,highlighted:Bool,interactive:Bool)->some View {
        let blue=Color(hex:highlighted ? 0x16489F:0x215ECD)
        let fill=primary ? blue:Color.sea.opacity(highlighted ? 0.14:0.08)
        // The window server desaturates tinted glass while the app is inactive.
        return background(blue.opacity(primary && glass ? 0.48:0),in:Capsule())
            .readerGlass(primary && glass,in:Capsule(),tint:blue,interactive:interactive)
            .background(fill,in:Capsule())
    }
    func panel(_ radius:CGFloat = 14)->some View {
        background {
            RoundedRectangle(cornerRadius:radius,style:.continuous).fill(Color.tile)
                .shadow(color:Color.black.opacity(0.026),radius:4,x:0,y:2)
        }
            .overlay(RoundedRectangle(cornerRadius:radius,style:.continuous).strokeBorder(Color.rule.opacity(0.78),lineWidth:0.6).allowsHitTesting(false))
    }
    func symbol(_ size:CGFloat, _ weight:Font.Weight = .medium)->some View {
        font(.system(size:size,weight:weight))
    }
}
struct Press:ButtonStyle {
    var accent:Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
            .scaleEffect(configuration.isPressed && accent && !reduced ? 0.97:1)
            .animation(reduced ? nil:.easeOut(duration:0.13),value:configuration.isPressed)
    }
}
struct CircleTool: View {
    @Environment(\.isEnabled) private var enabled
    let icon:String
    let name:String
    var tint:Color = .quiet
    var base:Color = .clear
    var size:CGFloat = 32
    let action:()->Void
    @ViewState private var hovered=false
    var body:some View {
        Button(action:action) {
            Image(systemName:icon).symbol(15).foregroundStyle(tint).frame(width:size,height:size)
                .background(hovered ? tint.opacity(0.11):base,in:Circle())
                .animation(.easeOut(duration:0.14),value:hovered)
        }.buttonStyle(Press(accent:true)).help(name).accessibilityLabel(name).onHover{hovered=$0}
            .opacity(enabled ? 1:0.45)
    }
}
struct ActionButton: View {
    @Environment(\.readerGlass) private var glass
    @Environment(\.accessibilityReduceMotion) private var reduced
    let title:String
    var icon:String? = nil
    var main:Bool=false
    let action:()->Void
    @ViewState private var hovered=false
    var body:some View {
        Button(action:action) {
            HStack(spacing:7) {
                Text(title).symbol(13,.semibold)
                if let icon { Image(systemName:icon).symbol(12,.semibold) }
            }.padding(.horizontal,15).frame(height:34)
                .foregroundStyle(main ? Color.white:Color.sea)
                .actionSurface(primary:main,glass:glass,highlighted:hovered,interactive:!reduced)
        }.buttonStyle(Press(accent:true)).onHover{hovered=$0}
    }
}
struct Bookmark:View {
    @Environment(\.readerGlass) private var glass
    @Environment(\.accessibilityReduceMotion) private var reduced
    @EnvironmentObject var model:Reader
    let item:Article
    var onArt:Bool=false
    var body:some View {
        let on=model.reading.saved(item)
        CircleTool(icon:on ? "bookmark.fill":"bookmark",name:on ? model.ui("取消收藏","Remove bookmark"):model.ui("收藏","Bookmark"),
                   tint:onArt || on ? .sea:.note,
                   base:onArt && !glass ? Color.tile.opacity(0.90):Color.clear,size:32) {model.toggle(item)}
            .readerGlass(onArt && glass,in:Circle(),interactive:!reduced)
    }
}
struct RepoGain:View {
    @EnvironmentObject var model:Reader
    let count:Int
    var body:some View {
        Text(model.ui("星标 +\(count)","+\(count) stars")).monospacedDigit().fixedSize()
            .help(model.ui("采集当天的新增星标","Stars gained on the day of collection"))
    }
}
struct InfoLine:View {
    @EnvironmentObject var model:Reader
    let item:Article
    var body:some View {
        HStack(spacing:8) {
            Text(item.section.title(model.ui)).symbol(11.5,.semibold).foregroundStyle(item.section.tint)
                .padding(.horizontal,7).padding(.vertical,3).background(item.section.tint.opacity(0.09),in:RoundedRectangle(cornerRadius:5))
            Text(model.ui.label(item.sourceTitle)).lineLimit(1)
            Circle().fill(Color.note.opacity(0.6)).frame(width:2.5,height:2.5)
            Text(item.shortTime).monospacedDigit().fixedSize()
            if item.ai==true {
                Text(SectionID.picks.title(model.ui)).foregroundStyle(Color.sea).fixedSize()
            }
            if let stars=item.stars {RepoGain(count:stars).foregroundStyle(Color.active)}
            if let votes=item.votes {Label("\(votes)","arrowtriangle.up.fill").foregroundStyle(item.section.tint)}
        }.symbol(11.5).foregroundStyle(Color.note).lineLimit(1)
    }
    private func Label(_ text:String,_ icon:String) -> some View {
        HStack(spacing:3){Image(systemName:icon).symbol(9);Text(text).monospacedDigit()}.fixedSize()
    }
}
struct NoItems:View {
    let symbol:String
    let title:String
    let note:String
    var body:some View {
        VStack(spacing:12) {
            Image(systemName:symbol).symbol(30,.regular).foregroundStyle(Color.sea).padding(.bottom,2)
            Text(title).symbol(18,.semibold).foregroundStyle(Color.ink)
            Text(note).symbol(13).foregroundStyle(Color.note).multilineTextAlignment(.center).lineSpacing(3)
        }.padding(.horizontal,25).frame(maxWidth:.infinity,minHeight:250)
    }
}

@MainActor enum Artwork {
    static let banner = resource("Dawn")
    static let sunset = resource("Dusk")
    static let brand = resource("Brand")
    private static func resource(_ name:String)->NSImage {
        if let resource=Bundle.main.url(forResource:name,withExtension:"png"),
           let image=NSImage(contentsOf:resource) { return image }
        return NSImage(systemSymbolName:"sun.horizon",accessibilityDescription:nil)!
    }
}
