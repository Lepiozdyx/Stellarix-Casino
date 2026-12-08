import CoreMotion
import Observation

/// Наклон устройства для параллакса звёздного неба. Разрешение не требуется.
@MainActor
@Observable
final class MotionManager {
    static let shared = MotionManager()

    private(set) var roll: Double = 0
    private(set) var pitch: Double = 0
    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var consumers = 0

    func start() {
        consumers += 1
        guard consumers == 1, manager.isDeviceMotionAvailable,
              UserDefaults.standard.bool(SettingsKey.parallax, default: true) else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            // Плавное сглаживание
            self.roll = self.roll * 0.85 + motion.attitude.roll * 0.15
            self.pitch = self.pitch * 0.85 + (motion.attitude.pitch - 0.8) * 0.15
        }
    }

    func stop() {
        consumers = max(0, consumers - 1)
        guard consumers == 0 else { return }
        manager.stopDeviceMotionUpdates()
        roll = 0
        pitch = 0
    }

    func refreshSetting() {
        if UserDefaults.standard.bool(SettingsKey.parallax, default: true) {
            if consumers > 0, !manager.isDeviceMotionActive {
                consumers -= 1
                start()
            }
        } else {
            manager.stopDeviceMotionUpdates()
            roll = 0
            pitch = 0
        }
    }
}
