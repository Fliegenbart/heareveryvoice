import AppKit
let size = 1024
let space = CGColorSpaceCreateDeviceRGB()
let c = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func col(_ v: Int) -> CGColor {
    CGColor(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, alpha: 1)
}
let fill = CGGradient(colorsSpace: space, colors: [col(0xB23443),col(0x700F2D),col(0x430922)] as CFArray, locations: [0,0.65,1])!
c.drawLinearGradient(fill, start: CGPoint(x: 0,y: 820), end: CGPoint(x: 900,y: 0), options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
c.translateBy(x: 512, y: 522)
c.rotate(by: -0.21)
for (i, colour) in [0xFFD978,0xFF9A78,0x86D3D6,0xF7F1EC].enumerated() {
    let h = [340.0,560,455,265][i], y = [-10.0,50,-55,0][i]
    c.setFillColor(col(colour))
    let rect = CGRect(x: Double(i) * 157 - 287, y: y - h/2, width: 103, height: h)
    c.addPath(CGPath(roundedRect: rect,cornerWidth: 51,cornerHeight: 51, transform: nil))
    c.fillPath()
}
let bitmap = NSBitmapImageRep(cgImage: c.makeImage()!)
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
