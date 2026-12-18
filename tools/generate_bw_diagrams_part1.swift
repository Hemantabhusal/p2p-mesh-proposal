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
        // Flip coordinate system so (0,0) is top-left
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)
        // Pure white background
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
        if let f = fill {
            ctx.setFillColor(f.cgColor)
            ctx.fill(r)
        }
        if let s = stroke {
            ctx.setStrokeColor(s.cgColor)
            ctx.setLineWidth(lineWidth)
            if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
            ctx.stroke(r)
        }
        ctx.restoreGState()
    }

    func hatchedRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                     spacing: CGFloat = 12, lineWidth: CGFloat = 0.85,
                     borderWidth: CGFloat = 2.0) {
        let r = CGRect(x: x, y: y, width: w, height: h)
        ctx.saveGState()
        ctx.setFillColor(cWhite.cgColor)
        ctx.fill(r)
        ctx.clip(to: r)
        ctx.setStrokeColor(cBlack.cgColor)
        ctx.setLineWidth(lineWidth)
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

    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
              fill: NSColor = cWhite, stroke: NSColor = cBlack, lineWidth: CGFloat = 2.0) {
        let r = CGRect(x: x, y: y, width: w, height: h)
        let path = CGPath(roundedRect: r, cornerWidth: h / 2, cornerHeight: h / 2, transform: nil)
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(stroke.cgColor)
        ctx.setLineWidth(lineWidth)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    func circle(_ cx: CGFloat, _ cy: CGFloat, _ radius: CGFloat,
                fill: NSColor = cWhite, stroke: NSColor = cBlack, lineWidth: CGFloat = 2.2) {
        let r = CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2)
        ctx.saveGState()
        ctx.setFillColor(fill.cgColor)
        ctx.fillEllipse(in: r)
        ctx.setStrokeColor(stroke.cgColor)
        ctx.setLineWidth(lineWidth)
        ctx.strokeEllipse(in: r)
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

    func drawArrowHead(tip: CGPoint, angle: CGFloat, size: CGFloat = 12, color: NSColor = cBlack) {
        let a1 = angle + CGFloat.pi * 0.84
        let a2 = angle - CGFloat.pi * 0.84
        let p1 = CGPoint(x: tip.x + cos(a1) * size, y: tip.y + sin(a1) * size)
        let p2 = CGPoint(x: tip.x + cos(a2) * size, y: tip.y + sin(a2) * size)
        ctx.saveGState()
        ctx.setFillColor(color.cgColor)
        ctx.move(to: tip)
        ctx.addLine(to: p1)
        ctx.addLine(to: p2)
        ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()
    }

    func arrow(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat,
               lineWidth: CGFloat = 2.0, dash: [CGFloat] = [], headSize: CGFloat = 12,
               bothEnds: Bool = false, color: NSColor = cBlack) {
        let angle = atan2(y2 - y1, x2 - x1)
        let shrinkEnd: CGFloat = headSize * 0.7
        let shrinkStart: CGFloat = bothEnds ? headSize * 0.7 : 0
        let sx = x1 + cos(angle) * shrinkStart
        let sy = y1 + sin(angle) * shrinkStart
        let ex = x2 - cos(angle) * shrinkEnd
        let ey = y2 - sin(angle) * shrinkEnd
        line(sx, sy, ex, ey, color: color, lineWidth: lineWidth, dash: dash)
        drawArrowHead(tip: CGPoint(x: x2, y: y2), angle: angle, size: headSize, color: color)
        if bothEnds {
            drawArrowHead(tip: CGPoint(x: x1, y: y1), angle: angle + CGFloat.pi, size: headSize, color: color)
        }
    }

    func polyArrow(_ pts: [(CGFloat, CGFloat)], lineWidth: CGFloat = 2.0, dash: [CGFloat] = [],
                   headSize: CGFloat = 12, color: NSColor = cBlack) {
        guard pts.count >= 2 else { return }
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(lineWidth)
        if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
        ctx.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
        for i in 1..<(pts.count - 1) {
            ctx.addLine(to: CGPoint(x: pts[i].0, y: pts[i].1))
        }
        let prev = pts[pts.count - 2]
        let last = pts[pts.count - 1]
        let angle = atan2(last.1 - prev.1, last.0 - prev.0)
        ctx.addLine(to: CGPoint(x: last.0 - cos(angle) * headSize * 0.65,
                                y: last.1 - sin(angle) * headSize * 0.65))
        ctx.strokePath()
        ctx.restoreGState()
        drawArrowHead(tip: CGPoint(x: last.0, y: last.1), angle: angle, size: headSize, color: color)
    }

    func curvedArrow(_ p0: CGPoint, _ p1: CGPoint, control: CGPoint,
                     lineWidth: CGFloat = 2.0, dash: [CGFloat] = [], headSize: CGFloat = 12) {
        ctx.saveGState()
        ctx.setStrokeColor(cBlack.cgColor)
        ctx.setLineWidth(lineWidth)
        if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
        ctx.move(to: p0)
        ctx.addQuadCurve(to: p1, control: control)
        ctx.strokePath()
        ctx.restoreGState()
        let angle = atan2(p1.y - control.y, p1.x - control.x)
        drawArrowHead(tip: p1, angle: angle, size: headSize)
    }

    func text(_ str: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
              size: CGFloat = 17, bold: Bool = false, mono: Bool = false,
              align: NSTextAlignment = .center, vCenter: Bool = true, color: NSColor = cBlack) {
        let fontName = mono ? (bold ? "Menlo-Bold" : "Menlo") : (bold ? "Helvetica-Bold" : "Helvetica")
        let font = NSFont(name: fontName, size: size) ?? NSFont.systemFont(ofSize: size)
        let para = NSMutableParagraphStyle()
        para.alignment = align
        para.lineBreakMode = .byWordWrapping
        para.lineSpacing = 3
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: para
        ]
        let nsStr = str as NSString
        let bounds = nsStr.boundingRect(with: CGSize(width: w, height: 10000),
                                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                                        attributes: attrs)
        var drawY = y
        if vCenter {
            drawY = y + max(0, (h - bounds.height) / 2.0)
        }
        // Temporarily unflip for NSString drawing inside flipped CGContext?
        // Wait: NSGraphicsContext is non-flipped while CGContext was manually flipped!
        // Draw via CGContext unflipping around the text box so text is upright!
        ctx.saveGState()
        let boxCenterY = drawY + bounds.height / 2.0
        ctx.translateBy(x: 0, y: boxCenterY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.translateBy(x: 0, y: -boxCenterY)
        // Wait - NSString.draw in non-flipped NSGraphicsContext uses bottom-left origin of the current CTM.
        // Instead, let's check: because we transformed CTM by (0, H) and scale (1, -1),
        // calling translate(0, y) + scale(1, -1) makes y increase UPWARD from drawY!
        // Let's compute directly: at local (x, -bounds.height), height = bounds.height.
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: x, y: drawY + bounds.height)
        ctx.scaleBy(x: 1, y: -1)
        nsStr.draw(in: CGRect(x: 0, y: 0, width: w, height: bounds.height + 4), withAttributes: attrs)
        ctx.restoreGState()
    }

    func titleBar(_ title: String, subtitle: String? = nil) {
        text(title, 30, 18, CGFloat(width - 60), 34, size: 22, bold: true, align: .center)
        if let sub = subtitle {
            text(sub, 30, 52, CGFloat(width - 60), 24, size: 15, bold: false, align: .center, color: cDarkGray)
            line(40, 82, CGFloat(width - 40), 82, color: cBlack, lineWidth: 1.5)
        } else {
            line(40, 58, CGFloat(width - 40), 58, color: cBlack, lineWidth: 1.5)
        }
    }

    func boxWithText(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ label: String,
                     size: CGFloat = 16, bold: Bool = false, mono: Bool = false,
                     fill: NSColor = cWhite, lineWidth: CGFloat = 2.0, dash: [CGFloat] = []) {
        rect(x, y, w, h, fill: fill, stroke: cBlack, lineWidth: lineWidth, dash: dash)
        text(label, x + 8, y + 4, w - 16, h - 8, size: size, bold: bold, mono: mono, align: .center)
    }

    func stepBadge(_ cx: CGFloat, _ cy: CGFloat, _ num: String) {
        circle(cx, cy, 16, fill: cBlack, stroke: cBlack, lineWidth: 1.5)
        text(num, cx - 16, cy - 12, 32, 24, size: 15, bold: true, align: .center, color: cWhite)
    }
}

// =========================================================================
// 1. fig_system_block.png — Concise, Large Pure B&W Four-Stage System Block Diagram
// =========================================================================
func drawSystemBlock() {
    let c = BWCanvas(width: 1280, height: 1200)

    // Draw all 3 outer dashed containers FIRST so connecting arrows render cleanly on top
    c.rect(40, 28,  1200, 260, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: [10, 7])
    c.text("STAGE 1: SENDER CLIENT (Trusted User Device)", 65, 44, 1150, 34, size: 22, bold: true, align: .center)

    c.rect(40, 398, 1200, 392, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: [10, 7])
    c.text("STAGE 2 & 3: LORA MESH NODES (Ciphertext-Only Transport)", 340, 414, 865, 34, size: 22, bold: true, align: .center)

    c.rect(40, 902, 1200, 264, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: [10, 7])
    c.text("STAGE 4: RECIPIENT CLIENT (Trusted User Device)", 310, 918, 690, 34, size: 22, bold: true, align: .center)

    // ---- STAGE 1 INNER BOXES ----
    c.boxWithText(75,  106, 330, 144, "1. Offline Pairing\nQR Card or\nWi-Fi Nearby SAS", size: 19, fill: cWhite, lineWidth: 2.2)
    c.boxWithText(475, 106, 330, 144, "2. Auth HPKE Seal\n12 B Envelope +\n40 B AAD Encrypt", size: 19, fill: cWhite, lineWidth: 2.2)
    c.boxWithText(875, 106, 330, 144, "3. Local Store & Send\nSQLite Chat DB +\nPOST /v1/send", size: 19, fill: cWhite, lineWidth: 2.2)
    c.arrow(405, 178, 475, 178, lineWidth: 2.4, headSize: 14)
    c.arrow(805, 178, 875, 178, lineWidth: 2.4, headSize: 14)

    // ---- STAGE 2 & 3 INNER BOXES ----
    c.boxWithText(75,  468, 325, 148, "Source Node (A)\nLittleFS Durable Queue\n5-Hour Retry Engine", size: 19, fill: cWhite, lineWidth: 2.2)
    c.boxWithText(462, 468, 325, 148, "Relay Node B / C\nBounded 1-Hop ETX\nPlanned Relay", size: 19, fill: cWhite, lineWidth: 2.2, dash: [8, 6])
    c.boxWithText(850, 468, 355, 148, "Destination Node (Z)\nInbound Mailbox (12)\nAuto CUSTODY_ACK", size: 19, fill: cWhite, lineWidth: 2.2)

    c.arrow(400, 518, 462, 518, lineWidth: 2.4, headSize: 13)
    c.arrow(787, 518, 850, 518, lineWidth: 2.4, headSize: 13)
    c.arrow(462, 566, 400, 566, lineWidth: 2.2, dash: [8, 6], headSize: 13)
    c.arrow(850, 566, 787, 566, lineWidth: 2.2, dash: [8, 6], headSize: 13)

    // Shared LoRa Physical Channel Bar (leaves clean right corridor x=1115..1205 for Node Z Wi-Fi links)
    c.boxWithText(75, 676, 1020, 86, "866.0 MHz SX1262 LoRa Radio Channel\nBW 125 kHz  |  SF8  |  CR 4/5  |  +15 dBm  |  3x CAD LBT", size: 19, bold: true, fill: cWhite, lineWidth: 2.4)
    c.arrow(238, 616, 238, 676, lineWidth: 2.2, headSize: 12, bothEnds: true)
    c.arrow(625, 616, 625, 676, lineWidth: 2.2, headSize: 12, bothEnds: true)
    c.arrow(985, 616, 985, 676, lineWidth: 2.2, headSize: 12, bothEnds: true)

    // ---- STAGE 4 INNER BOXES ----
    c.boxWithText(75,  974, 330, 152, "1. Pull & Deduplicate\nGET /v1/pull +\nSQLite Replay Guard", size: 19, fill: cWhite, lineWidth: 2.2)
    c.boxWithText(475, 974, 330, 152, "2. HPKE Open\nVerify 40 B AAD &\nDecrypt Plaintext", size: 19, fill: cWhite, lineWidth: 2.2)
    c.boxWithText(875, 974, 330, 152, "3. Save & Confirm\nStore Chat + Queue\nEncrypted DELIVERY_ACK", size: 19, fill: cWhite, lineWidth: 2.2)
    c.arrow(405, 1050, 475, 1050, lineWidth: 2.4, headSize: 14)
    c.arrow(805, 1050, 875, 1050, lineWidth: 2.4, headSize: 14)

    // ---- INTER-STAGE ARROWS DRAWN CLEANLY ON TOP ----
    // Stage 1 -> Stage 2: Submit
    c.polyArrow([(1000, 250), (1000, 326), (200, 326), (200, 468)], lineWidth: 2.4, headSize: 14)
    c.rect(455, 308, 360, 34, fill: cWhite, stroke: nil)
    c.text("Local Wi-Fi AP (HTTP v2 Submit)", 455, 308, 360, 34, size: 17, bold: true)

    // Stage 2 -> Stage 1: Outbox Poll & DELIVERY_ACK (dashed)
    c.polyArrow([(290, 468), (290, 366), (1095, 366), (1095, 250)], lineWidth: 2.2, dash: [9, 7], headSize: 14)
    c.rect(520, 348, 385, 32, fill: cWhite, stroke: nil)
    c.text("Poll Outbox & Confirmed DELIVERY_ACK", 520, 348, 385, 32, size: 16, bold: true)

    // Stage 3 -> Stage 4: Pull from Dest Node (Z) down clean right corridor -> Recipient Pull
    c.polyArrow([(1130, 616), (1130, 826), (240, 826), (240, 974)], lineWidth: 2.4, headSize: 14)
    c.rect(460, 808, 395, 34, fill: cWhite, stroke: nil)
    c.text("Local Wi-Fi AP (GET /v1/pull, 2 s Sync)", 460, 808, 395, 34, size: 17, bold: true)

    // Stage 4 -> Stage 3: Return Pull ACK & Encrypted DELIVERY_ACK up clean right corridor
    c.polyArrow([(1040, 974), (1040, 868), (1180, 868), (1180, 616)], lineWidth: 2.2, dash: [9, 7], headSize: 14)
    c.rect(650, 850, 370, 32, fill: cWhite, stroke: nil)
    c.text("POST /v1/pull/ack & DELIVERY_ACK", 650, 850, 370, 32, size: 16, bold: true, align: .right)

    c.save("fig_system_block.png")
}

// =========================================================================
// 2. fig_layered_arch.png — Overall System Architecture (matching p2p-mesh-proposal style, pure B&W)
// =========================================================================
func drawLayeredArch() {
    let c = BWCanvas(width: 1600, height: 1120)

    // 1. Left Box: User Interface
    c.rect(45, 78, 365, 425, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.text("User Interface", 55, 96, 345, 36, size: 25, bold: true)
    c.boxWithText(82, 165, 290, 110, "User Device\n(Desktop / Android / iOS)", size: 17, fill: cWhite, lineWidth: 2.0)
    c.arrow(227, 275, 227, 345, lineWidth: 2.2, headSize: 13)
    c.boxWithText(82, 345, 290, 122, "Go / Fyne GUI Client\nX25519 Keys, Auth HPKE\nSQLite, QR / Nearby SAS", size: 16, fill: cWhite, lineWidth: 2.0)

    // 2. Middle Box: Heltec Network Edge
    c.rect(520, 42, 425, 650, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.text("Heltec Network Edge", 530, 62, 405, 36, size: 25, bold: true)
    c.boxWithText(565, 132, 335, 122, "Wi-Fi Access Point\nMeshNode-<id> (192.168.4.1)\nBearer Auth (Max 3 Clients)", size: 16, fill: cWhite, lineWidth: 2.0)
    c.arrow(732, 254, 732, 330, lineWidth: 2.2, headSize: 13)
    c.boxWithText(565, 330, 335, 130, "Local Packet API v2\nPOST /v1/send, GET /v1/pull\n/v1/outbox, /v1/discovery", size: 16, fill: cWhite, lineWidth: 2.0)
    c.arrow(732, 460, 732, 535, lineWidth: 2.2, headSize: 13)
    c.boxWithText(565, 535, 335, 122, "Encrypted Inbound Mailbox\n12 Slots in LittleFS\nCUSTODY_ACK & Pull ACK", size: 16, fill: cWhite, lineWidth: 2.0)

    // Arrow User Interface -> Heltec Network Edge
    c.arrow(372, 402, 565, 402, lineWidth: 2.4, headSize: 14)
    c.rect(418, 366, 92, 28, fill: cWhite, stroke: nil)
    c.text("Wi-Fi", 418, 366, 92, 28, size: 16, bold: true)

    // 3. Top-Right Box: Heltec Smart Hub
    c.rect(1120, 42, 435, 650, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.text("Heltec Smart Hub", 1130, 62, 415, 36, size: 25, bold: true)
    c.boxWithText(1165, 132, 345, 122, "Packet Validation\n44 B V2 Header, TTL, Dedup\nNo Plaintext Access", size: 16, fill: cWhite, lineWidth: 2.0)
    c.arrow(1337, 254, 1337, 330, lineWidth: 2.2, headSize: 13)
    c.boxWithText(1165, 330, 345, 130, "Routing & Locator Engine\nDirect / 1-Hop ETX + 10% Margin\nRAM Locator Discovery", size: 16, fill: cWhite, lineWidth: 2.0)
    c.arrow(1337, 460, 1337, 535, lineWidth: 2.2, headSize: 13)
    c.boxWithText(1165, 535, 345, 122, "Durable TX Queue & OLED\n8 Slots LittleFS v2, 5 h Retry\n3-Page OLED + RSSI/SNR", size: 16, fill: cWhite, lineWidth: 2.0)

    // Arrow Heltec Network Edge -> Heltec Smart Hub
    c.arrow(900, 395, 1165, 395, lineWidth: 2.4, headSize: 14)
    c.rect(960, 358, 145, 28, fill: cWhite, stroke: nil)
    c.text("HTTP submit", 960, 358, 145, 28, size: 16, bold: true)

    // 4. Bottom-Right Box: Physical Transport Layer
    c.rect(1120, 745, 435, 335, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.text("Physical Transport\nLayer", 1130, 756, 415, 62, size: 23, bold: true)
    c.boxWithText(1170, 826, 335, 72, "LoRa Transceiver\nSX1262 (866.0 MHz, SF8, +15 dBm)", size: 15, fill: cWhite, lineWidth: 2.0)
    c.arrow(1337, 898, 1337, 922, lineWidth: 2.0, headSize: 11)
    c.boxWithText(1170, 922, 335, 66, "RF Frontend\nHardware CAD / LBT (3x Backoff)", size: 15, fill: cWhite, lineWidth: 2.0)
    c.arrow(1337, 988, 1337, 1010, lineWidth: 2.0, headSize: 11)
    c.boxWithText(1170, 1010, 335, 54, "LoRa Antenna (+2 dBi)", size: 17, bold: true, fill: cWhite, lineWidth: 2.2)

    // Arrow Smart Hub -> Physical Transport Layer (SPI bus)
    c.arrow(1337, 657, 1337, 745, lineWidth: 2.4, headSize: 14)
    c.rect(1348, 694, 95, 26, fill: cWhite, stroke: nil)
    c.text("SPI bus", 1348, 694, 95, 26, size: 16, bold: true, align: .left)

    // 5. Bottom-Center Box: Receiver Node
    c.rect(520, 785, 425, 220, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.text("Receiver Node", 530, 804, 405, 36, size: 24, bold: true)
    c.boxWithText(565, 862, 335, 114, "Inbound Mailbox + Client Pull\nHPKE Verify & Decrypt on Client\nReturn Encrypted DELIVERY_ACK", size: 16, fill: cWhite, lineWidth: 2.0)

    // LoRa RF link arrow: LoRa Antenna -> Receiver Node
    c.polyArrow([(1170, 1037), (1018, 1037), (1018, 912), (945, 912)], lineWidth: 2.4, headSize: 14)
    c.rect(868, 1014, 146, 48, fill: cWhite, stroke: nil)
    c.text("LoRa RF link\nair interface", 868, 1014, 146, 48, size: 15, bold: true, align: .right)

    // Dashed route repair curve: Receiver Node -> Routing & Locator Engine
    c.curvedArrow(CGPoint(x: 825, y: 785),
                  CGPoint(x: 1165, y: 418),
                  control: CGPoint(x: 1055, y: 660),
                  lineWidth: 2.2, dash: [10, 8], headSize: 14)
    c.rect(960, 682, 135, 30, fill: cWhite, stroke: nil)
    c.text("route repair", 960, 682, 135, 30, size: 16, bold: true)

    c.save("fig_layered_arch.png")
}

// =========================================================================
// 3. fig_hardware_arch.png — Simple, Large Pure B&W Heltec Node Hardware Block Diagram
// =========================================================================
func drawHardwareArch() {
    let c = BWCanvas(width: 1280, height: 970)

    // Helper for clean two-line centered box (Bold Title + Plain Subtitle)
    func simpleBox(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                   title: String, sub: String, lineWidth: CGFloat = 2.6) {
        c.rect(x, y, w, h, fill: cWhite, stroke: cBlack, lineWidth: lineWidth)
        let titleH: CGFloat = 34
        let subH: CGFloat = 30
        let gap: CGFloat = 6
        let startY = y + (h - (titleH + gap + subH)) / 2
        c.text(title, x + 10, startY, w - 20, titleH, size: 24, bold: true)
        c.text(sub, x + 10, startY + titleH + gap, w - 20, subH, size: 20, bold: false)
    }

    // Center: ESP32-S3 MCU (main block, thicker border)
    c.rect(465, 270, 350, 430, fill: cWhite, stroke: cBlack, lineWidth: 3.6)
    c.text("ESP32-S3 MCU", 480, 355, 320, 42, size: 29, bold: true)
    c.line(505, 420, 775, 420, lineWidth: 2.0)
    c.text("Main Controller\n\nWi-Fi & Flash\nMemory", 480, 445, 320, 175, size: 23, bold: false)

    // Top-Center: Wi-Fi Antenna
    simpleBox(475, 36, 330, 130, title: "Wi-Fi Antenna", sub: "2.4 GHz Local AP")
    c.arrow(640, 270, 640, 166, lineWidth: 2.6, headSize: 15, bothEnds: true)
    c.text("2.4 GHz", 656, 204, 120, 30, size: 20, bold: true, align: .left)

    // Bottom-Center: OLED Display
    simpleBox(475, 804, 330, 130, title: "OLED Display", sub: "Status Screen")
    c.arrow(640, 700, 640, 804, lineWidth: 2.6, headSize: 15)
    c.text("I2C", 656, 738, 90, 30, size: 20, bold: true, align: .left)

    // Left Column (3 evenly aligned boxes with straight horizontal arrows)
    simpleBox(40, 270, 300, 120, title: "Power Supply", sub: "USB 5V / Battery")
    c.arrow(340, 330, 465, 330, lineWidth: 2.6, headSize: 15)
    c.text("3.3 V", 345, 294, 115, 30, size: 20, bold: true)

    simpleBox(40, 425, 300, 120, title: "USB-C Port", sub: "Program & Logs")
    c.arrow(340, 485, 465, 485, lineWidth: 2.6, headSize: 15, bothEnds: true)
    c.text("UART", 345, 449, 115, 30, size: 20, bold: true)

    simpleBox(40, 580, 300, 120, title: "Push Buttons", sub: "PRG & Reset")
    c.arrow(340, 640, 465, 640, lineWidth: 2.6, headSize: 15)
    c.text("GPIO", 345, 604, 115, 30, size: 20, bold: true)

    // Right Column (LoRa Radio Chip + External LoRa Antenna)
    simpleBox(940, 270, 300, 165, title: "SX1262 Radio", sub: "866 MHz LoRa")
    c.arrow(815, 352, 940, 352, lineWidth: 2.6, headSize: 15, bothEnds: true)
    c.text("SPI", 820, 316, 115, 30, size: 20, bold: true)

    simpleBox(940, 565, 300, 135, title: "LoRa Antenna", sub: "External 866 MHz")
    c.arrow(1090, 435, 1090, 565, lineWidth: 2.6, headSize: 15, bothEnds: true)
    c.text("RF", 1106, 485, 80, 30, size: 20, bold: true, align: .left)

    c.save("fig_hardware_arch.png")
}

// =========================================================================
// 4. fig_protocol_packet_flow.png — Scaled, Large Pure B&W Packet Flow Sequence Diagram
// =========================================================================
func drawPacketFlow() {
    let c = BWCanvas(width: 1280, height: 1340)

    let xs: [CGFloat] = [140, 390, 640, 890, 1140]
    let labels = [
        "Client A\nSender",
        "Node A\nSource Hub",
        "Relay Node B\nPlanned Hop",
        "Node Z\nDest Hub",
        "Client Z\nRecipient"
    ]

    // Draw header boxes and dashed lifelines
    for i in 0..<5 {
        c.boxWithText(xs[i] - 108, 24, 216, 86, labels[i], size: 20, bold: true,
                      fill: cWhite, lineWidth: 2.5,
                      dash: (i == 2) ? [8, 6] : [])
        c.line(xs[i], 110, xs[i], 1312, color: cBlack, lineWidth: 1.8, dash: [7, 7])
    }

    func msg(_ fromIdx: Int, _ toIdx: Int, _ y: CGFloat, _ label: String, dash: [CGFloat] = []) {
        let x1 = xs[fromIdx]
        let x2 = xs[toIdx]
        c.arrow(x1, y, x2, y, lineWidth: 2.5, dash: dash, headSize: 14)
        let left = min(x1, x2) + 6
        let width = abs(x2 - x1) - 12
        let isTwoLine = label.contains("\n")
        let boxH: CGFloat = isTwoLine ? 46 : 26
        let topY = y - boxH - 6
        c.text(label, left, topY, width, boxH, size: 17, bold: true, align: .center)
    }

    func noteBox(_ idx: Int, _ y: CGFloat, _ label: String, h: CGFloat = 58) {
        c.boxWithText(xs[idx] - 114, y, 228, h, label, size: 17, bold: false, fill: cWhite, lineWidth: 2.0)
    }

    // Forward DATA path
    noteBox(0, 134, "HPKE Encrypt\n40 B AAD + Tag")
    msg(0, 1, 244, "1. POST /v1/send")
    noteBox(1, 268, "Save LittleFS\nRun 3x CAD")
    msg(1, 2, 396, "2. DATA Frame\nNextHop=B, TTL=2")
    msg(2, 1, 456, "3. CUSTODY_ACK", dash: [8, 6])
    noteBox(1, 478, "Stop Hop Retries", h: 46)

    msg(2, 3, 594, "4. DATA Frame\nRelayed, TTL=1")
    msg(3, 2, 654, "5. CUSTODY_ACK", dash: [8, 6])
    noteBox(3, 676, "Store Inbound\nMailbox Slot")

    msg(4, 3, 790, "6. GET /v1/pull")
    msg(3, 4, 846, "7. Ciphertext DATA", dash: [8, 6])
    noteBox(4, 868, "HPKE Decrypt\nSave SQLite")
    msg(4, 3, 994, "8. POST /v1/pull/ack\nQueue DELIVERY_ACK")

    // Reverse DELIVERY_ACK path
    msg(3, 2, 1072, "9. DELIVERY_ACK\n118 B Encrypted")
    msg(2, 1, 1148, "10. DELIVERY_ACK\nRelayed")
    msg(1, 0, 1222, "11. GET /v1/pull\nDecrypt ACK")
    msg(0, 1, 1296, "12. Confirm Delivery\n/v1/delivery/confirm", dash: [8, 6])

    c.save("fig_protocol_packet_flow.png")
}

// =========================================================================
// 5. fig_protocol_block.png — Concise, Scaled-Up Pure B&W 8-Step Operational Block Diagram
// =========================================================================
func drawProtocolBlock() {
    let c = BWCanvas(width: 1280, height: 1040)

    // Helper for clean numbered step card
    func stepCard(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                  num: String, role: String, body: String, dashed: Bool = false) {
        c.rect(x, y, w, h, fill: cWhite, stroke: cBlack, lineWidth: 2.6, dash: dashed ? [9, 6] : [])
        // Role header strip (pure white with solid black bottom divider)
        c.line(x, y + 66, x + w, y + 66, lineWidth: 2.0)
        c.text(role, x + 28, y + 16, w - 36, 36, size: 21, bold: true)
        c.text(body, x + 12, y + 84, w - 24, h - 98, size: 19, bold: false)
        // Step badge circle at top-left corner
        c.circle(x + 6, y + 6, 22, fill: cBlack, stroke: cBlack, lineWidth: 2.0)
        c.text(num, x - 16, y - 10, 44, 32, size: 20, bold: true, color: cWhite)
    }

    // Outer dashed bands
    c.rect(30, 26, 1220, 434, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: [10, 7])
    c.text("FORWARD DATA PATH — STEPS 1 TO 4", 50, 44, 1180, 34, size: 23, bold: true)

    c.rect(30, 576, 1220, 434, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: [10, 7])
    c.text("RECEPTION & DELIVERY ACK PATH — STEPS 5 TO 8", 50, 594, 1180, 34, size: 23, bold: true)

    let xs: [CGFloat] = [62, 362, 662, 962]
    let bw: CGFloat = 256
    let bh: CGFloat = 296
    let topY: CGFloat = 118
    let botY: CGFloat = 668

    // Top row: Steps 1 -> 4 (left to right)
    stepCard(xs[0], topY, bw, bh, num: "1", role: "Sender Client",
             body: "Pack 12 B Env\nHPKE Seal + AAD\nSubmit HTTP v2")
    stepCard(xs[1], topY, bw, bh, num: "2", role: "Source Node A",
             body: "Save to LittleFS\nReturn HTTP 202\nQueue Durable TX")
    stepCard(xs[2], topY, bw, bh, num: "3", role: "Source Node A",
             body: "ETX Route Lookup\nRun 3x CAD LBT\nLoRa TX & Retry")
    stepCard(xs[3], topY, bw, bh, num: "4", role: "Relay Node B",
             body: "Check Header Only\nSend CUSTODY_ACK\nForward NextHop", dashed: true)

    let midTopY = topY + bh / 2
    c.arrow(xs[0] + bw, midTopY, xs[1], midTopY, lineWidth: 2.8, headSize: 15)
    c.arrow(xs[1] + bw, midTopY, xs[2], midTopY, lineWidth: 2.8, headSize: 15)
    c.arrow(xs[2] + bw, midTopY, xs[3], midTopY, lineWidth: 2.8, headSize: 15)

    // Bottom row: Steps 5 -> 8 (right to left)
    stepCard(xs[3], botY, bw, bh, num: "5", role: "Dest Node Z",
             body: "Store in Mailbox\nSend CUSTODY_ACK\nHold for Client")
    stepCard(xs[2], botY, bw, bh, num: "6", role: "Client Z",
             body: "Poll /v1/pull\nHPKE Open & Check\nSave in SQLite")
    stepCard(xs[1], botY, bw, bh, num: "7", role: "Node Z & Relay",
             body: "Queue Encrypted\n26 B DELIVERY_ACK\nRelay Back to A", dashed: true)
    stepCard(xs[0], botY, bw, bh, num: "8", role: "Client A",
             body: "Pull & Open ACK\nMark Delivered\nConfirm on Node")

    let midBotY = botY + bh / 2
    c.arrow(xs[3], midBotY, xs[2] + bw, midBotY, lineWidth: 2.8, dash: [9, 6], headSize: 15)
    c.arrow(xs[2], midBotY, xs[1] + bw, midBotY, lineWidth: 2.8, dash: [9, 6], headSize: 15)
    c.arrow(xs[1], midBotY, xs[0] + bw, midBotY, lineWidth: 2.8, dash: [9, 6], headSize: 15)

    // Clean vertical connector 4 -> 5 drawn on top
    let rightCx = xs[3] + bw / 2
    c.arrow(rightCx, topY + bh, rightCx, botY, lineWidth: 2.8, headSize: 15)
    c.rect(rightCx - 165, 500, 150, 34, fill: cWhite, stroke: nil)
    c.text("LoRa DATA", rightCx - 165, 502, 150, 30, size: 19, bold: true, align: .right)

    c.save("fig_protocol_block.png")
}

// =========================================================================
// 6. fig_packet_anatomy.png — Simple, Large Pure B&W Packet Byte Layout (Zero Gray/Hatching)
// =========================================================================
func drawPacketAnatomy() {
    let c = BWCanvas(width: 1280, height: 1120)

    // Helper for clean 2-line field cell (no gray, no hatching)
    func fieldCell(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                   offset: String? = nil, title: String, bytes: String, dashed: Bool = false) {
        c.rect(x, y, w, h, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: dashed ? [9, 6] : [])
        if let off = offset {
            c.text(off, x + 4, y + 10, w - 8, 22, size: 16, bold: true, mono: true)
            c.text(title, x + 6, y + 40, w - 12, 38, size: 21, bold: true)
            c.text(bytes, x + 6, y + 86, w - 12, 26, size: 18, bold: false)
        } else {
            c.text(title, x + 6, y + 18, w - 12, 42, size: 20, bold: true)
            c.text(bytes, x + 6, y + 64, w - 12, 28, size: 18, bold: false)
        }
    }

    // ---- PART A: FULL 220-BYTE LORA PACKET BUDGET ----
    c.text("A. Maximum LoRa Packet Budget — 220 Bytes", 40, 26, 1200, 34, size: 24, bold: true, align: .left)
    let partA: [(CGFloat, String, String, Bool)] = [
        (230, "Outer Header", "44 B", false),
        (175, "HPKE Key", "32 B", false),
        (145, "Inner Hdr", "12 B", false),
        (385, "Encrypted Text Body", "1 to 100 B", false),
        (140, "Auth Tag", "16 B", false),
        (125, "Free", "16 B", true)
    ]
    var ax: CGFloat = 40
    for (w, title, sz, dashed) in partA {
        fieldCell(ax, 74, w, 108, title: title, bytes: sz, dashed: dashed)
        ax += w
    }
    // Bracket under 204-byte active DATA frame
    let dataEndX: CGFloat = 40 + 230 + 175 + 145 + 385 + 140
    c.line(40, 198, dataEndX, 198, lineWidth: 2.2)
    c.line(40, 190, 40, 206, lineWidth: 2.2)
    c.line(dataEndX, 190, dataEndX, 206, lineWidth: 2.2)
    c.text("Max DATA Frame = 204 Bytes", 40, 210, dataEndX - 40, 30, size: 20, bold: true)
    c.text("16 B Margin", dataEndX - 6, 210, 138, 30, size: 17, bold: false)

    // ---- PART B: FIXED 44-BYTE OUTER HEADER ----
    c.text("B. Fixed 44-Byte Outer Header", 40, 274, 1200, 34, size: 24, bold: true, align: .left)
    let row1: [(String, String, String, CGFloat, Bool)] = [
        ("[0]", "Version", "1 B", 165, false),
        ("[1]", "Type", "1 B", 155, false),
        ("[2]", "Flags", "1 B", 155, true),
        ("[3]", "TTL", "1 B", 145, true),
        ("[4..5]", "Source", "2 B", 190, false),
        ("[6..7]", "Dest", "2 B", 190, false),
        ("[8..9]", "NextHop", "2 B", 200, true)
    ]
    var rx: CGFloat = 40
    for (off, title, sz, w, dashed) in row1 {
        fieldCell(rx, 322, w, 124, offset: off, title: title, bytes: sz, dashed: dashed)
        rx += w
    }

    let row2: [(String, String, String, CGFloat)] = [
        ("[10..25]", "MessageID", "16 B", 340),
        ("[26..33]", "SenderHash", "8 B", 310),
        ("[34..41]", "RecipientHash", "8 B", 310),
        ("[42..43]", "PayloadLen", "2 B", 240)
    ]
    rx = 40
    for (off, title, sz, w) in row2 {
        fieldCell(rx, 466, w, 124, offset: off, title: title, bytes: sz, dashed: false)
        rx += w
    }

    // Pure black-and-white legend (solid vs dashed border)
    c.rect(40, 614, 34, 24, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.text("Fixed End-to-End Fields — 40 Bytes", 86, 612, 460, 28, size: 19, bold: true, align: .left)
    c.rect(580, 614, 34, 24, fill: cWhite, stroke: cBlack, lineWidth: 2.4, dash: [8, 5])
    c.text("Updated Per Hop — 4 Bytes: Flags, TTL, NextHop", 626, 612, 610, 28, size: 19, bold: true, align: .left)

    // ---- PART C: ENCRYPTED INNER ENVELOPES ----
    c.text("C. Encrypted Inner Envelopes", 40, 684, 1200, 34, size: 24, bold: true, align: .left)

    c.text("1. DATA Text Envelope — 12 B Header + Text", 40, 732, 1200, 30, size: 20, bold: true, align: .left)
    let dataEnv: [(String, String, CGFloat)] = [
        ("EnvVer", "1 B", 160),
        ("Content", "1 B", 160),
        ("CreatedAtMs", "8 B", 290),
        ("BodyLen", "2 B", 190),
        ("UTF-8 Text Message", "1 to 100 B", 400)
    ]
    rx = 40
    for (title, sz, w) in dataEnv {
        fieldCell(rx, 772, w, 108, title: title, bytes: sz)
        rx += w
    }

    c.text("2. DELIVERY_ACK Envelope — 26 B Fixed", 40, 914, 1200, 30, size: 20, bold: true, align: .left)
    let ackEnv: [(String, String, CGFloat)] = [
        ("EnvVer", "1 B", 180),
        ("Content", "1 B", 180),
        ("DeliveredAtMs", "8 B", 370),
        ("OriginalMessageID", "16 B", 470)
    ]
    rx = 40
    for (title, sz, w) in ackEnv {
        fieldCell(rx, 954, w, 108, title: title, bytes: sz)
        rx += w
    }

    c.save("fig_packet_anatomy.png")
}

// =========================================================================
// 7. fig_route_healthy.png — Stacked Vertically, Large Pure B&W Four-Node Topology + ETX Table
// =========================================================================
func drawRouteHealthy() {
    let c = BWCanvas(width: 1280, height: 1200)

    // ---- TOP PANEL: PHYSICAL TOPOLOGY GRAPH ----
    c.rect(36, 24, 1208, 668, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.text("Physical Topology and Link ETX Values", 56, 42, 1168, 36, size: 25, bold: true)

    let pA = CGPoint(x: 225, y: 360)
    let pB = CGPoint(x: 640, y: 175)
    let pC = CGPoint(x: 640, y: 545)
    let pZ = CGPoint(x: 1055, y: 360)

    // Active direct link (thick solid)
    c.line(pA.x + 68, pA.y, pZ.x - 68, pZ.y, lineWidth: 4.8)
    c.rect(505, 322, 270, 76, fill: cWhite, stroke: cBlack, lineWidth: 2.2)
    c.text("Direct Link\nETX = 1.25", 510, 328, 260, 64, size: 21, bold: true)

    // Relay B candidate links (dashed)
    c.line(pA.x + 56, pA.y - 34, pB.x - 60, pB.y + 28, lineWidth: 2.6, dash: [10, 7])
    c.text("ETX A-B = 1.10", 255, 194, 215, 30, size: 20, bold: true)

    c.line(pB.x + 60, pB.y + 28, pZ.x - 56, pZ.y - 34, lineWidth: 2.6, dash: [10, 7])
    c.text("ETX B-Z = 1.15", 810, 194, 215, 30, size: 20, bold: true)

    // Relay C candidate links (dashed)
    c.line(pA.x + 56, pA.y + 34, pC.x - 60, pC.y - 28, lineWidth: 2.6, dash: [10, 7])
    c.text("ETX A-C = 1.20", 255, 496, 215, 30, size: 20, bold: true)

    c.line(pC.x + 60, pC.y - 28, pZ.x - 56, pZ.y + 34, lineWidth: 2.6, dash: [10, 7])
    c.text("ETX C-Z = 1.30", 810, 496, 215, 30, size: 20, bold: true)

    // Large Node circles
    func drawNode(_ p: CGPoint, _ name: String, _ role: String, lw: CGFloat = 3.0) {
        c.circle(p.x, p.y, 68, fill: cWhite, stroke: cBlack, lineWidth: lw)
        c.text("\(name)\n\(role)", p.x - 62, p.y - 34, 124, 68, size: 21, bold: true)
    }
    drawNode(pA, "Node A", "Source", lw: 3.6)
    drawNode(pB, "Node B", "Relay 1", lw: 2.6)
    drawNode(pC, "Node C", "Relay 2", lw: 2.6)
    drawNode(pZ, "Node Z", "Dest", lw: 3.6)

    // Legend along bottom of top panel
    c.line(210, 650, 305, 650, lineWidth: 4.8)
    c.text("Selected Active Path", 320, 634, 270, 32, size: 20, bold: true, align: .left)
    c.line(640, 650, 735, 650, lineWidth: 2.6, dash: [10, 7])
    c.text("Candidate 1-Hop Backup Path", 750, 634, 340, 32, size: 20, bold: false, align: .left)

    // ---- BOTTOM PANEL: NODE A CANDIDATE PATH TABLE ----
    c.rect(36, 724, 1208, 452, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.text("Node A Candidate Path Evaluation Table", 56, 744, 1168, 36, size: 25, bold: true)

    let tx: CGFloat = 76
    let colW: [CGFloat] = [280, 210, 210, 210, 218]
    let headers = ["Candidate", "NextHop", "Hops", "Path ETX", "Status"]
    var cx = tx
    for i in 0..<5 {
        c.boxWithText(cx, 804, colW[i], 68, headers[i], size: 21, bold: true, fill: cWhite, lineWidth: 2.4)
        cx += colW[i]
    }

    let rows: [[String]] = [
        ["Direct A -> Z", "Node Z", "Direct", "1.25", "ACTIVE"],
        ["Via Relay B", "Node B", "1 Hop", "2.25", "Standby"],
        ["Via Relay C", "Node C", "1 Hop", "2.50", "Standby"]
    ]
    for (rIdx, row) in rows.enumerated() {
        cx = tx
        let ry = 872 + CGFloat(rIdx) * 72
        for i in 0..<5 {
            c.boxWithText(cx, ry, colW[i], 72, row[i], size: 21, bold: rIdx == 0,
                          fill: cWhite, lineWidth: 2.0)
            cx += colW[i]
        }
    }

    c.text("Minimum Path ETX Wins:  Direct = 1.25   |   Via B = 1.10 + 1.15 = 2.25   |   Via C = 1.20 + 1.30 = 2.50",
           56, 1114, 1168, 36, size: 19, bold: true)

    c.save("fig_route_healthy.png")
}

// =========================================================================
// 8. fig_route_repair_steps.png — Stacked Vertically, Large Pure B&W Route Repair Diagram
// =========================================================================
func drawRouteRepair() {
    let c = BWCanvas(width: 1280, height: 1240)

    func nodeCirc(_ p: CGPoint, _ t: String, lw: CGFloat = 3.0) {
        c.circle(p.x, p.y, 64, fill: cWhite, stroke: cBlack, lineWidth: lw)
        c.text(t, p.x - 58, p.y - 32, 116, 64, size: 21, bold: true)
    }

    // ---- TOP PANEL: STAGE 1 — RELAY B FAILURE DETECTED ----
    c.rect(36, 24, 1208, 578, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.line(36, 86, 1244, 86, lineWidth: 2.0)
    c.text("Stage 1: Relay B Failure and Timeout Detected", 56, 38, 1168, 36, size: 24, bold: true)

    let a1 = CGPoint(x: 220, y: 345)
    let b1 = CGPoint(x: 640, y: 175)
    let c1 = CGPoint(x: 640, y: 505)
    let z1 = CGPoint(x: 1060, y: 345)

    // Obstructed direct path
    c.line(a1.x + 64, a1.y, z1.x - 64, z1.y, lineWidth: 2.0, dash: [6, 8])
    c.boxWithText(485, 310, 310, 70, "Direct Link Blocked", size: 21, bold: true, fill: cWhite, lineWidth: 2.0)

    // Broken links through Relay B
    c.line(a1.x + 54, a1.y - 32, b1.x - 58, b1.y + 24, lineWidth: 2.6, dash: [9, 7])
    c.line(b1.x + 58, b1.y + 24, z1.x - 54, z1.y - 32, lineWidth: 2.6, dash: [9, 7])
    // Bold X behind/across Relay B
    c.line(b1.x - 78, b1.y - 72, b1.x + 78, b1.y + 72, lineWidth: 4.2)
    c.line(b1.x + 78, b1.y - 72, b1.x - 78, b1.y + 72, lineWidth: 4.2)
    c.text("CUSTODY_ACK Timeout\nLink B Stale", 180, 155, 290, 62, size: 20, bold: true)

    // Standby links through Relay C
    c.line(a1.x + 54, a1.y + 32, c1.x - 58, c1.y - 24, lineWidth: 2.4, dash: [9, 7])
    c.line(c1.x + 58, c1.y - 24, z1.x - 54, z1.y + 32, lineWidth: 2.4, dash: [9, 7])
    c.text("ETX = 1.20", 265, 456, 175, 30, size: 20, bold: true)
    c.text("ETX = 1.30", 840, 456, 175, 30, size: 20, bold: true)

    nodeCirc(a1, "Node A\nSource", lw: 3.4)
    nodeCirc(b1, "Node B\nDown", lw: 2.6)
    nodeCirc(c1, "Node C\nStandby", lw: 2.6)
    nodeCirc(z1, "Node Z\nDest", lw: 3.4)

    // ---- BOTTOM PANEL: STAGE 2 — ALTERNATE PATH VIA RELAY C ----
    c.rect(36, 636, 1208, 580, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.line(36, 698, 1244, 698, lineWidth: 2.0)
    c.text("Stage 2: Alternate One-Hop Path Active via Relay C", 56, 650, 1168, 36, size: 24, bold: true)

    let a2 = CGPoint(x: 220, y: 955)
    let b2 = CGPoint(x: 640, y: 785)
    let c2 = CGPoint(x: 640, y: 1115)
    let z2 = CGPoint(x: 1060, y: 955)

    // Inactive direct & B paths
    c.line(a2.x + 64, a2.y, z2.x - 64, z2.y, lineWidth: 1.8, dash: [5, 9])
    c.line(a2.x + 54, a2.y - 32, b2.x - 58, b2.y + 24, lineWidth: 1.8, dash: [5, 9])
    c.line(b2.x + 58, b2.y + 24, z2.x - 54, z2.y - 32, lineWidth: 1.8, dash: [5, 9])

    // Active switched route through Relay C (bold solid arrows)
    c.arrow(a2.x + 54, a2.y + 32, c2.x - 58, c2.y - 24, lineWidth: 4.8, headSize: 18)
    c.arrow(c2.x + 58, c2.y - 24, z2.x - 54, z2.y + 32, lineWidth: 4.8, headSize: 18)

    c.text("DATA NextHop=C\nETX = 1.20", 185, 1068, 245, 60, size: 20, bold: true)
    c.text("DATA Relayed\nETX = 1.30", 850, 1068, 245, 60, size: 20, bold: true)

    nodeCirc(a2, "Node A\nSource", lw: 3.4)
    nodeCirc(b2, "Node B\nDown", lw: 2.4)
    nodeCirc(c2, "Node C\nActive", lw: 3.8)
    nodeCirc(z2, "Node Z\nDest", lw: 3.4)

    c.save("fig_route_repair_steps.png")
}

// =========================================================================
// 9. fig_state_transition.png — Concise, Scaled-Up Pure B&W State Transition Diagram (Zero Parens)
// =========================================================================
func drawStateTransition() {
    let c = BWCanvas(width: 1280, height: 840)

    let r: CGFloat = 68

    let pSub  = CGPoint(x: 170,  y: 270)
    let pQue  = CGPoint(x: 416,  y: 270)
    let pTx   = CGPoint(x: 662,  y: 270)
    let pWait = CGPoint(x: 908,  y: 270)
    let pDel  = CGPoint(x: 1156, y: 270)
    let pFail = CGPoint(x: 170,  y: 710)
    let pExp  = CGPoint(x: 908,  y: 710)

    func stateNode(_ p: CGPoint, _ label: String, terminal: Bool = false) {
        c.circle(p.x, p.y, r, fill: cWhite, stroke: cBlack, lineWidth: 3.0)
        if terminal {
            c.circle(p.x, p.y, r - 9, fill: cWhite, stroke: cBlack, lineWidth: 2.0)
        }
        c.text(label, p.x - r + 8, p.y - 32, (r - 8) * 2, 64, size: 20, bold: true)
    }

    // Start dot & arrow
    c.circle(38, 270, 14, fill: cBlack, stroke: cBlack)
    c.arrow(52, 270, pSub.x - r, 270, lineWidth: 2.8, headSize: 14)
    c.text("Send", 20, 218, 72, 28, size: 19, bold: true)

    // Horizontal forward transitions
    c.arrow(pSub.x + r, 270, pQue.x - r, 270, lineWidth: 2.8, headSize: 14)
    c.text("HTTP 202", 240, 224, 108, 28, size: 19, bold: true)

    c.arrow(pQue.x + r, 270, pTx.x - r, 270, lineWidth: 2.8, headSize: 14)
    c.text("LoRa TX", 486, 224, 108, 28, size: 19, bold: true)

    c.arrow(pTx.x + r, 270, pWait.x - r, 270, lineWidth: 2.8, headSize: 14)
    c.text("CUSTODY\nACK", 730, 198, 110, 54, size: 18, bold: true)

    c.arrow(pWait.x + r, 270, pDel.x - r, 270, lineWidth: 2.8, headSize: 14)
    c.text("DELIVERY\nACK", 976, 198, 112, 54, size: 18, bold: true)

    // Direct TX -> Delivered arc
    c.curvedArrow(CGPoint(x: pTx.x + 18, y: pTx.y - r + 2),
                  CGPoint(x: pDel.x - 18, y: pDel.y - r + 2),
                  control: CGPoint(x: 908, y: 40), lineWidth: 2.4, dash: [9, 7], headSize: 14)
    c.text("Direct DELIVERY_ACK", 755, 76, 306, 30, size: 20, bold: true)

    // Submitting -> Failed (vertical right side) & Failed -> Submitting (curved left side)
    c.arrow(pSub.x + 22, pSub.y + r - 4, pFail.x + 22, pFail.y - r + 4, lineWidth: 2.6, headSize: 14)
    c.text("Offline or\nQueue Full", pSub.x + 36, 462, 130, 56, size: 19, bold: true, align: .left)

    c.curvedArrow(CGPoint(x: pFail.x - 36, y: pFail.y - r + 10),
                  CGPoint(x: pSub.x - 36, y: pSub.y + r - 10),
                  control: CGPoint(x: 68, y: 490), lineWidth: 2.4, dash: [9, 7], headSize: 14)
    c.text("Resend", 12, 474, 96, 30, size: 19, bold: true)

    // Self-loop on Sending
    c.curvedArrow(CGPoint(x: pTx.x - 32, y: pTx.y + r - 4),
                  CGPoint(x: pTx.x + 32, y: pTx.y + r - 4),
                  control: CGPoint(x: pTx.x, y: pTx.y + r + 115), lineWidth: 2.6, headSize: 14)
    c.text("No Hop ACK\nRetry Loop", pTx.x - 105, pTx.y + r + 70, 210, 56, size: 19, bold: true)

    // Waiting ACK -> Expired (straight vertical)
    c.arrow(pWait.x, pWait.y + r, pExp.x, pExp.y - r, lineWidth: 2.6, headSize: 14)
    c.text("Timeout", pWait.x + 14, 474, 115, 30, size: 19, bold: true, align: .left)

    // Sending -> Expired (clean angled path)
    c.polyArrow([(pTx.x + 48, pTx.y + 48), (748, 560), (pExp.x - 54, pExp.y - 42)], lineWidth: 2.6, headSize: 14)
    c.text("5 h Limit", 618, 566, 130, 30, size: 19, bold: true)

    // Expired -> Delivered (late ACK recovery)
    c.curvedArrow(CGPoint(x: pExp.x + r, y: pExp.y),
                  CGPoint(x: pDel.x, y: pDel.y + r),
                  control: CGPoint(x: 1156, y: 690), lineWidth: 2.6, dash: [9, 7], headSize: 14)
    c.text("Late\nDELIVERY_ACK", 1072, 628, 195, 58, size: 19, bold: true)

    // Draw state circles on top
    stateNode(pSub,  "Submitting")
    stateNode(pQue,  "Queued")
    stateNode(pTx,   "Sending")
    stateNode(pWait, "Waiting\nACK")
    stateNode(pDel,  "Delivered", terminal: true)
    stateNode(pFail, "Failed", terminal: true)
    stateNode(pExp,  "Expired", terminal: true)

    c.save("fig_state_transition.png")
}

// =========================================================================
// 10. fig_hpke_block.png — Vertical Full-Page Pure B&W HPKE Pipeline (System Architecture Style)
// =========================================================================
func drawHPKEBlock() {
    let c = BWCanvas(width: 1280, height: 1580)

    // Helper matching System Architecture clean inner box style
    func innerBox(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                  title: String, body: String, dashed: Bool = false, lw: CGFloat = 2.4) {
        c.rect(x, y, w, h, fill: cWhite, stroke: cBlack, lineWidth: lw, dash: dashed ? [9, 6] : [])
        c.text(title, x + 14, y + 22, w - 28, 36, size: 23, bold: true)
        c.text(body, x + 14, y + 66, w - 28, h - 82, size: 20, bold: false)
    }

    // ---- LEFT OUTER BOX: SENDER ENCRYPTION (Client A) ----
    let lx: CGFloat = 30
    let bwOuter: CGFloat = 535
    c.rect(lx, 26, bwOuter, 1528, fill: cWhite, stroke: cBlack, lineWidth: 3.0)
    c.text("Sender Encryption", lx + 12, 50, bwOuter - 24, 42, size: 28, bold: true)
    c.text("Client A — Trusted Device", lx + 12, 94, bwOuter - 24, 30, size: 20, bold: false)

    let lix: CGFloat = lx + 42
    let iw: CGFloat = bwOuter - 84
    let ih: CGFloat = 196
    let lcx: CGFloat = lix + iw / 2
    let ys: [CGFloat] = [152, 434, 716, 998, 1280]

    innerBox(lix, ys[0], iw, ih, title: "Plaintext & Keys",
             body: "Inner Envelope + 40 B AAD\nSender PrivKey & Peer PubKey")
    c.arrow(lcx, ys[0] + ih, lcx, ys[1], lineWidth: 2.8, headSize: 15)

    innerBox(lix, ys[1], iw, ih, title: "1. X25519 Key Exchange",
             body: "Ephemeral + Static DH\nOutput 32 B enc + Secret")
    c.arrow(lcx, ys[1] + ih, lcx, ys[2], lineWidth: 2.8, headSize: 15)

    innerBox(lix, ys[2], iw, ih, title: "2. HKDF-SHA256",
             body: "Bind 49 B Domain Info\nDerive AEAD Key & Nonce")
    c.arrow(lcx, ys[2] + ih, lcx, ys[3], lineWidth: 2.8, headSize: 15)

    innerBox(lix, ys[3], iw, ih, title: "3. ChaCha20-Poly1305",
             body: "Encrypt Plaintext\nSign 40 B AAD + 16 B Tag")
    c.arrow(lcx, ys[3] + ih, lcx, ys[4], lineWidth: 2.8, headSize: 15)

    innerBox(lix, ys[4], iw, ih, title: "Sealed Wire Payload",
             body: "32 B enc || Ciphertext || Tag\n48 B Crypto Overhead", lw: 3.0)

    // ---- RIGHT OUTER BOX: RECIPIENT DECRYPTION (Client Z) ----
    let rx: CGFloat = 715
    c.rect(rx, 26, bwOuter, 1528, fill: cWhite, stroke: cBlack, lineWidth: 3.0)
    c.text("Recipient Decryption", rx + 12, 50, bwOuter - 24, 42, size: 28, bold: true)
    c.text("Client Z — Trusted Device", rx + 12, 94, bwOuter - 24, 30, size: 20, bold: false)

    let rix: CGFloat = rx + 42
    let rcx: CGFloat = rix + iw / 2

    innerBox(rix, ys[0], iw, ih, title: "Received Packet",
             body: "44 B Header + Payload\nSQLite Replay Guard Check")
    c.arrow(rcx, ys[0] + ih, rcx, ys[1], lineWidth: 2.8, headSize: 15)

    innerBox(rix, ys[1], iw, ih, title: "1. X25519 Decap",
             body: "Read 32 B enc & Peer PubKey\nRecover Shared Secret")
    c.arrow(rcx, ys[1] + ih, rcx, ys[2], lineWidth: 2.8, headSize: 15)

    innerBox(rix, ys[2], iw, ih, title: "2. HKDF-SHA256",
             body: "Rebuild 49 B Domain Info\nDerive Same Key & Nonce")
    c.arrow(rcx, ys[2] + ih, rcx, ys[3], lineWidth: 2.8, headSize: 15)

    innerBox(rix, ys[3], iw, ih, title: "3. Poly1305 Verify",
             body: "Verify 16 B Tag & 40 B AAD\nDecrypt Plaintext")

    // Split output at bottom of Recipient column: PASS vs FAIL
    let halfW: CGFloat = (iw - 24) / 2
    let passX: CGFloat = rix
    let failX: CGFloat = rix + halfW + 24
    let passCx: CGFloat = passX + halfW / 2
    let failCx: CGFloat = failX + halfW / 2

    c.polyArrow([(rcx - 45, ys[3] + ih), (rcx - 45, ys[3] + ih + 38), (passCx, ys[3] + ih + 38), (passCx, ys[4])],
                lineWidth: 2.8, headSize: 15)
    c.polyArrow([(rcx + 45, ys[3] + ih), (rcx + 45, ys[3] + ih + 38), (failCx, ys[3] + ih + 38), (failCx, ys[4])],
                lineWidth: 2.6, dash: [9, 6], headSize: 15)

    innerBox(passX, ys[4], halfW, ih, title: "PASS", body: "Authentic Text\nSave in SQLite", lw: 3.0)
    innerBox(failX, ys[4], halfW, ih, title: "FAIL", body: "Tampered or\nForged: Drop", dashed: true, lw: 2.4)

    // ---- CENTER CORRIDOR: CIPHERTEXT TRANSPORT OVER LORA MESH ----
    let midX: CGFloat = 640
    c.polyArrow([(lix + iw, ys[4] + ih / 2), (midX, ys[4] + ih / 2), (midX, ys[0] + ih / 2), (rix, ys[0] + ih / 2)],
                lineWidth: 3.0, headSize: 16)
    c.rect(midX - 66, 730, 132, 136, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.text("LoRa\nMesh\nCiphertext", midX - 62, 742, 124, 112, size: 20, bold: true)

    c.save("fig_hpke_block.png")
}

// =========================================================================
// 11. fig_spi_oled_wiring.png — Large Pure B&W Pin Interfacing Diagram (Zero Top Title)
// =========================================================================
func drawSpiOledWiring() {
    let c = BWCanvas(width: 1280, height: 1060)

    // Center ESP32-S3FN8 IC block
    c.rect(455, 28, 370, 1004, fill: cWhite, stroke: cBlack, lineWidth: 3.4)
    c.text("ESP32-S3FN8", 470, 48, 340, 38, size: 26, bold: true)
    c.text("Heltec V3 MCU", 470, 88, 340, 30, size: 20, bold: false)
    c.line(485, 130, 795, 130, lineWidth: 2.2)

    // ---- LEFT TOP: SSD1306 OLED ----
    c.rect(28, 28, 295, 390, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.line(28, 92, 323, 92, lineWidth: 2.0)
    c.text("SSD1306 OLED", 38, 44, 275, 34, size: 22, bold: true)

    let leftOled: [(CGFloat, String, String, Bool)] = [
        (158, "SDA",  "GPIO17", true),
        (232, "SCL",  "GPIO18", false),
        (306, "RST",  "GPIO21", false),
        (378, "Vext", "GPIO36", false)
    ]
    for (y, lpin, rpin, bidir) in leftOled {
        c.text(lpin, 44, y - 16, 260, 32, size: 21, bold: true, align: .right)
        c.text(rpin, 476, y - 16, 150, 32, size: 20, bold: true, mono: true, align: .left)
        c.arrow(455, y, 323, y, lineWidth: 2.6, headSize: 14, bothEnds: bidir)
    }

    // ---- LEFT MIDDLE: PRG USER BUTTON ----
    c.rect(28, 466, 295, 168, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.line(28, 530, 323, 530, lineWidth: 2.0)
    c.text("PRG Button", 38, 482, 275, 34, size: 22, bold: true)
    c.text("Active LOW", 44, 566, 260, 32, size: 21, bold: true, align: .right)
    c.text("GPIO0", 476, 566, 150, 32, size: 20, bold: true, mono: true, align: .left)
    c.arrow(323, 582, 455, 582, lineWidth: 2.6, headSize: 14)

    // ---- LEFT BOTTOM: CP2102 USB-UART ----
    c.rect(28, 686, 295, 250, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.line(28, 750, 323, 750, lineWidth: 2.0)
    c.text("CP2102 UART", 38, 702, 275, 34, size: 22, bold: true)
    c.text("RXD", 44, 792, 260, 32, size: 21, bold: true, align: .right)
    c.text("TXD", 44, 868, 260, 32, size: 21, bold: true, align: .right)
    c.text("GPIO43", 476, 792, 150, 32, size: 20, bold: true, mono: true, align: .left)
    c.text("GPIO44", 476, 868, 150, 32, size: 20, bold: true, mono: true, align: .left)
    c.arrow(455, 808, 323, 808, lineWidth: 2.6, headSize: 14)
    c.arrow(323, 884, 455, 884, lineWidth: 2.6, headSize: 14)

    // ---- RIGHT TOP: SX1262 LORA IC ----
    c.rect(957, 28, 295, 766, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.line(957, 92, 1252, 92, lineWidth: 2.0)
    c.text("SX1262 LoRa IC", 967, 44, 275, 34, size: 22, bold: true)

    let sxPins: [(CGFloat, String, String, Bool)] = [
        (160, "GPIO8",  "NSS",        true),
        (254, "GPIO9",  "SCK",        true),
        (348, "GPIO10", "MOSI",       true),
        (442, "GPIO11", "MISO",       false),
        (536, "GPIO12", "NRST",       true),
        (630, "GPIO13", "BUSY",       false),
        (724, "GPIO14", "DIO1 / IRQ", false)
    ]
    for (y, mcuPin, sxPin, mcuToSx) in sxPins {
        c.text(mcuPin, 654, y - 16, 150, 32, size: 20, bold: true, mono: true, align: .right)
        c.text(sxPin, 976, y - 16, 260, 32, size: 21, bold: true, align: .left)
        if mcuToSx {
            c.arrow(825, y, 957, y, lineWidth: 2.6, headSize: 14)
        } else {
            c.arrow(957, y, 825, y, lineWidth: 2.6, headSize: 14)
        }
    }

    // ---- RIGHT BOTTOM: EXTERNAL ANTENNA ----
    c.rect(957, 878, 295, 154, fill: cWhite, stroke: cBlack, lineWidth: 2.6)
    c.text("866 MHz Antenna", 967, 906, 275, 34, size: 22, bold: true)
    c.text("IPEX / SMA Connector", 967, 954, 275, 30, size: 19, bold: false)
    c.arrow(1104, 794, 1104, 878, lineWidth: 2.8, headSize: 14, bothEnds: true)
    c.text("RF", 1122, 820, 60, 30, size: 20, bold: true, align: .left)

    c.save("fig_spi_oled_wiring.png")
}

// =========================================================================
// 12. fig_littlefs_binary_map.png — Clean, Large Pure B&W LittleFS Snapshot Layout (Zero Top Title)
// =========================================================================
func drawLittleFSMap() {
    let c = BWCanvas(width: 1280, height: 780)

    // Part A: Binary File Format
    c.text("A. Binary File Format — /mesh-state.bin, Version 2", 40, 26, 1200, 34, size: 23, bold: true, align: .left)

    let fields: [(String, String, CGFloat)] = [
        ("Magic\n\"MSH3\"", "4 B", 125),
        ("Ver\n2", "2 B", 95),
        ("Out\nCnt", "2 B", 95),
        ("In\nCnt", "2 B", 95),
        ("Outbound Queue Slots\nUp to 8 Slots", "8 x 264 B", 340),
        ("Inbound Mailbox Slots\nUp to 12 Slots", "12 x 244 B", 330),
        ("IEEE\nCRC-32", "4 B", 120)
    ]
    var x: CGFloat = 40
    for (lbl, sz, w) in fields {
        c.rect(x, 76, w, 142, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
        c.text(lbl, x + 6, 86, w - 12, 82, size: 19, bold: true)
        c.text(sz, x + 6, 174, w - 12, 32, size: 17, mono: true)
        x += w
    }
    c.text("Max Snapshot = 4,620 Bytes   |   CRC-32 Polynomial: 0xEDB88320   |   NVS Anti-Format Protected",
           40, 236, 1200, 30, size: 18, bold: true)

    // Part B: Atomic Write-Temp-Rename Sequence
    c.text("B. Atomic Write-Temp-Rename Commit Sequence", 40, 312, 1200, 34, size: 23, bold: true, align: .left)

    let steps: [(CGFloat, String, String)] = [
        (40,  "1. Mutate RAM", "Save RAM copy\nUpdate queues"),
        (288, "2. Serialize",  "Pack v2 bytes\nAppend CRC-32"),
        (536, "3. Write Temp", "Write .tmp file\nFlush & close"),
        (784, "4. Rename",     "Atomic swap to\n/mesh-state.bin"),
        (1032,"5. Confirm",    "Done on OK\nRollback on fail")
    ]
    for (i, st) in steps.enumerated() {
        c.rect(st.0, 366, 208, 178, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
        c.line(st.0, 422, st.0 + 208, 422, lineWidth: 2.0)
        c.text(st.1, st.0 + 6, 378, 196, 34, size: 19, bold: true)
        c.text(st.2, st.0 + 8, 438, 192, 92, size: 18, bold: false)
        if i < 4 {
            c.arrow(st.0 + 208, 455, st.0 + 248, 455, lineWidth: 2.6, headSize: 13)
        }
    }

    // Concise Boot Recovery Box
    c.rect(40, 594, 1200, 152, fill: cWhite, stroke: cBlack, lineWidth: 2.4)
    c.line(40, 646, 1240, 646, lineWidth: 2.0)
    c.text("Boot Recovery & NVS Anti-Format Guard", 56, 606, 1168, 32, size: 20, bold: true, align: .left)
    c.text("First Boot: Format LittleFS once and set NVS initialized = true.\nNext Boots: Mount without auto-format; ignore stale .tmp and verify CRC-32 on /mesh-state.bin.",
           56, 658, 1168, 76, size: 18, align: .left)

    c.save("fig_littlefs_binary_map.png")
}

// =========================================================================
// 13. fig_go_package_arch.png — Clean, Standalone Pure B&W Go Client Package Architecture
// =========================================================================
func drawGoPackageArch() {
    let c = BWCanvas(width: 1280, height: 920)

    func pkgBox(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
                title: String, sub: String, lw: CGFloat = 2.6) {
        c.rect(x, y, w, h, fill: cWhite, stroke: cBlack, lineWidth: lw)
        let th: CGFloat = 34
        let sh: CGFloat = 30
        let gap: CGFloat = 8
        let sy = y + (h - (th + gap + sh)) / 2
        c.text(title, x + 14, sy, w - 28, th, size: 23, bold: true, mono: true)
        c.text(sub, x + 14, sy + th + gap, w - 28, sh, size: 20, bold: false)
    }

    // Outer container
    c.rect(30, 26, 1220, 868, fill: cWhite, stroke: cBlack, lineWidth: 3.0)

    // Row 1: Entry point & GUI
    pkgBox(80, 64, 1120, 122, title: "cmd/mesh-gui  &  internal/ui",
           sub: "Fyne Cross-Platform GUI for Desktop, Android, and iOS", lw: 3.0)

    let lx: CGFloat = 80
    let rx: CGFloat = 680
    let pw: CGFloat = 520
    let ph: CGFloat = 132
    let lcx: CGFloat = lx + pw / 2
    let rcx: CGFloat = rx + pw / 2

    // Row 2
    pkgBox(lx, 246, pw, ph, title: "internal/client",
           sub: "HTTP API v2 Client & 2 s Sync Loop")
    pkgBox(rx, 246, pw, ph, title: "internal/discovery",
           sub: "Wi-Fi Nearby SAS & 3-Tier Locator")

    // Row 3
    pkgBox(lx, 438, pw, ph, title: "internal/security",
           sub: "X25519 Identity Keys & Auth HPKE")
    pkgBox(rx, 438, pw, ph, title: "internal/message",
           sub: "12 B Text & 26 B ACK Envelopes")

    // Row 4
    pkgBox(lx, 630, pw, ph, title: "internal/storage",
           sub: "Pure-Go SQLite DB & Replay Guard")
    pkgBox(rx, 630, pw, ph, title: "internal/protocol",
           sub: "44 B V2 Header & 40 B AAD Codec")

    // Bottom bar: Platform adapters
    c.rect(80, 804, 1120, 58, fill: cWhite, stroke: cBlack, lineWidth: 2.2, dash: [9, 6])
    c.text("Platform Adapters: Desktop, Android mDNS Proxy & iOS Bonjour Info.plist",
           94, 816, 1092, 34, size: 19, bold: true)

    // Vertical & horizontal arrows
    c.arrow(lcx, 186, lcx, 246, lineWidth: 2.6, headSize: 14)
    c.arrow(rcx, 186, rcx, 246, lineWidth: 2.6, headSize: 14)

    c.arrow(lcx, 378, lcx, 438, lineWidth: 2.6, headSize: 14)
    c.arrow(rcx, 378, rcx, 438, lineWidth: 2.6, headSize: 14)

    c.arrow(lcx, 570, lcx, 630, lineWidth: 2.6, headSize: 14)
    c.arrow(rcx, 570, rcx, 630, lineWidth: 2.6, headSize: 14)

    c.arrow(lx + pw, 312, rx, 312, lineWidth: 2.6, headSize: 14, bothEnds: true)
    c.arrow(lx + pw, 504, rx, 504, lineWidth: 2.6, headSize: 14, bothEnds: true)
    c.arrow(lx + pw, 696, rx, 696, lineWidth: 2.6, headSize: 14, bothEnds: true)

    c.save("fig_go_package_arch.png")
}

// Run all 13 part-1 B&W diagrams
drawSystemBlock()
drawLayeredArch()
drawHardwareArch()
drawPacketFlow()
drawProtocolBlock()
drawPacketAnatomy()
drawRouteHealthy()
drawRouteRepair()
drawStateTransition()
drawHPKEBlock()
drawSpiOledWiring()
drawLittleFSMap()
drawGoPackageArch()
print("Part 1 complete: 13 B&W diagrams generated.")
