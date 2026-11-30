//
//  DecorationThumbnailSceneView.swift
//  Come_Talk
//
//  首頁裝飾物欄用的迷你 SceneKit 預覽。
//

import Metal
import SceneKit
import SwiftUI
import UIKit

enum DecorationThumbnailKind: String, CaseIterable, Identifiable {
    case bench
    case lamp
    case path
    case tree

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bench: return "長椅"
        case .lamp: return "路燈"
        case .path: return "道路"
        case .tree: return "樹木"
        }
    }

    func count(in inventory: IslandDecorationInventory) -> Int {
        switch self {
        case .bench: return inventory.benchCount
        case .lamp: return inventory.lampCount
        case .path: return inventory.pathCount
        case .tree: return inventory.treeCount
        }
    }
}

struct DecorationThumbnailSceneView: UIViewRepresentable {
    let kind: DecorationThumbnailKind
    var isExpanded: Bool = false

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let scene = Self.makeScene(kind: kind)
        view.scene = scene
        view.backgroundColor = .clear
        view.isOpaque = false
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 30
        view.isPlaying = true
        view.isUserInteractionEnabled = false
        context.coordinator.contentNode = scene.rootNode.childNode(withName: "thumbnailContent", recursively: false)
        context.coordinator.isExpanded = isExpanded
        Self.applyPresentation(
            to: context.coordinator.contentNode,
            isExpanded: isExpanded,
            animated: false
        )
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        guard context.coordinator.isExpanded != isExpanded else { return }
        context.coordinator.isExpanded = isExpanded
        Self.applyPresentation(
            to: context.coordinator.contentNode,
            isExpanded: isExpanded,
            animated: true
        )
    }

    final class Coordinator {
        var contentNode: SCNNode?
        var isExpanded = false
    }

    // MARK: - Scene

    private static let compactYaw: Float = .pi / 4 // 45° 向右
    private static let spinActionKey = "thumbnailSpin"

    static func makeScene(kind: DecorationThumbnailKind) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor.clear

        let content = SCNNode()
        content.name = "thumbnailContent"
        content.addChildNode(makeModel(kind: kind))
        scene.rootNode.addChildNode(content)

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 38
        camera.camera?.zNear = 0.01
        camera.camera?.zFar = 20
        camera.position = SCNVector3(1.15, 1.05, 1.45)
        camera.look(at: SCNVector3(0, 0.35, 0))
        scene.rootNode.addChildNode(camera)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(white: 0.72, alpha: 1)
        ambient.light?.intensity = 600
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.color = UIColor.white
        key.light?.intensity = 700
        key.eulerAngles = SCNVector3(-0.9, 0.55, 0)
        scene.rootNode.addChildNode(key)

        return scene
    }

    static func applyPresentation(
        to content: SCNNode?,
        isExpanded: Bool,
        animated: Bool
    ) {
        guard let content else { return }
        content.removeAction(forKey: spinActionKey)

        if isExpanded {
            let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 8)
            content.runAction(.repeatForever(spin), forKey: spinActionKey)
        } else if animated {
            let settle = SCNAction.rotateTo(
                x: 0,
                y: CGFloat(compactYaw),
                z: 0,
                duration: 0.28,
                usesShortestUnitArc: true
            )
            settle.timingMode = .easeInEaseOut
            content.runAction(settle, forKey: spinActionKey)
        } else {
            content.eulerAngles.y = compactYaw
        }
    }

    private static func makeModel(kind: DecorationThumbnailKind) -> SCNNode {
        switch kind {
        case .bench:
            let node = IslandDecorationNodeFactory.makeNode(kind: .bench)
            node.scale = SCNVector3(1.15, 1.15, 1.15)
            return node
        case .lamp:
            let node = IslandDecorationNodeFactory.makeNode(kind: .lamp)
            node.scale = SCNVector3(0.95, 0.95, 0.95)
            return node
        case .path:
            return makePathTile()
        case .tree:
            let node = IslandDecorationNodeFactory.makeNode(kind: .smallTree)
            node.scale = SCNVector3(1.05, 1.05, 1.05)
            return node
        }
    }

    private static func makePathTile() -> SCNNode {
        let block = IslandVoxelNodeFactory.makeBlockNode(
            at: VoxelCoord(x: 0, y: 1, z: 0),
            allBlocks: [VoxelCoord(x: 0, y: 1, z: 0)],
            surface: .path,
            highlight: .none
        )
        block.position = SCNVector3(0, 0.15, 0)
        block.scale = SCNVector3(0.55, 0.55, 0.55)
        return block
    }
}

// MARK: - 靜態縮圖快取

/// 未選取的裝飾物只顯示一次性渲染的截圖，不再各自開一個 SCNView 持續渲染。
@MainActor
enum DecorationThumbnailImageCache {
    private static var images: [DecorationThumbnailKind: UIImage] = [:]

    static func image(for kind: DecorationThumbnailKind, pointSize: CGFloat = 60) -> UIImage? {
        if let cached = images[kind] { return cached }
        guard let device = MTLCreateSystemDefaultDevice() else { return nil }

        let scene = DecorationThumbnailSceneView.makeScene(kind: kind)
        let content = scene.rootNode.childNode(withName: "thumbnailContent", recursively: false)
        DecorationThumbnailSceneView.applyPresentation(to: content, isExpanded: false, animated: false)

        let renderer = SCNRenderer(device: device, options: nil)
        renderer.scene = scene
        renderer.pointOfView = scene.rootNode.childNodes.first { $0.camera != nil }
        let scale = UIScreen.main.scale
        let side = pointSize * scale
        let raw = renderer.snapshot(atTime: 0, with: CGSize(width: side, height: side), antialiasingMode: .multisampling4X)
        guard let cgImage = raw.cgImage else { return nil }
        let image = UIImage(cgImage: cgImage, scale: scale, orientation: .up)
        images[kind] = image
        return image
    }
}
