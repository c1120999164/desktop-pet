import AVFoundation
import Darwin
import Foundation

enum BandHit {
    case piano(midi: Int, duration: TimeInterval)
    case bass(midi: Int, duration: TimeInterval)
    case guitar(midi: Int, duration: TimeInterval)
    case vocal(midi: Int, duration: TimeInterval)
    case kick
    case snare
    case hat
}

final class BandEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let lock = NSLock()
    private var voices = [Voice](repeating: Voice(), count: maxVoices)
    private var sampleRate: Double = 44100
    private var mutedFlag = true
    private var started = false
    private var noiseState: UInt32 = 0xA341316C

    private static let maxVoices = 16

    private enum Kind {
        case piano, bass, guitar, vocal, kick, snare, hat
    }

    private struct Voice {
        var active = false
        var gen: UInt32 = 0
        var kind: Kind = .piano
        var frequency = 261.63
        var age = 0.0
        var duration = 0.3
        var released = false
        var phase = 0.0
        var extra = 0.0
    }

    func start() {
        guard !started else { return }
        let hwFormat = engine.outputNode.inputFormat(forBus: 0)
        sampleRate = hwFormat.sampleRate > 0 ? hwFormat.sampleRate : 44100
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) ?? hwFormat

        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            self.render(frameCount: Int(frameCount), audioBufferList: audioBufferList)
            return noErr
        }
        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.9

        do {
            try engine.start()
            started = true
        } catch {
            NSLog("BandEngine failed to start: \(error.localizedDescription)")
        }
    }

    func setMuted(_ muted: Bool) {
        lock.lock()
        mutedFlag = muted
        if muted {
            for i in voices.indices { voices[i].active = false }
        }
        lock.unlock()
    }

    func play(_ hit: BandHit) {
        lock.lock()
        let muted = mutedFlag
        lock.unlock()
        guard !muted else { return }

        start()
        lock.lock()
        var slot = voices.firstIndex(where: { !$0.active })
        if slot == nil {
            slot = voices.indices.max(by: { voices[$0].age < voices[$1].age })
        }
        if let index = slot {
            voices[index] = makeVoice(hit, gen: voices[index].gen &+ 1)
        }
        lock.unlock()
    }

    private func makeVoice(_ hit: BandHit, gen: UInt32) -> Voice {
        switch hit {
        case .piano(let midi, let duration):
            return Voice(active: true, gen: gen, kind: .piano, frequency: freq(midi), age: 0, duration: max(0.12, duration), extra: 1)
        case .bass(let midi, let duration):
            return Voice(active: true, gen: gen, kind: .bass, frequency: freq(midi), age: 0, duration: max(0.16, duration), extra: 0.6)
        case .guitar(let midi, let duration):
            return Voice(active: true, gen: gen, kind: .guitar, frequency: freq(midi), age: 0, duration: max(0.12, duration), extra: 1)
        case .vocal(let midi, let duration):
            return Voice(active: true, gen: gen, kind: .vocal, frequency: freq(midi), age: 0, duration: max(0.14, duration), extra: 0)
        case .kick:
            return Voice(active: true, gen: gen, kind: .kick, frequency: 92, age: 0, duration: 0.18, extra: 0)
        case .snare:
            return Voice(active: true, gen: gen, kind: .snare, frequency: 180, age: 0, duration: 0.14, extra: 0)
        case .hat:
            return Voice(active: true, gen: gen, kind: .hat, frequency: 800, age: 0, duration: 0.05, extra: 0)
        }
    }

    private func freq(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }

    private func render(frameCount: Int, audioBufferList: UnsafeMutablePointer<AudioBufferList>) {
        let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
        let dt = 1.0 / sampleRate

        lock.lock()
        var local = voices
        let muted = mutedFlag
        lock.unlock()

        var anyActive = false
        if !muted {
            for voice in local where voice.active {
                anyActive = true
                break
            }
        }

        guard let outPtr = abl.first?.mData?.assumingMemoryBound(to: Float.self) else { return }

        if !anyActive {
            memset(outPtr, 0, frameCount * MemoryLayout<Float>.size)
        } else {
            for frame in 0..<frameCount {
                var mix = 0.0
                for i in 0..<Self.maxVoices where local[i].active {
                    mix += sample(voice: &local[i], dt: dt)
                }
                outPtr[frame] = Float(tanh(mix * 0.85) * 0.62)
            }
            for i in 0..<Self.maxVoices where local[i].active {
                if local[i].age > local[i].duration + 0.45 {
                    local[i].active = false
                }
            }
        }

        lock.lock()
        for i in 0..<Self.maxVoices {
            if voices[i].gen != local[i].gen { continue }
            voices[i] = local[i]
        }
        lock.unlock()
    }

    private func sample(voice: inout Voice, dt: Double) -> Double {
        if voice.age >= voice.duration {
            voice.released = true
        }
        let t = voice.age
        let twoPi = 2.0 * Double.pi
        var wave = 0.0

        switch voice.kind {
        case .piano:
            let env = min(1, t / 0.008) * exp(-t * 2.1) * (voice.released ? exp(-(t - voice.duration) * 8) : 1)
            wave = tone(freq: voice.frequency, phase: voice.phase, bright: 1.0) * 0.34 * env
            if voice.extra > 0.001 {
                wave += noise() * voice.extra * 0.08
                voice.extra *= 0.92
            }
        case .bass:
            let env = min(1, t / 0.01) * exp(-t * 1.6) * (voice.released ? exp(-(t - voice.duration) * 7) : 1)
            wave = (sin(twoPi * voice.frequency * voice.phase) + 0.35 * sin(twoPi * voice.frequency * 2 * voice.phase)) * 0.42 * env
        case .guitar:
            let env = min(1, t / 0.004) * exp(-t * 3.4) * (voice.released ? exp(-(t - voice.duration) * 9) : 1)
            wave = tone(freq: voice.frequency, phase: voice.phase, bright: 1.25) * 0.22 * env
            if voice.extra > 0.001 {
                wave += noise() * voice.extra * 0.06
                voice.extra *= 0.88
            }
        case .vocal:
            let env = min(1, t / 0.03) * exp(-t * 1.1) * (voice.released ? exp(-(t - voice.duration) * 6) : 1)
            let vib = 1.0 + 0.012 * sin(twoPi * 5.5 * t)
            wave = sin(twoPi * voice.frequency * vib * voice.phase) * 0.20 * env
            wave += sin(twoPi * voice.frequency * 2 * voice.phase) * 0.04 * env
        case .kick:
            let env = exp(-t * 14)
            let f = 92.0 * exp(-t * 8)
            wave = sin(twoPi * f * voice.phase) * 0.70 * env
        case .snare:
            let env = exp(-t * 18)
            wave = (noise() * 0.55 + sin(twoPi * 180 * voice.phase) * 0.25) * env
        case .hat:
            let env = exp(-t * 42)
            wave = noise() * 0.22 * env
        }

        voice.phase += dt
        voice.age += dt
        return wave
    }

    private func tone(freq: Double, phase: Double, bright: Double) -> Double {
        let twoPi = 2.0 * Double.pi
        return sin(twoPi * freq * phase)
            + 0.40 * bright * sin(twoPi * freq * 2 * phase)
            + 0.22 * bright * sin(twoPi * freq * 3 * phase)
            + 0.12 * sin(twoPi * freq * 4 * phase)
    }

    private func noise() -> Double {
        noiseState = noiseState &* 1664525 &+ 1013904223
        return Double(Int32(bitPattern: noiseState)) / Double(Int32.max)
    }
}
