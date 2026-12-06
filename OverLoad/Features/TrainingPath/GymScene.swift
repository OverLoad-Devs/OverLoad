import QuartzCore
import SceneKit
import UIKit

/// Colors for the 3D gym, resolved from the app's named colors for one appearance.
struct GymScenePalette {
    let floor: UIColor
    let wall: UIColor
    let frame: UIColor
    let pad: UIColor
    let rubber: UIColor
    let chrome: UIColor
    let screen: UIColor
    let accent: UIColor
    let onAccent: UIColor
    let labelBackground: UIColor
    let labelText: UIColor

    static func resolve(dark: Bool) -> GymScenePalette {
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        func named(_ name: String, _ fallback: UIColor) -> UIColor {
            (UIColor(named: name) ?? fallback).resolvedColor(with: traits)
        }
        let accent = named("AppAccentFill", UIColor(red: 0.776, green: 0.957, blue: 0.196, alpha: 1))
        let onAccent = named("AppOnAccent", .black)
        let surface = named("AppSurface", dark ? UIColor(white: 0.12, alpha: 1) : .white)
        let text = named("AppText", dark ? .white : .black)
        if dark {
            return GymScenePalette(
                floor: UIColor(white: 0.17, alpha: 1), wall: UIColor(white: 0.11, alpha: 1),
                frame: UIColor(red: 0.45, green: 0.48, blue: 0.53, alpha: 1), pad: UIColor(white: 0.27, alpha: 1),
                rubber: UIColor(white: 0.09, alpha: 1), chrome: UIColor(white: 0.8, alpha: 1),
                screen: UIColor(white: 0.04, alpha: 1), accent: accent, onAccent: onAccent,
                labelBackground: surface.withAlphaComponent(0.94), labelText: text)
        }
        return GymScenePalette(
            floor: UIColor(red: 0.85, green: 0.86, blue: 0.83, alpha: 1),
            wall: named("AppBackground", UIColor(white: 0.96, alpha: 1)),
            frame: UIColor(red: 0.27, green: 0.29, blue: 0.33, alpha: 1), pad: UIColor(white: 0.17, alpha: 1),
            rubber: UIColor(white: 0.12, alpha: 1), chrome: UIColor(white: 0.72, alpha: 1),
            screen: UIColor(white: 0.1, alpha: 1), accent: accent, onAccent: onAccent,
            labelBackground: surface.withAlphaComponent(0.94), labelText: text)
    }
}

/// A small gym room built from SceneKit primitives. Each piece of setup equipment is a node
/// named `equipment.<rawValue>` that can be highlighted as selected. Owns its camera rig.
/// Used only from `GymSceneView`'s main-actor coordinator.
final class GymScene {
    static let defaultYaw: Float = 0.35
    static let defaultPitch: Float = 0.62
    static let defaultDistance: Float = 13.5
    static let yawRange: ClosedRange<Float> = -0.95...0.95
    static let distanceRange: ClosedRange<Float> = 9...17
    private static let nodePrefix = "equipment."
    private static let labelHeight: CGFloat = 0.5

    let scene = SCNScene()
    let cameraNode = SCNNode()
    private let yawNode = SCNNode()
    private let pitchNode = SCNNode()
    private let palette: GymScenePalette
    private var items: [TrainingEquipment: Item] = [:]
    /// With Reduce Motion, selection changes color but nothing moves.
    var reduceMotion: Bool

    private(set) var yaw = GymScene.defaultYaw
    private(set) var pitch = GymScene.defaultPitch
    private(set) var distance = GymScene.defaultDistance

    /// Floor positions (x, z) and turn for each piece, on a 3 × 3 layout.
    private static let layout: [(item: TrainingEquipment, x: Float, z: Float, turn: Float)] = [
        (.squatRack, -3.1, -2.3, 0), (.cableMachine, 0, -2.4, 0), (.pullUpBar, 3.1, -2.3, 0),
        (.barbell, -3.1, 0.1, 0), (.bench, 0, 0, .pi / 2), (.dumbbells, 3.1, 0, -0.3),
        (.legPress, -3.1, 2.3, 0.45), (.treadmill, 0, 2.3, 0), (.bike, 3.1, 2.3, -0.45)
    ]

    init(palette: GymScenePalette, reduceMotion: Bool) {
        self.palette = palette
        self.reduceMotion = reduceMotion
        buildRoom()
        buildLights()
        buildCamera()
        for entry in Self.layout { addItem(entry.item, x: entry.x, z: entry.z, turn: entry.turn) }
    }

    /// The equipment a hit-tested node belongs to, if any.
    static func equipment(for node: SCNNode) -> TrainingEquipment? {
        var current: SCNNode? = node
        while let candidate = current {
            if let name = candidate.name, name.hasPrefix(nodePrefix) {
                return TrainingEquipment(rawValue: String(name.dropFirst(nodePrefix.count)))
            }
            current = candidate.parent
        }
        return nil
    }

    // MARK: Selection

    func setSelection(_ selection: Set<TrainingEquipment>, animated: Bool) {
        for (equipment, item) in items where item.isSelected != selection.contains(equipment) {
            apply(item, selected: selection.contains(equipment), animated: animated)
        }
    }

    private func apply(_ item: Item, selected: Bool, animated: Bool) {
        item.isSelected = selected
        let duration: TimeInterval = animated ? 0.22 : 0
        let lift: Float = selected && !reduceMotion ? 0.08 : 0
        let scale: Float = selected && !reduceMotion ? 1.04 : 1
        item.model.removeAction(forKey: "selection")
        item.highlight.removeAction(forKey: "selection")
        if animated {
            let change = SCNAction.group([.move(to: SCNVector3(0, lift, 0), duration: duration),
                                          .scale(to: CGFloat(scale), duration: duration)])
            change.timingMode = .easeOut
            item.model.runAction(change, forKey: "selection")
            item.highlight.runAction(selected ? .fadeIn(duration: duration) : .fadeOut(duration: duration),
                                     forKey: "selection")
        } else {
            item.model.position = SCNVector3(0, lift, 0)
            item.model.scale = SCNVector3(scale, scale, scale)
            item.highlight.opacity = selected ? 1 : 0
        }
        SCNTransaction.begin()
        SCNTransaction.animationDuration = duration
        for material in item.materials { material.emission.intensity = selected ? 0.22 : 0 }
        SCNTransaction.commit()
        updateLabel(item)
    }

    // MARK: Camera

    func setCamera(yaw: Float, distance: Float, animated: Bool, duration: TimeInterval = 0.5) {
        self.yaw = min(max(yaw, Self.yawRange.lowerBound), Self.yawRange.upperBound)
        self.distance = min(max(distance, Self.distanceRange.lowerBound), Self.distanceRange.upperBound)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? duration : 0
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        yawNode.eulerAngles = SCNVector3(0, self.yaw, 0)
        pitchNode.eulerAngles = SCNVector3(-pitch, 0, 0)
        cameraNode.position = SCNVector3(0, 0, self.distance)
        SCNTransaction.commit()
    }

    func resetCamera(animated: Bool) {
        setCamera(yaw: Self.defaultYaw, distance: Self.defaultDistance, animated: animated)
    }

    /// A short sweep across the room so it reads as 3D the first time it appears.
    func playIntro() {
        setCamera(yaw: Self.defaultYaw - 0.55, distance: Self.defaultDistance + 1.5, animated: false)
        setCamera(yaw: Self.defaultYaw, distance: Self.defaultDistance, animated: true, duration: 1.4)
    }

    // MARK: Room, lights and camera

    private func buildRoom() {
        let floorGeometry = SCNBox(width: 9.8, height: 0.12, length: 7.8, chamferRadius: 0.04)
        floorGeometry.materials = [Self.material(palette.floor, specular: 0.05)]
        let floor = SCNNode(geometry: floorGeometry)
        floor.position = SCNVector3(0, -0.06, 0)
        scene.rootNode.addChildNode(floor)

        // Single-sided walls disappear when the camera swings behind them.
        let walls: [(width: CGFloat, position: SCNVector3, turn: Float)] = [
            (9.8, SCNVector3(0, 1.6, -3.9), 0),
            (7.8, SCNVector3(-4.9, 1.6, 0), .pi / 2),
            (7.8, SCNVector3(4.9, 1.6, 0), -.pi / 2)
        ]
        for wall in walls {
            let plane = SCNPlane(width: wall.width, height: 3.2)
            let material = Self.material(palette.wall, specular: 0)
            material.lightingModel = .lambert
            plane.materials = [material]
            let node = SCNNode(geometry: plane)
            node.position = wall.position
            node.eulerAngles = SCNVector3(0, wall.turn, 0)
            node.castsShadow = false
            scene.rootNode.addChildNode(node)
        }
        let stripe = SCNBox(width: 9.8, height: 0.06, length: 0.02, chamferRadius: 0)
        let stripeMaterial = SCNMaterial()
        stripeMaterial.lightingModel = .constant
        stripeMaterial.diffuse.contents = palette.accent
        stripe.materials = [stripeMaterial]
        let stripeNode = SCNNode(geometry: stripe)
        stripeNode.position = SCNVector3(0, 1.1, -3.88)
        stripeNode.castsShadow = false
        scene.rootNode.addChildNode(stripeNode)
    }

    private func buildLights() {
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 450
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let sun = SCNLight()
        sun.type = .directional
        sun.intensity = 850
        sun.castsShadow = true
        sun.shadowColor = UIColor(white: 0, alpha: 0.35)
        sun.shadowRadius = 4
        sun.shadowSampleCount = 8
        sun.shadowMapSize = CGSize(width: 2048, height: 2048)
        sun.automaticallyAdjustsShadowProjection = true
        let sunNode = SCNNode()
        sunNode.light = sun
        sunNode.eulerAngles = SCNVector3(-0.95, 0.55, 0)
        scene.rootNode.addChildNode(sunNode)

        let fill = SCNLight()
        fill.type = .directional
        fill.intensity = 300
        let fillNode = SCNNode()
        fillNode.light = fill
        fillNode.eulerAngles = SCNVector3(-0.5, -2.4, 0)
        scene.rootNode.addChildNode(fillNode)
    }

    private func buildCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 42
        camera.zNear = 0.1
        camera.zFar = 100
        cameraNode.camera = camera
        yawNode.position = SCNVector3(0, 0.6, 0.2)
        scene.rootNode.addChildNode(yawNode)
        yawNode.addChildNode(pitchNode)
        pitchNode.addChildNode(cameraNode)
        setCamera(yaw: yaw, distance: distance, animated: false)
    }

    // MARK: Equipment

    private final class Item {
        let title: String
        let model: SCNNode
        let highlight: SCNNode
        let label: SCNNode
        let materials: [SCNMaterial]
        var isSelected = false

        init(title: String, model: SCNNode, highlight: SCNNode, label: SCNNode, materials: [SCNMaterial]) {
            self.title = title
            self.model = model
            self.highlight = highlight
            self.label = label
            self.materials = materials
        }
    }

    /// Fresh materials per piece, so highlighting one piece never tints another.
    private struct Materials {
        let frame: SCNMaterial
        let pad: SCNMaterial
        let rubber: SCNMaterial
        let chrome: SCNMaterial
        let screen: SCNMaterial

        init(_ palette: GymScenePalette) {
            frame = GymScene.material(palette.frame, specular: 0.5)
            pad = GymScene.material(palette.pad, specular: 0.15)
            rubber = GymScene.material(palette.rubber, specular: 0.1)
            chrome = GymScene.material(palette.chrome, specular: 0.9)
            screen = GymScene.material(palette.screen, specular: 0.8)
        }

        var all: [SCNMaterial] { [frame, pad, rubber, chrome, screen] }
    }

    private func addItem(_ equipment: TrainingEquipment, x: Float, z: Float, turn: Float) {
        let materials = Materials(palette)
        for material in materials.all {
            material.emission.contents = palette.accent
            material.emission.intensity = 0
        }
        let built = Self.model(for: equipment, materials)

        let root = SCNNode()
        root.name = Self.nodePrefix + equipment.rawValue
        root.position = SCNVector3(x, 0, z)
        scene.rootNode.addChildNode(root)

        let turntable = SCNNode()
        turntable.eulerAngles = SCNVector3(0, turn, 0)
        root.addChildNode(turntable)
        let model = SCNNode()
        model.addChildNode(built.node)
        turntable.addChildNode(model)

        // Invisible volume so thin bars are still easy to tap.
        let hitGeometry = SCNBox(width: CGFloat(built.radius * 1.7), height: CGFloat(built.height + 0.3),
                                 length: CGFloat(built.radius * 1.7), chamferRadius: 0)
        let invisible = SCNMaterial()
        invisible.colorBufferWriteMask = []
        invisible.writesToDepthBuffer = false
        hitGeometry.materials = [invisible]
        let hitNode = SCNNode(geometry: hitGeometry)
        hitNode.position = SCNVector3(0, (built.height + 0.3) / 2, 0)
        hitNode.castsShadow = false
        turntable.addChildNode(hitNode)

        let highlight = Self.highlightRing(radius: built.radius, palette: palette)
        highlight.opacity = 0
        root.addChildNode(highlight)

        let plane = SCNPlane(width: 1, height: Self.labelHeight)
        let labelMaterial = SCNMaterial()
        labelMaterial.lightingModel = .constant
        labelMaterial.isDoubleSided = true
        labelMaterial.readsFromDepthBuffer = false
        labelMaterial.writesToDepthBuffer = false
        plane.materials = [labelMaterial]
        let label = SCNNode(geometry: plane)
        label.position = SCNVector3(0, built.height + 0.45, 0)
        label.constraints = [SCNBillboardConstraint()]
        label.renderingOrder = 10
        label.castsShadow = false
        root.addChildNode(label)

        let item = Item(title: equipment.title, model: model, highlight: highlight, label: label, materials: materials.all)
        items[equipment] = item
        updateLabel(item)
    }

    private func updateLabel(_ item: Item) {
        guard let plane = item.label.geometry as? SCNPlane else { return }
        let image = Self.labelImage(item.isSelected ? "✓ \(item.title)" : item.title, selected: item.isSelected,
                                    palette: palette)
        plane.width = Self.labelHeight * image.size.width / image.size.height
        plane.firstMaterial?.diffuse.contents = image
    }

    private static func labelImage(_ text: String, selected: Bool, palette: GymScenePalette) -> UIImage {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 40, weight: .semibold),
            .foregroundColor: selected ? palette.onAccent : palette.labelText
        ]
        let textSize = (text as NSString).size(withAttributes: attributes)
        let size = CGSize(width: ceil(textSize.width) + 48, height: ceil(textSize.height) + 24)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let shape = UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.height / 2)
            (selected ? palette.accent : palette.labelBackground).setFill()
            shape.fill()
            (text as NSString).draw(at: CGPoint(x: 24, y: 12), withAttributes: attributes)
        }
    }

    private static func highlightRing(radius: Float, palette: GymScenePalette) -> SCNNode {
        let node = SCNNode()
        let glow = SCNMaterial()
        glow.lightingModel = .constant
        glow.diffuse.contents = palette.accent
        let ring = SCNTube(innerRadius: CGFloat(radius - 0.07), outerRadius: CGFloat(radius), height: 0.012)
        ring.materials = [glow]
        let ringNode = SCNNode(geometry: ring)
        ringNode.position = SCNVector3(0, 0.008, 0)
        ringNode.castsShadow = false
        node.addChildNode(ringNode)

        let wash = SCNMaterial()
        wash.lightingModel = .constant
        wash.diffuse.contents = palette.accent
        wash.transparency = 0.2
        let disc = SCNCylinder(radius: CGFloat(radius - 0.07), height: 0.006)
        disc.materials = [wash]
        let discNode = SCNNode(geometry: disc)
        discNode.position = SCNVector3(0, 0.005, 0)
        discNode.castsShadow = false
        node.addChildNode(discNode)
        return node
    }

    // MARK: Models (meters; y is up, the user faces -z)

    private static func model(for equipment: TrainingEquipment, _ m: Materials) -> (node: SCNNode, height: Float, radius: Float) {
        switch equipment {
        case .dumbbells: return (dumbbellRack(m), 0.85, 1.05)
        case .barbell: return (barbell(m), 0.5, 1.3)
        case .bench: return (bench(m), 0.52, 0.8)
        case .squatRack: return (squatRack(m), 2.2, 1.05)
        case .pullUpBar: return (pullUpStation(m), 2.3, 0.9)
        case .cableMachine: return (cableMachine(m), 2.25, 1.05)
        case .legPress: return (legPress(m), 1.5, 1.2)
        case .treadmill: return (treadmill(m), 1.5, 1.1)
        case .bike: return (bike(m), 1.05, 0.85)
        case .bodyweight, .machines: return (SCNNode(), 0, 0.5)
        }
    }

    private static let alongX = SCNVector3(0, 0, Float.pi / 2)
    private static let alongZ = SCNVector3(Float.pi / 2, 0, 0)

    private static func dumbbellRack(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        for x: Float in [-0.85, 0.85] {
            root.addChildNode(box(0.07, 0.8, 0.6, m.frame, at: SCNVector3(x, 0.4, 0)))
        }
        let shelves: [(y: Float, z: Float)] = [(0.36, 0.12), (0.68, -0.14)]
        for (row, shelf) in shelves.enumerated() {
            root.addChildNode(box(1.76, 0.05, 0.26, m.frame, at: SCNVector3(0, shelf.y, shelf.z)))
            for index in 0..<4 {
                let radius = 0.05 + Float(index) * 0.009 + Float(row) * 0.012
                let x = -0.6 + Float(index) * 0.4
                root.addChildNode(dumbbell(radius: radius, at: SCNVector3(x, shelf.y + 0.025 + radius, shelf.z), m))
            }
        }
        return root
    }

    private static func dumbbell(radius: Float, at position: SCNVector3, _ m: Materials) -> SCNNode {
        let node = SCNNode()
        node.position = position
        node.addChildNode(cylinder(0.018, 0.26, m.chrome, at: SCNVector3(0, 0, 0), rotation: alongZ))
        for z: Float in [-0.15, 0.15] {
            node.addChildNode(cylinder(radius, 0.07, m.rubber, at: SCNVector3(0, 0, z), rotation: alongZ))
        }
        return node
    }

    private static func barbell(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        let y: Float = 0.255
        root.addChildNode(box(2.4, 0.03, 1.2, m.pad, at: SCNVector3(0, 0.015, 0)))
        root.addChildNode(cylinder(0.016, 1.5, m.chrome, at: SCNVector3(0, y, 0), rotation: alongX))
        for side: Float in [-1, 1] {
            root.addChildNode(cylinder(0.027, 0.42, m.chrome, at: SCNVector3(side * 0.96, y, 0), rotation: alongX))
            root.addChildNode(cylinder(0.04, 0.04, m.chrome, at: SCNVector3(side * 0.76, y, 0), rotation: alongX))
            root.addChildNode(cylinder(0.225, 0.06, m.rubber, at: SCNVector3(side * 0.82, y, 0), rotation: alongX))
            root.addChildNode(cylinder(0.18, 0.05, m.rubber, at: SCNVector3(side * 0.88, y, 0), rotation: alongX))
        }
        return root
    }

    private static func bench(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(box(0.34, 0.1, 1.25, m.pad, at: SCNVector3(0, 0.46, 0), chamfer: 0.04))
        root.addChildNode(box(0.1, 0.06, 1.1, m.frame, at: SCNVector3(0, 0.38, 0)))
        for z: Float in [-0.48, 0.48] {
            root.addChildNode(box(0.07, 0.36, 0.07, m.frame, at: SCNVector3(0, 0.2, z)))
            root.addChildNode(box(0.55, 0.05, 0.08, m.frame, at: SCNVector3(0, 0.025, z)))
        }
        return root
    }

    private static func squatRack(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        let height: Float = 2.2
        for x: Float in [-0.62, 0.62] {
            for z: Float in [-0.5, 0.5] {
                root.addChildNode(box(0.075, height, 0.075, m.frame, at: SCNVector3(x, height / 2, z)))
            }
            root.addChildNode(box(0.075, 0.075, 1.075, m.frame, at: SCNVector3(x, height - 0.04, 0)))
            root.addChildNode(box(0.1, 0.06, 1.25, m.frame, at: SCNVector3(x, 0.03, 0)))
            root.addChildNode(box(0.05, 0.05, 1.0, m.chrome, at: SCNVector3(x, 0.75, 0)))
            root.addChildNode(box(0.07, 0.1, 0.12, m.chrome, at: SCNVector3(x, 1.34, 0.58)))
        }
        for z: Float in [-0.5, 0.5] {
            root.addChildNode(box(1.32, 0.075, 0.075, m.frame, at: SCNVector3(0, height - 0.04, z)))
        }
        root.addChildNode(cylinder(0.016, 2.0, m.chrome, at: SCNVector3(0, 1.42, 0.6), rotation: alongX))
        for side: Float in [-1, 1] {
            root.addChildNode(cylinder(0.2, 0.05, m.rubber, at: SCNVector3(side * 0.85, 1.42, 0.6), rotation: alongX))
        }
        return root
    }

    private static func pullUpStation(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        for x: Float in [-0.6, 0.6] {
            root.addChildNode(box(0.08, 2.3, 0.08, m.frame, at: SCNVector3(x, 1.15, 0)))
            root.addChildNode(box(0.1, 0.06, 1.0, m.frame, at: SCNVector3(x, 0.03, 0)))
        }
        root.addChildNode(cylinder(0.022, 1.45, m.chrome, at: SCNVector3(0, 2.26, 0), rotation: alongX))
        root.addChildNode(box(1.2, 0.06, 0.06, m.frame, at: SCNVector3(0, 1.25, -0.06)))
        root.addChildNode(box(0.45, 0.6, 0.08, m.pad, at: SCNVector3(0, 1.25, -0.12), chamfer: 0.03))
        for x: Float in [-0.42, 0.42] {
            root.addChildNode(box(0.16, 0.07, 0.4, m.pad, at: SCNVector3(x, 1.55, 0.18), chamfer: 0.03))
        }
        return root
    }

    private static func cableMachine(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(box(1.1, 0.06, 1.0, m.frame, at: SCNVector3(0, 0.03, 0.1)))
        for x: Float in [-0.5, 0.5] {
            root.addChildNode(box(0.08, 2.2, 0.08, m.frame, at: SCNVector3(x, 1.1, -0.25)))
        }
        root.addChildNode(box(1.08, 0.08, 0.08, m.frame, at: SCNVector3(0, 2.2, -0.25)))
        root.addChildNode(box(0.08, 0.08, 0.5, m.frame, at: SCNVector3(0, 2.2, 0)))
        for x: Float in [-0.2, 0.2] {
            root.addChildNode(cylinder(0.012, 2.05, m.chrome, at: SCNVector3(x, 1.08, -0.25)))
        }
        root.addChildNode(box(0.34, 0.9, 0.16, m.rubber, at: SCNVector3(0, 0.52, -0.25)))
        root.addChildNode(cylinder(0.08, 0.04, m.chrome, at: SCNVector3(0, 2.12, 0.25), rotation: alongX))
        root.addChildNode(cylinder(0.006, 0.5, m.rubber, at: SCNVector3(0, 1.87, 0.25)))
        root.addChildNode(cylinder(0.018, 1.0, m.chrome, at: SCNVector3(0, 1.62, 0.25), rotation: alongX))
        root.addChildNode(box(0.06, 0.45, 0.06, m.frame, at: SCNVector3(0, 0.25, 0.6)))
        root.addChildNode(box(0.42, 0.08, 0.38, m.pad, at: SCNVector3(0, 0.5, 0.6), chamfer: 0.03))
        root.addChildNode(cylinder(0.06, 0.5, m.pad, at: SCNVector3(0, 0.7, 0.42), rotation: alongX))
        return root
    }

    private static func legPress(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        let incline = SCNVector3(0.75, 0, 0)
        root.addChildNode(box(0.8, 0.08, 2.1, m.frame, at: SCNVector3(0, 0.04, -0.1)))
        for x: Float in [-0.3, 0.3] {
            root.addChildNode(box(0.06, 0.06, 1.7, m.chrome, at: SCNVector3(x, 0.85, -0.35), rotation: incline))
        }
        root.addChildNode(box(0.75, 0.62, 0.06, m.frame, at: SCNVector3(0, 1.09, -0.61), rotation: incline))
        for side: Float in [-1, 1] {
            root.addChildNode(cylinder(0.03, 0.3, m.chrome, at: SCNVector3(side * 0.5, 1.2, -0.72), rotation: alongX))
            root.addChildNode(cylinder(0.2, 0.05, m.rubber, at: SCNVector3(side * 0.55, 1.2, -0.72), rotation: alongX))
        }
        root.addChildNode(box(0.1, 0.35, 0.1, m.frame, at: SCNVector3(0, 0.22, 0.6)))
        root.addChildNode(box(0.6, 0.1, 0.5, m.pad, at: SCNVector3(0, 0.42, 0.55), chamfer: 0.04))
        root.addChildNode(box(0.6, 0.75, 0.1, m.pad, at: SCNVector3(0, 0.75, 0.95), chamfer: 0.04,
                              rotation: SCNVector3(0.5, 0, 0)))
        return root
    }

    private static func treadmill(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(box(0.85, 0.18, 1.9, m.frame, at: SCNVector3(0, 0.12, 0.05), chamfer: 0.04))
        root.addChildNode(box(0.62, 0.02, 1.72, m.rubber, at: SCNVector3(0, 0.22, 0.08)))
        for x: Float in [-0.4, 0.4] {
            root.addChildNode(box(0.07, 1.15, 0.09, m.frame, at: SCNVector3(x, 0.72, -0.82), rotation: SCNVector3(0.15, 0, 0)))
            root.addChildNode(box(0.05, 0.05, 0.5, m.chrome, at: SCNVector3(x, 1.08, -0.5)))
        }
        let console = SCNVector3(-0.55, 0, 0)
        root.addChildNode(box(0.85, 0.32, 0.1, m.frame, at: SCNVector3(0, 1.32, -0.75), chamfer: 0.03, rotation: console))
        root.addChildNode(box(0.55, 0.2, 0.02, m.screen, at: SCNVector3(0, 1.35, -0.7), rotation: console))
        return root
    }

    private static func bike(_ m: Materials) -> SCNNode {
        let root = SCNNode()
        for z: Float in [-0.5, 0.5] {
            root.addChildNode(box(0.6, 0.06, 0.09, m.frame, at: SCNVector3(0, 0.03, z)))
        }
        root.addChildNode(box(0.09, 0.09, 1.05, m.frame, at: SCNVector3(0, 0.12, 0)))
        root.addChildNode(cylinder(0.26, 0.07, m.chrome, at: SCNVector3(0, 0.42, -0.42), rotation: alongX))
        root.addChildNode(cylinder(0.05, 0.16, m.chrome, at: SCNVector3(0, 0.42, -0.05), rotation: alongX))
        root.addChildNode(box(0.07, 0.75, 0.07, m.frame, at: SCNVector3(0, 0.55, 0.3), rotation: SCNVector3(0.3, 0, 0)))
        root.addChildNode(box(0.24, 0.07, 0.32, m.pad, at: SCNVector3(0, 0.93, 0.42), chamfer: 0.03))
        root.addChildNode(box(0.07, 0.85, 0.07, m.frame, at: SCNVector3(0, 0.6, -0.25), rotation: SCNVector3(-0.25, 0, 0)))
        root.addChildNode(cylinder(0.022, 0.52, m.pad, at: SCNVector3(0, 1.02, -0.37), rotation: alongX))
        return root
    }

    // MARK: Geometry helpers

    private static func material(_ color: UIColor, specular: CGFloat) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .blinn
        material.diffuse.contents = color
        material.specular.contents = UIColor(white: specular, alpha: 1)
        material.shininess = specular > 0.5 ? 40 : 8
        return material
    }

    private static func box(_ width: Float, _ height: Float, _ length: Float, _ material: SCNMaterial,
                            at position: SCNVector3, chamfer: Float = 0.012,
                            rotation: SCNVector3 = SCNVector3(0, 0, 0)) -> SCNNode {
        let geometry = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(length),
                              chamferRadius: CGFloat(min(chamfer, min(width, height, length) / 2)))
        geometry.materials = [material]
        let node = SCNNode(geometry: geometry)
        node.position = position
        node.eulerAngles = rotation
        return node
    }

    private static func cylinder(_ radius: Float, _ height: Float, _ material: SCNMaterial,
                                 at position: SCNVector3, rotation: SCNVector3 = SCNVector3(0, 0, 0)) -> SCNNode {
        let geometry = SCNCylinder(radius: CGFloat(radius), height: CGFloat(height))
        geometry.materials = [material]
        let node = SCNNode(geometry: geometry)
        node.position = position
        node.eulerAngles = rotation
        return node
    }
}
