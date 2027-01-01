import AppKit

// Draw the sunrise at each display scale. All paths below use top-left coordinates.
func rgb(_ value: Int, _ opacity: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(value >> 16 & 255)/255, green: CGFloat(value >> 8 & 255)/255,
            blue: CGFloat(value & 255)/255, alpha: opacity)
}
func raster(_ file: URL, width: Int, height: Int, units: CGFloat, draw: (CGContext) -> Void) throws {
    let c = CGContext(data:nil, width:width, height:height, bitsPerComponent:8, bytesPerRow:0,
                      space:CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x:0,y:CGFloat(height))
    c.scaleBy(x:CGFloat(width)/units,y:-CGFloat(width)/units)
    draw(c)
    let rep = NSBitmapImageRep(cgImage:c.makeImage()!)
    try rep.representation(using:.png, properties:[:])!.write(to:file)
}
struct Pen {
    let c: CGContext
    func fade(_ colors: [CGColor], _ start: CGPoint, _ end: CGPoint) {
        let gradient = CGGradient(colorsSpace:CGColorSpace(name: CGColorSpace.sRGB),colors:colors as CFArray,locations:nil)!
        c.drawLinearGradient(gradient,start:start,end:end,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
    func ball(_ x:CGFloat, _ y:CGFloat, _ r:CGFloat, _ color:CGColor) {
        c.setFillColor(color); c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
    }
    func trail(_ points:[(CGFloat,CGFloat)], ink:CGColor, width:CGFloat=0) {
        c.beginPath()
        c.addLines(between:points.map{CGPoint(x:$0.0,y:$0.1)})
        if width>0 {
            c.setStrokeColor(ink);c.setLineWidth(width);c.setLineJoin(.round);c.setLineCap(.round);c.strokePath()
        } else { c.closePath();c.setFillColor(ink);c.fillPath() }
    }
    func band(_ x:CGFloat, _ y:CGFloat, _ length:CGFloat, _ width:CGFloat, _ color:CGColor) {
        trail([(x,y),(x+length,y)],ink:color,width:width)
    }
    func icon() {
        let tile=CGPath(roundedRect:CGRect(x:96,y:96,width:832,height:832),cornerWidth:192,cornerHeight:192,transform:nil)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-12),blur:26,color:rgb(0x06183C,0.25))
        c.addPath(tile);c.setFillColor(rgb(0x0F3A95));c.fillPath()
        c.restoreGState()
        c.addPath(tile);c.clip()
        fade([rgb(0x376DFC),rgb(0x174AC5),rgb(0x0A286E)],.init(x:315,y:90),.init(x:728,y:920))
        c.saveGState()
        c.addEllipse(in:.init(x:287,y:337,width:450,height:452));c.clip()
        fade([rgb(0xFFF2B4),rgb(0xFFB25A),rgb(0xFA784B)],.init(x:512,y:337),.init(x:512,y:600))
        c.restoreGState()
        for i in 0...4 {
            let a=CGFloat(i+1)*CGFloat.pi/6
            trail([(512+293*cos(a),562-293*sin(a)),(512+343*cos(a),562-343*sin(a))],ink:rgb(0xFFF6D9),width:35)
        }
        trail([(96,435),(169,465),(255,519),(366,552),(630,577),(765,486),(928,425),(928,942),(96,942)],ink:rgb(0x78B4FF))
        trail([(96,490),(256,530),(461,583),(716,525),(827,469),(928,458),(928,940),(96,940)],ink:rgb(0x2A61DF))
        trail([(96,570),(928,570),(928,940),(96,940)],ink:rgb(0x0E379B))
        fadeHorizon()
        c.addPath(tile);c.setStrokeColor(rgb(0xFFFFFF,0.27));c.setLineWidth(10);c.strokePath()
    }
    func fadeHorizon() {
        c.saveGState()
        c.clip(to:CGRect(x:0,y:568,width:1024,height:480))
        fade([rgb(0x154ACA),rgb(0x062870)],.init(x:512,y:565),.init(x:512,y:920))
        c.restoreGState()
        band(209,571,606,46,rgb(0xFFFCF6))
        band(311,662,402,42,rgb(0xB1D8FF))
        band(415,749,194,39,rgb(0x75B0FF))
    }
    func banner() {
        fade([rgb(0x86B7F9),rgb(0xBBD8FF),rgb(0xFDE4CA),rgb(0xFFD398)],.init(x:720,y:-8),.init(x:720,y:185))
        let sun = CGPoint(x:764,y:108)
        let gradient=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB), colors:[rgb(0xFFF1C3,0.9),rgb(0xFFF6D5,0)] as CFArray,locations:nil)!
        c.drawRadialGradient(gradient,startCenter:sun,startRadius:28,endCenter:sun,endRadius:148,options:[])
        for radius: CGFloat in [76,110,151] {
            c.setLineDash(phase:0,lengths:radius==110 ? [2,5] : [])
            c.setLineWidth(0.8);c.setStrokeColor(rgb(0xFFFFFF,0.7))
            c.strokeEllipse(in:.init(x:sun.x-radius,y:sun.y-radius,width:2*radius,height:2*radius))
        }
        c.setLineDash(phase:0,lengths:[])
        for (x,y,r):(CGFloat,CGFloat,CGFloat) in [(697,72,2.6),(831,34,2.8),(906,57,2),(620,62,1.6),(853,76,1.8),(747,24,1.4)] {
            ball(x,y,r,rgb(0xFFFFFF))
        }
        for (x,y,r):(CGFloat,CGFloat,CGFloat) in [(672,31,5),(941,32,5),(805,54,3)] {
            trail([(x-r,y),(x-1,y-1),(x,y-r*1.25),(x+1,y-1),(x+r,y),(x+1,y+1),(x,y+r*1.25),(x-1,y+1)],ink:rgb(0xFFFFFF))
        }
        c.saveGState()
        c.addEllipse(in:CGRect(x:711,y:55,width:106,height:106));c.clip()
        fade([rgb(0xFF975B),rgb(0xFFBD72),rgb(0xFFF2AC)],.init(x:764,y:60),.init(x:764,y:157))
        c.restoreGState()
        trail([(190,102),(416,133),(526,126),(566,101),(625,117),(647,110),(711,134),(741,143),(767,156),(821,128),(865,122),(936,82),(964,85),(1000,69),(1010,215),(150,218)],ink:rgb(0x9CBCE7))
        trail([(200,150),(418,116),(472,100),(519,130),(590,147),(644,132),(692,147),(718,157),(794,159),(817,154),(856,136),(912,123),(953,99),(1000,82),(1000,193),(120,208)],ink:rgb(0x759DD9))
        c.saveGState()
        c.clip(to:CGRect(x:0,y:157,width:1000,height:120))
        fade([rgb(0x8DB2E2),rgb(0xAACCF1),rgb(0xFFE1B3),rgb(0x91BAEF)],.init(x:540,y:200),.init(x:877,y:200))
        c.restoreGState()
        for n in 0..<21 {
            let x=CGFloat(708+(n*73)%97)
            band(x,CGFloat(160+(11*n)%46),CGFloat(12+(n*17)%43),n%3==0 ? 1.4:0.9,rgb(0xFFF7DE,0.75))
        }
        trail([(100,191),(377,96),(489,151),(583,170),(614,168),(684,189),(755,214),(775,260),(0,260)],ink:rgb(0x608CD0))
        trail([(0,260),(260,140),(492,169),(589,198),(760,237),(1000,236),(1000,267)],ink:rgb(0x446DB3))
        trail([(513,260),(632,231),(703,226),(784,203),(833,192),(873,176),(920,161),(960,141),(1000,124),(1000,264)],ink:rgb(0x405F9F))
        trail([(561,260),(633,246),(755,221),(833,208),(866,198),(911,191),(940,177),(977,168),(1000,159),(1000,261)],ink:rgb(0x284780))
        trail([(699,260),(774,233),(797,235),(874,217),(934,199),(1000,184),(1000,260)],ink:rgb(0x132F62))
        // Silhouette of a radio telescope pointing at the first light.
        c.saveGState()
        c.translateBy(x:892,y:178)
        let navy=rgb(0x133461)
        trail([(-19,5),(-5,-38),(6,-38),(21,5),(14,5),(0,-25),(-12,5)],ink:navy)
        trail([(-11,-9),(9,-9),(-6,-21),(6,-21)],ink:navy,width:2)
        ball(0,-37,6,navy)
        c.translateBy(x:1,y:-41); c.rotate(by:-0.65)
        c.beginPath();c.move(to:CGPoint(x:-40,y:-18))
        c.addQuadCurve(to:CGPoint(x:40,y:-18),control:CGPoint(x:0,y:27));c.closePath()
        c.setFillColor(navy);c.fillPath()
        trail([(-33,-18),(0,-47),(34,-18)],ink:navy,width:2)
        band(-39,-19,78,2.5,rgb(0x325389))
        trail([(0,-18),(0,-48)],ink:navy,width:2)
        ball(0,-47,4,navy)
        c.restoreGState()
        for (x,y):(CGFloat,CGFloat) in [(625,83),(646,75),(665,90)] {
            c.beginPath();c.move(to:.init(x:x-6,y:y))
            c.addQuadCurve(to:.init(x:x,y:y+3),control:.init(x:x-2,y:y))
            c.addQuadCurve(to:.init(x:x+6,y:y-1),control:.init(x:x+2,y:y-1))
            c.setStrokeColor(rgb(0x355782));c.setLineWidth(1.25);c.strokePath()
        }
        fade([rgb(0xE8F2FF),rgb(0xE9F3FF,0.99),rgb(0xEAF4FF,0.88),rgb(0xEAF4FF,0)],.init(x:226,y:40),.init(x:692,y:60))
    }
}
@main enum Art {
    static func main() throws {
        let dir = URL(fileURLWithPath:CommandLine.arguments[1])
        let icons=dir.appendingPathComponent("Morning.iconset")
        try FileManager.default.createDirectory(at:icons,withIntermediateDirectories:true)
        for edge in [16,32,128,256,512] {
            for s in [1,2] {
                let name="icon_\(edge)x\(edge)" + (s==2 ? "@2x" : "") + ".png"
                try raster(icons.appendingPathComponent(name),width:edge*s,height:edge*s,units:1024){ Pen(c:$0).icon() }
            }
        }
        try raster(dir.appendingPathComponent("Dawn.png"),width:2400,height:624,units:1000){ Pen(c:$0).banner() }
    }
}
