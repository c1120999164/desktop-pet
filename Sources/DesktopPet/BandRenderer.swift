import AppKit
import SwiftUI

enum BandRenderer {
    private static let ink = Color.black
    private static let white = Color.white
    private static let pink = Color(red: 0.96, green: 0.50, blue: 0.64)
    private static let guitarYellow = Color(red: 0.98, green: 0.82, blue: 0.22)
    private static let capBlue = Color(red: 0.28, green: 0.46, blue: 0.78)
    private static let headband = Color(red: 0.90, green: 0.28, blue: 0.32)
    private static let cymbal = Color(red: 0.96, green: 0.90, blue: 0.30)
    private static let beer = Color(red: 0.96, green: 0.74, blue: 0.18)
    private static let foam = Color(red: 0.98, green: 0.96, blue: 0.90)
    private static let headstock = Color(red: 0.58, green: 0.84, blue: 0.28)
    private static let spark = Color(red: 0.99, green: 0.84, blue: 0.16)
    private static let noteGreen = Color(red: 0.40, green: 0.76, blue: 0.26)
    private static let notePink = Color(red: 0.95, green: 0.40, blue: 0.60)
    private static let stick = Color(red: 0.42, green: 0.70, blue: 0.20)
    private static let shirtBlue = Color(red: 0.55, green: 0.74, blue: 0.92)
    private static let shirtGreen = Color(red: 0.62, green: 0.82, blue: 0.52)
    private static let shirtYellow = Color(red: 0.98, green: 0.86, blue: 0.42)
    private static let pants = Color(red: 0.35, green: 0.38, blue: 0.48)
    private static let outline = StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)

    static func draw(context: GraphicsContext, size: CGSize, model: PetModel) {
        var context = context
        drawStage(context: &context, rect: model.stageRect(), lit: model.soloPhase == .performing)
        drawSpotlights(context: &context, model: model)
        for actor in model.actors {
            let performing = model.isPerforming(actor.role)
            let running = model.isStageBound(actor.role) && (model.soloPhase == .running || model.soloPhase == .returning)
            drawActor(
                context: &context,
                actor: actor,
                model: model,
                energy: performing ? 1.85 : 1.0,
                running: running
            )
        }
        drawParticles(context: &context, model: model)
    }

    private static func drawStage(context: inout GraphicsContext, rect: CGRect, lit: Bool) {
        let wood = Color(red: 0.72, green: 0.48, blue: 0.28)
        let woodDark = Color(red: 0.55, green: 0.34, blue: 0.18)
        let lip = CGRect(x: rect.minX, y: rect.maxY - 28, width: rect.width, height: 22)
        let deck = CGRect(x: rect.minX + 8, y: rect.minY + 36, width: rect.width - 16, height: rect.height - 58)

        // Legs
        for x in [rect.minX + 28, rect.maxX - 40] {
            let leg = CGRect(x: x, y: rect.maxY - 18, width: 12, height: 16)
            context.fill(Path(leg), with: .color(woodDark))
            context.stroke(Path(leg), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
        }

        context.fill(Path(roundedRect: deck, cornerRadius: 6), with: .color(wood))
        context.stroke(Path(roundedRect: deck, cornerRadius: 6), with: .color(ink), style: outline)
        for i in 1..<6 {
            let x = deck.minX + deck.width * CGFloat(i) / 6
            var plank = Path()
            plank.move(to: CGPoint(x: x, y: deck.minY + 4))
            plank.addLine(to: CGPoint(x: x, y: deck.maxY - 4))
            context.stroke(plank, with: .color(woodDark.opacity(0.7)), style: StrokeStyle(lineWidth: 1.2))
        }

        context.fill(Path(roundedRect: lip, cornerRadius: 4), with: .color(woodDark))
        context.stroke(Path(roundedRect: lip, cornerRadius: 4), with: .color(ink), style: outline)

        // Side speakers
        for x in [rect.minX + 6, rect.maxX - 28] {
            let box = CGRect(x: x, y: rect.minY + 48, width: 22, height: 34)
            context.fill(Path(roundedRect: box, cornerRadius: 3), with: .color(Color(red: 0.22, green: 0.22, blue: 0.24)))
            context.stroke(Path(roundedRect: box, cornerRadius: 3), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
            context.stroke(Path(ellipseIn: CGRect(x: x + 5, y: rect.minY + 58, width: 12, height: 12)), with: .color(white), style: StrokeStyle(lineWidth: 1.3))
        }

        // Lights
        let lamp = lit ? Color(red: 0.99, green: 0.86, blue: 0.28) : Color(red: 0.75, green: 0.75, blue: 0.72)
        for x in [rect.minX + 70, rect.midX, rect.maxX - 70] {
            var pole = Path()
            pole.move(to: CGPoint(x: x, y: rect.minY + 8))
            pole.addLine(to: CGPoint(x: x, y: rect.minY + 34))
            context.stroke(pole, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            let bulb = CGRect(x: x - 7, y: rect.minY + 30, width: 14, height: 10)
            context.fill(Path(ellipseIn: bulb), with: .color(lamp))
            context.stroke(Path(ellipseIn: bulb), with: .color(ink), style: StrokeStyle(lineWidth: 1.3))
        }
    }

    private static func drawSpotlights(context: inout GraphicsContext, model: PetModel) {
        guard model.soloPhase == .performing else { return }
        let stage = model.stageRect()
        for actor in model.actors where model.isPerforming(actor.role) {
            let spot = model.stageSpot(for: actor.role)
            let lampY = stage.minY - 42
            let floorY = stage.minY + 118

            // Lamp housing above the performer.
            var rig = Path()
            rig.move(to: CGPoint(x: spot.x, y: lampY - 10))
            rig.addLine(to: CGPoint(x: spot.x, y: lampY))
            context.stroke(rig, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            let housing = CGRect(x: spot.x - 9, y: lampY, width: 18, height: 12)
            context.fill(Path(roundedRect: housing, cornerRadius: 2), with: .color(Color(red: 0.25, green: 0.25, blue: 0.28)))
            context.stroke(Path(roundedRect: housing, cornerRadius: 2), with: .color(ink), style: StrokeStyle(lineWidth: 1.4))
            context.fill(
                Path(ellipseIn: CGRect(x: spot.x - 5, y: lampY + 7, width: 10, height: 6)),
                with: .color(Color(red: 1.0, green: 0.94, blue: 0.55))
            )

            // Cone of light coming down onto the head and stage.
            var beam = Path()
            beam.move(to: CGPoint(x: spot.x - 5, y: lampY + 12))
            beam.addLine(to: CGPoint(x: spot.x + 5, y: lampY + 12))
            beam.addLine(to: CGPoint(x: spot.x + 48, y: floorY))
            beam.addLine(to: CGPoint(x: spot.x - 48, y: floorY))
            beam.closeSubpath()
            context.fill(beam, with: .color(Color(red: 1.0, green: 0.93, blue: 0.45).opacity(0.28)))

            var core = Path()
            core.move(to: CGPoint(x: spot.x - 2.5, y: lampY + 12))
            core.addLine(to: CGPoint(x: spot.x + 2.5, y: lampY + 12))
            core.addLine(to: CGPoint(x: spot.x + 22, y: floorY))
            core.addLine(to: CGPoint(x: spot.x - 22, y: floorY))
            core.closeSubpath()
            context.fill(core, with: .color(Color(red: 1.0, green: 0.97, blue: 0.72).opacity(0.22)))

            let pool = CGRect(x: spot.x - 40, y: floorY - 10, width: 80, height: 18)
            context.fill(Path(ellipseIn: pool), with: .color(Color(red: 1.0, green: 0.92, blue: 0.40).opacity(0.34)))
        }
    }

    private static func drawActor(
        context: inout GraphicsContext,
        actor: BandActor,
        model: PetModel,
        energy: CGFloat,
        running: Bool
    ) {
        var local = context
        let size = actor.role.size
        local.translateBy(x: actor.x, y: actor.y)
        local.scaleBy(x: actor.facing, y: 1)
        switch actor.role {
        case .drummer:
            drawDrummer(context: &local, t: actor.anim, blink: model.blink, energy: energy, running: running, size: size)
        case .guitarist:
            drawGuitarist(context: &local, t: actor.anim, blink: model.blink, energy: energy, running: running, size: size)
        case .keyboardist:
            drawKeyboardist(context: &local, t: actor.anim, blink: model.blink, energy: energy, running: running, model: model, size: size)
        case .singer:
            drawSinger(
                context: &local,
                t: actor.anim,
                blink: model.blink,
                energy: energy,
                running: running,
                singing: model.mouthOpen && model.isPerforming(.singer),
                size: size
            )
        }
    }

    // MARK: - Drummer

    private static func drawDrummer(
        context: inout GraphicsContext,
        t: TimeInterval,
        blink: CGFloat,
        energy: CGFloat,
        running: Bool,
        size: CGSize
    ) {
        let beat = t * 7.2
        let swing = running ? CGFloat(sin(t * 10)) : 0
        let leftHit = CGFloat((sin(beat) + 1) / 2)
        let rightHit = CGFloat((sin(beat + .pi) + 1) / 2)
        let duck = (running ? swing * 2 : ((leftHit > 0.75 || rightHit > 0.75) ? 3.5 : CGFloat(sin(beat)) * 1.1)) * energy
        let ox = -size.width / 2
        let oy = -size.height / 2

        if !running, sin(t * 5.2) > -0.15 {
            drawDiamond(context: &context, at: CGPoint(x: ox + 22, y: oy + 12), size: 4.6)
            drawDiamond(context: &context, at: CGPoint(x: ox + 90, y: oy + 16), size: 4.2)
        }

        drawStand(context: &context, x: ox + 24, top: oy + 52, foot: oy + 112)
        drawStand(context: &context, x: ox + 86, top: oy + 48, foot: oy + 110)
        drawTom(context: &context, rect: CGRect(x: ox + 10, y: oy + 62, width: 34, height: 30))
        drawTom(context: &context, rect: CGRect(x: ox + 68, y: oy + 60, width: 32, height: 28))
        drawCymbal(context: &context, center: CGPoint(x: ox + 22, y: oy + 48 - leftHit * 7 * energy), tilt: -0.2 + leftHit * 0.4 * energy)
        drawCymbal(context: &context, center: CGPoint(x: ox + 92, y: oy + 44 - rightHit * 7 * energy), tilt: 0.22 - rightHit * 0.38 * energy)

        drawBody(
            context: &context,
            center: CGPoint(x: ox + 56, y: oy + 68 + duck * 0.2),
            shirt: shirtBlue,
            run: swing
        )

        let leftHand = CGPoint(x: ox + 34, y: oy + 46 + leftHit * 12 * energy + swing * 3)
        let rightHand = CGPoint(x: ox + 78, y: oy + 44 + rightHit * 13 * energy - swing * 3)
        drawLimb(context: &context, from: CGPoint(x: ox + 46, y: oy + 62), to: leftHand)
        drawLimb(context: &context, from: CGPoint(x: ox + 66, y: oy + 62), to: rightHand)
        if !running {
            drawStick(context: &context, from: leftHand, angle: -.pi * 0.7 + leftHit * 1.05 * energy)
            drawStick(context: &context, from: rightHand, angle: -.pi * 0.2 - rightHit * 0.95 * energy)
        }
        drawHand(context: &context, at: leftHand)
        drawHand(context: &context, at: rightHand)

        drawHead(context: &context, center: CGPoint(x: ox + 56, y: oy + 34 + duck), blink: blink, look: .drummer)

        let kick = CGRect(x: ox + 28, y: oy + 72, width: 56, height: 48)
        context.fill(Path(ellipseIn: kick), with: .color(white))
        context.stroke(Path(ellipseIn: kick), with: .color(ink), style: outline)
        drawBeer(context: &context, center: CGPoint(x: kick.midX, y: kick.midY + 1))
        drawFootStand(context: &context, x: ox + 24, y: oy + 114)
        drawFootStand(context: &context, x: ox + 86, y: oy + 112)
    }

    private static func drawBeer(context: inout GraphicsContext, center: CGPoint) {
        let mug = CGRect(x: center.x - 11, y: center.y - 8, width: 18, height: 20)
        context.fill(Path(roundedRect: mug, cornerRadius: 2.5), with: .color(beer))
        context.stroke(Path(roundedRect: mug, cornerRadius: 2.5), with: .color(ink), style: StrokeStyle(lineWidth: 1.4))

        var handle = Path()
        handle.addArc(center: CGPoint(x: mug.maxX + 1, y: mug.midY), radius: 5.2, startAngle: .degrees(-70), endAngle: .degrees(70), clockwise: false)
        context.stroke(handle, with: .color(ink), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        for foamBit in [CGPoint(x: -6, y: -10), CGPoint(x: 0, y: -12), CGPoint(x: 6, y: -10)] {
            let rect = CGRect(x: center.x + foamBit.x - 4, y: center.y + foamBit.y - 3, width: 8, height: 6)
            context.fill(Path(ellipseIn: rect), with: .color(foam))
            context.stroke(Path(ellipseIn: rect), with: .color(ink), style: StrokeStyle(lineWidth: 1.1))
        }
        context.fill(Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 1, width: 2.2, height: 2.2)), with: .color(white.opacity(0.8)))
        context.fill(Path(ellipseIn: CGRect(x: center.x + 2, y: center.y + 4, width: 1.8, height: 1.8)), with: .color(white.opacity(0.7)))
    }

    private static func drawTom(context: inout GraphicsContext, rect: CGRect) {
        var shell = Path()
        shell.move(to: CGPoint(x: rect.minX + 1, y: rect.minY + 7))
        shell.addLine(to: CGPoint(x: rect.minX + 3, y: rect.maxY))
        shell.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.maxY))
        shell.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.minY + 7))
        shell.closeSubpath()
        context.fill(shell, with: .color(pink))
        context.stroke(shell, with: .color(ink), style: outline)
        let head = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 12)
        context.fill(Path(ellipseIn: head), with: .color(pink))
        context.stroke(Path(ellipseIn: head), with: .color(ink), style: outline)
    }

    private static func drawCymbal(context: inout GraphicsContext, center: CGPoint, tilt: CGFloat) {
        var path = Path(ellipseIn: CGRect(x: -14, y: -4, width: 28, height: 8))
        path = path.applying(CGAffineTransform(translationX: center.x, y: center.y).rotated(by: tilt))
        context.fill(path, with: .color(cymbal))
        context.stroke(path, with: .color(ink), style: outline)
    }

    private static func drawStand(context: inout GraphicsContext, x: CGFloat, top: CGFloat, foot: CGFloat) {
        var pole = Path()
        pole.move(to: CGPoint(x: x, y: top))
        pole.addLine(to: CGPoint(x: x, y: foot - 4))
        context.stroke(pole, with: .color(ink), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
    }

    private static func drawFootStand(context: inout GraphicsContext, x: CGFloat, y: CGFloat) {
        var foot = Path()
        foot.move(to: CGPoint(x: x - 8, y: y))
        foot.addLine(to: CGPoint(x: x, y: y - 6))
        foot.addLine(to: CGPoint(x: x + 8, y: y))
        context.stroke(foot, with: .color(ink), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
    }

    private static func drawStick(context: inout GraphicsContext, from: CGPoint, angle: CGFloat) {
        let tip = CGPoint(x: from.x + cos(angle) * 16, y: from.y + sin(angle) * 16)
        var path = Path()
        path.move(to: from)
        path.addLine(to: tip)
        context.stroke(path, with: .color(stick), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
    }

    // MARK: - Guitarist

    private static func drawGuitarist(
        context: inout GraphicsContext,
        t: TimeInterval,
        blink: CGFloat,
        energy: CGFloat,
        running: Bool,
        size: CGSize
    ) {
        let ox = -size.width / 2
        let oy = -size.height / 2
        if !running {
            drawStripes(context: &context, origin: CGPoint(x: ox + 8, y: oy + 8), t: t, energy: energy)
        }

        let bob = CGFloat(sin(t * 6.0)) * 1.1 * energy
        let swing = running ? CGFloat(sin(t * 10)) : 0
        let head = CGPoint(x: ox + 54, y: oy + 28 + bob)
        let body = CGPoint(x: ox + 56, y: oy + 70 + bob * 0.3)

        drawBody(context: &context, center: body, shirt: shirtGreen, run: swing)
        drawShoe(context: &context, at: CGPoint(x: ox + 46 + swing * 4, y: oy + 108))
        drawShoe(context: &context, at: CGPoint(x: ox + 66 - swing * 4, y: oy + 110))

        let strum = CGFloat(sin(t * 10.5)) * 4.5 * energy
        let strumHand = CGPoint(x: ox + 40, y: oy + 80 + strum)
        let neckHand = CGPoint(x: ox + 98, y: oy + 70 - energy)
        drawLimb(context: &context, from: CGPoint(x: body.x - 8, y: body.y), to: strumHand)
        drawLimb(context: &context, from: CGPoint(x: body.x + 10, y: body.y - 2), to: neckHand)
        drawGuitar(context: &context, origin: CGPoint(x: ox + 20, y: oy + 60 + bob * 0.2))
        drawHand(context: &context, at: strumHand)
        drawHand(context: &context, at: neckHand)
        drawHead(context: &context, center: head, blink: blink, look: .guitarist)
    }

    private static func drawStripes(context: inout GraphicsContext, origin: CGPoint, t: TimeInterval, energy: CGFloat) {
        let palettes: [[Color]] = [
            [Color(red: 0.93, green: 0.27, blue: 0.36), Color(red: 0.27, green: 0.36, blue: 0.92), Color(red: 0.88, green: 0.27, blue: 0.76)],
            [Color(red: 0.96, green: 0.82, blue: 0.24), Color(red: 0.42, green: 0.84, blue: 0.30), Color(red: 0.24, green: 0.80, blue: 0.92)],
            [Color(red: 0.50, green: 0.86, blue: 0.30), Color(red: 0.98, green: 0.84, blue: 0.26), Color(red: 0.26, green: 0.76, blue: 0.95)]
        ]
        let slot = t * 1.6 * Double(energy)
        let colors = palettes[Int(slot) % palettes.count]
        let bars: [(CGFloat, CGFloat)] = [(0, 16), (22, 38), (46, 62)]
        for (i, bar) in bars.enumerated() {
            var path = Path()
            path.move(to: CGPoint(x: origin.x + bar.0 + 16, y: origin.y))
            path.addLine(to: CGPoint(x: origin.x + bar.1 + 16, y: origin.y))
            path.addLine(to: CGPoint(x: origin.x + bar.1, y: origin.y + 100))
            path.addLine(to: CGPoint(x: origin.x + bar.0, y: origin.y + 100))
            path.closeSubpath()
            context.fill(path, with: .color(colors[i].opacity(0.92)))
        }
    }

    private static func drawGuitar(context: inout GraphicsContext, origin: CGPoint) {
        var body = Path()
        body.move(to: CGPoint(x: origin.x + 4, y: origin.y + 24))
        body.addLine(to: CGPoint(x: origin.x + 16, y: origin.y + 6))
        body.addLine(to: CGPoint(x: origin.x + 28, y: origin.y + 18))
        body.addLine(to: CGPoint(x: origin.x + 52, y: origin.y + 14))
        body.addLine(to: CGPoint(x: origin.x + 60, y: origin.y + 28))
        body.addLine(to: CGPoint(x: origin.x + 46, y: origin.y + 40))
        body.addLine(to: CGPoint(x: origin.x + 40, y: origin.y + 52))
        body.addLine(to: CGPoint(x: origin.x + 20, y: origin.y + 46))
        body.addLine(to: CGPoint(x: origin.x + 6, y: origin.y + 36))
        body.closeSubpath()
        context.fill(body, with: .color(guitarYellow))
        context.stroke(body, with: .color(ink), style: outline)
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 20, y: origin.y + 36, width: 2.6, height: 2.6)), with: .color(ink))
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 26, y: origin.y + 40, width: 2.6, height: 2.6)), with: .color(ink))

        var neck = Path()
        neck.move(to: CGPoint(x: origin.x + 54, y: origin.y + 18))
        neck.addLine(to: CGPoint(x: origin.x + 92, y: origin.y + 10))
        neck.addLine(to: CGPoint(x: origin.x + 94, y: origin.y + 18))
        neck.addLine(to: CGPoint(x: origin.x + 56, y: origin.y + 26))
        neck.closeSubpath()
        context.fill(neck, with: .color(white))
        context.stroke(neck, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))

        let stock = CGRect(x: origin.x + 90, y: origin.y + 7, width: 14, height: 14)
        context.fill(Path(roundedRect: stock, cornerRadius: 2), with: .color(headstock))
        context.stroke(Path(roundedRect: stock, cornerRadius: 2), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 94, y: origin.y + 4, width: 3.2, height: 3.2)), with: .color(ink))
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 100, y: origin.y + 4, width: 3.2, height: 3.2)), with: .color(ink))
    }

    // MARK: - Keyboardist

    private static func drawKeyboardist(
        context: inout GraphicsContext,
        t: TimeInterval,
        blink: CGFloat,
        energy: CGFloat,
        running: Bool,
        model: PetModel,
        size: CGSize
    ) {
        let ox = -size.width / 2
        let oy = -size.height / 2
        let bob = CGFloat(sin(t * 4.6)) * 1.0 * energy
        let swing = running ? CGFloat(sin(t * 10)) : 0

        if !running {
            drawDiamond(context: &context, at: CGPoint(x: ox + 22, y: oy + 16 + bob), size: 4.4)
            drawDiamond(context: &context, at: CGPoint(x: ox + 108, y: oy + 20 + bob), size: 4.6)
            drawNote(context: &context, at: CGPoint(x: ox + 112, y: oy + 46 + CGFloat(sin(t * 3.2)) * 2), color: noteGreen)
        }

        drawShoe(context: &context, at: CGPoint(x: ox + 48 + swing * 3, y: oy + 108))
        drawShoe(context: &context, at: CGPoint(x: ox + 78 - swing * 3, y: oy + 110))
        drawBody(context: &context, center: CGPoint(x: ox + 64, y: oy + 70 + bob * 0.2), shirt: shirtYellow, run: swing)

        let piano = CGRect(x: ox + 8, y: oy + 78, width: 112, height: 32)
        let leftHand = CGPoint(
            x: piano.minX + 18 + model.leftHandTarget * 70,
            y: piano.minY + 12 + model.leftHandDip * 3 * energy + CGFloat(sin(t * 7)) * 1.2 * energy
        )
        let rightHand = CGPoint(
            x: piano.minX + 18 + model.rightHandTarget * 70,
            y: piano.minY + 13 + model.rightHandDip * 3 * energy + CGFloat(sin(t * 7 + 1.2)) * 1.2 * energy
        )
        drawLimb(context: &context, from: CGPoint(x: ox + 52, y: oy + 68), to: running ? CGPoint(x: ox + 42, y: oy + 84 + swing * 3) : leftHand)
        drawLimb(context: &context, from: CGPoint(x: ox + 76, y: oy + 68), to: running ? CGPoint(x: ox + 86, y: oy + 84 - swing * 3) : rightHand)
        drawKeyboard(context: &context, piano: piano, pressed: running ? [] : model.pressedVisual)
        if !running {
            drawHand(context: &context, at: leftHand)
            drawHand(context: &context, at: rightHand)
        }
        drawHead(context: &context, center: CGPoint(x: ox + 64, y: oy + 34 + bob), blink: blink, look: .keyboardist)
    }

    private static func drawKeyboard(context: inout GraphicsContext, piano: CGRect, pressed: Set<Int>) {
        let body = Path(roundedRect: piano, cornerRadius: 5)
        context.fill(body, with: .color(white))
        context.stroke(body, with: .color(ink), style: outline)
        let keys = CGRect(x: piano.minX + 8, y: piano.minY + 4, width: piano.width - 16, height: piano.height - 12)
        let whites = 8
        let w = keys.width / CGFloat(whites)
        for i in 0..<whites {
            let down = pressed.contains(i)
            let rect = CGRect(x: keys.minX + CGFloat(i) * w + 0.3, y: keys.minY + (down ? 1.2 : 0), width: w - 0.6, height: keys.height - (down ? 1.2 : 0))
            context.fill(Path(rect), with: .color(white))
            context.stroke(Path(rect), with: .color(ink), style: StrokeStyle(lineWidth: 1.0))
        }
        for i in [0, 1, 3, 4, 5] {
            let rect = CGRect(x: keys.minX + CGFloat(i + 1) * w - w * 0.26, y: keys.minY, width: w * 0.48, height: keys.height * 0.56)
            context.fill(Path(rect), with: .color(ink))
        }
    }

    // MARK: - Singer

    private static func drawSinger(
        context: inout GraphicsContext,
        t: TimeInterval,
        blink: CGFloat,
        energy: CGFloat,
        running: Bool,
        singing: Bool,
        size: CGSize
    ) {
        let ox = -size.width / 2
        let oy = -size.height / 2
        let swing = running ? CGFloat(sin(t * 10)) : 0
        let bob = CGFloat(sin(t * (singing ? 8.5 : 4.2))) * (singing ? 2.4 : 1.0) * energy
        let sway = singing ? CGFloat(sin(t * 6.2)) * 3.2 * energy : swing * 2

        drawBackGuitar(context: &context, origin: CGPoint(x: ox + 8, y: oy + 8 + bob * 0.2))

        drawShoe(context: &context, at: CGPoint(x: ox + 42 + swing * 4, y: oy + 104))
        drawShoe(context: &context, at: CGPoint(x: ox + 66 - swing * 4, y: oy + 106))
        drawBody(
            context: &context,
            center: CGPoint(x: ox + 54 + sway * 0.15, y: oy + 74 + bob * 0.25),
            shirt: white,
            pants: Color(red: 0.90, green: 0.90, blue: 0.92),
            run: swing
        )

        var strap = Path()
        strap.move(to: CGPoint(x: ox + 40, y: oy + 58 + bob * 0.2))
        strap.addLine(to: CGPoint(x: ox + 68, y: oy + 86 + bob * 0.2))
        context.stroke(strap, with: .color(ink), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))

        let micLift = singing ? 8 * energy : 0
        let micHand = CGPoint(x: ox + 70 + sway, y: oy + 52 - micLift + bob)
        drawLimb(context: &context, from: CGPoint(x: ox + 64, y: oy + 70), to: micHand)
        drawLimb(
            context: &context,
            from: CGPoint(x: ox + 44, y: oy + 72),
            to: CGPoint(x: ox + 32 - sway, y: oy + 86 + swing * 3)
        )
        drawHand(context: &context, at: CGPoint(x: ox + 32 - sway, y: oy + 86 + swing * 3))
        drawMic(context: &context, at: micHand, raised: singing)
        drawHand(context: &context, at: micHand)

        if singing {
            drawNote(context: &context, at: CGPoint(x: ox + 86, y: oy + 28 + CGFloat(sin(t * 5)) * 3), color: notePink)
        }

        drawHead(
            context: &context,
            center: CGPoint(x: ox + 54 + sway * 0.2, y: oy + 36 + bob),
            blink: blink,
            look: .singer,
            mouthOpen: singing
        )
    }

    private static func drawBackGuitar(context: inout GraphicsContext, origin: CGPoint) {
        let blue = Color(red: 0.42, green: 0.60, blue: 0.90)
        // Body peeks out behind the singer's hip.
        var body = Path()
        body.move(to: CGPoint(x: origin.x + 62, y: origin.y + 58))
        body.addLine(to: CGPoint(x: origin.x + 84, y: origin.y + 52))
        body.addLine(to: CGPoint(x: origin.x + 94, y: origin.y + 70))
        body.addLine(to: CGPoint(x: origin.x + 80, y: origin.y + 88))
        body.addLine(to: CGPoint(x: origin.x + 58, y: origin.y + 82))
        body.addLine(to: CGPoint(x: origin.x + 52, y: origin.y + 66))
        body.closeSubpath()
        context.fill(body, with: .color(blue))
        context.stroke(body, with: .color(ink), style: outline)
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 70, y: origin.y + 68, width: 3, height: 3)), with: .color(white))

        // Neck runs up over the shoulder.
        var neck = Path()
        neck.move(to: CGPoint(x: origin.x + 64, y: origin.y + 56))
        neck.addLine(to: CGPoint(x: origin.x + 28, y: origin.y + 16))
        neck.addLine(to: CGPoint(x: origin.x + 36, y: origin.y + 12))
        neck.addLine(to: CGPoint(x: origin.x + 72, y: origin.y + 52))
        neck.closeSubpath()
        context.fill(neck, with: .color(white))
        context.stroke(neck, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))

        var stock = Path()
        stock.move(to: CGPoint(x: origin.x + 26, y: origin.y + 14))
        stock.addLine(to: CGPoint(x: origin.x + 16, y: origin.y + 4))
        stock.addLine(to: CGPoint(x: origin.x + 28, y: origin.y + 1))
        stock.addLine(to: CGPoint(x: origin.x + 36, y: origin.y + 12))
        stock.closeSubpath()
        context.fill(stock, with: .color(blue))
        context.stroke(stock, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 14, y: origin.y + 2, width: 3.2, height: 3.2)), with: .color(ink))
        context.fill(Path(ellipseIn: CGRect(x: origin.x + 20, y: origin.y - 1, width: 3.2, height: 3.2)), with: .color(ink))
    }

    private static func drawMic(context: inout GraphicsContext, at point: CGPoint, raised: Bool) {
        let top = CGPoint(x: point.x + (raised ? 1 : 5), y: point.y - (raised ? 16 : 11))
        var handle = Path()
        handle.move(to: point)
        handle.addLine(to: top)
        context.stroke(handle, with: .color(Color(red: 0.25, green: 0.25, blue: 0.28)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        let head = CGRect(x: top.x - 5, y: top.y - 6.2, width: 10, height: 10)
        context.fill(Path(ellipseIn: head), with: .color(Color(red: 0.72, green: 0.74, blue: 0.78)))
        context.stroke(Path(ellipseIn: head), with: .color(ink), style: StrokeStyle(lineWidth: 1.4))
        context.fill(Path(ellipseIn: CGRect(x: top.x - 2, y: top.y - 3.4, width: 3, height: 3)), with: .color(white.opacity(0.8)))
    }

    // MARK: - People

    private enum Look { case drummer, guitarist, keyboardist, singer }

    private static func drawHead(context: inout GraphicsContext, center: CGPoint, blink: CGFloat, look: Look, mouthOpen: Bool = false) {
        drawHair(context: &context, center: center, look: look)
        let head: CGRect
        switch look {
        case .drummer:
            head = CGRect(x: center.x - 16, y: center.y - 15, width: 32, height: 30)
        case .guitarist:
            head = CGRect(x: center.x - 15, y: center.y - 17, width: 30, height: 34)
        case .keyboardist:
            head = CGRect(x: center.x - 17, y: center.y - 15, width: 34, height: 31)
        case .singer:
            head = CGRect(x: center.x - 16, y: center.y - 16, width: 32, height: 32)
        }
        context.fill(Path(ellipseIn: head), with: .color(white))
        context.stroke(Path(ellipseIn: head), with: .color(ink), style: outline)
        drawHair(context: &context, center: center, look: look)

        switch look {
        case .drummer:
            drawEyes(context: &context, center: center, blink: blink, wide: true, sleepy: false)
            var mouth = Path()
            mouth.addArc(center: CGPoint(x: center.x, y: center.y + 6), radius: 5.2, startAngle: .degrees(18), endAngle: .degrees(162), clockwise: false)
            context.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: center.x - 12, y: center.y + 3, width: 4.5, height: 2.6)), with: .color(notePink.opacity(0.8)))
            context.fill(Path(ellipseIn: CGRect(x: center.x + 7.5, y: center.y + 3, width: 4.5, height: 2.6)), with: .color(notePink.opacity(0.8)))
            drawGlasses(context: &context, center: center, style: .round)
            drawHeadband(context: &context, center: center)
        case .guitarist:
            drawEyes(context: &context, center: center, blink: blink, wide: false, sleepy: true)
            var brow = Path()
            brow.move(to: CGPoint(x: center.x - 10, y: center.y - 6))
            brow.addLine(to: CGPoint(x: center.x - 4, y: center.y - 7.5))
            brow.move(to: CGPoint(x: center.x + 3, y: center.y - 5))
            brow.addLine(to: CGPoint(x: center.x + 10, y: center.y - 4))
            context.stroke(brow, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            var smirk = Path()
            smirk.move(to: CGPoint(x: center.x - 4, y: center.y + 7))
            smirk.addQuadCurve(to: CGPoint(x: center.x + 6, y: center.y + 5.5), control: CGPoint(x: center.x + 1, y: center.y + 9))
            context.stroke(smirk, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: center.x + 8, y: center.y + 4, width: 1.8, height: 1.8)), with: .color(ink))
            drawGlasses(context: &context, center: center, style: .square)
        case .keyboardist:
            drawEyes(context: &context, center: center, blink: blink, wide: false, sleepy: false)
            drawGlasses(context: &context, center: center, style: .round)
            drawSideCap(context: &context, center: center)
            var mouth = Path()
            mouth.addArc(center: CGPoint(x: center.x, y: center.y + 7), radius: 3.6, startAngle: .degrees(25), endAngle: .degrees(155), clockwise: false)
            context.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        case .singer:
            drawEyes(context: &context, center: center, blink: blink, wide: true, sleepy: false)
            var brow = Path()
            brow.move(to: CGPoint(x: center.x - 11, y: center.y - 6))
            brow.addQuadCurve(to: CGPoint(x: center.x - 3, y: center.y - 6.5), control: CGPoint(x: center.x - 7, y: center.y - 8))
            brow.move(to: CGPoint(x: center.x + 3, y: center.y - 6.5))
            brow.addQuadCurve(to: CGPoint(x: center.x + 11, y: center.y - 6), control: CGPoint(x: center.x + 7, y: center.y - 8))
            context.stroke(brow, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            if mouthOpen {
                let mouth = CGRect(x: center.x - 4.2, y: center.y + 5, width: 8.4, height: 7.2)
                context.fill(Path(ellipseIn: mouth), with: .color(ink))
            } else {
                var mouth = Path()
                mouth.addArc(center: CGPoint(x: center.x, y: center.y + 6.5), radius: 4.4, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
                context.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }
        }
    }

    private static func drawEyes(context: inout GraphicsContext, center: CGPoint, blink: CGFloat, wide: Bool, sleepy: Bool) {
        if blink > 0.55 {
            var lids = Path()
            lids.move(to: CGPoint(x: center.x - 8, y: center.y - 1))
            lids.addLine(to: CGPoint(x: center.x - 3, y: center.y - 1))
            lids.move(to: CGPoint(x: center.x + 3, y: center.y - 1))
            lids.addLine(to: CGPoint(x: center.x + 8, y: center.y - 1))
            context.stroke(lids, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            return
        }
        let h: CGFloat = wide ? 4.4 : (sleepy ? 2.4 : 3.6)
        let w: CGFloat = wide ? 3.6 : 3.1
        context.fill(Path(ellipseIn: CGRect(x: center.x - 8, y: center.y - h / 2, width: w, height: h)), with: .color(ink))
        context.fill(Path(ellipseIn: CGRect(x: center.x + 4.6, y: center.y - h / 2, width: w, height: h)), with: .color(ink))
    }

    private static func drawHair(context: inout GraphicsContext, center: CGPoint, look: Look) {
        var hair = Path()
        switch look {
        case .drummer:
            hair.move(to: CGPoint(x: center.x - 17, y: center.y - 2))
            hair.addQuadCurve(to: CGPoint(x: center.x - 14, y: center.y - 16), control: CGPoint(x: center.x - 20, y: center.y - 10))
            hair.addQuadCurve(to: CGPoint(x: center.x + 2, y: center.y - 22), control: CGPoint(x: center.x - 8, y: center.y - 24))
            hair.addQuadCurve(to: CGPoint(x: center.x + 16, y: center.y - 14), control: CGPoint(x: center.x + 12, y: center.y - 24))
            hair.addQuadCurve(to: CGPoint(x: center.x + 17, y: center.y - 1), control: CGPoint(x: center.x + 20, y: center.y - 8))
            hair.addQuadCurve(to: CGPoint(x: center.x - 17, y: center.y - 2), control: CGPoint(x: center.x, y: center.y - 10))
        case .guitarist:
            hair.move(to: CGPoint(x: center.x - 15, y: center.y - 4))
            hair.addQuadCurve(to: CGPoint(x: center.x - 8, y: center.y - 18), control: CGPoint(x: center.x - 18, y: center.y - 14))
            hair.addQuadCurve(to: CGPoint(x: center.x + 14, y: center.y - 12), control: CGPoint(x: center.x + 2, y: center.y - 22))
            hair.addQuadCurve(to: CGPoint(x: center.x + 15, y: center.y - 2), control: CGPoint(x: center.x + 18, y: center.y - 8))
            hair.addQuadCurve(to: CGPoint(x: center.x - 2, y: center.y - 8), control: CGPoint(x: center.x + 6, y: center.y - 6))
            hair.addQuadCurve(to: CGPoint(x: center.x - 15, y: center.y - 4), control: CGPoint(x: center.x - 8, y: center.y - 10))
        case .keyboardist:
            // Short hair under the cap, peeking out at the sides.
            hair.move(to: CGPoint(x: center.x - 16, y: center.y + 1))
            hair.addQuadCurve(to: CGPoint(x: center.x - 15, y: center.y - 8), control: CGPoint(x: center.x - 18, y: center.y - 2))
            hair.addLine(to: CGPoint(x: center.x - 12, y: center.y - 4))
            hair.closeSubpath()
            hair.move(to: CGPoint(x: center.x + 16, y: center.y + 2))
            hair.addQuadCurve(to: CGPoint(x: center.x + 14, y: center.y - 7), control: CGPoint(x: center.x + 18, y: center.y - 1))
            hair.addLine(to: CGPoint(x: center.x + 11, y: center.y - 3))
            hair.closeSubpath()
        case .singer:
            hair.move(to: CGPoint(x: center.x - 17, y: center.y + 2))
            hair.addQuadCurve(to: CGPoint(x: center.x - 16, y: center.y - 12), control: CGPoint(x: center.x - 20, y: center.y - 4))
            hair.addQuadCurve(to: CGPoint(x: center.x - 2, y: center.y - 22), control: CGPoint(x: center.x - 16, y: center.y - 22))
            hair.addQuadCurve(to: CGPoint(x: center.x + 16, y: center.y - 12), control: CGPoint(x: center.x + 12, y: center.y - 24))
            hair.addQuadCurve(to: CGPoint(x: center.x + 17, y: center.y + 3), control: CGPoint(x: center.x + 20, y: center.y - 4))
            hair.addLine(to: CGPoint(x: center.x + 12, y: center.y - 2))
            hair.addQuadCurve(to: CGPoint(x: center.x + 4, y: center.y - 10), control: CGPoint(x: center.x + 10, y: center.y - 8))
            hair.addQuadCurve(to: CGPoint(x: center.x - 8, y: center.y - 8), control: CGPoint(x: center.x - 1, y: center.y - 14))
            hair.addQuadCurve(to: CGPoint(x: center.x - 13, y: center.y - 1), control: CGPoint(x: center.x - 12, y: center.y - 6))
            hair.closeSubpath()
        }
        context.fill(hair, with: .color(ink))
    }

    private enum GlassesStyle { case round, square }

    private static func drawGlasses(context: inout GraphicsContext, center: CGPoint, style: GlassesStyle) {
        let left: CGRect
        let right: CGRect
        switch style {
        case .round:
            left = CGRect(x: center.x - 12, y: center.y - 6, width: 10, height: 9)
            right = CGRect(x: center.x + 2, y: center.y - 6, width: 10, height: 9)
            context.stroke(Path(ellipseIn: left), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
            context.stroke(Path(ellipseIn: right), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
        case .square:
            left = CGRect(x: center.x - 12, y: center.y - 5.5, width: 10, height: 8)
            right = CGRect(x: center.x + 2, y: center.y - 5.5, width: 10, height: 8)
            context.stroke(Path(roundedRect: left, cornerRadius: 1.6), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
            context.stroke(Path(roundedRect: right, cornerRadius: 1.6), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
        }
        var bridge = Path()
        bridge.move(to: CGPoint(x: left.maxX, y: left.midY))
        bridge.addLine(to: CGPoint(x: right.minX, y: right.midY))
        context.stroke(bridge, with: .color(ink), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
    }

    private static func drawHeadband(context: inout GraphicsContext, center: CGPoint) {
        var band = Path()
        band.move(to: CGPoint(x: center.x - 15, y: center.y - 7))
        band.addQuadCurve(to: CGPoint(x: center.x + 15, y: center.y - 6), control: CGPoint(x: center.x, y: center.y - 11))
        context.stroke(band, with: .color(headband), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
        context.stroke(band, with: .color(ink), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        // Knot on the side.
        let knot = CGRect(x: center.x + 12, y: center.y - 8, width: 5, height: 4)
        context.fill(Path(ellipseIn: knot), with: .color(headband))
        context.stroke(Path(ellipseIn: knot), with: .color(ink), style: StrokeStyle(lineWidth: 1.0))
    }

    private static func drawSideCap(context: inout GraphicsContext, center: CGPoint) {
        var cap = context
        cap.translateBy(x: center.x, y: center.y - 2)
        cap.rotate(by: .degrees(22))

        var crown = Path()
        crown.move(to: CGPoint(x: -15, y: 1))
        crown.addQuadCurve(to: CGPoint(x: 14, y: 0), control: CGPoint(x: 0, y: -16))
        crown.addLine(to: CGPoint(x: 12, y: 3))
        crown.addQuadCurve(to: CGPoint(x: -13, y: 4), control: CGPoint(x: 0, y: -2))
        crown.closeSubpath()
        cap.fill(crown, with: .color(capBlue))
        cap.stroke(crown, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))

        var brim = Path()
        brim.move(to: CGPoint(x: 8, y: 1))
        brim.addQuadCurve(to: CGPoint(x: 24, y: 6), control: CGPoint(x: 18, y: 0))
        brim.addQuadCurve(to: CGPoint(x: 8, y: 5), control: CGPoint(x: 16, y: 8))
        brim.closeSubpath()
        cap.fill(brim, with: .color(capBlue))
        cap.stroke(brim, with: .color(ink), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))

        cap.fill(Path(ellipseIn: CGRect(x: -2, y: -14, width: 4, height: 3)), with: .color(ink))
    }

    private static func drawBody(
        context: inout GraphicsContext,
        center: CGPoint,
        shirt: Color,
        pants pantColor: Color? = nil,
        run: CGFloat
    ) {
        var neck = Path()
        neck.move(to: CGPoint(x: center.x, y: center.y - 16))
        neck.addLine(to: CGPoint(x: center.x, y: center.y - 10))
        context.stroke(neck, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

        let torso = CGRect(x: center.x - 13, y: center.y - 10, width: 26, height: 24)
        context.fill(Path(roundedRect: torso, cornerRadius: 7), with: .color(shirt))
        context.stroke(Path(roundedRect: torso, cornerRadius: 7), with: .color(ink), style: outline)

        var collar = Path()
        collar.move(to: CGPoint(x: center.x - 6, y: center.y - 9))
        collar.addLine(to: CGPoint(x: center.x, y: center.y - 3))
        collar.addLine(to: CGPoint(x: center.x + 6, y: center.y - 9))
        context.stroke(collar, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))

        var hem = Path()
        hem.move(to: CGPoint(x: center.x - 10, y: center.y + 10))
        hem.addLine(to: CGPoint(x: center.x + 10, y: center.y + 10))
        context.stroke(hem, with: .color(ink), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

        let leftLeg = CGRect(x: center.x - 11, y: center.y + 12 + run * 2, width: 8, height: 14)
        let rightLeg = CGRect(x: center.x + 3, y: center.y + 12 - run * 2, width: 8, height: 14)
        let legColor = pantColor ?? pants
        context.fill(Path(roundedRect: leftLeg, cornerRadius: 3), with: .color(legColor))
        context.fill(Path(roundedRect: rightLeg, cornerRadius: 3), with: .color(legColor))
        context.stroke(Path(roundedRect: leftLeg, cornerRadius: 3), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
        context.stroke(Path(roundedRect: rightLeg, cornerRadius: 3), with: .color(ink), style: StrokeStyle(lineWidth: 1.5))
    }

    private static func drawShoe(context: inout GraphicsContext, at point: CGPoint) {
        let rect = CGRect(x: point.x - 6, y: point.y - 3, width: 12, height: 6)
        context.fill(Path(ellipseIn: rect), with: .color(white))
        context.stroke(Path(ellipseIn: rect), with: .color(ink), style: StrokeStyle(lineWidth: 1.4))
    }

    private static func drawLimb(context: inout GraphicsContext, from: CGPoint, to: CGPoint) {
        var path = Path()
        path.move(to: from)
        path.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2 + 2))
        context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: 6.2, lineCap: .round))
        context.stroke(path, with: .color(white), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
    }

    private static func drawHand(context: inout GraphicsContext, at point: CGPoint) {
        let rect = CGRect(x: point.x - 4.2, y: point.y - 3.4, width: 8.4, height: 6.8)
        context.fill(Path(ellipseIn: rect), with: .color(white))
        context.stroke(Path(ellipseIn: rect), with: .color(ink), style: StrokeStyle(lineWidth: 1.4))
    }

    private static func drawDiamond(context: inout GraphicsContext, at point: CGPoint, size: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: point.x, y: point.y - size))
        path.addLine(to: CGPoint(x: point.x + size * 0.7, y: point.y))
        path.addLine(to: CGPoint(x: point.x, y: point.y + size))
        path.addLine(to: CGPoint(x: point.x - size * 0.7, y: point.y))
        path.closeSubpath()
        context.fill(path, with: .color(spark))
    }

    private static func drawNote(context: inout GraphicsContext, at point: CGPoint, color: Color) {
        context.draw(Text("♪").font(.system(size: 12, weight: .bold)).foregroundColor(color), at: point)
    }

    private static func drawParticles(context: inout GraphicsContext, model: PetModel) {
        for particle in model.particles {
            let age = model.now - particle.born
            let p = CGFloat(age / particle.life)
            context.draw(
                Text(particle.glyph)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(particle.color.opacity(Double(1 - p))),
                at: CGPoint(x: particle.x + particle.drift * p, y: particle.y - p * 24)
            )
        }
    }
}
