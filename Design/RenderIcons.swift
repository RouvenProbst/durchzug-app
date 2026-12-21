import AppKit
import ImageIO
import UniformTypeIdentifiers

let colors = CGColorSpace(name: CGColorSpace.sRGB)!
let forest = 0x133B35
let ink = 0x132D29
let mint = 0xA5E9D6
let white = 0xF6F9EF
let gold = 0xFFC463

func color(_ hex: Int) -> CGColor {
    CGColor(colorSpace: colors, components: [CGFloat((hex >> 16) & 255) / 255,
        CGFloat((hex >> 8) & 255) / 255, CGFloat(hex & 255) / 255, 1])!
}

func bitmap(_ width: Int, _ height: Int) -> CGContext {
    CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
              space: colors, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
}

func rect(_ context: CGContext, _ hex: Int, _ bounds: CGRect) {
    context.setFillColor(color(hex))
    context.fill(bounds)
}

func circle(_ context: CGContext, _ hex: Int, x: CGFloat, y: CGFloat, radius: CGFloat) {
    context.setFillColor(color(hex))
    context.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
}

func line(_ context: CGContext, _ hex: Int, _ width: CGFloat, _ draw: (CGMutablePath) -> Void) {
    let path = CGMutablePath()
    draw(path)
    context.addPath(path)
    context.setStrokeColor(color(hex))
    context.setLineWidth(width)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.strokePath()
}

func text(_ context: CGContext, _ string: String, x: CGFloat, y: CGFloat, size: CGFloat,
          hex: Int, weight: NSFont.Weight = .semibold, centered: Bool = false) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    let label = NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: NSColor(cgColor: color(hex))!
    ])
    label.draw(at: CGPoint(x: centered ? x - label.size().width / 2 : x, y: y))
    NSGraphicsContext.restoreGraphicsState()
}

let output = URL(fileURLWithPath: #filePath).deletingLastPathComponent()

func write(_ image: CGImage, _ name: String) {
    let file = output.appendingPathComponent(name) as CFURL
    let destination = CGImageDestinationCreateWithURL(file, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    precondition(CGImageDestinationFinalize(destination), "PNG export failed: \(name)")
}

let concepts: [(String, String, Int, (CGContext) -> Void)] = [
    ("01-Luftstrom", "Luftstrom", forest, { context in
        for (index, height) in [370.0, 510.0, 650.0].enumerated() {
            let rise = CGFloat(index) * 18
            line(context, index == 2 ? gold : index == 1 ? white : mint, 47) { path in
                path.move(to: CGPoint(x: 228 + rise, y: height - 80))
                path.addCurve(to: CGPoint(x: 770 + rise, y: height + 102),
                              control1: CGPoint(x: 544, y: height - 80), control2: CGPoint(x: 516, y: height + 102))
            }
        }
    }),
    ("02-DuZ", "DuZ", ink, { context in
        text(context, "DuZ", x: 512, y: 302, size: 336, hex: white, weight: .black, centered: true)
        line(context, gold, 32) { path in
            path.move(to: CGPoint(x: 280, y: 324))
            path.addLine(to: CGPoint(x: 737, y: 324))
        }
    }),
    ("03-Horizont", "Horizont", 0x183532, { context in
        line(context, mint, 48) { path in
            path.move(to: CGPoint(x: 277, y: 349))
            path.addLine(to: CGPoint(x: 277, y: 551))
            path.addCurve(to: CGPoint(x: 747, y: 551), control1: CGPoint(x: 277, y: 829), control2: CGPoint(x: 747, y: 829))
            path.addLine(to: CGPoint(x: 747, y: 349))
        }
        circle(context, gold, x: 512, y: 510, radius: 84)
        line(context, white, 40) { path in
            path.move(to: CGPoint(x: 362, y: 349))
            path.addLine(to: CGPoint(x: 662, y: 349))
        }
    }),
    ("04-Etappen", "Etappen", 0x17382F, { context in
        line(context, mint, 33) { path in
            path.move(to: CGPoint(x: 281, y: 309))
            path.addCurve(to: CGPoint(x: 512, y: 476), control1: CGPoint(x: 402, y: 309), control2: CGPoint(x: 497, y: 343))
            path.addCurve(to: CGPoint(x: 744, y: 711), control1: CGPoint(x: 527, y: 609), control2: CGPoint(x: 620, y: 711))
        }
        circle(context, white, x: 281, y: 309, radius: 54)
        circle(context, white, x: 512, y: 476, radius: 58)
        circle(context, gold, x: 744, y: 711, radius: 78)
    })
]

let sheet = bitmap(1400, 1070)
rect(sheet, 0xEEF4F1, CGRect(x: 0, y: 0, width: 1400, height: 1070))
text(sheet, "DurchZug", x: 65, y: 948, size: 65, hex: ink, weight: .heavy)
text(sheet, "DuZ  /  App-Icon-Auswahl", x: 67, y: 902, size: 28, hex: forest)

func preview(_ image: CGImage, in context: CGContext, x: CGFloat, y: CGFloat, size: CGFloat) {
    let bounds = CGRect(x: x, y: y, width: size, height: size)
    context.saveGState()
    context.addPath(CGPath(roundedRect: bounds, cornerWidth: size * 0.22, cornerHeight: size * 0.22, transform: nil))
    context.clip()
    context.interpolationQuality = .high
    context.draw(image, in: bounds)
    context.restoreGState()
}

for (index, concept) in concepts.enumerated() {
    let icon = bitmap(1024, 1024)
    rect(icon, concept.2, CGRect(x: 0, y: 0, width: 1024, height: 1024))
    concept.3(icon)
    let image = icon.makeImage()!
    write(image, concept.0 + ".png")
    let column = CGFloat(index % 2)
    let row = CGFloat(index / 2)
    let left = 65 + column * 667
    let bottom = 504 - row * 420
    preview(image, in: sheet, x: left, y: bottom, size: 310)
    preview(image, in: sheet, x: left + 332, y: bottom + 4, size: 62)
    text(sheet, "0\(index + 1)  \(concept.1)", x: left, y: bottom - 43, size: 28, hex: ink)
}

write(sheet.makeImage()!, "Icon-Auswahl.png")