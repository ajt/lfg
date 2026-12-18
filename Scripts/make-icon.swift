// Draws the LFG app icon into an .iconset folder. Usage: swift make-icon.swift <output.iconset>
import AppKit
import CoreText

guard CommandLine.arguments.count == 2 else {
  FileHandle.standardError.write(Data("usage: make-icon.swift <output.iconset>\n".utf8))
  exit(1)
}
let output = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
  CGColor(srgbRed: red, green: green, blue: blue, alpha: 1)
}

func render(pixels: Int) -> Data? {
  guard
    let space = CGColorSpace(name: CGColorSpace.sRGB),
    let context = CGContext(
      data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
  else { return nil }

  // Everything below is laid out on a 1024-point canvas.
  context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

  // Dark rounded tile.
  let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
  let tilePath = CGPath(roundedRect: tile, cornerWidth: 186, cornerHeight: 186, transform: nil)
  context.saveGState()
  context.addPath(tilePath)
  context.clip()
  let background = CGGradient(
    colorsSpace: space,
    colors: [color(0.16, 0.14, 0.20), color(0.05, 0.04, 0.07)] as CFArray,
    locations: [0, 1])
  context.drawLinearGradient(
    background!, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
  context.restoreGState()

  // "LFG" in heavy italics, filled with the orange-to-pink gradient.
  // The system font has no black italic, so slant the black weight with a shear.
  var shear = CGAffineTransform(a: 1, b: 0, c: 0.2, d: 1, tx: 0, ty: 0)
  let font = CTFontCreateCopyWithAttributes(
    NSFont.systemFont(ofSize: 330, weight: .black), 330, &shear, nil)
  let line = CTLineCreateWithAttributedString(
    NSAttributedString(string: "LFG", attributes: [.font: font, .kern: -6]))
  let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)

  context.saveGState()
  context.textPosition = CGPoint(
    x: 512 - bounds.width / 2 - bounds.minX,
    y: 500 - bounds.height / 2 - bounds.minY)
  context.setTextDrawingMode(.clip)
  CTLineDraw(line, context)
  let heat = CGGradient(
    colorsSpace: space,
    colors: [color(1.0, 0.66, 0.04), color(1.0, 0.27, 0.23), color(1.0, 0.18, 0.57)] as CFArray,
    locations: [0, 0.55, 1])
  context.drawLinearGradient(
    heat!, start: CGPoint(x: 200, y: 660), end: CGPoint(x: 824, y: 340), options: [])
  context.restoreGState()

  // Red notification dot, top right.
  let dot = CGRect(x: 700, y: 700, width: 190, height: 190)
  context.setFillColor(color(0.05, 0.04, 0.07))
  context.fillEllipse(in: dot.insetBy(dx: -22, dy: -22))
  context.setFillColor(color(1.0, 0.23, 0.19))
  context.fillEllipse(in: dot)

  guard let image = context.makeImage() else { return nil }
  return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
}

for points in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let suffix = scale == 1 ? "" : "@2x"
    let file = output.appending(path: "icon_\(points)x\(points)\(suffix).png")
    try render(pixels: points * scale)?.write(to: file)
  }
}
