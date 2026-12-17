import AppKit

let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let box = NSBezierPath(
  roundedRect: NSRect(x: 58, y: 58, width: 908, height: 908), xRadius: 212, yRadius: 212)
let a = NSColor(srgbRed: 0.10, green: 0.26, blue: 0.31, alpha: 1)
let b = NSColor(srgbRed: 0.05, green: 0.055, blue: 0.11, alpha: 1)
NSGradient(starting: a, ending: b)!.draw(in: box, angle: -82)
NSColor.white.withAlphaComponent(0.18).setStroke()
box.lineWidth = 5
box.stroke()
for (i, h) in [70, 185, 350, 530, 245, 100, 260, 455, 308, 145, 55].enumerated() {
  let y = 512 + (i < 5 ? 28 : -28)
  let shape = NSBezierPath(
    roundedRect: NSRect(x: 157 + i * 66, y: y - h / 2, width: 50, height: h), xRadius: 25,
    yRadius: 25)
  let col =
    i < 5
    ? NSColor(srgbRed: 0.52, green: 0.95, blue: 0.84, alpha: 1)
    : NSColor(srgbRed: 0.76, green: 0.61, blue: 1, alpha: 1)
  col.setFill()
  shape.fill()
}
image.unlockFocus()
for i in [16, 32, 128, 256, 512] {
  for j in 1...2 {
    let n = i * j
    let bmp = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bmp)
    image.draw(in: NSRect(x: 0, y: 0, width: n, height: n))
    NSGraphicsContext.restoreGraphicsState()
    try! bmp.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "Stemglass.iconset/icon_\(i)x\(i)\(j==2 ? "@2x":"").png"))
  }
}
