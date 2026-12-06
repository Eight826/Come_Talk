import SceneKit
import UIKit

/// 每款眼睛沿用對應角色的模型座標與單位，跟著角色一起移動、旋轉及縮放。
enum AriaEyes {
    static func attach(to content: SCNNode, mood: MascotMood) {
        let resource: String
        let skin: UIColor
        switch mood {
        case .normal:
            resource = "AriaNormalEyes"
            skin = UIColor(red: 0.964, green: 0.761, blue: 0.931, alpha: 1)
        case .happy:
            resource = "AriaHappyEyes"
            skin = UIColor(red: 0.982, green: 0.916, blue: 0.485, alpha: 1)
        case .sad:
            resource = "AriaSadEyes"
            skin = UIColor(red: 0.061, green: 0.618, blue: 0.780, alpha: 1)
        case .angry:
            resource = "AriaAngryEyes"
            skin = UIColor(red: 0.969, green: 0.313, blue: 0.070, alpha: 1)
        }

        guard let face = SceneUSDZLoader.loadScene(named: resource)?.rootNode.clone(),
              let base = face.childNode(withName: "Base", recursively: true),
              let open = face.childNode(withName: "Open", recursively: true),
              let half = face.childNode(withName: "Half", recursively: true),
              let closed = face.childNode(withName: "Closed", recursively: true),
              [base, open, half, closed].allSatisfy({ $0.geometry != nil }) else { return }

        IslandSceneArt.applyClayMaterials(to: base, tint: skin)
        for lid in [open, half, closed] {
            IslandSceneArt.applyClayMaterials(to: lid, tint: UIColor(white: 0.014, alpha: 1))
            lid.isHidden = lid !== open
        }
        content.addChildNode(face)
        guard !UIAccessibility.isReduceMotionEnabled else { return }

        func show(_ name: String) -> SCNAction {
            .run { node in
                for state in ["Open", "Half", "Closed"] {
                    node.childNode(withName: state, recursively: true)?.isHidden = state != name
                }
            }
        }

        face.runAction(.repeatForever(.sequence([
            .wait(duration: 4.5, withRange: 3),
            show("Half"), .wait(duration: 0.042),
            show("Closed"), .wait(duration: 0.078),
            show("Half"), .wait(duration: 0.050),
            show("Open")
        ])))
    }
}
