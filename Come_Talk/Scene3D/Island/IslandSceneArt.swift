//
//  IslandSceneArt.swift
//  Come_Talk
//
//  小島場景美術共用 — 材質、紋理、投影。
//

import SceneKit
import UIKit

enum IslandSceneArt {
    // MARK: - 光源方向（左上 45°）

    enum FaceBrightness {
        static let top: CGFloat = 1.0
        static let right: CGFloat = 0.92
        static let front: CGFloat = 0.88
        static let back: CGFloat = 0.78
        static let left: CGFloat = 0.74
        static let bottom: CGFloat = 0.68
    }

    // MARK: - 紋理

    private static var cachedGrassTexture: UIImage?

    static func grassTopTexture() -> UIImage {
        if let cached = cachedGrassTexture { return cached }

        let size = 64
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: size, height: size)
            let light = UIColor(red: 0.56, green: 0.82, blue: 0.48, alpha: 1)
            let dark = UIColor(red: 0.42, green: 0.68, blue: 0.36, alpha: 1)
            let colors = [light.cgColor, dark.cgColor] as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: size, y: size),
                    options: []
                )
            }

            ctx.cgContext.setFillColor(UIColor(white: 1, alpha: 0.06).cgColor)
            for index in 0..<48 {
                let x = CGFloat((index * 17) % size)
                let y = CGFloat((index * 29) % size)
                ctx.cgContext.fillEllipse(in: CGRect(x: x, y: y, width: 1.2, height: 1.2))
            }
            ctx.cgContext.setFillColor(UIColor(white: 0, alpha: 0.04).cgColor)
            for index in 0..<32 {
                let x = CGFloat((index * 23 + 7) % size)
                let y = CGFloat((index * 31 + 11) % size)
                ctx.cgContext.fillEllipse(in: CGRect(x: x, y: y, width: 1.4, height: 1.4))
            }
        }
        cachedGrassTexture = image
        return image
    }

    // MARK: - 材質

    static func shadedColor(_ base: UIColor, brightness: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        base.getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(
            red: min(r * brightness, 1),
            green: min(g * brightness, 1),
            blue: min(b * brightness, 1),
            alpha: a
        )
    }

    static func terrainMaterial(
        color: UIColor,
        brightness: CGFloat,
        roughness: CGFloat,
        texture: UIImage? = nil
    ) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = texture ?? shadedColor(color, brightness: brightness)
        material.roughness.contents = roughness
        material.metalness.contents = 0.04
        material.lightingModel = .physicallyBased
        return material
    }

    static func clayMaterial(color: UIColor, roughness: CGFloat = 0.9) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.roughness.contents = roughness
        material.metalness.contents = 0.02
        material.lightingModel = .physicallyBased
        return material
    }

    static func heroEggMaterial(base: UIColor = IslandSceneColors.eggHeroBase) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = base
        material.roughness.contents = 0.22
        material.metalness.contents = 0.08
        material.emission.contents = IslandSceneColors.eggHeroGlow.withAlphaComponent(0.18)
        material.lightingModel = .physicallyBased
        return material
    }

    static func applyHeroEggMaterials(to node: SCNNode) {
        applyHeroMaterial(on: node)
        node.enumerateChildNodes { child, _ in
            applyHeroMaterial(on: child)
        }
    }

    static func applyClayMaterials(to node: SCNNode, tint: UIColor? = nil) {
        applyClayMaterial(on: node, tint: tint)
        node.enumerateChildNodes { child, _ in
            applyClayMaterial(on: child, tint: tint)
        }
    }

    private static func applyHeroMaterial(on node: SCNNode) {
        guard let geometry = node.geometry else { return }
        geometry.materials = geometry.materials.map { original in
            let hero = heroEggMaterial()
            if let map = original.diffuse.contents {
                hero.diffuse.contents = map
            }
            return hero
        }
    }

    private static func applyClayMaterial(on node: SCNNode, tint: UIColor?) {
        guard let geometry = node.geometry else { return }
        geometry.materials = geometry.materials.map { original in
            let clay = clayMaterial(
                color: tint ?? (original.diffuse.contents as? UIColor ?? IslandSceneColors.mascotClayBody),
                roughness: 0.92
            )
            if tint == nil, let map = original.diffuse.contents, map is UIImage || map is URL {
                clay.diffuse.contents = map
            } else if tint == nil, original.diffuse.contents != nil,
                      !(original.diffuse.contents is UIColor) {
                clay.diffuse.contents = original.diffuse.contents
            }
            return clay
        }
    }

    // MARK: - 投影

    static func makeGroundShadowNode(radius: CGFloat, opacity: CGFloat) -> SCNNode {
        let plane = SCNPlane(width: radius * 2, height: radius * 0.55)
        let material = SCNMaterial()
        material.diffuse.contents = UIColor.black.withAlphaComponent(opacity)
        material.lightingModel = .constant
        material.isDoubleSided = true
        material.transparency = opacity
        material.writesToDepthBuffer = false
        plane.materials = [material]

        let node = SCNNode(geometry: plane)
        node.eulerAngles.x = -.pi / 2
        node.castsShadow = false
        node.name = "groundShadow"
        return node
    }

    static func attachContactShadow(to root: SCNNode, radius: CGFloat = 0.38, opacity: CGFloat = 0.22) {
        let shadow = makeGroundShadowNode(radius: radius, opacity: opacity)
        shadow.position = SCNVector3(0.06, 0.01, 0.04)
        root.addChildNode(shadow)
    }
}
