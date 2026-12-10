import AppKit

let destination = URL(fileURLWithPath: CommandLine.arguments[1])
let canvas = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { _ in
    let tile = NSBezierPath(roundedRect: NSRect(x: 104, y: 104, width: 816, height: 816),
                            xRadius: 188, yRadius: 188)
    NSGradient(starting: NSColor(srgbRed: 0.14, green: 0.40, blue: 0.45, alpha: 1),
               ending: NSColor(srgbRed: 0.06, green: 0.13, blue: 0.22, alpha: 1))?.draw(in: tile, angle: -55)
    NSColor.white.withAlphaComponent(0.30).setStroke()
    tile.lineWidth = 6
    tile.stroke()

    let back = NSBezierPath(roundedRect: NSRect(x: 363, y: 349, width: 348, height: 360),
                            xRadius: 66, yRadius: 66)
    NSColor(srgbRed: 0.36, green: 0.81, blue: 0.76, alpha: 0.55).setFill()
    back.fill()
    NSColor.white.withAlphaComponent(0.32).setStroke()
    back.lineWidth = 5
    back.stroke()

    let front = NSBezierPath(roundedRect: NSRect(x: 300, y: 285, width: 348, height: 360),
                             xRadius: 66, yRadius: 66)
    NSGradient(starting: NSColor(srgbRed: 0.83, green: 1, blue: 0.95, alpha: 1),
               ending: NSColor(srgbRed: 0.30, green: 0.82, blue: 0.72, alpha: 1))?.draw(in: front, angle: -70)
    NSColor.white.withAlphaComponent(0.72).setStroke()
    front.lineWidth = 5
    front.stroke()

    NSColor(srgbRed: 0.06, green: 0.32, blue: 0.34, alpha: 0.82).setFill()
    for (width, y) in [(176.0, 511.0), (141.0, 454.0), (96.0, 397.0)] {
        NSBezierPath(roundedRect: NSRect(x: 387, y: y, width: width, height: 24),
                     xRadius: 12, yRadius: 12).fill()
    }
    return true
}

guard let tiff = canvas.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Could not render icon.")
}
try png.write(to: destination)
