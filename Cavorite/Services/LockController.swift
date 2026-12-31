import Combine
import Foundation
import LocalAuthentication
import SwiftUI

@MainActor
final class LockController: ObservableObject {
    @AppStorage("faceIDEnabled") var faceIDEnabled = false
    @AppStorage("lockWhenLeaving") var lockWhenLeaving = true
    @Published var isLocked = false
    @Published var lastError: String?

    func lockIfNeeded() {
        if faceIDEnabled {
            isLocked = true
        }
    }

    func handleScenePhase(_ phase: ScenePhase) {
        guard faceIDEnabled, lockWhenLeaving else { return }
        if phase != .active {
            isLocked = true
        }
    }

    func unlock() async {
        let context = LAContext()
        var error: NSError?
        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication
        do {
            let success = try await context.evaluatePolicy(policy, localizedReason: "Unlock Cavorite")
            if success {
                isLocked = false
                lastError = nil
            }
        } catch {
            lastError = error.localizedDescription
        }
    }
}
