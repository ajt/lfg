import AppKit
import CoreText

/// Draws the menu bar artwork: the LFG wordmark, and the red count that sits over its corner.
enum StatusIcon {
  static let height: CGFloat = 18

  /// The wordmark as a template image, so the menu bar tints it for light and dark.
  /// Pass the badge's size to leave a gap for it in the top-right corner.
  static func wordmark(badgeSize: NSSize?) -> NSImage {
    // The system font has no heavy italic, so slant the heavy weight with a shear.
    var shear = CGAffineTransform(a: 1, b: 0, c: 0.2, d: 1, tx: 0, ty: 0)
    let font = CTFontCreateCopyWithAttributes(
      NSFont.systemFont(ofSize: 13.5, weight: .heavy), 13.5, &shear, nil)
    let text = NSAttributedString(
      string: "LFG",
      attributes: [.font: font, .foregroundColor: NSColor.black, .kern: -0.3])
    let textSize = text.size()
    let textWidth = ceil(textSize.width) + 2

    let width = textWidth + (badgeSize.map { $0.width - badgeOverlap } ?? 0)
    let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
      text.draw(at: NSPoint(x: 0, y: (rect.height - textSize.height) / 2 - 1))

      if let badgeSize {
        // Punch a ring out of the letters so the badge reads as sitting on top of them.
        let hole = NSRect(
          x: rect.maxX - badgeSize.width,
          y: rect.maxY - badgeSize.height,
          width: badgeSize.width,
          height: badgeSize.height
        ).insetBy(dx: -1.5, dy: -1.5)
        NSGraphicsContext.current?.compositingOperation = .destinationOut
        NSBezierPath(roundedRect: hole, xRadius: hole.height / 2, yRadius: hole.height / 2).fill()
      }
      return true
    }
    image.isTemplate = true
    return image
  }

  /// The red pill with the number of reviews waiting.
  static func badge(count: Int) -> NSImage {
    let label = count > 99 ? "99+" : String(count)
    let attributes: [NSAttributedString.Key: Any] = [
      .font: NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .bold),
      .foregroundColor: NSColor.white,
    ]
    let textSize = (label as NSString).size(withAttributes: attributes)
    let badgeHeight: CGFloat = 12.5
    let size = NSSize(width: max(badgeHeight, ceil(textSize.width) + 6.5), height: badgeHeight)

    let image = NSImage(size: size, flipped: false) { rect in
      NSColor.systemRed.setFill()
      NSBezierPath(roundedRect: rect, xRadius: badgeHeight / 2, yRadius: badgeHeight / 2).fill()
      let origin = NSPoint(
        x: rect.midX - textSize.width / 2,
        y: rect.midY - textSize.height / 2 + 0.5)
      (label as NSString).draw(at: origin, withAttributes: attributes)
      return true
    }
    // Not a template: the menu bar must leave the red alone.
    image.isTemplate = false
    return image
  }

  /// How far the badge reaches back over the wordmark.
  private static let badgeOverlap: CGFloat = 2
}
