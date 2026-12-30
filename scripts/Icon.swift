import AppKit
let target = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let pixels = size * factor
        let rep = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:pixels, pixelsHigh:pixels,
            bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false,
            colorSpaceName:.deviceRGB, bytesPerRow:0, bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
        let scale = CGFloat(pixels) / 100
        NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
        let tile = NSBezierPath(roundedRect: NSRect(x:6,y:6,width:88,height:88),xRadius:21,yRadius:21)
        NSGradient(starting:NSColor(srgbRed:0.02,green:0.48,blue:0.38,alpha:1),
                   ending:NSColor(srgbRed:0.14,green:0.82,blue:0.51,alpha:1))!.draw(in:tile,angle:72)
        NSColor.white.setStroke()
        func stroke(_ p: NSBezierPath, _ width: CGFloat) {
            p.lineWidth = width
            p.lineJoinStyle = .round
            p.lineCapStyle = .round
            p.stroke()
        }
        for i in 0..<4 {
            let p = NSBezierPath()
            p.move(to:NSPoint(x:25,y:37))
            p.line(to:NSPoint(x:25,y:32))
            p.curve(to:NSPoint(x:32,y:25), controlPoint1:NSPoint(x:25,y:28), controlPoint2:NSPoint(x:28,y:25))
            p.line(to:NSPoint(x:37,y:25))
            var t = AffineTransform()
            t.translate(x:50, y:50)
            t.rotate(byDegrees:CGFloat(90*i))
            t.translate(x:-50, y:-50)
            p.transform(using:t)
            stroke(p,5.4)
        }
        let tick = NSBezierPath()
        tick.move(to:NSPoint(x:36,y:50))
        tick.line(to:NSPoint(x:46,y:40))
        tick.line(to:NSPoint(x:65,y:60))
        stroke(tick,6.6)
        NSGraphicsContext.restoreGraphicsState()
        let file = "icon_\(size)x\(size)" + (factor == 2 ? "@2x" : "") + ".png"
        try rep.representation(using:.png, properties:[:])!.write(to:target.appendingPathComponent(file))
    }
}
