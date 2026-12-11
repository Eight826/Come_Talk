//
//  MascotBodyFactory.swift
//  Come_Talk
//
//  從 Models/*.usdz 載入四種吉祥物外觀，並對齊島上站立尺寸。
//

import SceneKit
import UIKit

enum MascotBodyFactory {
    /// 島上方塊邊長約 1.0；吉祥物目標身高（腳底到頭頂）。
    private static let targetHeight: Float = 0.55

    /// 組裝角色；回傳節點腳底在 y=0。
    static func makeBody(mood: MascotMood) -> SCNNode {
        if let content = SceneUSDZLoader.loadContentNode(
            named: mood.usdzResourceName,
            targetHeight: targetHeight,
            alignFeetToGround: true
        ) {
            let wrapper = SCNNode()
            wrapper.name = "mascotBody_\(mood.usdzResourceName)"
            wrapper.addChildNode(content)
            IslandSceneArt.applyClayMaterials(to: content)
            AriaEyes.attach(to: content, mood: mood)
            IslandSceneArt.attachContactShadow(to: wrapper, radius: 0.22, opacity: 0.2)
            return wrapper
        }
        return makeFallbackBody(mood: mood)
    }

    // MARK: - Fallback（USDZ 載入失敗時）

    private static func makeFallbackBody(mood: MascotMood) -> SCNNode {
        let root = SCNNode()
        root.name = "mascotBody_fallback"

        let color: UIColor
        switch mood {
        case .normal: color = IslandSceneColors.mascotNormalBody
        case .happy: color = IslandSceneColors.mascotHappyBody
        case .sad: color = IslandSceneColors.mascotSadBody
        case .angry: color = IslandSceneColors.mascotAngryBody
        }

        let sphere = SCNSphere(radius: 0.2)
        sphere.segmentCount = 16
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.roughness.contents = 0.92
        material.metalness.contents = 0.02
        material.lightingModel = .physicallyBased
        sphere.materials = [material]

        let body = SCNNode(geometry: sphere)
        body.position = SCNVector3(0, 0.24, 0)
        root.addChildNode(body)
        IslandSceneArt.attachContactShadow(to: root, radius: 0.22, opacity: 0.2)
        return root
    }
}
