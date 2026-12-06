import SceneKit
import SwiftUI
import UIKit

/// The interactive 3D gym. Tap a piece of equipment to toggle it; drag sideways to turn the room
/// and pinch to zoom. Vertical drags pass through so the page still scrolls.
struct GymSceneView: UIViewRepresentable {
    let selection: Set<TrainingEquipment>
    /// Changing this value animates the camera back to its starting view.
    var resetToken = 0
    let onTap: (TrainingEquipment) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onTap: onTap) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = false
        view.isPlaying = true
        view.allowsCameraControl = false
        context.coordinator.attach(to: view)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.update(selection: selection,
                                   dark: context.environment.colorScheme == .dark,
                                   reduceMotion: context.environment.accessibilityReduceMotion,
                                   resetToken: resetToken)
    }

    @MainActor final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTap: (TrainingEquipment) -> Void
        private weak var view: SCNView?
        private var gym: GymScene?
        private var isDark: Bool?
        private var resetToken: Int?
        private let orbit: UIPanGestureRecognizer

        init(onTap: @escaping (TrainingEquipment) -> Void) {
            self.onTap = onTap
            orbit = UIPanGestureRecognizer()
            super.init()
        }

        func attach(to view: SCNView) {
            self.view = view
            let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
            view.addGestureRecognizer(tap)
            orbit.addTarget(self, action: #selector(handleOrbit(_:)))
            orbit.maximumNumberOfTouches = 1
            orbit.delegate = self
            view.addGestureRecognizer(orbit)
            let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
            view.addGestureRecognizer(pinch)
        }

        /// Rebuilds the scene when the appearance changes (keeping the camera), otherwise animates
        /// only the pieces whose selection changed.
        func update(selection: Set<TrainingEquipment>, dark: Bool, reduceMotion: Bool, resetToken: Int) {
            guard let view else { return }
            if let gym, isDark == dark {
                gym.reduceMotion = reduceMotion
                gym.setSelection(selection, animated: true)
            } else {
                let previous = gym
                let scene = GymScene(palette: .resolve(dark: dark), reduceMotion: reduceMotion)
                if let previous {
                    scene.setCamera(yaw: previous.yaw, distance: previous.distance, animated: false)
                }
                scene.setSelection(selection, animated: false)
                view.scene = scene.scene
                view.pointOfView = scene.cameraNode
                gym = scene
                isDark = dark
                if previous == nil && !reduceMotion { scene.playIntro() }
            }
            if let last = self.resetToken, last != resetToken { gym?.resetCamera(animated: !reduceMotion) }
            self.resetToken = resetToken
        }

        @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view else { return }
            let results = view.hitTest(gesture.location(in: view),
                                       options: [.searchMode: SCNHitTestSearchMode.all.rawValue])
            for result in results {
                if let item = GymScene.equipment(for: result.node) {
                    onTap(item)
                    return
                }
            }
        }

        @objc private func handleOrbit(_ gesture: UIPanGestureRecognizer) {
            guard let gym, let view = gesture.view else { return }
            let translation = gesture.translation(in: view)
            gesture.setTranslation(.zero, in: view)
            gym.setCamera(yaw: gym.yaw - Float(translation.x) * 0.008, distance: gym.distance, animated: false)
        }

        @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let gym, gesture.scale > 0 else { return }
            gym.setCamera(yaw: gym.yaw, distance: gym.distance / Float(gesture.scale), animated: false)
            gesture.scale = 1
        }

        /// Only mostly-horizontal drags turn the room, so vertical drags scroll the page.
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer === orbit else { return true }
            let velocity = orbit.velocity(in: orbit.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}

#Preview("Light") {
    @Previewable @State var selection: Set<TrainingEquipment> = [.squatRack, .bench, .dumbbells]
    GymSceneView(selection: selection) { item in
        if selection.remove(item) == nil { selection.insert(item) }
    }
    .frame(height: 340)
    .background(AppTheme.surface)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    GymSceneView(selection: [.treadmill, .cableMachine]) { _ in }
        .frame(height: 340)
        .background(AppTheme.surface)
        .preferredColorScheme(.dark)
}
