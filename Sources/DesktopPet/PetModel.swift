import Combine
import Foundation
import QuartzCore
import SwiftUI

enum BandRole: String, CaseIterable {
    case drummer
    case guitarist
    case keyboardist
    case singer

    var size: CGSize {
        switch self {
        case .drummer: return CGSize(width: 112, height: 122)
        case .guitarist: return CGSize(width: 124, height: 120)
        case .keyboardist: return CGSize(width: 128, height: 118)
        case .singer: return CGSize(width: 108, height: 130)
        }
    }
}

enum SoloPhase {
    case wandering
    case running
    case performing
    case returning
}

struct BandActor {
    var role: BandRole
    var x: CGFloat
    var y: CGFloat
    var targetX: CGFloat
    var targetY: CGFloat
    var facing: CGFloat
    var anim: TimeInterval
    var nextWanderAt: TimeInterval
    var homeX: CGFloat
    var homeY: CGFloat
}

struct MusicParticle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var born: TimeInterval
    var life: TimeInterval
    var glyph: String
    var drift: CGFloat
    var color: Color
}

final class PetModel: ObservableObject {
    @Published var isSoloing = false
    @Published var melodyIndex = 0
    @Published var frame: Int = 0

    var now: TimeInterval = 0
    var blink: CGFloat = 0
    var pressedVisual: Set<Int> = []
    var particles: [MusicParticle] = []
    var leftHandTarget: CGFloat = 0.30
    var rightHandTarget: CGFloat = 0.70
    var leftHandDip: CGFloat = 0
    var rightHandDip: CGFloat = 0
    var mouthOpen = false
    var stageSize = CGSize(width: 1280, height: 800)
    var actors: [BandActor] = []
    var soloRole: BandRole?
    var soloPhase: SoloPhase = .wandering
    var hoveredRole: BandRole?
    var ensemble = false

    let band = BandEngine()

    private var clockStart = CACurrentMediaTime()
    private var loopStart: TimeInterval = 0
    private var fired = Set<Int>()
    private var nextBlinkAt: TimeInterval = 2.0
    private var blinkUntil: TimeInterval = 0
    private var displayLink: Timer?
    private var idleBeatAt: TimeInterval = 0.2
    private var idleStep = 0
    private var soloBeat = 0
    private var nextSoloBeatAt: TimeInterval = 0
    private var grooveEnd: TimeInterval = 0
    private var mouthUntil: TimeInterval = 0
    private var lastTick = CACurrentMediaTime()

    var melody: Melody { Melody.all[melodyIndex % Melody.all.count] }

    func start() {
        band.setMuted(true)
        clockStart = CACurrentMediaTime()
        lastTick = clockStart
        displayLink = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        if let displayLink {
            RunLoop.main.add(displayLink, forMode: .common)
        }
    }

    func setStage(_ size: CGSize) {
        let first = actors.isEmpty
        stageSize = size
        if first {
            spawnActors()
        } else {
            clampActors()
        }
    }

    func actor(for role: BandRole) -> BandActor? {
        actors.first { $0.role == role }
    }

    func role(at point: CGPoint) -> BandRole? {
        for actor in actors.reversed() {
            let size = actor.role.size
            let rect = CGRect(x: actor.x - size.width / 2, y: actor.y - size.height / 2, width: size.width, height: size.height)
            if rect.insetBy(dx: -4, dy: -4).contains(point) {
                return actor.role
            }
        }
        return nil
    }

    func startSolo(_ role: BandRole? = nil) {
        let chosen = role ?? hoveredRole ?? soloRole ?? .keyboardist
        if isSoloing, !ensemble, soloRole == chosen, soloPhase == .performing {
            melodyIndex = (melodyIndex + 1) % Melody.all.count
        }
        ensemble = false
        if let index = actors.firstIndex(where: { $0.role == chosen }) {
            actors[index].homeX = actors[index].x
            actors[index].homeY = actors[index].y
        }
        soloRole = chosen
        soloPhase = .running
        isSoloing = true
        band.setMuted(true)
        fired.removeAll()
        pressedVisual.removeAll()
        particles.removeAll()
        mouthUntil = 0
    }

    var canCallBand: Bool {
        guard let hoveredRole, let soloRole else { return false }
        return isSoloing && !ensemble && hoveredRole == soloRole && (soloPhase == .running || soloPhase == .performing)
    }

    func callBandTogether() {
        guard canCallBand || (isSoloing && !ensemble && soloRole != nil) else { return }
        for index in actors.indices where actors[index].role != soloRole {
            actors[index].homeX = actors[index].x
            actors[index].homeY = actors[index].y
        }
        ensemble = true
        soloPhase = .running
        isSoloing = true
        band.setMuted(true)
        mouthUntil = 0
        particles.removeAll()
    }

    func isStageBound(_ role: BandRole) -> Bool {
        guard isSoloing else { return false }
        if ensemble { return soloPhase != .wandering }
        return soloRole == role && soloPhase != .wandering
    }

    func isPerforming(_ role: BandRole) -> Bool {
        isSoloing && soloPhase == .performing && (ensemble || soloRole == role)
    }

    func stageRect() -> CGRect {
        let width: CGFloat = 560
        let height: CGFloat = 168
        return CGRect(
            x: stageSize.width - width - 14,
            y: stageSize.height - height - 10,
            width: width,
            height: height
        )
    }

    func stageSpot(for role: BandRole) -> CGPoint {
        let stage = stageRect()
        let slot: CGFloat
        switch role {
        case .drummer: slot = 0.15
        case .guitarist: slot = 0.38
        case .singer: slot = 0.60
        case .keyboardist: slot = 0.84
        }
        return CGPoint(x: stage.minX + stage.width * slot, y: stage.minY + 62)
    }

    private func spawnActors() {
        actors = BandRole.allCases.enumerated().map { index, role in
            let slots = CGFloat(max(1, BandRole.allCases.count - 1))
            let x = stageSize.width * (0.14 + CGFloat(index) * (0.72 / slots))
            let y = stageSize.height * (0.62 + CGFloat(index % 2) * 0.12)
            return BandActor(
                role: role,
                x: x,
                y: y,
                targetX: x,
                targetY: y,
                facing: index == 1 ? -1 : 1,
                anim: Double(index) * 0.7,
                nextWanderAt: 0.4 + Double(index) * 0.5,
                homeX: x,
                homeY: y
            )
        }
        pickWanderTargets(force: true)
    }

    private func tick() {
        let media = CACurrentMediaTime()
        let dt = min(0.05, media - lastTick)
        lastTick = media
        now = media - clockStart
        updateBlink()
        updateParticles()
        decayMotion()
        mouthOpen = now < mouthUntil
        updateActors(dt: dt)

        if soloPhase == .performing {
            playSolo()
        } else if soloPhase == .wandering {
            playSilentGroove()
        }
        frame &+= 1
    }

    private func updateActors(dt: TimeInterval) {
        for index in actors.indices {
            let role = actors[index].role
            let speed = isPerforming(role) ? 2.0 : 1.0
            actors[index].anim += dt * speed

            if isStageBound(role) {
                switch soloPhase {
                case .running:
                    move(index: index, toward: stageSpot(for: role), speed: 280, dt: dt)
                case .performing:
                    let spot = stageSpot(for: role)
                    actors[index].x = spot.x
                    actors[index].y = spot.y
                    actors[index].facing = 1
                case .returning:
                    let home = CGPoint(x: actors[index].homeX, y: actors[index].homeY)
                    move(index: index, toward: home, speed: 160, dt: dt)
                case .wandering:
                    wander(index: index, dt: dt)
                }
            } else {
                wander(index: index, dt: dt)
            }
        }

        if soloPhase == .running, stageCrewArrived() {
            beginPerformance()
        }
        if soloPhase == .returning, stageCrewHome() {
            soloPhase = .wandering
            soloRole = nil
            ensemble = false
            isSoloing = false
            for index in actors.indices {
                actors[index].nextWanderAt = now + 0.4
            }
        }
    }

    private func stageCrewArrived() -> Bool {
        for actor in actors where isStageBound(actor.role) {
            let spot = stageSpot(for: actor.role)
            if hypot(actor.x - spot.x, actor.y - spot.y) >= 3 { return false }
        }
        return true
    }

    private func stageCrewHome() -> Bool {
        for actor in actors where isStageBound(actor.role) {
            if hypot(actor.x - actor.homeX, actor.y - actor.homeY) >= 3 { return false }
        }
        return true
    }

    private func wander(index: Int, dt: TimeInterval) {
        if now >= actors[index].nextWanderAt {
            pickTarget(index: index)
        }
        let target = CGPoint(x: actors[index].targetX, y: actors[index].targetY)
        move(index: index, toward: target, speed: 34, dt: dt)
        if distance(index, to: target) < 4 {
            actors[index].nextWanderAt = now + Double.random(in: 1.6...3.4)
        }
    }

    private func pickWanderTargets(force: Bool) {
        for index in actors.indices where force || now >= actors[index].nextWanderAt {
            pickTarget(index: index)
        }
    }

    private func pickTarget(index: Int) {
        let size = actors[index].role.size
        let marginX = size.width / 2 + 8
        let marginY = size.height / 2 + 8
        actors[index].targetX = CGFloat.random(in: marginX...(max(marginX + 1, stageSize.width - marginX)))
        actors[index].targetY = CGFloat.random(in: marginY...(max(marginY + 1, stageSize.height - marginY)))
        actors[index].nextWanderAt = now + Double.random(in: 2.0...4.2)
    }

    private func move(index: Int, toward target: CGPoint, speed: CGFloat, dt: TimeInterval) {
        let dx = target.x - actors[index].x
        let dy = target.y - actors[index].y
        let dist = max(0.001, hypot(dx, dy))
        let step = min(dist, speed * CGFloat(dt))
        actors[index].x += dx / dist * step
        actors[index].y += dy / dist * step
        if abs(dx) > 1.5 {
            actors[index].facing = dx >= 0 ? 1 : -1
        }
    }

    private func distance(_ index: Int, to point: CGPoint) -> CGFloat {
        hypot(point.x - actors[index].x, point.y - actors[index].y)
    }

    private func beginPerformance() {
        soloPhase = .performing
        band.setMuted(false)
        band.start()
        loopStart = now
        fired.removeAll()
        soloBeat = 0
        nextSoloBeatAt = now
        grooveEnd = now + 7.2
        idleStep = 0
    }

    private func playSolo() {
        if ensemble {
            playEnsemble()
            return
        }
        guard let role = soloRole else { return }
        switch role {
        case .keyboardist:
            playKeyboardSolo()
        case .singer:
            playSingerSolo()
        case .drummer, .guitarist:
            playGrooveSolo(role: role)
        }
    }

    private func playEnsemble() {
        let melody = self.melody
        let t = now - loopStart
        if t >= melody.length {
            mouthUntil = 0
            finishPerformance()
            return
        }
        for (index, note) in melody.notes.enumerated() where t >= note.start && !fired.contains(index) {
            fired.insert(index)
            band.play(.piano(midi: note.midi, duration: note.duration))
            band.play(.vocal(midi: note.midi, duration: note.duration))
            strikeKeys(whiteIndex: PianoKeys.whiteIndex(for: note.midi) % 8, midiHint: note.midi)
            mouthUntil = now + min(0.32, max(0.16, note.duration))
            spawnNote()
            spawnSingerNote()
        }
        let beat = 0.22
        while now >= nextSoloBeatAt {
            playDrumBeat(step: soloBeat, audible: true)
            playGuitarBeat(step: soloBeat, audible: true)
            soloBeat += 1
            nextSoloBeatAt += beat
        }
    }

    private func playKeyboardSolo() {
        let melody = self.melody
        let t = now - loopStart
        if t >= melody.length {
            finishPerformance()
            return
        }
        for (index, note) in melody.notes.enumerated() where t >= note.start && !fired.contains(index) {
            fired.insert(index)
            band.play(.piano(midi: note.midi, duration: note.duration))
            strikeKeys(whiteIndex: PianoKeys.whiteIndex(for: note.midi) % 8, midiHint: note.midi)
            spawnNote()
        }
    }

    private func playSingerSolo() {
        let melody = self.melody
        let t = now - loopStart
        if t >= melody.length {
            mouthUntil = 0
            finishPerformance()
            return
        }
        for (index, note) in melody.notes.enumerated() where t >= note.start && !fired.contains(index) {
            fired.insert(index)
            band.play(.vocal(midi: note.midi, duration: note.duration))
            mouthUntil = now + min(0.32, max(0.16, note.duration))
            spawnSingerNote()
        }
    }

    private func playGrooveSolo(role: BandRole) {
        if now >= grooveEnd {
            finishPerformance()
            return
        }
        let beat = 0.22
        while now >= nextSoloBeatAt {
            if role == .drummer {
                playDrumBeat(step: soloBeat, audible: true)
            } else {
                playGuitarBeat(step: soloBeat, audible: true)
            }
            soloBeat += 1
            nextSoloBeatAt += beat
        }
    }

    private func playSilentGroove() {
        guard now >= idleBeatAt else { return }
        idleBeatAt = now + 0.28
        idleStep += 1
        let white = Int.random(in: 0..<8)
        strikeKeys(whiteIndex: white, midiHint: white < 4 ? 60 : 72)
    }

    private func playDrumBeat(step: Int, audible: Bool) {
        let eighth = step % 8
        if audible { band.play(.hat) }
        if eighth == 0 || eighth == 4 {
            if audible { band.play(.kick) }
        }
        if eighth == 2 || eighth == 6 {
            if audible {
                band.play(.snare)
                band.play(.hat)
            }
        }
    }

    private func playGuitarBeat(step: Int, audible: Bool) {
        guard audible else { return }
        let eighth = step % 8
        if eighth == 0 || eighth == 3 || eighth == 6 {
            let root = guitarRoot(for: melody, at: now - loopStart)
            band.play(.guitar(midi: root, duration: 0.28))
            band.play(.guitar(midi: root + 7, duration: 0.24))
            if eighth == 0 {
                band.play(.guitar(midi: root + 12, duration: 0.2))
            }
        }
    }

    private func guitarRoot(for melody: Melody, at time: TimeInterval) -> Int {
        let nearby = melody.notes.last(where: { $0.start <= time + 0.05 }) ?? melody.notes.first
        let midi = (nearby?.midi ?? 60) - 12
        return min(max(midi, 48), 64)
    }

    private func finishPerformance() {
        band.setMuted(true)
        pressedVisual.removeAll()
        particles.removeAll()
        mouthUntil = 0
        mouthOpen = false
        soloPhase = .returning
        melodyIndex = (melodyIndex + 1) % Melody.all.count
    }

    private func strikeKeys(whiteIndex: Int, midiHint: Int) {
        pressedVisual = [whiteIndex]
        let x = (CGFloat(whiteIndex) + 0.5) / 8.0
        if midiHint < 67 {
            leftHandTarget = x
            leftHandDip = 1
        } else {
            rightHandTarget = x
            rightHandDip = 1
        }
    }

    private func spawnSingerNote() {
        guard let actor = actor(for: .singer) else { return }
        particles.append(
            MusicParticle(
                x: actor.x + 18,
                y: actor.y - 28,
                born: now,
                life: 1.05,
                glyph: ["♪", "♫"].randomElement() ?? "♪",
                drift: CGFloat.random(in: -8...12),
                color: Color(red: 0.95, green: 0.55, blue: 0.72)
            )
        )
        if particles.count > 12 {
            particles.removeFirst(particles.count - 12)
        }
    }

    private func spawnNote() {
        guard let actor = actor(for: .keyboardist) else { return }
        let glyphs = ["♪", "♫", "♩"]
        let colors = [
            Color(red: 0.45, green: 0.82, blue: 0.42),
            Color(red: 0.95, green: 0.55, blue: 0.72)
        ]
        particles.append(
            MusicParticle(
                x: actor.x + 28,
                y: actor.y - 18,
                born: now,
                life: 1.1,
                glyph: glyphs.randomElement() ?? "♪",
                drift: CGFloat.random(in: -10...10),
                color: colors.randomElement() ?? colors[0]
            )
        )
        if particles.count > 12 {
            particles.removeFirst(particles.count - 12)
        }
    }

    private func decayMotion() {
        leftHandDip *= 0.78
        rightHandDip *= 0.78
        if leftHandDip < 0.15 && rightHandDip < 0.15 {
            pressedVisual.removeAll()
        }
    }

    private func updateBlink() {
        if now >= nextBlinkAt {
            blinkUntil = now + 0.12
            nextBlinkAt = now + Double.random(in: 2.2...4.0)
        }
        if now < blinkUntil {
            let p = 1 - abs((blinkUntil - now) / 0.06 - 1)
            blink = CGFloat(max(0, min(1, p)))
        } else {
            blink = 0
        }
    }

    private func updateParticles() {
        particles.removeAll { now - $0.born > $0.life }
    }

    private func clampActors() {
        for index in actors.indices {
            let size = actors[index].role.size
            actors[index].x = min(max(actors[index].x, size.width / 2), stageSize.width - size.width / 2)
            actors[index].y = min(max(actors[index].y, size.height / 2), stageSize.height - size.height / 2)
        }
    }
}
