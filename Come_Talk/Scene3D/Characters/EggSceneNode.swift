//
//  EggSceneNode.swift
//  Come_Talk
//
//  SceneKit 未孵化蛋 — 虹彩球體 + 呼吸光暈。
//

import SceneKit

@MainActor
enum EggSceneNode {
    static func makeNode(name: String = "Aria") -> SCNNode {
        let root = SCNNode()
        root.name = "eggRoot"

        let glowSphere = SCNSphere(radius: 1.4)
        let glowMaterial = SCNMaterial()
        glowMaterial.diffuse.contents = IslandSceneColors.eggGlow.withAlphaComponent(0.25)
        glowMaterial.emission.contents = IslandSceneColors.eggGlow.withAlphaComponent(0.35)
        glowMaterial.transparency = 0.6
        glowSphere.materials = [glowMaterial]
        let glowNode = SCNNode(geometry: glowSphere)
        glowNode.name = "eggGlow"
        root.addChildNode(glowNode)

        let eggSphere = SCNSphere(radius: 1.0)
        let eggMaterial = SCNMaterial()
        eggMaterial.diffuse.contents = UIColor.white.withAlphaComponent(0.85)
        eggMaterial.emission.contents = IslandSceneColors.eggBlue.withAlphaComponent(0.2)
        eggMaterial.roughness.contents = 0.15
        eggMaterial.metalness.contents = 0.1
        eggMaterial.lightingModel = .physicallyBased
        eggSphere.materials = [eggMaterial]
        let eggNode = SCNNode(geometry: eggSphere)
        eggNode.name = "eggBody"
        root.addChildNode(eggNode)

        let text = SCNText(string: name, extrusionDepth: 0.02)
        text.font = UIFont.systemFont(ofSize: 0.18, weight: .medium)
        text.flatness = 0.1
        let textMaterial = SCNMaterial()
        textMaterial.diffuse.contents = IslandSceneColors.primaryFixedDim.withAlphaComponent(0.5)
        text.materials = [textMaterial]
        let textNode = SCNNode(geometry: text)
        let (minBound, maxBound) = textNode.boundingBox
        let textWidth = maxBound.x - minBound.x
        textNode.position = SCNVector3(-textWidth / 2, 0.05, 0.52)
        textNode.scale = SCNVector3(0.35, 0.35, 0.35)
        eggNode.addChildNode(textNode)

        startAnimations(on: root, glowNode: glowNode, eggNode: eggNode)
        return root
    }

    private static func startAnimations(on root: SCNNode, glowNode: SCNNode, eggNode: SCNNode) {
        let floatUp = SCNAction.moveBy(x: 0, y: 0.25, z: 0, duration: 1.5)
        let floatDown = SCNAction.moveBy(x: 0, y: -0.25, z: 0, duration: 1.5)
        floatUp.timingMode = .easeInEaseOut
        floatDown.timingMode = .easeInEaseOut
        root.runAction(.repeatForever(.sequence([floatUp, floatDown])))

        let breatheUp = SCNAction.scale(to: 1.04, duration: 1.25)
        let breatheDown = SCNAction.scale(to: 1.0, duration: 1.25)
        breatheUp.timingMode = .easeInEaseOut
        breatheDown.timingMode = .easeInEaseOut
        eggNode.runAction(.repeatForever(.sequence([breatheUp, breatheDown])))

        let glowUp = SCNAction.scale(to: 1.08, duration: 1.0)
        let glowDown = SCNAction.scale(to: 1.0, duration: 1.0)
        glowUp.timingMode = .easeInEaseOut
        glowDown.timingMode = .easeInEaseOut
        glowNode.runAction(.repeatForever(.sequence([glowUp, glowDown])))
    }
}
