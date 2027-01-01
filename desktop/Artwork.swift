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
    func wash(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ color:Int,_ strength:CGFloat) {
        let gradient=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB),
            colors:[rgb(color,strength),rgb(color,0)] as CFArray,locations:nil)!
        let center=CGPoint(x:x,y:y)
        c.drawRadialGradient(gradient,startCenter:center,startRadius:0,endCenter:center,endRadius:r,options:[])
    }

    // Deterministic ridgelines and reflections for the two panoramas.
    func banner(night:Bool) {
        var seed:UInt64 = 43473
        func random() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1
            return CGFloat(seed >> 32) / CGFloat(UInt32.max)
        }
        func color(_ light:Int,_ dark:Int,_ opacity:CGFloat=1)->CGColor {
            rgb(night ? dark:light,opacity)
        }
        func fill(_ points:[(CGFloat,CGFloat)],_ first:CGColor,_ last:CGColor,_ from:CGFloat,_ to:CGFloat) {
            c.saveGState()
            c.beginPath(); c.addLines(between:points.map{ CGPoint(x:$0.0,y:$0.1) })
            c.closePath(); c.clip()
            fade([first,last],.init(x:0,y:from),.init(x:0,y:to))
            c.restoreGState()
        }
        func ridge(_ anchors:[(CGFloat,CGFloat)],_ amplitude:CGFloat,_ bottom:CGFloat) -> [(CGFloat,CGFloat)] {
            var path=[(CGFloat,CGFloat)]()
            for (a,b) in zip(anchors,anchors.dropFirst()) {
                for x in stride(from:a.0,to:b.0,by:1.5) {
                    let y=a.1+(x-a.0)/(b.0-a.0)*(b.1-a.1)
                    path.append((x,y+amplitude*(random()-0.5)+sin(x*0.31)*amplitude*0.38))
                }
            }
            return path+[(725,bottom),(-5,bottom)]
        }
        let sky = [color(0x91C5FF,0x101933), color(0xBFDFFD,0x343464),color(0xFFDEBE,0xAD5E82),color(0xFFBE77,0xFF895E)]
        fade(sky,.init(x:0,y:-4),.init(x:0,y:168))
        let sun:CGFloat=night ? 528:535
        let horizon:CGFloat=night ? 122:107
        wash(sun,horizon,135,night ? 0xFF746E:0xFFF0CA,0.96)
        wash(sun,horizon,78,night ? 0xFF9657:0xFFF8CA,0.86)
        for _ in 0..<(night ? 150:21) {
            ball(270+random()*450,random()*(night ? 92:66),0.25+random()*0.72,rgb(0xFFFFFF,0.25+random()*0.65))
        }
        for r:CGFloat in [67,83,116] {
            c.setLineDash(phase:0,lengths:r==83 ? [1.8,5.2]:[])
            c.setLineWidth(0.7);c.setStrokeColor(rgb(0xFFFFFF,night ? 0.23:0.56))
            c.strokeEllipse(in:.init(x:sun-r,y:horizon-r,width:2*r,height:2*r))
        }
        c.setLineDash(phase:0,lengths:[])
        for (x,y,r):(CGFloat,CGFloat,CGFloat) in [(466,39,3),(585,26,2.3),(678,51,3.5),(626,68,1.9)] {
            trail([(x-r,y),(x-0.7,y-0.6),(x,y-r*1.4),(x+0.7,y-0.6),(x+r,y),(x+0.7,y+0.6),(x,y+r*1.4),(x-0.7,y+0.6)],ink:rgb(0xFFFFFF,0.93))
        }
        let size:CGFloat=night ? 35:42
        c.saveGState()
        c.addEllipse(in:CGRect(x:sun-size,y:horizon-size,width:2*size,height:2*size));c.clip()
        fade([color(0xFF9249,0xFFB06D),color(0xFFBE58,0xFF795E),color(0xFFF993,0xFF6170)],.init(x:sun,y:horizon-size),.init(x:sun,y:horizon+size))
        c.restoreGState()
        for _ in 0..<32 {
            let x=310+random()*425
            band(x,73+random()*65,6+random()*80,0.4+random()*1.8,color(0xFFF9E9,0xFFAD9F,0.21))
        }
        fill(ridge([(0,100),(365,113),(412,94),(433,99),(454,112),(471,108),(508,129),(538,133),(583,110),(605,115),(635,94),(663,97),(715,60),(730,54)],3,169),
             color(0x819CCC,0x463B73),color(0xD8C3BB,0xDD8177),70,156)
        fill(ridge([(0,143),(320,125),(358,135),(411,112),(440,121),(466,123),(511,141),(567,143),(618,125),(677,104),(724,78)],2.5,165),
             color(0x6794CE,0x392F60),color(0xBECADE,0x915879),103,160)
        fill(ridge([(0,127),(363,107),(423,135),(478,141),(503,148),(552,155),(594,140),(633,130),(669,116),(730,101)],1.8,164),
             color(0x5983B9,0x1B2653),color(0x99B5D9,0x69476D),115,162)
        c.saveGState()
        c.clip(to:CGRect(x:0,y:152,width:720,height:94))
        fade([color(0xBBD7EF,0x64487F),color(0x86B7ED,0x293461),color(0x5989D5,0x171E42)],.init(x:0,y:151),.init(x:0,y:244))
        wash(sun,140,99,night ? 0xFF805C:0xFFE2A4,0.95)
        for _ in 0..<280 {
            let y=random()*86
            let x=330+random()*400
            band(x,153+y,2+random()*(20+y*0.15),0.3+random()*0.7,color(0xFFF6E3,0xF4B2B7,0.24))
        }
        for _ in 0..<74 {
            let y=random()*68
            let x=sun+(random()-0.5)*(58-y*0.48)
            band(x-9,154+y,3+random()*18,0.3+random()*1.2,color(0xFFF8D4,0xFFBC7B,0.82-y*0.008))
        }
        c.restoreGState()
        fill(ridge([(0,131),(328,134),(377,140),(425,156),(477,164),(529,168),(602,173),(660,163),(722,150)],1.3,248),
             color(0x4276B8,0x1F2B5A,0.12),color(0x477EC7,0x28335B,0.15),152,216)
        trail([(0,122),(342,129),(400,143),(451,160),(498,165),(433,166),(384,164),(473,187),(502,196),(551,222),(578,242),(0,242)],ink:color(0x6496D5,0x293667))
        trail([(0,118),(325,142),(387,164),(445,188),(489,209),(517,220),(547,242),(0,242)],ink:color(0x3D73BB,0x202D5C))
        let hill=ridge([(0,265),(419,243),(496,218),(544,204),(578,185),(619,169),(658,163),(687,147),(724,139)],2,247)
        fill(hill,color(0x3D609A,0x192345),color(0x234E93,0x131C38),150,234)
        func pine(_ x:CGFloat,_ y:CGFloat,_ h:CGFloat,_ ink:CGColor) {
            trail([(x,y),(x,y-h)],ink:ink,width:h/19)
            for i in 1...5 {
                let t=CGFloat(i)/6
                let k=h*t*0.21
                trail([(x,y-h+h*t*0.65-0.1*h),(x-k,y-h+h*t),(x+k,y-h+h*t)],ink:ink)
            }
        }
        for _ in 0..<170 {
            let x=535+random()*195
            if x<610 || x>669 {pine(x,211-(x-535)*0.35,3+random()*12,color(0x385D98,0x192346))}
        }
        let navy=color(0x173760,0x0B1228)
        // Antenna and truss over the lake.
        c.saveGState()
        c.translateBy(x:637,y:168)
        trail([(-18,5),(-5,-31),(5,-31),(18,5),(13,5),(0,-22),(-13,5)],ink:navy)
        trail([(-11,3),(8,-12),(-8,-12),(11,3)],ink:navy,width:1.7)
        ball(0,-30,5,navy)
        c.translateBy(x:1,y:-34);c.rotate(by:-0.62)
        c.move(to:CGPoint(x:-34,y:-15));c.addQuadCurve(to:CGPoint(x:34,y:-15),control:CGPoint(x:0,y:23));c.closePath()
        c.setFillColor(navy);c.fillPath()
        trail([(-31,-15),(0,-42),(31,-15)],ink:navy,width:1.6)
        band(-34,-16,68,2,color(0x30558D,0x78516B))
        trail([(0,-16),(0,-43)],ink:navy,width:1.4)
        ball(0,-42,3.5,navy)
        c.restoreGState()
        let near=color(0x173967,0x0D152B)
        trail([(438,243),(525,216),(601,197),(658,181),(723,159),(723,243)],ink:near)
        for _ in 0..<92 {
            let x=492+random()*233
            pine(x,232-(x-492)*0.28,6+random()*(x>677 ? 48:15),near)
        }
        let closest=color(0x0E2B53,0x090F20)
        trail([(534,244),(604,219),(679,208),(723,192),(723,243)],ink:closest)
        for _ in 0..<40 {
            let x=583+random()*142
            pine(x,229-(x-595)*0.2,5+random()*(x>664 ? 42:18),closest)
        }
        if !night {
            for (x,y):(CGFloat,CGFloat) in [(447,79),(458,68),(475,80)] {
                c.move(to:.init(x:x-5,y:y))
                c.addQuadCurve(to:.init(x:x,y:y+3),control:.init(x:x-2,y:y))
                c.addQuadCurve(to:.init(x:x+5,y:y-1),control:.init(x:x+2,y:y-1))
                c.setStrokeColor(rgb(0x315484));c.setLineWidth(1.15);c.strokePath()
            }
        }
        let mist=night ? 0x19233D:0xE9F2FF
        fade([rgb(mist),rgb(mist,0.98),rgb(mist,0.86),rgb(mist,0.48),rgb(mist,0)],.init(x:160,y:0),.init(x:501,y:0))
    }

    // Tiny illustrations for the two supporting headlines.
    func vignette(_ kind:String) {
        let purple = kind=="Paper"
        let green = kind=="Code"
        let orange = kind=="Tools"
        let base = purple ? 0x6B50D9:green ? 0x129B84:orange ? 0xE47036:0x326FDB
        let tint = purple ? 0xCBC1FF:green ? 0x95E9DB:orange ? 0xFFD49A:0xAACFFF
        let deep = purple ? 0x473695:green ? 0x096559:orange ? 0xBA4532:0x244C9D
        wash(50,46,46,tint,0.32)
        if purple || green {
            for i in 0..<3 {
                let y=CGFloat(58-i*14)
                let k:CGFloat=purple ? 39:37
                let h:CGFloat=purple ? 16:20
                c.saveGState()
                if purple { c.translateBy(x:50,y:y);c.rotate(by:-0.18);c.translateBy(x:-50,y:-y) }
                trail([(50-k,y),(50-k,y+6),(50,y+h+6),(50+k,y+6),(50+k,y)],ink:rgb(deep))
                trail([(50-k,y),(50-k,y+6),(50,y+h+6),(50,y+h)],ink:rgb(base))
                c.saveGState()
                trail([(50-k,y),(50,y-h),(50+k,y),(50,y+h)],ink:rgb(tint))
                c.addLines(between:[.init(x:50-k,y:y),.init(x:50,y:y-h),.init(x:50+k,y:y),.init(x:50,y:y+h)])
                c.clip()
                fade([rgb(i==2 ? 0xF8F9FF:tint),rgb(i==2 ? tint:base)],.init(x:22,y:y-12),.init(x:77,y:y+19))
                c.restoreGState()
                if i==2 {
                    if purple {
                        for j in 0..<4 {
                            let x=CGFloat(43-j*5)
                            trail([(x,y-8+CGFloat(j*2)),(x+22,y+1+CGFloat(j*2))],ink:rgb(base,0.83),width:1.8)
                        }
                    } else {
                        trail([(44,y-4),(34,y),(44,y+4)],ink:rgb(deep),width:2.6)
                        trail([(56,y-4),(66,y),(56,y+4)],ink:rgb(deep),width:2.6)
                        trail([(53,y-7),(47,y+7)],ink:rgb(deep),width:2.6)
                    }
                }
                c.restoreGState()
            }
        } else {
            c.saveGState()
            c.translateBy(x:50,y:47)
            c.rotate(by:-0.58)
            for n in 0..<(orange ? 6:1) {
                c.rotate(by:orange ? .pi/6:0)
                c.setStrokeColor(rgb(base,0.8));c.setLineWidth(2)
                c.strokeEllipse(in:.init(x:-45,y:-17,width:90,height:34))
                if n==0 { ball(42,-6,4,rgb(base)) }
            }
            c.addEllipse(in:CGRect(x:-25,y:-25,width:50,height:50));c.clip()
            fade([rgb(tint),rgb(base),rgb(deep)],.init(x:0,y:-25),.init(x:0,y:27))
            wash(0,-18,25,0xFFFFFF,0.7)
            c.setStrokeColor(rgb(tint,0.92));c.setLineWidth(3)
            c.strokeEllipse(in:.init(x:-45,y:-17,width:90,height:34))
            c.restoreGState()
        }
        for (x,y,r):(CGFloat,CGFloat,CGFloat) in [(12,18,3),(83,12,4),(87,77,2.3)] {
            trail([(x-r,y),(x-0.7,y-0.6),(x,y-r*1.4),(x+0.7,y-0.6),(x+r,y),(x+0.7,y+0.6),(x,y+r*1.4),(x-0.7,y+0.6)],ink:rgb(base,0.83))
        }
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
        for name in ["Dawn","Dusk"] {
            try raster(dir.appendingPathComponent(name+".png"),width:2160,height:720,units:720){ Pen(c:$0).banner(night:name=="Dusk") }
        }
        for name in ["Code","Paper","News","Tools"] {
            try raster(dir.appendingPathComponent(name+".png"),width:300,height:276,units:100){ Pen(c:$0).vignette(name) }
        }
    }
}
