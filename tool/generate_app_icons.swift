// Generates the Campusly app icons from one vector definition, so every
// platform size is drawn sharp instead of being scaled from a bitmap.
//
// Run from the repository root on macOS:
//   swift tool/generate_app_icons.swift
//
// Writes:
//   assets/branding/campusly_icon.svg          vector master
//   assets/branding/campusly_icon_1024.png     1024 x 1024 PNG master
//   ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png
//   android/app/src/main/res/mipmap-*/ic_launcher*.png

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Brand colours, from lib/theme/app_colors.dart

struct RGB {
  let r: Int, g: Int, b: Int

  var hex: String { String(format: "#%02X%02X%02X", r, g, b) }

  var cgColor: CGColor {
    CGColor(
      srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255,
      blue: CGFloat(b) / 255, alpha: 1)
  }
}

let primary = RGB(r: 0x15, g: 0x3F, b: 0x34)  // AppColors.primary
let accent = RGB(r: 0xD8, g: 0xF4, b: 0x8A)  // AppColors.accent
let brandOrange = RGB(r: 0xED, g: 0x75, b: 0x4E)  // AppColors.brandOrange
let white = RGB(r: 0xFF, g: 0xFF, b: 0xFF)  // Android themed-icon mask

// MARK: - Geometry on a 1024 x 1024 grid, y pointing down

struct Ellipse {
  let cx: Double, cy: Double, rx: Double, ry: Double

  func point(_ t: Double) -> CGPoint {
    CGPoint(x: cx + rx * cos(t), y: cy + ry * sin(t))
  }

  func angle(x: Double, y: Double) -> Double {
    atan2((y - cy) / ry, (x - cx) / rx)
  }

  /// Right-hand x where the horizontal line at [y] meets the ellipse.
  func rightX(atY y: Double) -> Double {
    cx + rx * (1 - pow((y - cy) / ry, 2)).squareRoot()
  }

  /// Distance from the centre line to the ellipse at [x].
  func halfHeight(atX x: Double) -> Double {
    ry * (1 - pow((x - cx) / rx, 2)).squareRoot()
  }
}

// The lowercase c: an elliptical bowl with a near-circular counter set
// slightly left (so the left stroke is heaviest), a straight horizontal
// aperture and a vertical terminal cut. The orange dot sits at its
// lower right, as in the "campusly." wordmark. The group's bounding box
// is centred on the canvas and fills 54% of its width, which leaves room
// for the iOS squircle and every Android adaptive-icon mask.
let bowl = Ellipse(cx: 467, cy: 512, rx: 233, ry: 213)
let counter = Ellipse(cx: 460, cy: 512, rx: 99, ry: 101)
let apertureTop = 457.0
let apertureBottom = 567.0
let terminalX = 634.0
let dot = (cx: 720.0, cy: 648.0, r: 70.0)

let terminalTop = bowl.cy - bowl.halfHeight(atX: terminalX)
let terminalBottom = bowl.cy + bowl.halfHeight(atX: terminalX)
let apertureTopX = counter.rightX(atY: apertureTop)
let apertureBottomX = counter.rightX(atY: apertureBottom)

/// Appends an elliptical arc as cubic Bezier segments of at most 90 degrees.
func addArc(_ path: CGMutablePath, _ e: Ellipse, from a: Double, to b: Double) {
  let segments = Int((abs(b - a) / (Double.pi / 2)).rounded(.up))
  let step = (b - a) / Double(segments)
  let k = 4.0 / 3.0 * tan(step / 4)
  for i in 0..<segments {
    let t0 = a + Double(i) * step
    let t1 = t0 + step
    let p0 = e.point(t0)
    let p3 = e.point(t1)
    let c1 = CGPoint(x: p0.x - k * e.rx * sin(t0), y: p0.y + k * e.ry * cos(t0))
    let c2 = CGPoint(x: p3.x + k * e.rx * sin(t1), y: p3.y - k * e.ry * cos(t1))
    path.addCurve(to: p3, control1: c1, control2: c2)
  }
}

func letterPath() -> CGPath {
  let path = CGMutablePath()
  path.move(to: CGPoint(x: terminalX, y: terminalTop))
  // Over the top, round the left and along the bottom.
  addArc(
    path, bowl,
    from: bowl.angle(x: terminalX, y: terminalTop),
    to: bowl.angle(x: terminalX, y: terminalBottom) - 2 * .pi)
  path.addLine(to: CGPoint(x: terminalX, y: apertureBottom))
  path.addLine(to: CGPoint(x: apertureBottomX, y: apertureBottom))
  // Round the inside of the counter, back to the top of the aperture.
  addArc(
    path, counter,
    from: counter.angle(x: apertureBottomX, y: apertureBottom),
    to: counter.angle(x: apertureTopX, y: apertureTop) + 2 * .pi)
  path.addLine(to: CGPoint(x: terminalX, y: apertureTop))
  path.closeSubpath()
  return path
}

// MARK: - Rendering

enum Backdrop {
  /// Opaque square, for iOS (the system applies its own mask).
  case fullBleed
  /// Pre-Oreo Android launcher icon shapes.
  case roundedSquare, circle
  /// Android adaptive-icon layers.
  case transparent
}

/// Inset of the legacy Android icon shapes: 2 dp of a 48 dp icon.
let legacyInset = 2.0 / 48.0

func render(
  size: Int, backdrop: Backdrop, artScale: Double, monochrome: Bool = false
) -> CGImage {
  let opaque = backdrop == .fullBleed
  let alpha: CGImageAlphaInfo = opaque ? .noneSkipLast : .premultipliedLast
  let context = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: alpha.rawValue)!
  let s = Double(size)
  // Match the design grid: origin at the top left, y pointing down.
  context.translateBy(x: 0, y: s)
  context.scaleBy(x: 1, y: -1)

  let shape = CGRect(x: 0, y: 0, width: s, height: s)
    .insetBy(dx: s * legacyInset, dy: s * legacyInset)
  switch backdrop {
  case .fullBleed:
    context.addRect(CGRect(x: 0, y: 0, width: s, height: s))
  case .roundedSquare:
    let radius = shape.width * 0.2
    context.addPath(
      CGPath(
        roundedRect: shape, cornerWidth: radius, cornerHeight: radius,
        transform: nil))
  case .circle:
    context.addEllipse(in: shape)
  case .transparent:
    break
  }
  if backdrop != .transparent {
    context.setFillColor(primary.cgColor)
    context.fillPath()
  }

  let scale = s * artScale / 1024
  context.translateBy(x: s / 2, y: s / 2)
  context.scaleBy(x: scale, y: scale)
  context.translateBy(x: -512, y: -512)
  context.addPath(letterPath())
  context.setFillColor((monochrome ? white : accent).cgColor)
  context.fillPath()
  context.addEllipse(
    in: CGRect(
      x: dot.cx - dot.r, y: dot.cy - dot.r, width: dot.r * 2, height: dot.r * 2))
  context.setFillColor((monochrome ? white : brandOrange).cgColor)
  context.fillPath()
  return context.makeImage()!
}

func writePNG(_ image: CGImage, to path: String) {
  let url = URL(fileURLWithPath: path)
  try! FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  let destination = CGImageDestinationCreateWithURL(
    url as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(destination, image, nil)
  guard CGImageDestinationFinalize(destination) else {
    fatalError("Could not write \(path)")
  }
  print("  \(path) (\(image.width) x \(image.height))")
}

// MARK: - Vector master

func number(_ value: Double) -> String {
  var text = String(format: "%.2f", value)
  while text.hasSuffix("0") { text.removeLast() }
  if text.hasSuffix(".") { text.removeLast() }
  return text
}

func svg() -> String {
  let n = number
  // Arc flags: the bowl runs counter-clockwise round the left (sweep 0),
  // the counter clockwise (sweep 1); both take the large arc.
  let letter = [
    "M\(n(terminalX)) \(n(terminalTop))",
    "A\(n(bowl.rx)) \(n(bowl.ry)) 0 1 0 \(n(terminalX)) \(n(terminalBottom))",
    "L\(n(terminalX)) \(n(apertureBottom))",
    "L\(n(apertureBottomX)) \(n(apertureBottom))",
    "A\(n(counter.rx)) \(n(counter.ry)) 0 1 1 \(n(apertureTopX)) \(n(apertureTop))",
    "L\(n(terminalX)) \(n(apertureTop))",
    "Z",
  ].joined(separator: " ")
  return """
    <svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
      <rect width="1024" height="1024" fill="\(primary.hex)"/>
      <path fill="\(accent.hex)" d="\(letter)"/>
      <circle cx="\(n(dot.cx))" cy="\(n(dot.cy))" r="\(n(dot.r))" fill="\(brandOrange.hex)"/>
    </svg>

    """
}

// MARK: - Outputs

print("Master")
try! FileManager.default.createDirectory(
  atPath: "assets/branding", withIntermediateDirectories: true)
try! svg().write(
  toFile: "assets/branding/campusly_icon.svg", atomically: true, encoding: .utf8)
print("  assets/branding/campusly_icon.svg")
writePNG(
  render(size: 1024, backdrop: .fullBleed, artScale: 1),
  to: "assets/branding/campusly_icon_1024.png")

print("iOS")
let iconSet = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
let contents =
  try! JSONSerialization.jsonObject(
    with: Data(contentsOf: URL(fileURLWithPath: "\(iconSet)/Contents.json")))
  as! [String: Any]
var written = Set<String>()
for entry in contents["images"] as! [[String: String]] {
  guard let file = entry["filename"], !written.contains(file) else { continue }
  let points = Double(entry["size"]!.split(separator: "x")[0])!
  let scale = Double(entry["scale"]!.dropLast())!
  let pixels = Int((points * scale).rounded())
  writePNG(
    render(size: pixels, backdrop: .fullBleed, artScale: 1),
    to: "\(iconSet)/\(file)")
  written.insert(file)
}

print("Android")
// Adaptive icons are 108 dp, of which the central 72 dp is visible, so the
// artwork is drawn at 72/108 to match the iOS proportions.
let adaptiveArt = 72.0 / 108.0
let legacyArt = 1 - 2 * legacyInset
for (density, factor) in [
  ("mdpi", 1.0), ("hdpi", 1.5), ("xhdpi", 2.0), ("xxhdpi", 3.0), ("xxxhdpi", 4.0),
] {
  let dir = "android/app/src/main/res/mipmap-\(density)"
  let legacy = Int(48 * factor)
  let adaptive = Int(108 * factor)
  writePNG(
    render(size: legacy, backdrop: .roundedSquare, artScale: legacyArt),
    to: "\(dir)/ic_launcher.png")
  writePNG(
    render(size: legacy, backdrop: .circle, artScale: legacyArt),
    to: "\(dir)/ic_launcher_round.png")
  writePNG(
    render(size: adaptive, backdrop: .transparent, artScale: adaptiveArt),
    to: "\(dir)/ic_launcher_foreground.png")
  writePNG(
    render(
      size: adaptive, backdrop: .transparent, artScale: adaptiveArt,
      monochrome: true),
    to: "\(dir)/ic_launcher_monochrome.png")
}
