// The disk image window's picture, background.png and background@2x.png.
// With Xcode's Swift (swiftly's or another toolchain fails on AppKit):
// DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift dmg_background.swift <App Name> <folder>
import AppKit

let (app, folder) = (CommandLine.arguments[1], CommandLine.arguments[2])
let size = NSSize(width: 480, height: 540)

func draw(_ text: String, _ font: NSFont, _ color: NSColor, top: CGFloat) {
  let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
  s.draw(at: NSPoint(x: (size.width - s.size().width) / 2, y: size.height - top - s.size().height))
}

for scale in [1, 2] {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = size
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  NSColor.white.setFill()
  NSRect(origin: .zero, size: size).fill()
  draw("Install \(app)", .systemFont(ofSize: 24, weight: .medium), NSColor(white: 0.13, alpha: 1), top: 84)
  draw("Double-click the icon below", .systemFont(ofSize: 18), NSColor(white: 0.5, alpha: 1), top: 124)
  let name = scale == 1 ? "background.png" : "background@2x.png"
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/\(name)"))
}
