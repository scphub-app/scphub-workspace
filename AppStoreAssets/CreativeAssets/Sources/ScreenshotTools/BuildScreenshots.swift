import AppKit
import CoreGraphics
import Foundation

let args = CommandLine.arguments
let root = URL(
    fileURLWithPath: args.count > 1
        ? args[1]
        : "/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets"
)
let capturesDir = root.appendingPathComponent("Sources/Captures")
let screenshotsRoot = root.appendingPathComponent("Screenshots")
let reviewDir = root.appendingPathComponent("Review")
let grainPath = args.count > 2 ? args[2] : "/tmp/scphub-grain-1024.png"

guard let grainTile = NSImage(contentsOfFile: grainPath) else {
    fatalError("Missing cotton-grain tile at \(grainPath). Run make_paper_grain.py first.")
}

try FileManager.default.createDirectory(at: reviewDir, withIntermediateDirectories: true)

// MARK: - Color & Geometry Helpers

func srgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> NSColor {
    NSColor(srgbRed: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
}

func hex(_ value: UInt32, _ alpha: CGFloat = 1.0) -> NSColor {
    let r = CGFloat((value >> 16) & 0xFF)
    let g = CGFloat((value >> 8) & 0xFF)
    let b = CGFloat(value & 0xFF)
    return srgb(r, g, b, alpha)
}

func topRect(_ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat, _ H: CGFloat) -> NSRect {
    NSRect(x: x, y: H - top - h, width: w, height: h)
}

func makeCanvas(width W: Int, height H: Int, draw: (CGContext, CGFloat, CGFloat) -> Void) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let cg = CGContext(
        data: nil,
        width: W,
        height: H,
        bitsPerComponent: 8,
        bytesPerRow: W * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    let ctx = NSGraphicsContext(cgContext: cg, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    ctx.imageInterpolation = .high
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)
    draw(cg, CGFloat(W), CGFloat(H))
    NSGraphicsContext.restoreGraphicsState()
    return cg.makeImage()!
}

func saveRawPNG(_ cgImage: CGImage, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let rep = NSBitmapImageRep(cgImage: cgImage)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: url)
}

func applyPaperGrainOverlay(width W: CGFloat, height H: CGFloat, opacity: CGFloat = 1.0) {
    let tw: CGFloat = 1024
    let th: CGFloat = 1024
    var y: CGFloat = 0
    while y < H {
        var x: CGFloat = 0
        while x < W {
            grainTile.draw(
                in: NSRect(x: x, y: y, width: tw, height: th),
                from: .zero,
                operation: .sourceOver,
                fraction: opacity
            )
            x += tw
        }
        y += th
    }
}

func drawArchivalPaperBackdrop(cg: CGContext, width W: CGFloat, height H: CGFloat, centerHex: UInt32 = 0xF6F6F4, edgeHex: UInt32 = 0xECECE7) {
    hex(edgeHex).setFill()
    NSRect(x: 0, y: 0, width: W, height: H).fill()

    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let colors = [hex(centerHex, 1.0).cgColor, hex(edgeHex, 0.0).cgColor] as CFArray
    let locs: [CGFloat] = [0.0, 1.0]
    if let rad = CGGradient(colorsSpace: space, colors: colors, locations: locs) {
        let c = CGPoint(x: W * 0.5, y: H * 0.54)
        let r = max(W, H) * 0.68
        cg.drawRadialGradient(rad, startCenter: c, startRadius: 0, endCenter: c, endRadius: r, options: [])
    }
}

// MARK: - Locale Typography Helpers

enum FontWeightKind {
    case regular, medium, semibold, bold
}

func localizedFont(locale: String, weight: FontWeightKind, size: CGFloat) -> NSFont {
    let name: String
    switch locale {
    case "zh-Hans":
        switch weight {
        case .regular:  name = "PingFangSC-Regular"
        case .medium:   name = "PingFangSC-Medium"
        case .semibold: name = "PingFangSC-Semibold"
        case .bold:     name = "PingFangSC-Semibold"
        }
    case "ja":
        switch weight {
        case .regular:  name = "HiraginoSans-W3"
        case .medium:   name = "HiraginoSans-W4"
        case .semibold: name = "HiraginoSans-W6"
        case .bold:     name = "HiraginoSans-W7"
        }
    default:
        switch weight {
        case .regular:  name = "SFProDisplay-Regular"
        case .medium:   name = "SFProDisplay-Medium"
        case .semibold: name = "SFProDisplay-Semibold"
        case .bold:     name = "SFProDisplay-Bold"
        }
    }
    if let f = NSFont(name: name, size: size) { return f }
    let sysWeight: NSFont.Weight = {
        switch weight {
        case .regular:  return .regular
        case .medium:   return .medium
        case .semibold: return .semibold
        case .bold:     return .bold
        }
    }()
    return NSFont.systemFont(ofSize: size, weight: sysWeight)
}

func sfDisplay(_ weightName: String, size: CGFloat) -> NSFont {
    NSFont(name: "SFProDisplay-\(weightName)", size: size) ?? NSFont.systemFont(ofSize: size, weight: .bold)
}

func pingFang(_ weightName: String, size: CGFloat) -> NSFont {
    NSFont(name: "PingFangSC-\(weightName)", size: size) ?? NSFont.systemFont(ofSize: size, weight: .semibold)
}

func makeAttr(
    _ string: String,
    font: NSFont,
    color: NSColor,
    tracking: CGFloat = 0,
    alignment: NSTextAlignment = .left
) -> NSAttributedString {
    let p = NSMutableParagraphStyle()
    p.alignment = alignment
    p.lineBreakMode = .byWordWrapping
    return NSAttributedString(string: string, attributes: [
        .font: font,
        .foregroundColor: color,
        .kern: tracking,
        .paragraphStyle: p
    ])
}

func measureAttr(_ attr: NSAttributedString) -> NSSize {
    attr.boundingRect(with: NSSize(width: 5000, height: 2000), options: [.usesLineFragmentOrigin, .usesFontLeading]).size
}

func drawOpticallyCenteredLine(
    _ line: String,
    font: NSFont,
    color: NSColor,
    tracking: CGFloat = 0,
    centerX: CGFloat,
    top: CGFloat,
    H: CGFloat,
    opticalPunctFactor: CGFloat = 0.22
) {
    let attr = makeAttr(line, font: font, color: color, tracking: tracking, alignment: .left)
    let sz = measureAttr(attr)
    let hasTrailingFullWidthPunct = line.hasSuffix("，") || line.hasSuffix("。") || line.hasSuffix("、")
    let opticalShift: CGFloat = hasTrailingFullWidthPunct ? (font.pointSize * opticalPunctFactor) : 0.0
    let drawX = centerX - sz.width / 2.0 + opticalShift
    attr.draw(in: topRect(drawX, top, sz.width + 28, sz.height + 14, H))
}

// MARK: - Pure Vector SCP Foundation Insignia

func drawVectorSCPEmblem(
    centerX: CGFloat,
    centerTopY: CGFloat,
    size: CGFloat,
    H: CGFloat,
    inkColor: NSColor
) {
    let cy = H - centerTopY
    let k = size / 910.0
    func pt(_ sx: CGFloat, _ sy: CGFloat) -> NSPoint {
        NSPoint(x: centerX + (sx - 514.0) * k, y: cy - (sy - 513.0) * k)
    }

    let shield = NSBezierPath()
    shield.move(to: pt(395.289, 96.0296))
    shield.line(to: pt(632.452, 96.0296))
    shield.line(to: pt(655.420, 181.319))
    shield.line(to: pt(662.483, 184.244))
    shield.curve(to: pt(901.890, 542.607), controlPoint1: pt(807.623, 244.320), controlPoint2: pt(901.890, 385.496))
    shield.curve(to: pt(898.561, 593.256), controlPoint1: pt(901.890, 559.515), controlPoint2: pt(900.775, 576.498))
    shield.line(to: pt(897.566, 600.813))
    shield.line(to: pt(960.186, 663.433))
    shield.line(to: pt(841.978, 868.425))
    shield.line(to: pt(756.689, 845.532))
    shield.line(to: pt(750.637, 850.193))
    shield.curve(to: pt(514.222, 930.245), controlPoint1: pt(682.855, 902.189), controlPoint2: pt(599.511, 930.245))
    shield.curve(to: pt(277.807, 850.193), controlPoint1: pt(428.933, 930.245), controlPoint2: pt(345.889, 902.040))
    shield.line(to: pt(271.747, 845.532))
    shield.line(to: pt(186.458, 868.425))
    shield.line(to: pt(68.2509, 663.433))
    shield.line(to: pt(130.871, 600.813))
    shield.line(to: pt(129.876, 593.256))
    shield.curve(to: pt(126.547, 542.607), controlPoint1: pt(127.661, 576.423), controlPoint2: pt(126.547, 559.515))
    shield.curve(to: pt(365.954, 184.244), controlPoint1: pt(126.548, 385.496), controlPoint2: pt(220.813, 244.096))
    shield.line(to: pt(373.017, 181.319))
    shield.close()
    shield.lineWidth = 46.0 * k
    shield.lineJoinStyle = .miter
    shield.miterLimit = 6.0

    let ringCenter = pt(513.496, 541.926)
    let ringRadius = 246.889 * k
    let ring = NSBezierPath(ovalIn: NSRect(x: ringCenter.x - ringRadius, y: ringCenter.y - ringRadius, width: ringRadius * 2, height: ringRadius * 2))
    ring.lineWidth = 52.0 * k

    let arrows = NSBezierPath()
    let a1: [(CGFloat, CGFloat)] = [
        (491.052, 235.933), (491.052, 415.489), (453.046, 415.489),
        (513.496, 520.230), (573.947, 415.489), (535.941, 415.489),
        (535.939, 235.933)
    ]
    let a2: [(CGFloat, CGFloat)] = [
        (789.716, 675.485), (634.216, 585.707), (653.219, 552.793),
        (532.286, 552.774), (592.769, 657.496), (611.772, 624.582),
        (767.272, 714.358)
    ]
    let a3: [(CGFloat, CGFloat)] = [
        (259.721, 714.360), (415.221, 624.582), (434.224, 657.496),
        (494.707, 552.774), (373.773, 552.793), (392.776, 585.707),
        (237.278, 675.487)
    ]
    for poly in [a1, a2, a3] {
        arrows.move(to: pt(poly[0].0, poly[0].1))
        for p in poly.dropFirst() { arrows.line(to: pt(p.0, p.1)) }
        arrows.close()
    }

    inkColor.setStroke()
    shield.stroke()
    ring.stroke()
    inkColor.setFill()
    arrows.fill()
}

// MARK: - Physical Archival Folio Sheets

struct FolioSheetSpec {
    let centerX: CGFloat
    let centerTopY: CGFloat
    let width: CGFloat
    let height: CGFloat
    let angleDeg: CGFloat
    let fillTop: UInt32
    let fillBottom: UInt32
    let borderHex: UInt32
    let hasDossierPrint: Bool
    let marginSide: Int
    let hasIndexTab: Bool
    let punchHoleFillHex: UInt32
    let scale: CGFloat
}

func drawPhysicalFolioSheet(_ spec: FolioSheetSpec, canvasH H: CGFloat) {
    let s = spec.scale
    let cx = spec.centerX
    let cy = H - spec.centerTopY
    let w = spec.width
    let h = spec.height
    let rect = NSRect(x: -w / 2.0, y: -h / 2.0, width: w, height: h)
    let cornerR: CGFloat = 6.0 * s

    let sheetPath = NSBezierPath()
    if spec.hasIndexTab && spec.marginSide != 0 {
        let tabW: CGFloat = 24 * s
        let tabH: CGFloat = 220 * s
        let tabY0: CGFloat = 40 * s
        let x0 = rect.minX, x1 = rect.maxX, y0 = rect.minY, y1 = rect.maxY
        if spec.marginSide == 1 {
            sheetPath.move(to: NSPoint(x: x0, y: y0 + cornerR))
            sheetPath.line(to: NSPoint(x: x0, y: tabY0))
            sheetPath.line(to: NSPoint(x: x0 - tabW, y: tabY0 + 16 * s))
            sheetPath.line(to: NSPoint(x: x0 - tabW, y: tabY0 + tabH - 16 * s))
            sheetPath.line(to: NSPoint(x: x0, y: tabY0 + tabH))
            sheetPath.line(to: NSPoint(x: x0, y: y1 - cornerR))
            sheetPath.appendArc(withCenter: NSPoint(x: x0 + cornerR, y: y1 - cornerR), radius: cornerR, startAngle: 180, endAngle: 90, clockwise: true)
            sheetPath.line(to: NSPoint(x: x1 - cornerR, y: y1))
            sheetPath.appendArc(withCenter: NSPoint(x: x1 - cornerR, y: y1 - cornerR), radius: cornerR, startAngle: 90, endAngle: 0, clockwise: true)
            sheetPath.line(to: NSPoint(x: x1, y: y0 + cornerR))
            sheetPath.appendArc(withCenter: NSPoint(x: x1 - cornerR, y: y0 + cornerR), radius: cornerR, startAngle: 0, endAngle: 270, clockwise: true)
            sheetPath.line(to: NSPoint(x: x0 + cornerR, y: y0))
            sheetPath.appendArc(withCenter: NSPoint(x: x0 + cornerR, y: y0 + cornerR), radius: cornerR, startAngle: 270, endAngle: 180, clockwise: true)
            sheetPath.close()
        } else {
            sheetPath.move(to: NSPoint(x: x0 + cornerR, y: y0))
            sheetPath.line(to: NSPoint(x: x1 - cornerR, y: y0))
            sheetPath.appendArc(withCenter: NSPoint(x: x1 - cornerR, y: y0 + cornerR), radius: cornerR, startAngle: 270, endAngle: 0, clockwise: false)
            sheetPath.line(to: NSPoint(x: x1, y: -tabY0 - tabH))
            sheetPath.line(to: NSPoint(x: x1 + tabW, y: -tabY0 - tabH + 16 * s))
            sheetPath.line(to: NSPoint(x: x1 + tabW, y: -tabY0 - 16 * s))
            sheetPath.line(to: NSPoint(x: x1, y: -tabY0))
            sheetPath.line(to: NSPoint(x: x1, y: y1 - cornerR))
            sheetPath.appendArc(withCenter: NSPoint(x: x1 - cornerR, y: y1 - cornerR), radius: cornerR, startAngle: 0, endAngle: 90, clockwise: false)
            sheetPath.line(to: NSPoint(x: x0 + cornerR, y: y1))
            sheetPath.appendArc(withCenter: NSPoint(x: x0 + cornerR, y: y1 - cornerR), radius: cornerR, startAngle: 90, endAngle: 180, clockwise: false)
            sheetPath.line(to: NSPoint(x: x0, y: y0 + cornerR))
            sheetPath.appendArc(withCenter: NSPoint(x: x0 + cornerR, y: y0 + cornerR), radius: cornerR, startAngle: 180, endAngle: 270, clockwise: false)
            sheetPath.close()
        }
    } else {
        sheetPath.appendRoundedRect(rect, xRadius: cornerR, yRadius: cornerR)
    }

    NSGraphicsContext.saveGraphicsState()
    let xform = NSAffineTransform()
    xform.translateX(by: cx, yBy: cy)
    xform.rotate(byDegrees: -spec.angleDeg)
    xform.concat()

    for pass in 0..<2 {
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow()
        if pass == 0 {
            sh.shadowColor = hex(0x161613, 0.085)
            sh.shadowBlurRadius = 34 * s
            sh.shadowOffset = NSSize(width: 10 * s, height: -16 * s)
        } else {
            sh.shadowColor = hex(0x161613, 0.065)
            sh.shadowBlurRadius = 5 * s
            sh.shadowOffset = NSSize(width: 1.5 * s, height: -2.5 * s)
        }
        sh.set()
        hex(spec.fillTop).setFill()
        sheetPath.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    NSGraphicsContext.saveGraphicsState()
    sheetPath.addClip()
    let paperGrad = NSGradient(starting: hex(spec.fillTop), ending: hex(spec.fillBottom))!
    paperGrad.draw(in: rect.insetBy(dx: -30 * s, dy: 0), angle: -90)

    if spec.hasDossierPrint {
        let marginInset: CGFloat = 96 * s
        let foldX: CGFloat = spec.marginSide < 0 ? (rect.maxX - marginInset) : (rect.minX + marginInset)

        let crease1 = NSBezierPath()
        crease1.move(to: NSPoint(x: foldX, y: rect.minY + 48 * s))
        crease1.line(to: NSPoint(x: foldX, y: rect.maxY - 48 * s))
        crease1.lineWidth = 1.1 * s
        hex(0xD8D7CF, 0.95).setStroke()
        crease1.stroke()

        let crease2 = NSBezierPath()
        crease2.move(to: NSPoint(x: foldX + 1.3 * s, y: rect.minY + 48 * s))
        crease2.line(to: NSPoint(x: foldX + 1.3 * s, y: rect.maxY - 48 * s))
        crease2.lineWidth = 1.1 * s
        hex(0xFFFFFF, 0.95).setStroke()
        crease2.stroke()

        let holeCenterX: CGFloat = spec.marginSide < 0 ? (rect.maxX - marginInset * 0.48) : (rect.minX + marginInset * 0.48)
        let holeR: CGFloat = 12.5 * s
        for hy in [CGFloat(155.0) * s, CGFloat(-155.0) * s] {
            let hRect = NSRect(x: holeCenterX - holeR, y: hy - holeR, width: holeR * 2, height: holeR * 2)
            let hPath = NSBezierPath(ovalIn: hRect)
            hex(spec.punchHoleFillHex).setFill()
            hPath.fill()

            NSGraphicsContext.saveGraphicsState()
            hPath.addClip()
            let innerHole = NSBezierPath(ovalIn: hRect.offsetBy(dx: 1.5 * s, dy: -2.0 * s))
            hex(0xCFCFC7).setStroke()
            innerHole.lineWidth = 2.4 * s
            innerHole.stroke()
            NSGraphicsContext.restoreGraphicsState()

            hex(0xD2D1C9).setStroke()
            hPath.lineWidth = 1.0 * s
            hPath.stroke()
        }

        let colLeft = spec.marginSide < 0 ? (rect.minX + 70 * s) : (foldX + 46 * s)
        let colRight = spec.marginSide < 0 ? (foldX - 46 * s) : (rect.maxX - 70 * s)
        let colW = colRight - colLeft

        let boxH: CGFloat = 108 * s
        let boxTopY = rect.maxY - 96 * s
        let boxRect = NSRect(x: colLeft, y: boxTopY - boxH, width: colW, height: boxH)
        let boxPath = NSBezierPath(rect: boxRect)
        hex(0x141413, 0.13).setStroke()
        boxPath.lineWidth = 1.05 * s
        boxPath.stroke()

        let midY = boxRect.minY + boxH * 0.52
        let splitLine = NSBezierPath()
        splitLine.move(to: NSPoint(x: boxRect.minX, y: midY))
        splitLine.line(to: NSPoint(x: boxRect.maxX, y: midY))
        let splitX = spec.marginSide < 0 ? (boxRect.maxX - 165 * s) : (boxRect.minX + 165 * s)
        splitLine.move(to: NSPoint(x: splitX, y: midY))
        splitLine.line(to: NSPoint(x: splitX, y: boxRect.maxY))
        splitLine.lineWidth = 0.95 * s
        hex(0x141413, 0.11).setStroke()
        splitLine.stroke()

        hex(0xE3E2DA).setFill()
        if spec.marginSide < 0 {
            NSBezierPath(roundedRect: NSRect(x: splitX + 20 * s, y: midY + 18 * s, width: 112 * s, height: 14 * s), xRadius: 2 * s, yRadius: 2 * s).fill()
            NSBezierPath(roundedRect: NSRect(x: boxRect.maxX - 240 * s, y: boxRect.minY + 19 * s, width: 215 * s, height: 13 * s), xRadius: 2 * s, yRadius: 2 * s).fill()
        } else {
            NSBezierPath(roundedRect: NSRect(x: boxRect.minX + 22 * s, y: midY + 18 * s, width: 108 * s, height: 14 * s), xRadius: 2 * s, yRadius: 2 * s).fill()
            NSBezierPath(roundedRect: NSRect(x: boxRect.minX + 22 * s, y: boxRect.minY + 19 * s, width: 205 * s, height: 13 * s), xRadius: 2 * s, yRadius: 2 * s).fill()
        }

        let stepY: CGFloat = 54 * s
        var ry = boxRect.minY - 56 * s
        var rowIdx = 0
        while ry > rect.minY + 110 * s {
            let rl = NSBezierPath()
            rl.move(to: NSPoint(x: colLeft, y: ry))
            rl.line(to: NSPoint(x: colRight, y: ry))
            rl.lineWidth = (rowIdx % 5 == 0 ? 1.05 : 0.8) * s
            hex(0x141413, rowIdx % 5 == 0 ? 0.115 : 0.072).setStroke()
            rl.stroke()
            ry -= stepY
            rowIdx += 1
        }

        let tickLen: CGFloat = 14 * s
        let tickInset: CGFloat = 34 * s
        let cornerX = spec.marginSide < 0 ? (rect.maxX - tickInset) : (rect.minX + tickInset)
        let dirX: CGFloat = spec.marginSide < 0 ? -1.0 : 1.0
        for (cyTick, dirY) in [(rect.maxY - tickInset, CGFloat(-1.0)), (rect.minY + tickInset, CGFloat(1.0))] {
            let t = NSBezierPath()
            t.move(to: NSPoint(x: cornerX + dirX * tickLen, y: cyTick))
            t.line(to: NSPoint(x: cornerX, y: cyTick))
            t.line(to: NSPoint(x: cornerX, y: cyTick + dirY * tickLen))
            t.lineWidth = 1.05 * s
            hex(0x141413, 0.22).setStroke()
            t.stroke()
        }
    }
    NSGraphicsContext.restoreGraphicsState()

    hex(0xFFFFFF, 0.90).setStroke()
    sheetPath.lineWidth = 2.2 * s
    sheetPath.stroke()

    hex(spec.borderHex, 0.95).setStroke()
    sheetPath.lineWidth = 1.15 * s
    sheetPath.stroke()

    NSGraphicsContext.restoreGraphicsState()
}

// MARK: - Localized Copy Table

let locales = ["zh-Hans", "ja", "en"]
let scenes = ["browse", "search", "read", "comments"]

struct HeroCopy {
    let headerTagline: String
    let headerSize: CGFloat
    let headerTracking: CGFloat
    let searchTitle: String
    let searchTitleSize: CGFloat
    let searchSub: String
    let searchSubSize: CGFloat
    let searchSubTracking: CGFloat
}

let heroCopy: [String: HeroCopy] = [
    "zh-Hans": HeroCopy(
        headerTagline: "翻开档案，读见未知。",
        headerSize: 64,
        headerTracking: 3.2,
        searchTitle: "SCP 档案阅读器",
        searchTitleSize: 102,
        searchSub: "浏览 · 搜索 · 离线阅读",
        searchSubSize: 42,
        searchSubTracking: 2.2
    ),
    "ja": HeroCopy(
        headerTagline: "未知を、読み解く。",
        headerSize: 64,
        headerTracking: 2.8,
        searchTitle: "SCPを読むアプリ",
        searchTitleSize: 96,
        searchSub: "閲覧・検索・オフライン読書",
        searchSubSize: 40,
        searchSubTracking: 1.4
    ),
    "en": HeroCopy(
        headerTagline: "Read the unknown.",
        headerSize: 68,
        headerTracking: -0.6,
        searchTitle: "Your SCP reader.",
        searchTitleSize: 98,
        searchSub: "Browse · Search · Read offline",
        searchSubSize: 40,
        searchSubTracking: 0.2
    )
]

struct SceneCopy {
    let line1: String
    let line2: String
    let subtitle: String
    let label: String
    var joinedHeadline: String {
        line1.isEmpty ? line2 : (line1 + (line1.allSatisfy({ $0.isASCII }) ? " " : "") + line2)
    }
}

let screenshotCopy: [String: [SceneCopy]] = [
    "zh-Hans": [
        SceneCopy(line1: "所有档案，",   line2: "随手翻阅。", subtitle: "从站点到系列，轻松开启探索。",       label: "01 · 浏览站点与系列"),
        SceneCopy(line1: "想找的档案，", line2: "一搜即达。", subtitle: "按标题与内容，找到下一篇想读的故事。", label: "02 · 搜索档案与标签"),
        SceneCopy(line1: "让阅读，",     line2: "回归内容。", subtitle: "插图、图注与正文，完整呈现档案。",     label: "03 · 图文原版阅读"),
        SceneCopy(line1: "读完故事，",   line2: "再看讨论。", subtitle: "在档案中直接查看读者评论。",         label: "04 · 档案读者评论")
    ],
    "ja": [
        SceneCopy(line1: "気になる記録を、", line2: "次々と。",       subtitle: "サイトからシリーズへ、広がる探索。",         label: "01 · 閲覧"),
        SceneCopy(line1: "読みたい記録を、", line2: "すぐ検索。",     subtitle: "タイトルや本文から、次の一編へ。",           label: "02 · 検索"),
        SceneCopy(line1: "読むことに、",     line2: "集中しよう。",   subtitle: "画像も、見出しも。記録をそのままに。",       label: "03 · 読書"),
        SceneCopy(line1: "物語の先に、",     line2: "みんなの声。",   subtitle: "記事からそのままコメントをチェック。",       label: "04 · コメント")
    ],
    "en": [
        SceneCopy(line1: "An archive.",    line2: "Endless discovery.", subtitle: "Explore sites, series, and stories.",     label: "01 · BROWSE"),
        SceneCopy(line1: "Find your",      line2: "next read.",         subtitle: "Search titles and content. Discover more.", label: "02 · SEARCH"),
        SceneCopy(line1: "Just you.",      line2: "And the unknown.",   subtitle: "Images, captions, and stories. All in view.", label: "03 · READ"),
        SceneCopy(line1: "The story ends.", line2: "Discussion begins.", subtitle: "Read the comments, right inside the app.", label: "04 · COMMENTS")
    ]
]

// MARK: - 1. Creative Assets (6 PNGs)

func buildCreativeAssets() throws {
    let ink = hex(0x141413)
    let slate = hex(0x5A5A55)

    for loc in locales {
        let hc = heroCopy[loc]!

        // Header 3840x1646
        let headerImg = makeCanvas(width: 3840, height: 1646) { cg, fW, fH in
            drawArchivalPaperBackdrop(cg: cg, width: fW, height: fH, centerHex: 0xF6F6F3, edgeHex: 0xEBEBE5)
            let leftStack: [FolioSheetSpec] = [
                FolioSheetSpec(centerX: 165, centerTopY: 1030, width: 1120, height: 1480, angleDeg: -8.2, fillTop: 0xE2E1DA, fillBottom: 0xDBD9D1, borderHex: 0xCCCCC3, hasDossierPrint: false, marginSide: -1, hasIndexTab: true, punchHoleFillHex: 0xE2E1DA, scale: 1.0),
                FolioSheetSpec(centerX: 200, centerTopY: 965,  width: 1080, height: 1440, angleDeg: -4.6, fillTop: 0xF2F2ED, fillBottom: 0xEAEAE4, borderHex: 0xD6D5CD, hasDossierPrint: false, marginSide: 0,  hasIndexTab: false, punchHoleFillHex: 0xE2E1DA, scale: 1.0),
                FolioSheetSpec(centerX: 195, centerTopY: 925,  width: 1040, height: 1400, angleDeg: -2.1, fillTop: 0xFDFDFB, fillBottom: 0xF7F7F3, borderHex: 0xD5D4CC, hasDossierPrint: true,  marginSide: -1, hasIndexTab: false, punchHoleFillHex: 0xECECE6, scale: 1.0)
            ]
            let rightStack: [FolioSheetSpec] = [
                FolioSheetSpec(centerX: 3675, centerTopY: 625, width: 1120, height: 1460, angleDeg: 6.8, fillTop: 0xE2E1DA, fillBottom: 0xDBD9D1, borderHex: 0xCCCCC3, hasDossierPrint: false, marginSide: 0, hasIndexTab: false, punchHoleFillHex: 0xE2E1DA, scale: 1.0),
                FolioSheetSpec(centerX: 3645, centerTopY: 695, width: 1080, height: 1420, angleDeg: 3.6, fillTop: 0xF1F1EC, fillBottom: 0xE9E9E3, borderHex: 0xD6D5CD, hasDossierPrint: false, marginSide: 1, hasIndexTab: true,  punchHoleFillHex: 0xE2E1DA, scale: 1.0),
                FolioSheetSpec(centerX: 3660, centerTopY: 740, width: 1040, height: 1380, angleDeg: 1.5, fillTop: 0xFDFDFB, fillBottom: 0xF7F7F3, borderHex: 0xD5D4CC, hasDossierPrint: true,  marginSide: 1, hasIndexTab: false, punchHoleFillHex: 0xECECE6, scale: 1.0)
            ]
            for s in leftStack + rightStack {
                drawPhysicalFolioSheet(s, canvasH: fH)
            }
            applyPaperGrainOverlay(width: fW, height: fH, opacity: 0.94)

            let wordmark = makeAttr("SCPHub", font: sfDisplay("Bold", size: 164), color: ink, tracking: -3.8)
            let wmSize = measureAttr(wordmark)
            let logoSize: CGFloat = 170
            let gap: CGFloat = 36
            let totalW = logoSize + gap + wmSize.width
            let startX = (fW - totalW) / 2.0
            let brandCenterY: CGFloat = 736

            drawVectorSCPEmblem(centerX: startX + logoSize / 2.0, centerTopY: brandCenterY, size: logoSize, H: fH, inkColor: ink)
            wordmark.draw(in: topRect(startX + logoSize + gap, brandCenterY - wmSize.height / 2.0 - 4, wmSize.width + 36, wmSize.height + 16, fH))

            drawOpticallyCenteredLine(
                hc.headerTagline,
                font: localizedFont(locale: loc, weight: .medium, size: hc.headerSize),
                color: slate,
                tracking: hc.headerTracking,
                centerX: fW / 2.0,
                top: 882,
                H: fH,
                opticalPunctFactor: loc == "en" ? 0.0 : 0.22
            )
        }
        try saveRawPNG(headerImg, to: root.appendingPathComponent("Header-\(loc)-3840x1646.png"))

        // Search Results 1920x1280
        let searchImg = makeCanvas(width: 1920, height: 1280) { cg, fW, fH in
            drawArchivalPaperBackdrop(cg: cg, width: fW, height: fH, centerHex: 0xF6F6F3, edgeHex: 0xEBEBE5)
            let leftStack: [FolioSheetSpec] = [
                FolioSheetSpec(centerX: -125, centerTopY: 800, width: 760, height: 1080, angleDeg: -7.5, fillTop: 0xE2E1DA, fillBottom: 0xDBD9D1, borderHex: 0xCCCCC3, hasDossierPrint: false, marginSide: -1, hasIndexTab: true, punchHoleFillHex: 0xE2E1DA, scale: 0.72),
                FolioSheetSpec(centerX: -102, centerTopY: 750, width: 740, height: 1050, angleDeg: -4.2, fillTop: 0xF2F2ED, fillBottom: 0xEAEAE4, borderHex: 0xD6D5CD, hasDossierPrint: false, marginSide: 0,  hasIndexTab: false, punchHoleFillHex: 0xE2E1DA, scale: 0.72),
                FolioSheetSpec(centerX: -108, centerTopY: 720, width: 720, height: 1020, angleDeg: -1.8, fillTop: 0xFDFDFB, fillBottom: 0xF7F7F3, borderHex: 0xD5D4CC, hasDossierPrint: true,  marginSide: -1, hasIndexTab: false, punchHoleFillHex: 0xECECE6, scale: 0.72)
            ]
            let rightStack: [FolioSheetSpec] = [
                FolioSheetSpec(centerX: 2045, centerTopY: 495, width: 760, height: 1060, angleDeg: 6.2, fillTop: 0xE2E1DA, fillBottom: 0xDBD9D1, borderHex: 0xCCCCC3, hasDossierPrint: false, marginSide: 0, hasIndexTab: false, punchHoleFillHex: 0xE2E1DA, scale: 0.72),
                FolioSheetSpec(centerX: 2022, centerTopY: 548, width: 740, height: 1030, angleDeg: 3.3, fillTop: 0xF1F1EC, fillBottom: 0xE9E9E3, borderHex: 0xD6D5CD, hasDossierPrint: false, marginSide: 1, hasIndexTab: true,  punchHoleFillHex: 0xE2E1DA, scale: 0.72),
                FolioSheetSpec(centerX: 2036, centerTopY: 580, width: 720, height: 1000, angleDeg: 1.4, fillTop: 0xFDFDFB, fillBottom: 0xF7F7F3, borderHex: 0xD5D4CC, hasDossierPrint: true,  marginSide: 1, hasIndexTab: false, punchHoleFillHex: 0xECECE6, scale: 0.72)
            ]
            for s in leftStack + rightStack {
                drawPhysicalFolioSheet(s, canvasH: fH)
            }
            applyPaperGrainOverlay(width: fW, height: fH, opacity: 0.92)

            let wordmark = makeAttr("SCPHub", font: sfDisplay("Bold", size: 70), color: ink, tracking: -1.8)
            let wmSize = measureAttr(wordmark)
            let logoSize: CGFloat = 72
            let gap: CGFloat = 18
            let totalW = logoSize + gap + wmSize.width
            let startX = (fW - totalW) / 2.0
            let brandCenterY: CGFloat = 488

            drawVectorSCPEmblem(centerX: startX + logoSize / 2.0, centerTopY: brandCenterY, size: logoSize, H: fH, inkColor: ink)
            wordmark.draw(in: topRect(startX + logoSize + gap, brandCenterY - wmSize.height / 2.0 - 2, wmSize.width + 20, wmSize.height + 10, fH))

            drawOpticallyCenteredLine(
                hc.searchTitle,
                font: localizedFont(locale: loc, weight: .semibold, size: hc.searchTitleSize),
                color: ink,
                tracking: loc == "en" ? -2.0 : -1.4,
                centerX: fW / 2.0,
                top: 560,
                H: fH,
                opticalPunctFactor: 0.0
            )
            drawOpticallyCenteredLine(
                hc.searchSub,
                font: localizedFont(locale: loc, weight: .regular, size: hc.searchSubSize),
                color: slate,
                tracking: hc.searchSubTracking,
                centerX: fW / 2.0,
                top: 718,
                H: fH,
                opticalPunctFactor: 0.0
            )
        }
        try saveRawPNG(searchImg, to: root.appendingPathComponent("SearchResults-\(loc)-1920x1280.png"))
        print("Rendered CreativeAssets for \(loc)")
    }
}

// MARK: - 2. Slender Matte-Graphite Hardware Frames

func drawSlenderMatteIPhone(capture: NSImage, screenX: CGFloat, screenTopY: CGFloat, screenW: CGFloat, canvasH H: CGFloat) {
    let scale = screenW / capture.size.width
    let drawnScreenH = capture.size.height * scale
    let chassisScreenH = max(drawnScreenH, (H - screenTopY) + 220)

    let maskThick: CGFloat = 10.5
    let rimThick: CGFloat = 3.5
    let totalBezel = maskThick + rimThick
    let screenRadius: CGFloat = 102
    let maskRadius = screenRadius + maskThick
    let outerRadius = screenRadius + totalBezel

    let screenRect = topRect(screenX, screenTopY, screenW, chassisScreenH, H)
    let maskRect = screenRect.insetBy(dx: -maskThick, dy: -maskThick)
    let outerRect = screenRect.insetBy(dx: -totalBezel, dy: -totalBezel)

    let outerPath = NSBezierPath(roundedRect: outerRect, xRadius: outerRadius, yRadius: outerRadius)
    let maskPath = NSBezierPath(roundedRect: maskRect, xRadius: maskRadius, yRadius: maskRadius)
    let screenClip = NSBezierPath(roundedRect: screenRect, xRadius: screenRadius, yRadius: screenRadius)

    for (alpha, blur, dy) in [(CGFloat(0.095), CGFloat(82), CGFloat(-26)), (0.068, 28, -9), (0.055, 7, -2)] {
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow()
        sh.shadowColor = hex(0x141412, alpha)
        sh.shadowBlurRadius = blur
        sh.shadowOffset = NSSize(width: 0, height: dy)
        sh.set()
        hex(0x1E1E20).setFill()
        outerPath.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    hex(0x2B2B2E).setFill()
    let lx = outerRect.minX - 2.2
    let rx = outerRect.maxX - 0.8
    for (bx, bTop, bH) in [(lx, screenTopY + 235, 58.0), (lx, screenTopY + 336, 112.0), (lx, screenTopY + 474, 112.0), (rx, screenTopY + 365, 174.0)] {
        NSBezierPath(roundedRect: topRect(bx, bTop, 3.0, bH, H), xRadius: 1.5, yRadius: 1.5).fill()
    }

    NSGraphicsContext.saveGraphicsState()
    outerPath.addClip()
    NSGradient(colorsAndLocations:
        (hex(0x37373A), 0.0),
        (hex(0x232326), 0.35),
        (hex(0x1B1B1D), 0.75),
        (hex(0x2D2D30), 1.0)
    )!.draw(in: outerRect, angle: -40)
    NSGraphicsContext.restoreGraphicsState()

    hex(0x4A4A4F, 0.55).setStroke()
    outerPath.lineWidth = 1.0
    outerPath.stroke()

    hex(0x0B0B0C).setFill()
    maskPath.fill()

    NSGraphicsContext.saveGraphicsState()
    screenClip.addClip()
    NSColor.white.setFill()
    screenRect.fill()
    capture.draw(in: topRect(screenX, screenTopY, screenW, drawnScreenH, H), from: .zero, operation: .sourceOver, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()

    hex(0x000000, 0.10).setStroke()
    screenClip.lineWidth = 1.0
    screenClip.stroke()
}

func drawSlenderMatteIPad(capture: NSImage, zoneTop: CGFloat, zoneH: CGFloat, maxW: CGFloat, maxH: CGFloat, canvasW fW: CGFloat, canvasH fH: CGFloat) {
    let ratio = capture.size.width / capture.size.height
    var screenW = maxW
    var screenH = screenW / ratio
    if screenH > maxH {
        screenH = maxH
        screenW = screenH * ratio
    }
    let screenX = (fW - screenW) / 2.0
    let screenTop = zoneTop + (zoneH - screenH) / 2.0

    let maskThick: CGFloat = 18
    let rimThick: CGFloat = 4
    let totalBezel = maskThick + rimThick
    let screenRadius: CGFloat = 30
    let outerRadius = screenRadius + totalBezel

    let screenRect = topRect(screenX, screenTop, screenW, screenH, fH)
    let maskRect = screenRect.insetBy(dx: -maskThick, dy: -maskThick)
    let outerRect = screenRect.insetBy(dx: -totalBezel, dy: -totalBezel)

    let outerPath = NSBezierPath(roundedRect: outerRect, xRadius: outerRadius, yRadius: outerRadius)
    let maskPath = NSBezierPath(roundedRect: maskRect, xRadius: screenRadius + maskThick, yRadius: screenRadius + maskThick)
    let screenClip = NSBezierPath(roundedRect: screenRect, xRadius: screenRadius, yRadius: screenRadius)

    for (alpha, blur, dy) in [(CGFloat(0.10), CGFloat(84), CGFloat(-28)), (0.068, 28, -10), (0.055, 7, -2)] {
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow()
        sh.shadowColor = hex(0x141412, alpha)
        sh.shadowBlurRadius = blur
        sh.shadowOffset = NSSize(width: 0, height: dy)
        sh.set()
        hex(0x1E1E20).setFill()
        outerPath.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    NSGraphicsContext.saveGraphicsState()
    outerPath.addClip()
    NSGradient(colorsAndLocations:
        (hex(0x363639), 0.0),
        (hex(0x212124), 0.40),
        (hex(0x19191B), 0.80),
        (hex(0x2B2B2E), 1.0)
    )!.draw(in: outerRect, angle: -35)
    NSGraphicsContext.restoreGraphicsState()

    hex(0x48484D, 0.5).setStroke()
    outerPath.lineWidth = 1.0
    outerPath.stroke()

    hex(0x0B0B0C).setFill()
    maskPath.fill()

    NSGraphicsContext.saveGraphicsState()
    screenClip.addClip()
    NSColor.white.setFill()
    screenRect.fill()
    capture.draw(in: screenRect, from: .zero, operation: .sourceOver, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()

    hex(0xFFFFFF, 0.08).setStroke()
    screenClip.lineWidth = 1.0
    screenClip.stroke()
}

func drawMacWindow(capture: NSImage, zoneTop: CGFloat, zoneH: CGFloat, maxW: CGFloat, maxH: CGFloat, canvasW fW: CGFloat, canvasH fH: CGFloat) {
    let ratio = capture.size.width / capture.size.height
    var winW = maxW
    var winH = winW / ratio
    if winH > maxH {
        winH = maxH
        winW = winH * ratio
    }
    let winX = (fW - winW) / 2.0
    let winTop = zoneTop + (zoneH - winH) / 2.0
    let winRadius: CGFloat = 20

    let winRect = topRect(winX, winTop, winW, winH, fH)
    let winPath = NSBezierPath(roundedRect: winRect, xRadius: winRadius, yRadius: winRadius)

    for (alpha, blur, dy) in [(CGFloat(0.14), CGFloat(92), CGFloat(-34)), (0.085, 30, -11), (0.07, 6, -2)] {
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow()
        sh.shadowColor = hex(0x121210, alpha)
        sh.shadowBlurRadius = blur
        sh.shadowOffset = NSSize(width: 0, height: dy)
        sh.set()
        hex(0x1A1A1C).setFill()
        winPath.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    NSGraphicsContext.saveGraphicsState()
    winPath.addClip()
    capture.draw(in: winRect, from: .zero, operation: .sourceOver, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()

    let innerPath = NSBezierPath(roundedRect: winRect.insetBy(dx: 0.75, dy: 0.75), xRadius: winRadius - 0.75, yRadius: winRadius - 0.75)
    hex(0xFFFFFF, 0.14).setStroke()
    innerPath.lineWidth = 1.2
    innerPath.stroke()

    hex(0x000000, 0.22).setStroke()
    winPath.lineWidth = 1.0
    winPath.stroke()
}

// MARK: - 3. All 36 Screenshots

func buildAllScreenshots() throws {
    let ink = hex(0x121211)
    let subInk = hex(0x6B6B66)

    for loc in locales {
        let copyList = screenshotCopy[loc]!
        let iphoneHeadSize: CGFloat = loc == "en" ? 86 : (loc == "ja" ? 84 : 92)
        let iphoneHeadTop1: CGFloat = loc == "en" ? 248 : 244
        let iphoneHeadGap: CGFloat = loc == "en" ? 108 : 120
        let iphoneSubSize: CGFloat = loc == "en" ? 34 : (loc == "ja" ? 33 : 35)
        let iphoneSubTop: CGFloat = loc == "en" ? 504 : 522

        let ipadHeadSize: CGFloat = loc == "en" ? 84 : (loc == "ja" ? 82 : 88)
        let macHeadSize: CGFloat = loc == "en" ? 80 : (loc == "ja" ? 78 : 84)

        for (i, scene) in scenes.enumerated() {
            let c = copyList[i]
            let idx = String(format: "%02d", i + 1)

            // iPhone 1206x2622
            let iPhoneCapture = NSImage(contentsOf: capturesDir.appendingPathComponent("iPhone-\(loc)-\(idx)-\(scene).png"))!
            let iPhoneImg = makeCanvas(width: 1206, height: 2622) { cg, fW, fH in
                drawArchivalPaperBackdrop(cg: cg, width: fW, height: fH, centerHex: 0xF6F6F4, edgeHex: 0xEFEFEC)
                applyPaperGrainOverlay(width: fW, height: fH, opacity: 0.88)

                let hf = localizedFont(locale: loc, weight: .semibold, size: iphoneHeadSize)
                let tracking: CGFloat = loc == "en" ? -1.8 : -1.6
                drawOpticallyCenteredLine(c.line1, font: hf, color: ink, tracking: tracking, centerX: fW / 2.0, top: iphoneHeadTop1, H: fH, opticalPunctFactor: loc == "en" ? 0.0 : 0.22)
                drawOpticallyCenteredLine(c.line2, font: hf, color: ink, tracking: tracking, centerX: fW / 2.0, top: iphoneHeadTop1 + iphoneHeadGap, H: fH, opticalPunctFactor: loc == "en" ? 0.0 : 0.22)

                let sf = localizedFont(locale: loc, weight: .regular, size: iphoneSubSize)
                drawOpticallyCenteredLine(c.subtitle, font: sf, color: subInk, tracking: loc == "en" ? -0.1 : 0.5, centerX: fW / 2.0, top: iphoneSubTop, H: fH, opticalPunctFactor: loc == "en" ? 0.0 : 0.22)

                let screenW: CGFloat = 1054
                drawSlenderMatteIPhone(capture: iPhoneCapture, screenX: (fW - screenW) / 2.0, screenTopY: 835.2, screenW: screenW, canvasH: fH)
            }
            try saveRawPNG(iPhoneImg, to: screenshotsRoot.appendingPathComponent("iPhone/\(loc)/\(idx)-\(scene)-1206x2622.png"))

            // iPad 2752x2064
            let iPadCapture = NSImage(contentsOf: capturesDir.appendingPathComponent("iPad-\(loc)-\(idx)-\(scene).png"))!
            let iPadImg = makeCanvas(width: 2752, height: 2064) { cg, fW, fH in
                drawArchivalPaperBackdrop(cg: cg, width: fW, height: fH, centerHex: 0xF6F6F4, edgeHex: 0xEFEFEC)
                applyPaperGrainOverlay(width: fW, height: fH, opacity: 0.88)

                drawOpticallyCenteredLine(
                    c.joinedHeadline,
                    font: localizedFont(locale: loc, weight: .semibold, size: ipadHeadSize),
                    color: ink,
                    tracking: loc == "en" ? -1.8 : -1.6,
                    centerX: fW / 2.0,
                    top: 116,
                    H: fH,
                    opticalPunctFactor: loc == "en" ? 0.0 : 0.22
                )
                drawOpticallyCenteredLine(
                    c.subtitle,
                    font: localizedFont(locale: loc, weight: .regular, size: 38),
                    color: subInk,
                    tracking: loc == "en" ? -0.1 : 0.6,
                    centerX: fW / 2.0,
                    top: 248,
                    H: fH,
                    opticalPunctFactor: loc == "en" ? 0.0 : 0.22
                )

                let maxW: CGFloat = (scene == "browse") ? 2040 : (scene == "read" ? 2040 : 2240)
                let maxH: CGFloat = (scene == "browse") ? 1530 : (scene == "read" ? 1520 : 1500)
                drawSlenderMatteIPad(capture: iPadCapture, zoneTop: 414, zoneH: 1530, maxW: maxW, maxH: maxH, canvasW: fW, canvasH: fH)
            }
            try saveRawPNG(iPadImg, to: screenshotsRoot.appendingPathComponent("iPad/\(loc)/\(idx)-\(scene)-2752x2064.png"))

            // Mac 2880x1800
            let macCapture = NSImage(contentsOf: capturesDir.appendingPathComponent("Mac-\(loc)-\(idx)-\(scene).png"))!
            let macImg = makeCanvas(width: 2880, height: 1800) { cg, fW, fH in
                drawArchivalPaperBackdrop(cg: cg, width: fW, height: fH, centerHex: 0xF6F6F4, edgeHex: 0xEFEFEC)
                applyPaperGrainOverlay(width: fW, height: fH, opacity: 0.88)

                drawOpticallyCenteredLine(
                    c.joinedHeadline,
                    font: localizedFont(locale: loc, weight: .semibold, size: macHeadSize),
                    color: ink,
                    tracking: loc == "en" ? -1.8 : -1.6,
                    centerX: fW / 2.0,
                    top: 98,
                    H: fH,
                    opticalPunctFactor: loc == "en" ? 0.0 : 0.22
                )
                drawOpticallyCenteredLine(
                    c.subtitle,
                    font: localizedFont(locale: loc, weight: .regular, size: 36),
                    color: subInk,
                    tracking: loc == "en" ? -0.1 : 0.6,
                    centerX: fW / 2.0,
                    top: 224,
                    H: fH,
                    opticalPunctFactor: loc == "en" ? 0.0 : 0.22
                )

                drawMacWindow(capture: macCapture, zoneTop: 358, zoneH: 1344, maxW: 2360, maxH: 1344, canvasW: fW, canvasH: fH)
            }
            try saveRawPNG(macImg, to: screenshotsRoot.appendingPathComponent("Mac/\(loc)/\(idx)-\(scene)-2880x1800.png"))
        }
        print("Rendered 12 screenshots for \(loc)")
    }
}

// MARK: - 4. Review Contact Sheets (5 Boards)

func drawRoundedCard(
    image: NSImage,
    x: CGFloat,
    top: CGFloat,
    w: CGFloat,
    h: CGFloat,
    H: CGFloat,
    radius: CGFloat = 14,
    safeBoxNormalized: (x0: CGFloat, y0: CGFloat, x1: CGFloat, y1: CGFloat)? = nil,
    safeLabel: String? = nil
) {
    let rect = topRect(x, top, w, h, H)
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow()
    sh.shadowColor = hex(0x141412, 0.07)
    sh.shadowBlurRadius = 18
    sh.shadowOffset = NSSize(width: 0, height: -5)
    sh.set()
    NSColor.white.setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    path.addClip()
    image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
    if let sb = safeBoxNormalized {
        let sx0 = x + sb.x0 * w
        let sy0 = top + sb.y0 * h
        let sw = (sb.x1 - sb.x0) * w
        let shBox = (sb.y1 - sb.y0) * h
        hex(0x141412, 0.08).setFill()
        topRect(x, top, w, sy0 - top, H).fill()
        topRect(x, sy0 + shBox, w, (top + h) - (sy0 + shBox), H).fill()
        topRect(x, sy0, sx0 - x, shBox, H).fill()
        topRect(sx0 + sw, sy0, (x + w) - (sx0 + sw), shBox, H).fill()

        let safePath = NSBezierPath(rect: topRect(sx0, sy0, sw, shBox, H))
        hex(0x0E9F4D, 0.95).setStroke()
        safePath.lineWidth = 3.0
        safePath.stroke()

        if let lbl = safeLabel {
            makeAttr(lbl, font: sfDisplay("Medium", size: 15), color: hex(0x0B7A3B))
                .draw(in: topRect(sx0 + 8, sy0 + 6, sw - 16, 22, H))
        }
    }
    NSGraphicsContext.restoreGraphicsState()

    hex(0x141412, 0.12).setStroke()
    path.lineWidth = 1.0
    path.stroke()
}

func buildReviewBoards() throws {
    let boardBg = hex(0xECECE8)
    let ink = hex(0x141413)
    let muted = hex(0x5E5E59)

    // 1. overview.png + safe-area-overview.png (3 locales x Header + SearchResults)
    for (filename, withSafe) in [("overview.png", false), ("safe-area-overview.png", true)] {
        let pad: CGFloat = 64, gap: CGFloat = 42
        let colW: CGFloat = 920
        let hdrH: CGFloat = colW * 1646.0 / 3840.0
        let srH: CGFloat = colW * 1280.0 / 1920.0
        let W = Int(pad * 2 + colW * 3 + gap * 2)
        let H = Int(170 + hdrH + 56 + srH + 96)

        let img = makeCanvas(width: W, height: H) { _, fW, fH in
            boardBg.setFill()
            NSRect(x: 0, y: 0, width: fW, height: fH).fill()

            let title = withSafe
                ? "SCPHub · 方案 2 v2 创意素材安全区校验 (Header & Search Results · 3 Locales)"
                : "SCPHub · 方案 2 v2 创意素材总览 (Header 3840×1646 & Search Results 1920×1280)"
            makeAttr(title, font: pingFang("Semibold", size: 38), color: ink, tracking: -0.5)
                .draw(in: topRect(pad, 46, fW - 2 * pad, 56, fH))
            makeAttr("纯矢量活页档案纸 + 微细棉纸肌理 · 8-bit RGB, sRGB, 无透明通道 · 零 AI 生成背景", font: pingFang("Regular", size: 22), color: muted)
                .draw(in: topRect(pad, 102, fW - 2 * pad, 36, fH))

            let labels = [("zh-Hans", "简体中文"), ("ja", "日本語"), ("en", "English")]
            for (ci, (loc, displayName)) in labels.enumerated() {
                let x = pad + CGFloat(ci) * (colW + gap)
                makeAttr(displayName.uppercased(), font: pingFang("Semibold", size: 20), color: muted, tracking: 1.2)
                    .draw(in: topRect(x, 148, colW, 28, fH))

                let hdr = NSImage(contentsOf: root.appendingPathComponent("Header-\(loc)-3840x1646.png"))!
                drawRoundedCard(
                    image: hdr, x: x, top: 184, w: colW, h: hdrH, H: fH, radius: 14,
                    safeBoxNormalized: withSafe ? (1097.0 / 3840.0, 493.0 / 1646.0, 2743.0 / 3840.0, 1154.0 / 1646.0) : nil,
                    safeLabel: withSafe ? "(1097,493)-(2743,1154)" : nil
                )
                makeAttr("Header-\(loc)-3840x1646.png", font: sfDisplay("Regular", size: 17), color: muted)
                    .draw(in: topRect(x, 184 + hdrH + 10, colW, 24, fH))

                let srTop = 184 + hdrH + 56
                let sr = NSImage(contentsOf: root.appendingPathComponent("SearchResults-\(loc)-1920x1280.png"))!
                drawRoundedCard(
                    image: sr, x: x, top: srTop, w: colW, h: srH, H: fH, radius: 14,
                    safeBoxNormalized: withSafe ? (418.0 / 1920.0, 382.5 / 1280.0, 1502.0 / 1920.0, 897.5 / 1280.0) : nil,
                    safeLabel: withSafe ? "(418,382.5)-(1502,897.5)" : nil
                )
                makeAttr("SearchResults-\(loc)-1920x1280.png", font: sfDisplay("Regular", size: 17), color: muted)
                    .draw(in: topRect(x, srTop + srH + 10, colW, 24, fH))
            }
        }
        try saveRawPNG(img, to: reviewDir.appendingPathComponent(filename))
    }

    // 2. Screenshots-{locale}-overview.png (iPhone 4-up + iPad 4-up + Mac 4-up)
    let localeTitles = ["zh-Hans": "简体中文", "ja": "日本語", "en": "English"]
    for loc in locales {
        let pad: CGFloat = 64, gap: CGFloat = 32
        let colW: CGFloat = 540
        let iphoneH: CGFloat = colW * 2622.0 / 1206.0
        let ipadH: CGFloat = colW * 2064.0 / 2752.0
        let macH: CGFloat = colW * 1800.0 / 2880.0
        let W = Int(pad * 2 + colW * 4 + gap * 3)
        let row1Top: CGFloat = 200
        let row2Top: CGFloat = row1Top + iphoneH + 92
        let row3Top: CGFloat = row2Top + ipadH + 92
        let H = Int(row3Top + macH + 92)

        let img = makeCanvas(width: W, height: H) { _, fW, fH in
            boardBg.setFill()
            NSRect(x: 0, y: 0, width: fW, height: fH).fill()

            makeAttr("SCPHub · 方案 2 v2 全端截图总览（\(localeTitles[loc]!)）", font: pingFang("Semibold", size: 42), color: ink, tracking: -0.6)
                .draw(in: topRect(pad, 48, fW - 2 * pad, 60, fH))
            makeAttr("iPhone (1206×2622) · iPad (2752×2064) · Mac (2880×1800) · 100% 原生实机截图 · 2027-01-02", font: pingFang("Regular", size: 22), color: muted)
                .draw(in: topRect(pad, 108, fW - 2 * pad, 36, fH))

            makeAttr("iPhone", font: sfDisplay("Bold", size: 24), color: ink)
                .draw(in: topRect(pad, row1Top - 40, 300, 32, fH))
            makeAttr("iPad", font: sfDisplay("Bold", size: 24), color: ink)
                .draw(in: topRect(pad, row2Top - 40, 300, 32, fH))
            makeAttr("Mac", font: sfDisplay("Bold", size: 24), color: ink)
                .draw(in: topRect(pad, row3Top - 40, 300, 32, fH))

            for (i, scene) in scenes.enumerated() {
                let idx = String(format: "%02d", i + 1)
                let x = pad + CGFloat(i) * (colW + gap)

                let iph = NSImage(contentsOf: screenshotsRoot.appendingPathComponent("iPhone/\(loc)/\(idx)-\(scene)-1206x2622.png"))!
                drawRoundedCard(image: iph, x: x, top: row1Top, w: colW, h: iphoneH, H: fH, radius: 14)
                makeAttr(screenshotCopy[loc]![i].label, font: localizedFont(locale: loc, weight: .regular, size: 18), color: muted)
                    .draw(in: topRect(x, row1Top + iphoneH + 10, colW, 26, fH))

                let ipd = NSImage(contentsOf: screenshotsRoot.appendingPathComponent("iPad/\(loc)/\(idx)-\(scene)-2752x2064.png"))!
                drawRoundedCard(image: ipd, x: x, top: row2Top, w: colW, h: ipadH, H: fH, radius: 12)
                makeAttr("\(idx)-\(scene)-2752x2064.png", font: sfDisplay("Regular", size: 16), color: muted)
                    .draw(in: topRect(x, row2Top + ipadH + 10, colW, 24, fH))

                let mac = NSImage(contentsOf: screenshotsRoot.appendingPathComponent("Mac/\(loc)/\(idx)-\(scene)-2880x1800.png"))!
                drawRoundedCard(image: mac, x: x, top: row3Top, w: colW, h: macH, H: fH, radius: 12)
                makeAttr("\(idx)-\(scene)-2880x1800.png", font: sfDisplay("Regular", size: 16), color: muted)
                    .draw(in: topRect(x, row3Top + macH + 10, colW, 24, fH))
            }
        }
        try saveRawPNG(img, to: reviewDir.appendingPathComponent("Screenshots-\(loc)-overview.png"))
    }
    print("Rendered 5 review contact sheets.")
}

try buildCreativeAssets()
try buildAllScreenshots()
try buildReviewBoards()
print("Done rendering all 42 Option 2 v2 production PNGs + 5 review boards.")
