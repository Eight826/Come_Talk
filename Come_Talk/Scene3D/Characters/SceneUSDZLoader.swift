//
//  SceneUSDZLoader.swift
//  Come_Talk
//
//  共用 USDZ 載入與縮放（吉祥物／蛋／路燈等）。
//

import SceneKit

enum SceneUSDZLoader {
    private static let resourceSubdirectories = [
        "Scene3D/Characters/Models",
        "Characters/Models",
        "Models",
        "",
    ]

    /// 載入 USDZ，回傳已置中、依目標高度縮放的內容節點（尚未包 wrapper）。
    static func loadContentNode(
        named resourceName: String,
        targetHeight: Float,
        alignFeetToGround: Bool
    ) -> SCNNode? {
        guard let scene = loadScene(named: resourceName) else { return nil }

        let content = SCNNode()
        content.name = "usdz_\(resourceName)"

        for child in scene.rootNode.childNodes {
            if child.camera != nil || child.light != nil { continue }
            content.addChildNode(child.clone())
        }

        if content.childNodes.isEmpty {
            let clone = scene.rootNode.clone()
            clone.camera = nil
            clone.light = nil
            clone.childNodes
                .filter { $0.camera != nil || $0.light != nil }
                .forEach { $0.removeFromParentNode() }
            content.addChildNode(clone)
        }

        guard !content.childNodes.isEmpty else { return nil }
        fit(content, targetHeight: targetHeight, alignFeetToGround: alignFeetToGround)
        return content
    }

    static func loadScene(named resourceName: String) -> SCNScene? {
        let fileName = "\(resourceName).usdz"

        for subdirectory in resourceSubdirectories {
            if subdirectory.isEmpty {
                if let scene = SCNScene(named: fileName) { return scene }
                if let scene = SCNScene(named: resourceName) { return scene }
            } else if let scene = SCNScene(named: "\(subdirectory)/\(fileName)") {
                return scene
            }
        }

        for subdirectory in resourceSubdirectories {
            let sub: String? = subdirectory.isEmpty ? nil : subdirectory
            if let url = Bundle.main.url(
                forResource: resourceName,
                withExtension: "usdz",
                subdirectory: sub
            ),
               let scene = try? SCNScene(url: url, options: nil) {
                return scene
            }
        }

        if let urls = Bundle.main.urls(forResourcesWithExtension: "usdz", subdirectory: nil) {
            for url in urls where url.deletingPathExtension().lastPathComponent == resourceName {
                if let scene = try? SCNScene(url: url, options: nil) {
                    return scene
                }
            }
        }

        return nil
    }

    private static func fit(
        _ node: SCNNode,
        targetHeight: Float,
        alignFeetToGround: Bool
    ) {
        let (minVec, maxVec) = node.boundingBox
        let height = maxVec.y - minVec.y
        let width = maxVec.x - minVec.x
        let depth = maxVec.z - minVec.z
        let largest = max(height, max(width, depth))
        guard largest > 0.0001 else { return }

        let scale = targetHeight / (height > 0.0001 ? height : largest)
        node.scale = SCNVector3(scale, scale, scale)

        let centerX = -(minVec.x + maxVec.x) * 0.5 * scale
        let centerZ = -(minVec.z + maxVec.z) * 0.5 * scale
        let y: Float
        if alignFeetToGround {
            y = -minVec.y * scale
        } else {
            y = -(minVec.y + maxVec.y) * 0.5 * scale
        }
        node.position = SCNVector3(centerX, y, centerZ)
    }
}
