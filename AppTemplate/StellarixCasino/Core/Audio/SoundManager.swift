import AVFoundation

final class SoundManager: @unchecked Sendable {
    static let shared = SoundManager()

    enum Effect: CaseIterable, Sendable {
        case spin, reelStop, tap, success, error, chip, whoosh
    }

    // Плееры и позиции в пуле используются только в этой очереди.
    private let audioQueue = DispatchQueue(label: "com.stellarix.casino.audio", qos: .userInitiated)
    private var players: [Effect: [AVAudioPlayer]] = [:]
    private var cursor: [Effect: Int] = [:]

    private init() {
        audioQueue.async { self.preparePlayers() }
    }

    private func preparePlayers() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for effect in Effect.allCases {
            let data = Self.wav(for: effect)
            players[effect] = (0..<3).compactMap { _ in
                let p = try? AVAudioPlayer(data: data)
                p?.volume = Self.volume(for: effect)
                p?.prepareToPlay()
                return p
            }
        }
    }

    func play(_ effect: Effect) {
        audioQueue.async {
            guard UserDefaults.standard.bool(SettingsKey.sound, default: true),
                  let pool = self.players[effect], !pool.isEmpty else { return }
            let index = (self.cursor[effect] ?? 0) % pool.count
            self.cursor[effect] = index + 1
            let player = pool[index]
            player.currentTime = 0
            player.play()
        }
    }

    private static func volume(for effect: Effect) -> Float {
        switch effect {
        case .reelStop, .tap: 0.35
        case .error: 0.3
        default: 0.45
        }
    }

    // MARK: - Синтез

    private static let rate = 44_100.0

    private static func wav(for effect: Effect) -> Data {
        var samples: [Double] = []
        switch effect {
        case .spin:
            samples = sweep(from: 220, to: 880, duration: 0.28, wave: sine)
        case .reelStop:
            samples = tone(frequency: 180, duration: 0.07, decay: 40, wave: square)
                .enumerated().map { $0.element * 0.6 + noise() * 0.1 * exp(-Double($0.offset) / 400) }
        case .tap:
            samples = tone(frequency: 1400, duration: 0.03, decay: 120, wave: sine)
        case .success:
            samples = [523.25, 659.25, 783.99, 1046.5].flatMap { tone(frequency: $0, duration: 0.11, decay: 14, wave: sine) }
        case .error:
            samples = tone(frequency: 150, duration: 0.18, decay: 10, wave: triangle) + tone(frequency: 120, duration: 0.2, decay: 10, wave: triangle)
        case .chip:
            samples = tone(frequency: 2093, duration: 0.12, decay: 30, wave: sine).enumerated().map {
                $0.element + 0.5 * sin(2 * .pi * 3136 * Double($0.offset) / rate) * exp(-30 * Double($0.offset) / rate)
            }
        case .whoosh:
            samples = (0..<Int(rate * 0.35)).map { i in
                let t = Double(i) / (rate * 0.35)
                return noise() * sin(.pi * t) * 0.35
            }
        }
        return encode(samples)
    }

    private static func sine(_ phase: Double) -> Double { sin(phase) }
    private static func square(_ phase: Double) -> Double { sin(phase) >= 0 ? 0.6 : -0.6 }
    private static func triangle(_ phase: Double) -> Double { 2 / .pi * asin(sin(phase)) }
    private static func noise() -> Double { Double.random(in: -1...1) }

    private static func tone(frequency: Double, duration: Double, decay: Double, wave: (Double) -> Double) -> [Double] {
        let count = Int(rate * duration)
        return (0..<count).map { i in
            let t = Double(i) / rate
            let attack = min(1, Double(i) / 200)
            return wave(2 * .pi * frequency * t) * exp(-decay * t) * attack
        }
    }

    private static func sweep(from f0: Double, to f1: Double, duration: Double, wave: (Double) -> Double) -> [Double] {
        let count = Int(rate * duration)
        var phase = 0.0
        return (0..<count).map { i in
            let t = Double(i) / Double(count)
            phase += 2 * .pi * (f0 + (f1 - f0) * t) / rate
            return wave(phase) * sin(.pi * t) * 0.8
        }
    }

    private static func encode(_ samples: [Double]) -> Data {
        var data = Data()
        let byteCount = samples.count * 2
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + byteCount))
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8)); append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(rate)); append(UInt32(rate * 2)); append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: Array("data".utf8)); append(UInt32(byteCount))
        for s in samples {
            append(Int16(max(-1, min(1, s)) * Double(Int16.max) * 0.9))
        }
        return data
    }
}
