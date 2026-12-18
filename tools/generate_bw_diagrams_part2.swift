import Foundation
import AppKit
import CoreGraphics

let outDir = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("assets/diagrams")
    .path

let cWhite     = NSColor(white: 1.0, alpha: 1.0)
let cBlack     = NSColor(white: 0.0, alpha: 1.0)
let cVeryLight = NSColor(white: 1.0, alpha: 1.0)
let cLight     = NSColor(white: 1.0, alpha: 1.0)
let cGrid      = NSColor(white: 0.0, alpha: 1.0)
let cMidGray   = NSColor(white: 0.0, alpha: 1.0)
let cDarkGray  = NSColor(white: 0.0, alpha: 1.0)

class BWCanvas {
    let width: Int
    let height: Int
    let rep: NSBitmapImageRep
    let ctx: CGContext
    let nsCtx: NSGraphicsContext

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        self.rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        self.nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
        self.ctx = nsCtx.cgContext
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)
        ctx.setFillColor(cWhite.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
    }

    func save(_ filename: String) {
        NSGraphicsContext.restoreGraphicsState()
        let url = URL(fileURLWithPath: "\(outDir)/\(filename)")
        let data = rep.representation(using: .png, properties: [:])!
        try! data.write(to: url)
        print("Saved \(filename) (\(width)x\(height))")
    }

    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
              fill: NSColor? = cWhite, stroke: NSColor? = cBlack,
              lineWidth: CGFloat = 2.0, dash: [CGFloat] = []) {
        let r = CGRect(x: x, y: y, width: w, height: h)
        ctx.saveGState()
        if let f = fill { ctx.setFillColor(f.cgColor); ctx.fill(r) }
        if let s = stroke {
            ctx.setStrokeColor(s.cgColor)
            ctx.setLineWidth(lineWidth)
            if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
            ctx.stroke(r)
        }
        ctx.restoreGState()
    }

    func hatchedRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                     spacing: CGFloat = 11, borderWidth: CGFloat = 1.8) {
        let r = CGRect(x: x, y: y, width: w, height: h)
        ctx.saveGState()
        ctx.setFillColor(cWhite.cgColor)
        ctx.fill(r)
        ctx.clip(to: r)
        ctx.setStrokeColor(cBlack.cgColor)
        ctx.setLineWidth(0.8)
        var offset: CGFloat = -h
        while offset < w + h {
            ctx.move(to: CGPoint(x: x + offset, y: y))
            ctx.addLine(to: CGPoint(x: x + offset - h, y: y + h))
            offset += spacing
        }
        ctx.strokePath()
        ctx.restoreGState()
        rect(x, y, w, h, fill: nil, stroke: cBlack, lineWidth: borderWidth)
    }

    func oval(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ label: String,
              fill: NSColor = cVeryLight, size: CGFloat = 16) {
        let r = CGRect(x: cx - w/2, y: cy - h/2, width: w, height: h)
        let path = CGPath(roundedRect: r, cornerWidth: h/2, cornerHeight: h/2, transform: nil)
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor); ctx.addPath(path); ctx.fillPath()
        ctx.setStrokeColor(cBlack.cgColor); ctx.setLineWidth(2.2); ctx.addPath(path); ctx.strokePath()
        ctx.restoreGState()
        text(label, cx - w/2 + 8, cy - h/2 + 4, w - 16, h - 8, size: size, bold: true)
    }

    func process(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ label: String,
                 fill: NSColor = cWhite, size: CGFloat = 15, bold: Bool = false) {
        rect(cx - w/2, cy - h/2, w, h, fill: fill, stroke: cBlack, lineWidth: 2.0)
        text(label, cx - w/2 + 10, cy - h/2 + 4, w - 20, h - 8, size: size, bold: bold)
    }

    func ioBox(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ label: String,
               skew: CGFloat = 22, fill: NSColor = cVeryLight, size: CGFloat = 15) {
        let x0 = cx - w/2; let y0 = cy - h/2
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x0 + skew, y: y0))
        p.addLine(to: CGPoint(x: x0 + w, y: y0))
        p.addLine(to: CGPoint(x: x0 + w - skew, y: y0 + h))
        p.addLine(to: CGPoint(x: x0, y: y0 + h))
        p.closeSubpath()
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor); ctx.addPath(p); ctx.fillPath()
        ctx.setStrokeColor(cBlack.cgColor); ctx.setLineWidth(2.0); ctx.addPath(p); ctx.strokePath()
        ctx.restoreGState()
        text(label, x0 + skew + 4, y0 + 4, w - skew * 2 - 8, h - 8, size: size, bold: false)
    }

    func diamond(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ label: String,
                 fill: NSColor = cWhite, size: CGFloat = 14) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx, y: cy - h/2))
        p.addLine(to: CGPoint(x: cx + w/2, y: cy))
        p.addLine(to: CGPoint(x: cx, y: cy + h/2))
        p.addLine(to: CGPoint(x: cx - w/2, y: cy))
        p.closeSubpath()
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor); ctx.addPath(p); ctx.fillPath()
        ctx.setStrokeColor(cBlack.cgColor); ctx.setLineWidth(2.0); ctx.addPath(p); ctx.strokePath()
        ctx.restoreGState()
        text(label, cx - w * 0.36, cy - h * 0.34, w * 0.72, h * 0.68, size: size, bold: true)
    }

    func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, fill: NSColor = cBlack, stroke: NSColor = cBlack, lineWidth: CGFloat = 2.0) {
        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor); ctx.fillEllipse(in: rect)
        ctx.setStrokeColor(stroke.cgColor); ctx.setLineWidth(lineWidth); ctx.strokeEllipse(in: rect)
        ctx.restoreGState()
    }

    func squareMarker(_ cx: CGFloat, _ cy: CGFloat, _ s: CGFloat, fill: NSColor = cWhite) {
        rect(cx - s/2, cy - s/2, s, s, fill: fill, stroke: cBlack, lineWidth: 2.0)
    }

    func triMarker(_ cx: CGFloat, _ cy: CGFloat, _ s: CGFloat, fill: NSColor = cBlack) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx, y: cy - s * 0.65))
        p.addLine(to: CGPoint(x: cx + s * 0.62, y: cy + s * 0.52))
        p.addLine(to: CGPoint(x: cx - s * 0.62, y: cy + s * 0.52))
        p.closeSubpath()
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor); ctx.addPath(p); ctx.fillPath()
        ctx.setStrokeColor(cBlack.cgColor); ctx.setLineWidth(1.8); ctx.addPath(p); ctx.strokePath()
        ctx.restoreGState()
    }

    func diamondMarker(_ cx: CGFloat, _ cy: CGFloat, _ s: CGFloat, fill: NSColor = cWhite) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx, y: cy - s * 0.65))
        p.addLine(to: CGPoint(x: cx + s * 0.65, y: cy))
        p.addLine(to: CGPoint(x: cx, y: cy + s * 0.65))
        p.addLine(to: CGPoint(x: cx - s * 0.65, y: cy))
        p.closeSubpath()
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor); ctx.addPath(p); ctx.fillPath()
        ctx.setStrokeColor(cBlack.cgColor); ctx.setLineWidth(1.8); ctx.addPath(p); ctx.strokePath()
        ctx.restoreGState()
    }

    func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat,
              color: NSColor = cBlack, lineWidth: CGFloat = 2.0, dash: [CGFloat] = []) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(lineWidth)
        if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
        ctx.move(to: CGPoint(x: x1, y: y1))
        ctx.addLine(to: CGPoint(x: x2, y: y2))
        ctx.strokePath()
        ctx.restoreGState()
    }

    func polyline(_ pts: [(CGFloat, CGFloat)], color: NSColor = cBlack, lineWidth: CGFloat = 2.2, dash: [CGFloat] = []) {
        guard pts.count >= 2 else { return }
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(lineWidth)
        if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
        ctx.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
        for i in 1..<pts.count { ctx.addLine(to: CGPoint(x: pts[i].0, y: pts[i].1)) }
        ctx.strokePath()
        ctx.restoreGState()
    }

    func drawArrowHead(tip: CGPoint, angle: CGFloat, size: CGFloat = 11) {
        let a1 = angle + CGFloat.pi * 0.84
        let a2 = angle - CGFloat.pi * 0.84
        let p1 = CGPoint(x: tip.x + cos(a1) * size, y: tip.y + sin(a1) * size)
        let p2 = CGPoint(x: tip.x + cos(a2) * size, y: tip.y + sin(a2) * size)
        ctx.saveGState()
        ctx.setFillColor(cBlack.cgColor)
        ctx.move(to: tip); ctx.addLine(to: p1); ctx.addLine(to: p2); ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()
    }

    func arrow(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat,
               lineWidth: CGFloat = 2.0, dash: [CGFloat] = [], headSize: CGFloat = 11) {
        let angle = atan2(y2 - y1, x2 - x1)
        let ex = x2 - cos(angle) * headSize * 0.65
        let ey = y2 - sin(angle) * headSize * 0.65
        line(x1, y1, ex, ey, lineWidth: lineWidth, dash: dash)
        drawArrowHead(tip: CGPoint(x: x2, y: y2), angle: angle, size: headSize)
    }

    func polyArrow(_ pts: [(CGFloat, CGFloat)], lineWidth: CGFloat = 2.0, dash: [CGFloat] = [], headSize: CGFloat = 11) {
        guard pts.count >= 2 else { return }
        ctx.saveGState()
        ctx.setStrokeColor(cBlack.cgColor)
        ctx.setLineWidth(lineWidth)
        if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
        ctx.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
        for i in 1..<(pts.count - 1) { ctx.addLine(to: CGPoint(x: pts[i].0, y: pts[i].1)) }
        let prev = pts[pts.count - 2]; let last = pts[pts.count - 1]
        let angle = atan2(last.1 - prev.1, last.0 - prev.0)
        ctx.addLine(to: CGPoint(x: last.0 - cos(angle) * headSize * 0.65,
                                y: last.1 - sin(angle) * headSize * 0.65))
        ctx.strokePath()
        ctx.restoreGState()
        drawArrowHead(tip: CGPoint(x: last.0, y: last.1), angle: angle, size: headSize)
    }

    func text(_ str: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
              size: CGFloat = 16, bold: Bool = false, mono: Bool = false,
              align: NSTextAlignment = .center, vCenter: Bool = true, color: NSColor = cBlack) {
        let fontName = mono ? (bold ? "Menlo-Bold" : "Menlo") : (bold ? "Helvetica-Bold" : "Helvetica")
        let font = NSFont(name: fontName, size: size) ?? NSFont.systemFont(ofSize: size)
        let para = NSMutableParagraphStyle()
        para.alignment = align
        para.lineBreakMode = .byWordWrapping
        para.lineSpacing = 3
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color, .paragraphStyle: para
        ]
        let nsStr = str as NSString
        let bounds = nsStr.boundingRect(with: CGSize(width: w, height: 10000),
                                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                                        attributes: attrs)
        let drawY = vCenter ? (y + max(0, (h - bounds.height) / 2.0)) : y
        ctx.saveGState()
        ctx.translateBy(x: x, y: drawY + bounds.height)
        ctx.scaleBy(x: 1, y: -1)
        nsStr.draw(in: CGRect(x: 0, y: 0, width: w, height: bounds.height + 4), withAttributes: attrs)
        ctx.restoreGState()
    }

    func rotatedText(_ str: String, cx: CGFloat, cy: CGFloat, size: CGFloat = 16, bold: Bool = true) {
        let font = NSFont(name: bold ? "Helvetica-Bold" : "Helvetica", size: size) ?? NSFont.systemFont(ofSize: size)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: cBlack]
        let nsStr = str as NSString
        let sz = nsStr.size(withAttributes: attrs)
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: -CGFloat.pi / 2)
        ctx.scaleBy(x: 1, y: -1)
        nsStr.draw(at: CGPoint(x: -sz.width/2, y: -sz.height/2), withAttributes: attrs)
        ctx.restoreGState()
    }

    func titleBar(_ title: String, subtitle: String? = nil) {
        text(title, 30, 18, CGFloat(width - 60), 32, size: 21, bold: true)
        if let sub = subtitle {
            text(sub, 30, 50, CGFloat(width - 60), 22, size: 14, color: cDarkGray)
            line(40, 78, CGFloat(width - 40), 78, lineWidth: 1.5)
        } else {
            line(40, 56, CGFloat(width - 40), 56, lineWidth: 1.5)
        }
    }
}

// =========================================================================
// 14. fig_fc_main_loop.png — Big, High-Level Pure B&W Main Firmware Loop Flowchart
// =========================================================================
func drawFCMainLoop() {
    let c = BWCanvas(width: 1200, height: 1120)

    let cx: CGFloat = 530
    c.oval(cx, 54, 240, 62, "START", size: 22)
    c.arrow(cx, 85, cx, 128, lineWidth: 2.6, headSize: 14)

    c.process(cx, 166, 480, 76, "Init Hardware & LittleFS", size: 22, bold: true)
    c.arrow(cx, 204, cx, 246, lineWidth: 2.6, headSize: 14)

    c.process(cx, 284, 480, 76, "Start LoRa RX & Wi-Fi AP", size: 22, bold: true)
    c.arrow(cx, 322, cx, 384, lineWidth: 2.6, headSize: 14)

    // Loop entry
    c.process(cx, 422, 480, 76, "Handle HTTP API Requests", size: 22, bold: true)
    c.arrow(cx, 460, cx, 502, lineWidth: 2.6, headSize: 14)

    c.diamond(cx, 566, 330, 128, "RX Flag Set?", size: 22)
    c.arrow(cx + 165, 566, 825, 566, lineWidth: 2.6, headSize: 14)
    c.text("Yes", 715, 530, 65, 28, size: 20, bold: true)
    c.process(990, 566, 330, 80, "Run RX Dispatch", size: 22, bold: true)
    c.polyArrow([(990, 606), (990, 656), (cx, 656)], lineWidth: 2.6, headSize: 14)

    c.arrow(cx, 630, cx, 692, lineWidth: 2.6, headSize: 14)
    c.text("No", cx - 60, 636, 46, 28, size: 20, bold: true)

    c.diamond(cx, 756, 330, 128, "TX Slot Due?", size: 22)
    c.arrow(cx + 165, 756, 825, 756, lineWidth: 2.6, headSize: 14)
    c.text("Yes", 715, 720, 65, 28, size: 20, bold: true)
    c.process(990, 756, 330, 80, "Run CAD & TX", size: 22, bold: true)
    c.polyArrow([(990, 796), (990, 846), (cx, 846)], lineWidth: 2.6, headSize: 14)

    c.arrow(cx, 820, cx, 878, lineWidth: 2.6, headSize: 14)
    c.text("No", cx - 60, 824, 46, 28, size: 20, bold: true)

    c.process(cx, 916, 480, 76, "Update Retry Timers", size: 22, bold: true)
    c.arrow(cx, 954, cx, 996, lineWidth: 2.6, headSize: 14)

    c.ioBox(cx, 1034, 480, 76, "Poll Button & OLED", size: 22)

    // Loop back up the left side
    c.polyArrow([(cx, 1072), (cx, 1102), (125, 1102), (125, 422), (290, 422)], lineWidth: 2.8, headSize: 15)
    c.text("Repeat\nLoop", 18, 720, 96, 64, size: 20, bold: true)

    c.save("fig_fc_main_loop.png")
}

// =========================================================================
// 15. fig_fc_rx_dispatch.png — Big, High-Level Pure B&W Radio RX Dispatch Flowchart
// =========================================================================
func drawFCRxDispatch() {
    let c = BWCanvas(width: 1200, height: 1140)

    let cx: CGFloat = 570
    c.oval(cx, 50, 260, 60, "START RX", size: 22)
    c.arrow(cx, 80, cx, 120, lineWidth: 2.6, headSize: 14)

    c.ioBox(cx, 158, 490, 76, "Read Frame, RSSI & SNR", size: 22)
    c.arrow(cx, 196, cx, 238, lineWidth: 2.6, headSize: 14)

    c.diamond(cx, 304, 370, 132, "CRC & Header\nValid?", size: 21)
    c.arrow(cx + 185, 304, 875, 304, lineWidth: 2.6, headSize: 14)
    c.text("No", 785, 268, 55, 28, size: 20, bold: true)
    c.process(1015, 304, 280, 78, "Drop Frame", size: 22, bold: true)

    c.arrow(cx, 370, cx, 418, lineWidth: 2.6, headSize: 14)
    c.text("Yes", cx - 66, 376, 52, 28, size: 20, bold: true)

    c.diamond(cx, 484, 370, 132, "For This\nNode?", size: 21)
    c.polyArrow([(cx + 185, 484), (1015, 484), (1015, 343)], lineWidth: 2.6, headSize: 14)
    c.text("No", 785, 448, 55, 28, size: 20, bold: true)

    c.arrow(cx, 550, cx, 598, lineWidth: 2.6, headSize: 14)
    c.text("Yes", cx - 66, 556, 52, 28, size: 20, bold: true)

    c.process(cx, 636, 400, 74, "Check Packet Type", size: 22, bold: true)

    // 3 clean high-level branches
    let lx: CGFloat = 200
    let mx: CGFloat = 570
    let rx: CGFloat = 940

    c.polyArrow([(cx - 110, 673), (lx, 673), (lx, 756)], lineWidth: 2.6, headSize: 14)
    c.arrow(mx, 673, mx, 756, lineWidth: 2.6, headSize: 14)
    c.polyArrow([(cx + 110, 673), (rx, 673), (rx, 756)], lineWidth: 2.6, headSize: 14)

    c.rect(lx - 110, 692, 220, 34, fill: cWhite, stroke: nil)
    c.text("DATA / ACK", lx - 110, 694, 220, 30, size: 19, bold: true)
    c.rect(mx - 105, 692, 210, 34, fill: cWhite, stroke: nil)
    c.text("CUSTODY_ACK", mx - 105, 694, 210, 30, size: 19, bold: true)
    c.rect(rx - 100, 692, 200, 34, fill: cWhite, stroke: nil)
    c.text("Discovery", rx - 100, 694, 200, 30, size: 19, bold: true)

    c.process(lx, 816, 330, 120, "Save Mailbox\nSend CUSTODY_ACK", size: 21, bold: true)
    c.process(mx, 816, 330, 120, "Stop Hop Retries\nSave LittleFS", size: 21, bold: true)
    c.process(rx, 816, 330, 120, "Verify SHA-256\nCache in RAM", size: 21, bold: true)

    // Converge all 3 + Drop rail to Re-arm LoRa RX
    c.polyArrow([(lx, 876), (lx, 934), (cx, 934)], lineWidth: 2.6, headSize: 14)
    c.arrow(mx, 876, mx, 962, lineWidth: 2.6, headSize: 14)
    c.polyArrow([(rx, 876), (rx, 934), (cx, 934)], lineWidth: 2.6, headSize: 14)
    c.polyArrow([(1155, 304), (1176, 304), (1176, 934), (cx, 934)], lineWidth: 2.4, headSize: 14)

    c.process(cx, 1000, 440, 74, "Re-arm LoRa RX Mode", size: 22, bold: true)
    c.arrow(cx, 1037, cx, 1068, lineWidth: 2.6, headSize: 14)
    c.oval(cx, 1098, 240, 56, "RETURN", size: 22)

    c.save("fig_fc_rx_dispatch.png")
}

// =========================================================================
// 16. fig_fc_cad_tx.png — Big, High-Level Pure B&W CAD/LBT & Retry Scheduler Flowchart
// =========================================================================
func drawFCCadTx() {
    let c = BWCanvas(width: 1200, height: 1180)

    let cx: CGFloat = 540
    c.oval(cx, 50, 260, 60, "START TX", size: 22)
    c.arrow(cx, 80, cx, 122, lineWidth: 2.6, headSize: 14)

    c.process(cx, 160, 460, 76, "Pick Highest Priority Slot", size: 22, bold: true)
    c.arrow(cx, 198, cx, 248, lineWidth: 2.6, headSize: 14)

    c.ioBox(cx, 286, 460, 76, "Run Hardware CAD Scan", size: 22)
    c.arrow(cx, 324, cx, 370, lineWidth: 2.6, headSize: 14)

    c.diamond(cx, 438, 330, 136, "Channel\nFree?", size: 22)

    // Busy -> right diamond
    c.arrow(cx + 165, 438, 865, 438, lineWidth: 2.6, headSize: 14)
    c.text("No", 758, 402, 55, 28, size: 20, bold: true)

    c.diamond(1005, 438, 280, 136, "Scans < 3?", size: 22)

    // Loop back up for backoff
    c.polyArrow([(1005, 370), (1005, 286), (770, 286)], lineWidth: 2.6, headSize: 14)
    c.text("Yes: Wait Backoff", 805, 248, 220, 28, size: 19, bold: true)

    // Defer slot after 3 busy scans
    c.arrow(1005, 506, 1005, 578, lineWidth: 2.6, headSize: 14)
    c.text("No", 1020, 522, 55, 28, size: 20, bold: true)
    c.process(1005, 620, 260, 84, "Defer Slot", size: 22, bold: true)

    // Clear channel -> Transmit
    c.arrow(cx, 506, cx, 556, lineWidth: 2.6, headSize: 14)
    c.text("Yes", cx - 66, 514, 52, 28, size: 20, bold: true)

    c.ioBox(cx, 594, 460, 76, "Transmit LoRa Packet", size: 22)
    c.arrow(cx, 632, cx, 678, lineWidth: 2.6, headSize: 14)

    c.diamond(cx, 744, 330, 132, "Durable\nDATA?", size: 22)

    // Non-DATA branch left (well separated from center box)
    c.polyArrow([(cx - 165, 744), (165, 744), (165, 836)], lineWidth: 2.6, headSize: 14)
    c.text("No", 230, 708, 55, 28, size: 20, bold: true)
    c.process(165, 888, 260, 104, "Update ACK or\nDiscovery Slot", size: 20, bold: true)

    // Durable DATA -> retry update
    c.arrow(cx, 810, cx, 840, lineWidth: 2.6, headSize: 14)
    c.text("Yes", cx - 66, 810, 52, 28, size: 20, bold: true)
    c.process(cx, 890, 380, 100, "Set Next Retry\nCheck 5 h Limit", size: 21, bold: true)

    // Converge all to Re-arm RX
    c.polyArrow([(165, 940), (165, 976), (cx, 976)], lineWidth: 2.6, headSize: 14)
    c.polyArrow([(1005, 662), (1005, 976), (cx, 976)], lineWidth: 2.6, headSize: 14)
    c.arrow(cx, 940, cx, 1004, lineWidth: 2.6, headSize: 14)

    c.process(cx, 1040, 460, 72, "Save LittleFS & Re-arm RX", size: 21, bold: true)
    c.arrow(cx, 1076, cx, 1108, lineWidth: 2.6, headSize: 14)
    c.oval(cx, 1138, 240, 56, "RETURN", size: 22)

    c.save("fig_fc_cad_tx.png")
}

// =========================================================================
// 17. fig_fc_client_sync.png — Big, High-Level Pure B&W Client Send & Sync Flowchart
// =========================================================================
func drawFCClientSync() {
    let c = BWCanvas(width: 1200, height: 1160)

    // Vertical divider
    c.line(600, 30, 600, 1130, color: cBlack, lineWidth: 2.0, dash: [9, 7])

    // ---- LEFT LANE: SEND MESSAGE ----
    let lx: CGFloat = 295
    c.text("A. SEND MESSAGE", 30, 28, 530, 36, size: 24, bold: true)

    c.oval(lx, 108, 280, 60, "USER SENDS", size: 21)
    c.arrow(lx, 138, lx, 184, lineWidth: 2.6, headSize: 14)

    c.process(lx, 224, 460, 80, "Pack & HPKE Encrypt", size: 21, bold: true)
    c.arrow(lx, 264, lx, 310, lineWidth: 2.6, headSize: 14)

    c.process(lx, 350, 460, 80, "Save in SQLite", size: 21, bold: true)
    c.arrow(lx, 390, lx, 438, lineWidth: 2.6, headSize: 14)

    c.ioBox(lx, 478, 460, 80, "POST /v1/send", size: 21)
    c.arrow(lx, 518, lx, 568, lineWidth: 2.6, headSize: 14)

    c.diamond(lx, 636, 320, 136, "HTTP 202\nAccepted?", size: 21)

    // Yes -> down
    c.arrow(lx, 704, lx, 756, lineWidth: 2.6, headSize: 14)
    c.text("Yes", lx - 66, 712, 52, 28, size: 20, bold: true)
    c.process(lx, 796, 380, 80, "Mark Queued", size: 21, bold: true)

    // No -> left rail to Mark Failed
    c.polyArrow([(lx - 160, 636), (52, 636), (52, 926), (105, 926)], lineWidth: 2.6, headSize: 14)
    c.text("No", 66, 598, 50, 28, size: 20, bold: true)
    c.process(lx, 926, 380, 80, "Mark Failed", size: 21, bold: true)

    c.polyArrow([(lx, 836), (lx, 864), (540, 864), (540, 1022), (lx, 1022)], lineWidth: 2.4, headSize: 14)
    c.arrow(lx, 966, lx, 1068, lineWidth: 2.6, headSize: 14)
    c.oval(lx, 1100, 240, 58, "SEND DONE", size: 21)

    // ---- RIGHT LANE: 2-SECOND SYNC LOOP ----
    let rx: CGFloat = 895
    c.text("B. 2-SECOND SYNC LOOP", 630, 28, 540, 36, size: 24, bold: true)

    c.oval(rx, 108, 280, 60, "SYNC TICK", size: 21)
    c.arrow(rx, 138, rx, 184, lineWidth: 2.6, headSize: 14)

    c.ioBox(rx, 224, 460, 80, "Poll Outbox & Pull", size: 21)
    c.arrow(rx, 264, rx, 314, lineWidth: 2.6, headSize: 14)

    c.diamond(rx, 380, 330, 132, "New Packet?", size: 21)
    c.arrow(rx, 446, rx, 496, lineWidth: 2.6, headSize: 14)
    c.text("Yes", rx - 66, 452, 52, 28, size: 20, bold: true)

    c.process(rx, 542, 460, 92, "HPKE Decrypt &\nReplay Check", size: 21, bold: true)
    c.arrow(rx, 588, rx, 638, lineWidth: 2.6, headSize: 14)

    c.diamond(rx, 704, 330, 132, "Valid &\nNew?", size: 21)
    c.arrow(rx, 770, rx, 816, lineWidth: 2.6, headSize: 14)
    c.text("Yes", rx - 66, 774, 52, 28, size: 20, bold: true)

    c.process(rx, 862, 460, 92, "Save Chat or\nMark Delivered", size: 21, bold: true)
    c.arrow(rx, 908, rx, 944, lineWidth: 2.6, headSize: 14)

    c.ioBox(rx, 984, 440, 72, "POST /v1/pull/ack", size: 21)
    c.arrow(rx, 1020, rx, 1068, lineWidth: 2.6, headSize: 14)

    // No rails on right edge
    c.polyArrow([(rx + 165, 380), (1168, 380), (1168, 1100), (rx + 140, 1100)], lineWidth: 2.4, headSize: 14)
    c.polyArrow([(rx + 165, 704), (1168, 704)], lineWidth: 2.4, headSize: 14)
    c.text("No", 1086, 344, 52, 28, size: 20, bold: true)
    c.text("No", 1086, 668, 52, 28, size: 20, bold: true)

    c.oval(rx, 1100, 280, 58, "WAIT TICK", size: 21)

    c.save("fig_fc_client_sync.png")
}

// =========================================================================
// 20. fig_oled_pages.png — Plain B&W 3-Page 128x64 OLED Display Layout
// =========================================================================
func drawOLEDPages() {
    let c = BWCanvas(width: 1600, height: 560)
    c.titleBar("ONBOARD SSD1306 128x64 OLED DISPLAY THREE-PAGE LAYOUT",
               subtitle: "Auto-Cycles Every 6 Seconds or Immediately on PRG Button Press (GPIO0, 250 ms Debounce, Dirty-Signature Redraw)")

    let w: CGFloat = 460
    let h: CGFloat = 290
    let y: CGFloat = 148
    let xs: [CGFloat] = [65, 570, 1075]
    let titles = [
        "Page 0: Identity & SoftAP Status",
        "Page 1: LoRa Radio Parameters",
        "Page 2: Queue, Inbox & Last RX"
    ]

    for i in 0..<3 {
        c.text(titles[i], xs[i], 106, w, 28, size: 16, bold: true)
        // Outer bezel
        c.rect(xs[i], y, w, h, fill: cBlack, stroke: cBlack, lineWidth: 3.0)
        // Inner OLED frame border
        c.rect(xs[i] + 14, y + 14, w - 28, h - 28, fill: cBlack, stroke: cWhite, lineWidth: 1.5)
    }

    // Page 0 content (White-on-Black like real monochrome OLED!)
    let p0 = xs[0] + 24
    c.text("MESHNODE-A1B2", p0, y + 26, 300, 28, size: 20, bold: true, mono: true, align: .left, color: cWhite)
    c.text("[ANT]", p0 + 325, y + 26, 85, 28, size: 16, bold: true, mono: true, align: .right, color: cWhite)
    c.line(p0, y + 60, p0 + 412, y + 60, color: cWhite, lineWidth: 1.5)
    c.text("AP:      ONLINE", p0, y + 76, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("IP:      192.168.4.1", p0, y + 112, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("CLIENTS: 2 / 3", p0, y + 148, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("API:     v2  (0.6.0-dev)", p0, y + 184, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("PAGE 1/3   [PRG: NEXT]", p0, y + 236, 412, 22, size: 13, mono: true, align: .right, color: cWhite)

    // Page 1 content
    let p1 = xs[1] + 24
    c.text("RADIO PROFILE", p1, y + 26, 400, 28, size: 20, bold: true, mono: true, align: .left, color: cWhite)
    c.line(p1, y + 60, p1 + 412, y + 60, color: cWhite, lineWidth: 1.5)
    c.text("FREQ:    866.0 MHz", p1, y + 76, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("BW / SF: 125 kHz / SF8", p1, y + 112, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("CR / TX: 4/5  /  +15 dBm", p1, y + 148, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("LBT CAD: 3x (30-120 ms)", p1, y + 184, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("PAGE 2/3   [PRG: NEXT]", p1, y + 236, 412, 22, size: 13, mono: true, align: .right, color: cWhite)

    // Page 2 content
    let p2 = xs[2] + 24
    c.text("NODE STATUS", p2, y + 26, 400, 28, size: 20, bold: true, mono: true, align: .left, color: cWhite)
    c.line(p2, y + 60, p2 + 412, y + 60, color: cWhite, lineWidth: 1.5)
    c.text("CLIENTS: 2 / 3", p2, y + 76, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("QUEUE:   3 / 8  OUT", p2, y + 112, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("INBOX:   1 / 12 IN", p2, y + 148, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("LAST RX: -94 dBm (SNR 6)", p2, y + 184, 400, 26, size: 17, mono: true, align: .left, color: cWhite)
    c.text("PAGE 3/3   [PRG: NEXT]", p2, y + 236, 412, 22, size: 13, mono: true, align: .right, color: cWhite)

    // Arrows between pages
    c.arrow(525, y + 145, 570, y + 145, lineWidth: 2.2)
    c.arrow(1030, y + 145, 1075, y + 145, lineWidth: 2.2)

    // Bottom note
    c.rect(65, 466, 1470, 62, fill: cVeryLight, stroke: cBlack, lineWidth: 1.5)
    c.text("Implementation Detail: Firmware uses U8g2 software I2C (SDA=GPIO17, SCL=GPIO18, RST=GPIO21, Vext=GPIO36) and skips I2C redraws\nwhenever the page-state signature is unchanged, preventing bus stalls during LoRa RX/TX bursts.", 80, 474, 1440, 46, size: 14)

    c.save("fig_oled_pages.png")
}

// =========================================================================
// 21. fig_etx_hysteresis_plot.png — B&W ETX Path Cost & 10% Hysteresis Plot
// =========================================================================
func drawETXPlot() {
    let c = BWCanvas(width: 1500, height: 840)
    c.titleBar("ETX PATH COST COMPARISON AND 10% SWITCHING HYSTERESIS",
               subtitle: "Direct Link ETX vs. One-Hop Relay Path Cost as Direct Link Loss Increases (switch_margin = 0.10)")

    let px: CGFloat = 155, py: CGFloat = 125, pw: CGFloat = 1245, ph: CGFloat = 555

    // Plot area border
    c.rect(px, py, pw, ph, fill: cWhite, stroke: cBlack, lineWidth: 2.0)

    // X: Direct Packet Loss (%) 0..80, Y: Path ETX Cost 0..6
    func mapX(_ loss: Double) -> CGFloat { px + CGFloat(loss / 80.0) * pw }
    func mapY(_ etx: Double) -> CGFloat { py + ph - CGFloat(etx / 6.0) * ph }

    // Grid & ticks
    for loss in stride(from: 0, through: 80, by: 10) {
        let gx = mapX(Double(loss))
        if loss > 0 && loss < 80 { c.line(gx, py, gx, py + ph, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(gx, py + ph, gx, py + ph + 8, lineWidth: 1.8)
        c.text("\(loss)%", gx - 28, py + ph + 14, 56, 24, size: 14)
    }
    for etx in 0...6 {
        let gy = mapY(Double(etx))
        if etx > 0 && etx < 6 { c.line(px, gy, px + pw, gy, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(px - 8, gy, px, gy, lineWidth: 1.8)
        c.text(String(format: "%.1f", Double(etx)), px - 68, gy - 12, 54, 24, size: 14, align: .right)
    }

    // 3. Switch Trigger Threshold: relayCost / (1 - 0.10) = 2.556
    let relayCost = 2.30
    let switchDirect = relayCost / 0.90 // 2.556 -> loss = 60.9%
    let rawEqualLoss = (1.0 - 1.0 / relayCost) * 100.0   // 56.5%
    let switchLoss = (1.0 - 1.0 / switchDirect) * 100.0  // 60.9%

    // Shaded hysteresis dead-band drawn BEFORE curves
    let hx1 = mapX(rawEqualLoss)
    let hx2 = mapX(switchLoss)
    c.hatchedRect(hx1, py, hx2 - hx1, ph, spacing: 10, borderWidth: 1.2)

    // Curves:
    // 1. Direct ETX = 1 / (1 - loss)
    var directPts: [(CGFloat, CGFloat)] = []
    for l in stride(from: 0.0, through: 80.0, by: 1.0) {
        let val = min(6.0, 1.0 / (1.0 - l / 100.0))
        directPts.append((mapX(l), mapY(val)))
    }
    c.polyline(directPts, lineWidth: 3.0)
    for l in stride(from: 0.0, through: 80.0, by: 10.0) {
        let val = min(6.0, 1.0 / (1.0 - l / 100.0))
        c.circle(mapX(l), mapY(val), 5.5, fill: cBlack)
    }

    // 2. Relay Path Cost = ETX(A,B) + ETX(B,Z) = 1.15 + 1.15 = 2.30 (constant healthy relay)
    c.line(mapX(0), mapY(relayCost), mapX(80), mapY(relayCost), lineWidth: 2.5, dash: [10, 6])
    for l in stride(from: 5.0, through: 75.0, by: 10.0) {
        c.squareMarker(mapX(l), mapY(relayCost), 10, fill: cWhite)
    }

    // Vertical markers
    c.line(hx1, py, hx1, py + ph, lineWidth: 1.6, dash: [4, 4])
    c.line(hx2, py, hx2, py + ph, lineWidth: 2.0, dash: [8, 4])

    // Annotations
    c.rect(px + 28, py + 24, 465, 134, fill: cWhite, stroke: cBlack, lineWidth: 1.5)
    c.line(px + 44, py + 52, px + 104, py + 52, lineWidth: 3.0)
    c.circle(px + 74, py + 52, 5, fill: cBlack)
    c.text("Direct Link ETX = 1 / (1 - p_loss)", px + 116, py + 40, 360, 24, size: 14, bold: true, align: .left)

    c.line(px + 44, py + 88, px + 104, py + 88, lineWidth: 2.5, dash: [10, 6])
    c.squareMarker(px + 74, py + 88, 10, fill: cWhite)
    c.text("One-Hop Relay Cost = 2.30 (1.15 + 1.15)", px + 116, py + 76, 360, 24, size: 14, align: .left)

    c.hatchedRect(px + 54, py + 116, 40, 20, spacing: 6, borderWidth: 1.4)
    c.text("10% Hysteresis Hold Band (56.5% - 60.9%)", px + 116, py + 114, 365, 24, size: 14, align: .left)

    // Callout for Switch Point (placed cleanly below relay line in open space)
    c.rect(hx2 + 28, mapY(1.65), 255, 86, fill: cWhite, stroke: cBlack, lineWidth: 1.5)
    c.text("Relay Switch Triggered\nat Loss = 60.9%\n(Direct ETX = 2.56 > 2.30/0.9)", hx2 + 36, mapY(1.65) + 8, 240, 70, size: 13, bold: true)
    c.arrow(hx2 + 28, mapY(1.65) + 12, hx2 + 4, mapY(switchDirect) + 4, lineWidth: 1.8)

    // Axis titles
    c.text("Direct Link Packet Loss Probability (%)", px, py + ph + 52, pw, 28, size: 17, bold: true)
    c.rotatedText("Path Cost (Expected Transmissions, ETX)", cx: 52, cy: py + ph/2, size: 17, bold: true)

    c.save("fig_etx_hysteresis_plot.png")
}

// =========================================================================
// 22. fig_retry_schedule_plot.png — B&W Two-Phase Powered-Time Retry Plot
// =========================================================================
func drawRetrySchedulePlot() {
    let c = BWCanvas(width: 1500, height: 820)
    c.titleBar("TWO-PHASE POWERED-TIME RETRY SCHEDULE",
               subtitle: "Fast Exponential Backoff (Attempts 1-8) Transitioning to 5-Minute Slow Maintenance Up to 5 Powered Hours")

    // Left panel: Fast phase bar chart (Attempts 1..8)
    let lx: CGFloat = 125, ly: CGFloat = 140, lw: CGFloat = 570, lh: CGFloat = 520
    c.text("(a) Fast Phase: Exponential Backoff (Attempts 1-8)", lx, 102, lw, 26, size: 16, bold: true)
    c.rect(lx, ly, lw, lh, fill: cWhite, stroke: cBlack, lineWidth: 2.0)

    let delays = [1, 2, 4, 8, 16, 30, 30, 300]
    let labels = ["1", "2", "3", "4", "5", "6", "7", "8 (Slow)"]
    // Use log-friendly or broken linear? Plot exact capped bar heights with 300s clearly shown on a 0..35s scale with broken top for 8!
    // Even cleaner: plot Attempts 1..7 on exact linear 0..35 s scale (1, 2, 4, 8, 16, 30, 30 s) so heights are exact and undistorted!
    let fastDelays: [Double] = [1, 2, 4, 8, 16, 30, 30]
    for yv in stride(from: 0, through: 35, by: 5) {
        let gy = ly + lh - CGFloat(Double(yv) / 35.0) * lh
        if yv > 0 && yv < 35 { c.line(lx, gy, lx + lw, gy, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(lx - 7, gy, lx, gy, lineWidth: 1.6)
        c.text("\(yv) s", lx - 58, gy - 11, 46, 22, size: 13, align: .right)
    }
    let slotW = lw / 7.0
    for i in 0..<7 {
        let val = fastDelays[i]
        let bh = CGFloat(val / 35.0) * lh
        let bx = lx + CGFloat(i) * slotW + 16
        let bw = slotW - 32
        let by = ly + lh - bh
        if i >= 5 {
            c.hatchedRect(bx, by, bw, bh, spacing: 10, borderWidth: 2.0)
        } else {
            c.rect(bx, by, bw, bh, fill: cWhite, stroke: cBlack, lineWidth: 2.0)
        }
        c.text("\(Int(val)) s", bx - 6, by - 26, bw + 12, 22, size: 13, bold: true)
        c.text("Att. \(i+1)", bx - 8, ly + lh + 12, bw + 16, 22, size: 13)
    }
    c.text("Fast Retry Attempt Number (k = 1..7)", lx, ly + lh + 48, lw, 26, size: 15, bold: true)
    c.rotatedText("Retry Wait Delay (seconds)", cx: 44, cy: ly + lh/2, size: 15, bold: true)

    // Right panel: Slow Phase Cumulative Powered Time (0..5 h)
    let rx: CGFloat = 835, ry: CGFloat = 140, rw: CGFloat = 590, rh: CGFloat = 520
    c.text("(b) Slow Phase: 5-Minute Cadence & Power-Off Pause", rx, 102, rw, 26, size: 16, bold: true)
    c.rect(rx, ry, rw, rh, fill: cWhite, stroke: cBlack, lineWidth: 2.0)

    // X: Elapsed Wall-Clock Hours 0..8, Y: Cumulative Powered Active Time 0..5.5 h
    func mX(_ h: Double) -> CGFloat { rx + CGFloat(h / 8.0) * rw }
    func mY(_ a: Double) -> CGFloat { ry + rh - CGFloat(a / 5.5) * rh }

    for h in 0...8 {
        let gx = mX(Double(h))
        if h > 0 && h < 8 { c.line(gx, ry, gx, ry + rh, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(gx, ry + rh, gx, ry + rh + 7, lineWidth: 1.6)
        c.text("\(h) h", gx - 20, ry + rh + 12, 40, 22, size: 13)
    }
    for a in 0...5 {
        let gy = mY(Double(a))
        if a > 0 { c.line(rx, gy, rx + rw, gy, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(rx - 7, gy, rx, gy, lineWidth: 1.6)
        c.text("\(a) h", rx - 52, gy - 11, 40, 22, size: 13, align: .right)
    }

    // Power-off outage band drawn FIRST so labels & lines appear cleanly on top
    c.hatchedRect(mX(2.0), ry, mX(4.5) - mX(2.0), rh, spacing: 11, borderWidth: 1.2)
    c.rect(mX(2.12), ry + 340, mX(4.38) - mX(2.12), 70, fill: cWhite, stroke: cBlack, lineWidth: 1.2)
    c.text("Node Powered OFF\n(2.5 h Outage:\nClock Paused)", mX(2.15), ry + 344, mX(4.35) - mX(2.15), 62, size: 12, bold: true)

    // 5-hour expiry cap dashed line + white-backed label on top
    c.line(rx, mY(5.0), rx + rw, mY(5.0), lineWidth: 2.0, dash: [8, 5])
    c.rect(rx + 14, mY(5.0) - 28, 360, 24, fill: cWhite, stroke: nil)
    c.text("5-Hour Powered-Time Expiry Limit (18,000,000 ms)", rx + 18, mY(5.0) - 27, 355, 22, size: 12, bold: true, align: .left)

    // Curve 1: Continuous power (dashed)
    c.polyline([(mX(0), mY(0)), (mX(5.0), mY(5.0))], lineWidth: 2.2, dash: [6, 5])
    c.circle(mX(5.0), mY(5.0), 5.5, fill: cWhite)

    // Curve 2: With power cycle (thick solid)
    c.polyline([(mX(0), mY(0)), (mX(2.0), mY(2.0)), (mX(4.5), mY(2.0)), (mX(7.5), mY(5.0))], lineWidth: 3.2)
    c.circle(mX(2.0), mY(2.0), 5.5, fill: cBlack)
    c.circle(mX(4.5), mY(2.0), 5.5, fill: cBlack)
    c.circle(mX(7.5), mY(5.0), 6.5, fill: cBlack)

    // Legend
    c.rect(rx + 18, ry + 48, 330, 74, fill: cWhite, stroke: cBlack, lineWidth: 1.4)
    c.line(rx + 30, ry + 70, rx + 80, ry + 70, lineWidth: 3.0)
    c.text("With Power Cycle (Saved in LittleFS)", rx + 88, ry + 58, 250, 22, size: 12, bold: true, align: .left)
    c.line(rx + 30, ry + 100, rx + 80, ry + 100, lineWidth: 2.2, dash: [6, 5])
    c.text("Continuous Power (No Outage)", rx + 88, ry + 88, 250, 22, size: 12, align: .left)

    c.text("Elapsed Wall-Clock Time (hours)", rx, ry + rh + 48, rw, 26, size: 15, bold: true)
    c.rotatedText("Active Powered Retry Budget (hours)", cx: 760, cy: ry + rh/2, size: 15, bold: true)

    let _ = (delays, labels) // silence unused
    c.save("fig_retry_schedule_plot.png")
}

// =========================================================================
// 23. fig_lora_toa_plot.png — Simple, Scaled-Up Pure B&W LoRa Time-on-Air Plot (Zero Top Title)
// =========================================================================
func drawLoRaToAPlot() {
    let c = BWCanvas(width: 1280, height: 920)

    // Semtech AN1200.22 exact function
    func toaMs(sf: Int, payloadBytes: Int) -> Double {
        let bw = 125000.0
        let tSym = pow(2.0, Double(sf)) / bw * 1000.0
        let tPreamble = (8.0 + 4.25) * tSym
        let de = (sf >= 11) ? 1.0 : 0.0
        let num = Double(8 * payloadBytes - 4 * sf + 28 + 16)
        let den = Double(4 * (sf - 2 * Int(de)))
        let payloadSym = 8.0 + max(ceil(num / den) * 5.0, 0.0)
        return tPreamble + payloadSym * tSym
    }

    // Plot box (starts cleanly near top with zero title bar; generous right margin for labels)
    let px: CGFloat = 158, py: CGFloat = 38, pw: CGFloat = 860, ph: CGFloat = 755
    c.rect(px, py, pw, ph, fill: cWhite, stroke: cBlack, lineWidth: 2.6)

    func mapX(_ plain: Double) -> CGFloat { px + CGFloat(plain / 100.0) * pw }
    func mapY(_ ms: Double) -> CGFloat {
        let lMin = 2.0, lMax = 4.0
        let lv = log10(max(100.0, min(10000.0, ms)))
        return py + ph - CGFloat((lv - lMin) / (lMax - lMin)) * ph
    }

    // X grid and clean single-line ticks
    for p in stride(from: 0, through: 100, by: 20) {
        let gx = mapX(Double(p))
        if p > 0 && p < 100 { c.line(gx, py, gx, py + ph, color: cBlack, lineWidth: 0.8, dash: [3, 7]) }
        c.line(gx, py + ph, gx, py + ph + 10, lineWidth: 2.4)
        c.text("\(p) B", gx - 42, py + ph + 16, 84, 28, size: 19, bold: true)
    }

    // Y log grid: 100 ms to 10 s
    let yTicks: [Double] = [100, 200, 500, 1000, 2000, 5000, 10000]
    for yt in yTicks {
        let gy = mapY(yt)
        if yt > 100 && yt < 10000 { c.line(px, gy, px + pw, gy, color: cBlack, lineWidth: 0.8, dash: [3, 7]) }
        c.line(px - 10, gy, px, gy, lineWidth: 2.4)
        let lbl = yt >= 1000 ? String(format: "%.0f s", yt / 1000.0) : String(format: "%.0f ms", yt)
        c.text(lbl, px - 104, gy - 14, 88, 28, size: 19, bold: true, align: .right)
    }

    // Plot SF7..SF12 curves in pure black & white
    struct SFCurve { let sf: Int; let dash: [CGFloat]; let lw: CGFloat; let marker: Int }
    let curves: [SFCurve] = [
        SFCurve(sf: 7,  dash: [4, 6],        lw: 2.4, marker: 0),
        SFCurve(sf: 8,  dash: [],            lw: 4.8, marker: 1), // Selected
        SFCurve(sf: 9,  dash: [12, 7],       lw: 2.6, marker: 2),
        SFCurve(sf: 10, dash: [14, 6, 4, 6], lw: 2.6, marker: 3),
        SFCurve(sf: 11, dash: [8, 6],        lw: 2.4, marker: 0),
        SFCurve(sf: 12, dash: [3, 5],        lw: 2.6, marker: 2)
    ]

    for cv in curves {
        var pts: [(CGFloat, CGFloat)] = []
        for p in stride(from: 0, through: 100, by: 2) {
            let ms = toaMs(sf: cv.sf, payloadBytes: p + 104)
            pts.append((mapX(Double(p)), mapY(ms)))
        }
        c.polyline(pts, lineWidth: cv.lw, dash: cv.dash)
        for p in stride(from: 0, through: 100, by: 20) {
            let ms = toaMs(sf: cv.sf, payloadBytes: p + 104)
            let mx = mapX(Double(p)), my = mapY(ms)
            switch cv.marker {
            case 0: c.circle(mx, my, 6.0, fill: cWhite, lineWidth: 2.2)
            case 1: c.circle(mx, my, 8.0, fill: cBlack, lineWidth: 2.2)
            case 2: c.squareMarker(mx, my, 12, fill: cWhite)
            default: c.triMarker(mx, my, 13, fill: cBlack)
            }
        }

        // Clean right-margin label outside the plot box (zero overlap!)
        let endMs = toaMs(sf: cv.sf, payloadBytes: 204)
        let ey = mapY(endMs)
        let lx = px + pw + 18
        if cv.sf == 8 {
            c.rect(lx, ey - 22, 224, 44, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
            c.text("SF8: 574 ms  ★", lx + 8, ey - 16, 208, 32, size: 20, bold: true, align: .center)
        } else {
            let tag = endMs >= 1000.0
                ? String(format: "SF%d — %.2f s", cv.sf, endMs / 1000.0)
                : String(format: "SF%d — %.0f ms", cv.sf, endMs)
            c.text(tag, lx + 4, ey - 15, 220, 30, size: 20, bold: false, align: .left)
        }
    }

    // Axis titles (no parentheses)
    c.text("Text Message Length in Bytes", px, py + ph + 62, pw, 32, size: 22, bold: true)
    c.rotatedText("LoRa Time-on-Air, Log Scale", cx: 40, cy: py + ph / 2, size: 22, bold: true)

    c.save("fig_lora_toa_plot.png")
}

// =========================================================================
// 24. fig_overhead_plot.png — B&W Protocol Overhead & Payload Efficiency Plot
// =========================================================================
func drawOverheadPlot() {
    let c = BWCanvas(width: 1500, height: 820)
    c.titleBar("PROTOCOL OVERHEAD RATIO AND PAYLOAD EFFICIENCY VS. PLAINTEXT SIZE",
               subtitle: "Fixed Per-Message Framing + HPKE + Inner Envelope Overhead = 104 Bytes (44 B Outer + 48 B HPKE + 12 B Inner)")

    let px: CGFloat = 150, py: CGFloat = 125, pw: CGFloat = 1250, ph: CGFloat = 550
    c.rect(px, py, pw, ph, fill: cWhite, stroke: cBlack, lineWidth: 2.0)

    func mapX(_ plain: Double) -> CGFloat { px + CGFloat(plain / 100.0) * pw }
    func mapY(_ pct: Double) -> CGFloat { py + ph - CGFloat(pct / 100.0) * ph }

    for p in stride(from: 0, through: 100, by: 10) {
        let gx = mapX(Double(p))
        if p > 0 && p < 100 { c.line(gx, py, gx, py + ph, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(gx, py + ph, gx, py + ph + 8, lineWidth: 1.8)
        c.text("\(p) B", gx - 24, py + ph + 14, 48, 22, size: 13)
    }
    for pct in stride(from: 0, through: 100, by: 20) {
        let gy = mapY(Double(pct))
        if pct > 0 && pct < 100 { c.line(px, gy, px + pw, gy, color: cBlack, lineWidth: 0.55, dash: [2, 6]) }
        c.line(px - 8, gy, px, gy, lineWidth: 1.8)
        c.text("\(pct)%", px - 64, gy - 11, 52, 22, size: 13, align: .right)
    }

    var ovPts: [(CGFloat, CGFloat)] = []
    var effPts: [(CGFloat, CGFloat)] = []
    for p in 1...100 {
        let total = Double(p + 104)
        let ov = 104.0 / total * 100.0
        let eff = Double(p) / total * 100.0
        ovPts.append((mapX(Double(p)), mapY(ov)))
        effPts.append((mapX(Double(p)), mapY(eff)))
    }
    c.polyline(ovPts, lineWidth: 3.0)
    c.polyline(effPts, lineWidth: 2.6, dash: [10, 6])

    for p in stride(from: 10, through: 100, by: 10) {
        let total = Double(p + 104)
        c.circle(mapX(Double(p)), mapY(104.0 / total * 100.0), 5.5, fill: cBlack)
        c.squareMarker(mapX(Double(p)), mapY(Double(p) / total * 100.0), 10, fill: cWhite)
    }

    // Highlight 100 B point (51.0% overhead, 49.0% efficiency)
    c.rect(mapX(56), mapY(90), 480, 108, fill: cWhite, stroke: cBlack, lineWidth: 1.6)
    c.line(mapX(58), mapY(85), mapX(64), mapY(85), lineWidth: 3.0)
    c.circle(mapX(61), mapY(85), 5, fill: cBlack)
    c.text("Protocol Overhead = 104 / (Plain + 104)", mapX(65), mapY(87.2), 360, 22, size: 13, bold: true, align: .left)
    c.line(mapX(58), mapY(78), mapX(64), mapY(78), lineWidth: 2.6, dash: [10, 6])
    c.squareMarker(mapX(61), mapY(78), 9, fill: cWhite)
    c.text("Payload Efficiency = Plain / (Plain + 104)", mapX(65), mapY(80.2), 360, 22, size: 13, align: .left)
    c.text("At 100 B Max Text: 51.0% Overhead  |  49.0% Useful Payload", mapX(58), mapY(73), 460, 22, size: 13, bold: true, align: .left)

    c.text("UTF-8 Plaintext Message Size (Bytes)", px, py + ph + 48, pw, 26, size: 16, bold: true)
    c.rotatedText("Percentage of Total Transmitted Packet (%)", cx: 48, cy: py + ph/2, size: 16, bold: true)

    c.save("fig_overhead_plot.png")
}

// =========================================================================
// 25. fig_link_budget_plot.png — B&W Received Power vs. Distance (866 MHz)
// =========================================================================
func drawLinkBudgetPlot() {
    let c = BWCanvas(width: 1500, height: 840)
    c.titleBar("THEORETICAL LINK BUDGET AND RECEIVED POWER VS. DISTANCE (866 MHz)",
               subtitle: "TX Power = +15 dBm, Antenna Gains = +2 dBi Each, SF8 Sensitivity Floor = -126 dBm (BW = 125 kHz)")

    let px: CGFloat = 155, py: CGFloat = 125, pw: CGFloat = 1250, ph: CGFloat = 560
    c.rect(px, py, pw, ph, fill: cWhite, stroke: cBlack, lineWidth: 2.0)

    // X: Distance 50 m to 5000 m (log scale)
    // Y: Received Power -140 dBm to -40 dBm
    let dMin = log10(50.0), dMax = log10(5000.0)
    func mapX(_ d: Double) -> CGFloat { px + CGFloat((log10(d) - dMin) / (dMax - dMin)) * pw }
    func mapY(_ dbm: Double) -> CGFloat { py + ph - CGFloat((dbm - (-140.0)) / 100.0) * ph }

    // Reference PL at d0 = 1 m at 866 MHz: 20*log10(1) + 20*log10(866) - 27.55 = 31.2 dB
    // Wait: FSPL(d_m, f_MHz) = 20*log10(d_m) + 20*log10(f_MHz) - 27.55
    // At d=1 m, f=866 MHz: 20*2.9375 - 27.55 = 58.75 - 27.55 = 31.20 dB.
    // Log-distance: PL(d) = PL(d0=10 m) + 10*n*log10(d/10) where PL(10 m) = 51.20 dB.
    // Rx Power = 15 + 2 + 2 - PL(d) = 19 - PL(d).
    func rxPower(d: Double, n: Double, shadow: Double) -> Double {
        let pl10 = 20.0 * log10(10.0) + 20.0 * log10(866.0) - 27.55 // 51.20 dB
        let pl = pl10 + 10.0 * n * log10(d / 10.0) + shadow
        return 19.0 - pl
    }

    let xTicks: [Double] = [50, 100, 200, 500, 1000, 2000, 5000]
    for xt in xTicks {
        let gx = mapX(xt)
        c.line(gx, py, gx, py + ph, color: cBlack, lineWidth: 0.55, dash: [2, 6])
        c.line(gx, py + ph, gx, py + ph + 8, lineWidth: 1.8)
        let lbl = xt >= 1000 ? String(format: "%.0f km", xt / 1000.0) : String(format: "%.0f m", xt)
        c.text(lbl, gx - 35, py + ph + 14, 70, 22, size: 13)
    }
    for yt in stride(from: -140, through: -40, by: 20) {
        let gy = mapY(Double(yt))
        c.line(px, gy, px + pw, gy, color: cBlack, lineWidth: 0.55, dash: [2, 6])
        c.line(px - 8, gy, px, gy, lineWidth: 1.8)
        c.text("\(yt) dBm", px - 92, gy - 11, 80, 22, size: 13, align: .right)
    }

    // SF8 Sensitivity Floor (-126 dBm) & 10 dB Fade Margin (-116 dBm)
    c.line(px, mapY(-126), px + pw, mapY(-126), lineWidth: 2.4, dash: [8, 4])
    c.text("SX1262 SF8 Sensitivity Limit (-126 dBm)", px + 18, mapY(-126) + 6, 380, 22, size: 13, bold: true, align: .left)
    c.line(px, mapY(-116), px + pw, mapY(-116), color: cDarkGray, lineWidth: 1.5, dash: [3, 4])
    c.text("10 dB Link Margin Target (-116 dBm)", px + 18, mapY(-116) - 24, 340, 22, size: 12, align: .left, color: cDarkGray)

    // 3 Environment Models
    let models: [(String, Double, Double, [CGFloat], CGFloat, Int)] = [
        ("Free-Space LOS (n = 2.0)",            2.0, 0.0,  [],         2.8, 0),
        ("Campus / Suburban NLOS (n = 2.8)",    2.8, 8.0,  [10, 6],    2.8, 1),
        ("Dense Urban / Indoor NLOS (n = 3.4)", 3.4, 12.0, [4, 4],     2.6, 2)
    ]
    for m in models {
        var pts: [(CGFloat, CGFloat)] = []
        for i in 0...100 {
            let d = pow(10.0, dMin + (dMax - dMin) * Double(i) / 100.0)
            let pwr = rxPower(d: d, n: m.1, shadow: m.2)
            if pwr >= -140.0 && pwr <= -40.0 {
                pts.append((mapX(d), mapY(pwr)))
            }
        }
        c.polyline(pts, lineWidth: m.4, dash: m.3)
        for d in xTicks {
            let pwr = rxPower(d: d, n: m.1, shadow: m.2)
            if pwr >= -140.0 && pwr <= -40.0 {
                switch m.5 {
                case 0: c.circle(mapX(d), mapY(pwr), 5.5, fill: cBlack)
                case 1: c.squareMarker(mapX(d), mapY(pwr), 10, fill: cWhite)
                default: c.triMarker(mapX(d), mapY(pwr), 11, fill: cBlack)
                }
            }
        }
    }

    // Legend box top-right
    c.rect(px + pw - 455, py + 24, 435, 118, fill: cWhite, stroke: cBlack, lineWidth: 1.6)
    c.line(px + pw - 438, py + 50, px + pw - 378, py + 50, lineWidth: 2.8)
    c.circle(px + pw - 408, py + 50, 5, fill: cBlack)
    c.text("Free-Space LOS (n = 2.0, 0 dB loss)", px + pw - 368, py + 38, 340, 22, size: 13, bold: true, align: .left)

    c.line(px + pw - 438, py + 84, px + pw - 378, py + 84, lineWidth: 2.8, dash: [10, 6])
    c.squareMarker(px + pw - 408, py + 84, 9, fill: cWhite)
    c.text("Campus / Suburban NLOS (n = 2.8, +8 dB)", px + pw - 368, py + 72, 340, 22, size: 13, align: .left)

    c.line(px + pw - 438, py + 118, px + pw - 378, py + 118, lineWidth: 2.6, dash: [4, 4])
    c.triMarker(px + pw - 408, py + 118, 10, fill: cBlack)
    c.text("Dense Urban NLOS (n = 3.4, +12 dB)", px + pw - 368, py + 106, 340, 22, size: 13, align: .left)

    c.text("Propagation Distance (Logarithmic Scale)", px, py + ph + 50, pw, 26, size: 16, bold: true)
    c.rotatedText("Estimated Received Signal Power (dBm)", cx: 46, cy: py + ph/2, size: 16, bold: true)

    c.save("fig_link_budget_plot.png")
}

// =========================================================================
// 26. fig_gantt_bw.png — Clean Pure B&W 9-Month Gantt Chart (Zero Top Title)
// =========================================================================
func drawGanttBW() {
    let c = BWCanvas(width: 1500, height: 700)

    let tx: CGFloat = 34, ty: CGFloat = 28
    let taskColW: CGFloat = 450
    let monthW: CGFloat = 109
    let rowH: CGFloat = 52
    let headerH: CGFloat = 52

    let tasks: [(String, Double, Double, Bool)] = [
        ("1. Literature Review & Proposal",             0.0, 2.0, true),
        ("2. RF Link & Protocol V2 Codec",              1.5, 3.0, true),
        ("3. Auth HPKE, SQLite & Pairing",              2.5, 4.2, true),
        ("4. LittleFS Durability & 5 h Retry",          3.5, 5.2, true),
        ("5. Dual-Layer ACKs & Locator Sync",           4.2, 5.8, true),
        ("6. OLED Status, Wi-Fi Nearby & Mobile UI",    4.8, 6.0, true),
        ("7. Mid-Term Report & Hardware Demo",          5.4, 6.2, true),
        ("8. One-Hop Hardware Relay Forwarding",        6.2, 7.4, false),
        ("9. Four-Node ETX Route Repair",               7.0, 8.1, false),
        ("10. Outdoor Field Tests & Final Report",      7.8, 9.0, false)
    ]

    let tableW = taskColW + monthW * 9
    let tableH = headerH + rowH * CGFloat(tasks.count)

    // Outer table frame
    c.rect(tx, ty, tableW, tableH, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.rect(tx, ty, tableW, headerH, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.text("Project Task", tx + 14, ty + 11, taskColW - 28, 30, size: 18, bold: true, align: .left)

    for m in 1...9 {
        let mx = tx + taskColW + CGFloat(m - 1) * monthW
        c.line(mx, ty, mx, ty + tableH, color: cBlack, lineWidth: 1.0)
        c.line(mx, ty, mx, ty + headerH, color: cBlack, lineWidth: 1.8)
        c.text("M\(m)", mx + 2, ty + 11, monthW - 4, 30, size: 18, bold: true)
    }
    c.line(tx + taskColW, ty, tx + taskColW, ty + tableH, color: cBlack, lineWidth: 2.4)

    for (idx, t) in tasks.enumerated() {
        let ry = ty + headerH + CGFloat(idx) * rowH
        c.line(tx, ry, tx + tableW, ry, color: cBlack, lineWidth: 1.0)
        c.text(t.0, tx + 14, ry + 11, taskColW - 24, 30, size: 16, bold: idx == 6, align: .left)

        let bx = tx + taskColW + CGFloat(t.1) * monthW + 3
        let bw = CGFloat(t.2 - t.1) * monthW - 6
        let by = ry + 12
        let bh = rowH - 24
        if t.3 {
            c.rect(bx, by, bw, bh, fill: cBlack, stroke: cBlack, lineWidth: 1.6)
        } else {
            c.hatchedRect(bx, by, bw, bh, spacing: 8, borderWidth: 2.0)
        }
    }

    // Vertical Mid-Term Defense marker at M6.2
    let mtX = tx + taskColW + 6.2 * monthW
    c.line(mtX, ty - 8, mtX, ty + tableH + 18, color: cBlack, lineWidth: 2.8, dash: [9, 6])
    c.rect(mtX - 102, ty + tableH + 22, 204, 42, fill: cWhite, stroke: cBlack, lineWidth: 1.8)
    c.text("Mid-Term Evaluation", mtX - 96, ty + tableH + 28, 192, 30, size: 16, bold: true)

    // Legend
    let ly = ty + tableH + 34
    c.rect(tx, ly, 42, 24, fill: cBlack, stroke: cBlack, lineWidth: 1.8)
    c.text("Completed Before Mid-Term", tx + 54, ly - 2, 310, 28, size: 17, bold: true, align: .left)
    c.hatchedRect(tx + 380, ly, 42, 24, spacing: 7, borderWidth: 2.0)
    c.text("Planned Remaining Tasks", tx + 434, ly - 2, 300, 28, size: 17, bold: true, align: .left)

    c.save("fig_gantt_bw.png")
}

// Run active part-2 B&W figures
drawFCMainLoop()
drawFCRxDispatch()
drawFCCadTx()
drawFCClientSync()
drawLoRaToAPlot()
drawGanttBW()
print("Part 2 complete: 6 B&W flowcharts & plots generated.")
