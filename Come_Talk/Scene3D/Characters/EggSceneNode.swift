//
//  EggSceneNode.swift
//  Come_Talk
//
//  SceneKit 未孵化蛋 — Models/egg.usdz。
//

import SceneKit
import UIKit

@MainActor
enum EggSceneNode {
    private static let usdzResourceName = "egg"
    /// 比一個島嶼格子（1.0）再小一點
    private static let targetHeight: Float = 0.78

    /// 島面頂部世界 Y（方塊 y=1 頂面 = 2.0）
    static let islandSurfaceY: Float = 2.0
    /// 略浮於島面上方
    static let hoverOffset: Float = 0.18

    static func makeNode(name: String = "Aria") -> SCNNode {
        let root = SCNNode()
        root.name = "eggRoot"

        guard let model = SceneUSDZLoader.loadContentNode(
            named: usdzResourceName,
            targetHeight: targetHeight,
            alignFeetToGround: true
        ) else {
            return root
        }

        model.name = "eggBody"
        IslandSceneArt.applyHeroEggMaterials(to: model)
        IslandSceneArt.attachContactShadow(to: root, radius: 0.42, opacity: 0.24)
        root.addChildNode(model)

        if !name.isEmpty {
            attachNameLabel(name, to: model)
        }

        startAnimations(on: root, eggNode: model)
        return root
    }

    private static func attachNameLabel(_ name: String, to parent: SCNNode) {
        let text = SCNText(string: name, extrusionDepth: 0.02)
        text.font = UIFont.systemFont(ofSize: 0.12, weight: .medium)
        text.flatness = 0.1
        let textMaterial = SCNMaterial()
        textMaterial.diffuse.contents = IslandSceneColors.primaryFixedDim.withAlphaComponent(0.55)
        text.materials = [textMaterial]
        let textNode = SCNNode(geometry: text)
        let (minBound, maxBound) = textNode.boundingBox
        let textWidth = maxBound.x - minBound.x
        textNode.position = SCNVector3(-textWidth / 2, targetHeight * 0.35, 0.22)
        textNode.scale = SCNVector3(0.28, 0.28, 0.28)
        parent.addChildNode(textNode)
    }

    private static func startAnimations(on root: SCNNode, eggNode: SCNNode) {
        let floatUp = SCNAction.moveBy(x: 0, y: 0.1, z: 0, duration: 1.5)
        let floatDown = SCNAction.moveBy(x: 0, y: -0.1, z: 0, duration: 1.5)
        floatUp.timingMode = .easeInEaseOut
        floatDown.timingMode = .easeInEaseOut
        root.runAction(.repeatForever(.sequence([floatUp, floatDown])))

        let breatheUp = SCNAction.scale(by: 1.04, duration: 1.25)
        let breatheDown = SCNAction.scale(by: 1.0 / 1.04, duration: 1.25)
        breatheUp.timingMode = .easeInEaseOut
        breatheDown.timingMode = .easeInEaseOut
        eggNode.runAction(.repeatForever(.sequence([breatheUp, breatheDown])))
    }
}
