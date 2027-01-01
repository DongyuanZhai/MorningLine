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
    static let ink = adapt(0x152441,0xEAF0FB)
    static let note = adapt(0x647289,0xA6B3C9)
    static let quiet = adapt(0x52637E,0xB9C6DE)
    static let wash = adapt(0xF5F8FD,0x101620)
    static let side = adapt(0xEEF3FB,0x151D2C)
    static let tile = adapt(0xFFFFFF,0x1C2636)
    static let rule = adapt(0xE1E8F2,0x2C384B)
    static let sea = adapt(0x1D59CB,0x8AB8FF)
    static let pale = adapt(0xDCE9FF,0x263F61)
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
extension View {
    func panel(_ radius:CGFloat = 15)->some View {
        background(Color.tile,in:RoundedRectangle(cornerRadius:radius,style:.continuous))
            .overlay(RoundedRectangle(cornerRadius:radius,style:.continuous).strokeBorder(Color.rule,lineWidth:0.85))
    }
    func symbol(_ size:CGFloat, _ weight:Font.Weight = .medium)->some View {
        font(.system(size:size,weight:weight))
    }
}
struct Press:ButtonStyle {
    var accent:Bool = false
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
            .scaleEffect(configuration.isPressed && accent ? 0.97:1)
    }
}
struct CircleTool: View {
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
        }.buttonStyle(Press(accent:true)).help(name).accessibilityLabel(name).onHover{hovered=$0}
    }
}
struct ActionButton: View {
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
                .background(main ? Color(hex:hovered ? 0x16489F:0x215ECD):Color.sea.opacity(hovered ? 0.14:0.08),in:Capsule())
        }.buttonStyle(Press(accent:true)).onHover{hovered=$0}
    }
}
struct Bookmark:View {
    @EnvironmentObject var model:Reader
    let item:Article
    var onArt:Bool=false
    var body:some View {
        let on=model.reading.saved(item)
        CircleTool(icon:on ? "bookmark.fill":"bookmark",name:on ? "取消收藏":"收藏",
                   tint:onArt ? Color(hex:0x2458B9) : (on ? .sea:.note),
                   base:onArt ? Color.white.opacity(0.88):Color.clear,size:34) {model.toggle(item)}
    }
}
struct InfoLine:View {
    let item:Article
    var body:some View {
        HStack(spacing:8) {
            Text(item.section.title).symbol(11.5,.semibold).foregroundStyle(item.section.tint)
                .padding(.horizontal,7).padding(.vertical,3).background(item.section.tint.opacity(0.09),in:RoundedRectangle(cornerRadius:5))
            Text(item.sourceTitle).lineLimit(1)
            Circle().fill(Color.note.opacity(0.6)).frame(width:2.5,height:2.5)
            Text(item.shortTime).monospacedDigit().fixedSize()
            if item.ai==true { Image(systemName:"sparkles").symbol(12).foregroundStyle(Color.sea).help("AI 选读") }
            if let stars=item.stars {Label("+\(stars)","star").foregroundStyle(Color.active)}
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
    static let brand = resource("Brand")
    private static func resource(_ name:String)->NSImage {
        if let resource=Bundle.main.url(forResource:name,withExtension:"png"),
           let image=NSImage(contentsOf:resource) { return image }
        return NSImage(systemSymbolName:"sun.horizon",accessibilityDescription:nil)!
    }
}
