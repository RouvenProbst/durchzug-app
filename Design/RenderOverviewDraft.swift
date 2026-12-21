import AppKit
import ImageIO
import UniformTypeIdentifiers

let scale = 3.0
let width = Int(390 * scale)
let height = Int(844 * scale)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                        bytesPerRow: 0, space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func color(_ hex: Int, alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [
        CGFloat((hex >> 16) & 255) / 255,
        CGFloat((hex >> 8) & 255) / 255,
        CGFloat(hex & 255) / 255,
        alpha
    ])!
}

func rect(_ bounds: CGRect, fill: Int, radius: CGFloat = 0, alpha: CGFloat = 1) {
    let path = CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil)
    context.setFillColor(color(fill, alpha: alpha))
    context.addPath(path)
    context.fillPath()
}

func circle(_ bounds: CGRect, fill: Int, alpha: CGFloat = 1) {
    context.setFillColor(color(fill, alpha: alpha))
    context.fillEllipse(in: bounds)
}

func text(_ string: String, x: CGFloat, y: CGFloat, size: CGFloat, hex: Int,
          weight: NSFont.Weight = .regular, centered: Bool = false) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    let label = NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: NSColor(cgColor: color(hex))!
    ])
    label.draw(at: CGPoint(x: centered ? x - label.size().width / 2 : x, y: y))
    NSGraphicsContext.restoreGraphicsState()
}

func symbol(_ name: String, in bounds: CGRect, pointSize: CGFloat, hex: Int) {
    let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)!
    let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)
    let configured = image.withSymbolConfiguration(config)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    configured.draw(in: bounds, from: .zero, operation: .sourceOver,
                    fraction: 1, respectFlipped: false, hints: nil)
    NSGraphicsContext.restoreGraphicsState()
}

func strokeCircle(center: CGPoint, radius: CGFloat, width: CGFloat, hex: Int,
                  start: CGFloat = -CGFloat.pi / 2, end: CGFloat = CGFloat.pi * 1.5) {
    context.setLineWidth(width)
    context.setLineCap(.round)
    context.setStrokeColor(color(hex))
    context.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
    context.strokePath()
}

context.scaleBy(x: scale, y: scale)
let screen = CGRect(x: 0, y: 0, width: 390, height: 844)

rect(screen, fill: 0xEFF5F3)
rect(CGRect(x: 0, y: 0, width: 390, height: 844), fill: 0xEFF5F3)

// Forest header with three distinct airflow ribbons.
rect(CGRect(x: 0, y: 462, width: 390, height: 382), fill: 0x123B35)
for (offset, thickness, alpha) in [(0.0, 32.0, 0.15), (38.0, 18.0, 0.10)] {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: -35, y: 540 + offset))
    path.addCurve(to: CGPoint(x: 440, y: 745 + offset),
                  control1: CGPoint(x: 170, y: 430 + offset),
                  control2: CGPoint(x: 260, y: 810 + offset))
    path.addLine(to: CGPoint(x: 440, y: 745 + offset + thickness))
    path.addCurve(to: CGPoint(x: -35, y: 540 + offset + thickness),
                  control1: CGPoint(x: 280, y: 850 + offset),
                  control2: CGPoint(x: 190, y: 465 + offset))
    path.closeSubpath()
    context.setFillColor(color(0x5CC7AD, alpha: alpha))
    context.addPath(path)
    context.fillPath()
}

// Status bar.
text("09:41", x: 20, y: 810, size: 13, hex: 0xFFFFFF, weight: .bold)
symbol("cellularbars", in: CGRect(x: 322, y: 810, width: 15, height: 11), pointSize: 10, hex: 0xFFFFFF)
symbol("wifi", in: CGRect(x: 341, y: 810, width: 15, height: 11), pointSize: 10, hex: 0xFFFFFF)
symbol("battery.100", in: CGRect(x: 360, y: 808, width: 21, height: 13), pointSize: 10, hex: 0xFFFFFF)

// Header: logo and settings anchor the centered app name.
rect(CGRect(x: 20, y: 752, width: 42, height: 42), fill: 0x1D5148, radius: 8)
for line in 0...2 {
    context.setLineWidth(3.2)
    context.setLineCap(.round)
    context.setStrokeColor(color(line == 2 ? 0xFFC463 : line == 1 ? 0xF6F9EF : 0xA5E9D6))
    context.move(to: CGPoint(x: 28, y: 762 + CGFloat(line) * 8))
    context.addCurve(to: CGPoint(x: 54, y: 768 + CGFloat(line) * 8),
                     control1: CGPoint(x: 37, y: 756 + CGFloat(line) * 8),
                     control2: CGPoint(x: 43, y: 778 + CGFloat(line) * 8))
    context.strokePath()
}
text("DurchZug", x: 195, y: 758, size: 23, hex: 0xFFFFFF, weight: .semibold, centered: true)
rect(CGRect(x: 328, y: 752, width: 42, height: 42), fill: 0xFFFFFF, radius: 8, alpha: 0.10)
symbol("gearshape", in: CGRect(x: 337, y: 761, width: 24, height: 24), pointSize: 17, hex: 0xFFFFFF)

// One-line smoke-free status with deliberate breathing room below the brand.
text("195 Tage", x: 20, y: 686, size: 34, hex: 0xFFFFFF, weight: .bold)
text("rauchfrei", x: 180, y: 689, size: 27, hex: 0xDCEDE8, weight: .medium)

// Streak panel.
rect(CGRect(x: 20, y: 558, width: 350, height: 106), fill: 0xFFFFFF, radius: 8, alpha: 0.09)
text("Streak", x: 32, y: 638, size: 13, hex: 0xFFFFFF, weight: .semibold)
text("Monate", x: 320, y: 640, size: 10, hex: 0xDCEDE8, weight: .regular)
let monthLabels = ["M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9", "M10", "M11", "M12"]
for index in 0..<12 {
    let column = index % 6
    let row = index / 6
    let x = 32.0 + CGFloat(column) * 55.0
    let y = 599.0 - CGFloat(row) * 31.0
    rect(CGRect(x: x, y: y, width: 46, height: 13), fill: index < 6 ? 0xFFC463 : 0xFFFFFF,
         radius: 3, alpha: index < 6 ? 1 : 0.16)
    text(monthLabels[index], x: x + 23, y: y - 12, size: 9,
         hex: index < 6 ? 0xFFFFFF : 0x9CB4AE, weight: .medium, centered: true)
}

// Action and level ring share one row below the streak.
rect(CGRect(x: 20, y: 488, width: 260, height: 50), fill: 0xFFC463, radius: 8)
symbol("arrow.right", in: CGRect(x: 36, y: 501, width: 23, height: 23), pointSize: 15, hex: 0x123B35)
text("Mein Fortschritt", x: 72, y: 503, size: 16, hex: 0x123B35, weight: .semibold)
let center = CGPoint(x: 336, y: 513)
strokeCircle(center: center, radius: 29, width: 7, hex: 0xFFFFFF)
context.setFillColor(color(0xFFC463))
context.setStrokeColor(color(0xFFC463))
context.setLineWidth(7)
context.setLineCap(.round)
context.addArc(center: center, radius: 29, startAngle: -CGFloat.pi / 2,
               endAngle: -CGFloat.pi / 2 + CGFloat.pi * 1.38, clockwise: false)
context.strokePath()
text("Level", x: 336, y: 518, size: 9, hex: 0xFFFFFF, weight: .semibold, centered: true)
text("12", x: 336, y: 498, size: 20, hex: 0xFFFFFF, weight: .bold, centered: true)
text("74 / 100 Punkte", x: 336, y: 470, size: 8, hex: 0xDCEDE8, weight: .medium, centered: true)

// The rest of the overview remains visible to show the draft in context.
let tileTitles = [("Situationen", "flag.fill"), ("Hilfsmittel", "hand.raised.fill"),
                  ("Belohnungen", "gift.fill"), ("Mein Körper", "heart.text.square.fill")]
for index in 0..<tileTitles.count {
    let column = index % 2
    let row = index / 2
    let x = 16.0 + CGFloat(column) * 184.0
    let y = 350.0 - CGFloat(row) * 78.0
    rect(CGRect(x: x, y: y, width: 174, height: 64), fill: 0xFFFFFF, radius: 8)
    symbol(tileTitles[index].1, in: CGRect(x: x + 15, y: y + 20, width: 25, height: 25), pointSize: 18, hex: 0x16675C)
    text(tileTitles[index].0, x: x + 50, y: y + 23, size: 14, hex: 0x173B35, weight: .semibold)
}
text("Datenschutz", x: 20, y: 180, size: 12, hex: 0x16675C, weight: .regular)

let tabLabels = [("Übersicht", "house.fill"), ("Situationen", "flag"), ("Hilfsmittel", "hand.raised"),
                 ("Belohnungen", "gift"), ("Mein Körper", "heart.text.square")]
rect(CGRect(x: 0, y: 0, width: 390, height: 78), fill: 0xFAFCFB)
for index in 0..<tabLabels.count {
    let centerX = 39.0 + CGFloat(index) * 78.0
    let selected = index == 0
    symbol(tabLabels[index].1, in: CGRect(x: centerX - 11, y: 42, width: 22, height: 22),
           pointSize: 14, hex: selected ? 0x16675C : 0x8A9A96)
    text(tabLabels[index].0, x: centerX, y: 23, size: 9,
         hex: selected ? 0x16675C : 0x8A9A96, weight: selected ? .semibold : .regular, centered: true)
}

let image = context.makeImage()!
let output = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("Overview-Journey-Draft.png")
let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, image, nil)
precondition(CGImageDestinationFinalize(destination), "PNG export failed")
print(output.path)
