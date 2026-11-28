//
//  IslandDecorationNodeFactory.swift
//  Come_Talk
//
//  島嶼裝飾節點：路燈用 streetlamp.usdz，其餘以 SceneKit primitive 拼裝。
//

import SceneKit

enum IslandDecorationNodeFactory {
    private static let streetlampResourceName = "streetlamp"
    /// 略高於吉祥物（0.9），與島上方塊尺度協調。
    private static let streetlampTargetHeight: Float = 1.1

    static func makeNode(kind: IslandDecorationKind) -> SCNNode {
        switch kind {
        case .smallTree:
            return makeTree(trunkHeight: 0.35, foliageRadius: 0.28, foliageY: 0.55)
        case .bigTree:
            return makeTree(trunkHeight: 0.55, foliageRadius: 0.42, foliageY: 0.85)
        case .bench:
            return makeBench()
        case .lamp:
            return makeLamp()
        case .path:
            // path 以地表材質呈現，不建立獨立節點。
            return SCNNode()
        }
    }

    static func attach(
        decorations: [IslandDecorationPlacement],
        to islandRoot: SCNNode,
        blocks: [VoxelCoord],
        animateCoord: VoxelCoord? = nil
    ) {
        for placement in decorations {
            guard placement.kind != .path else { continue }
            guard blocks.contains(placement.coord) else { continue }
            let node = makeNode(kind: placement.kind)
            let world = IslandSceneLayout.worldPosition(for: placement.coord, blocks: blocks)
            node.position = SCNVector3(
                world.x,
                world.y + IslandSceneLayout.blockUnit,
                world.z
            )
            node.eulerAngles.y = placement.yawRadians
            node.name = decorationKey(placement.coord)
            islandRoot.addChildNode(node)

            if placement.coord == animateCoord {
                playPlaceAnimation(on: node)
            }
        }
    }

    static func playPlaceAnimation(on node: SCNNode) {
        node.scale = SCNVector3(0.05, 0.05, 0.05)
        node.opacity = 0
        let scale = SCNAction.scale(to: 1, duration: 0.28)
        scale.timingMode = .easeOut
        let fade = SCNAction.fadeIn(duration: 0.18)
        node.runAction(.group([scale, fade]))
    }

    static func decorationKey(_ block: VoxelCoord) -> String {
        "decor_\(block.x)_\(block.y)_\(block.z)"
    }

    // MARK: - Private

    private static func makeTree(trunkHeight: Float, foliageRadius: Float, foliageY: Float) -> SCNNode {
        let root = SCNNode()

        let trunk = SCNCylinder(radius: 0.07, height: CGFloat(trunkHeight))
        trunk.materials = [clay(IslandSceneColors.trunkBrown)]
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position = SCNVector3(0, trunkHeight / 2, 0)
        root.addChildNode(trunkNode)

        let foliage = SCNSphere(radius: CGFloat(foliageRadius))
        foliage.segmentCount = 10
        foliage.materials = [clay(IslandSceneColors.foliageGreen, roughness: 0.88)]
        let foliageNode = SCNNode(geometry: foliage)
        foliageNode.position = SCNVector3(0, foliageY, 0)
        root.addChildNode(foliageNode)

        IslandSceneArt.attachContactShadow(to: root, radius: 0.32, opacity: 0.2)
        return root
    }

    private static func makeBench() -> SCNNode {
        let root = SCNNode()

        let seat = SCNBox(width: 0.55, height: 0.08, length: 0.22, chamferRadius: 0.03)
        seat.materials = [clay(IslandSceneColors.woodSeat)]
        let seatNode = SCNNode(geometry: seat)
        seatNode.position = SCNVector3(0, 0.22, 0)
        root.addChildNode(seatNode)

        let back = SCNBox(width: 0.55, height: 0.2, length: 0.06, chamferRadius: 0.025)
        back.materials = [clay(IslandSceneColors.woodSeat)]
        let backNode = SCNNode(geometry: back)
        backNode.position = SCNVector3(0, 0.34, -0.08)
        root.addChildNode(backNode)

        for x in [-0.2, 0.2] as [Float] {
            let leg = SCNBox(width: 0.06, height: 0.18, length: 0.06, chamferRadius: 0.02)
            leg.materials = [clay(IslandSceneColors.trunkBrown)]
            let legNode = SCNNode(geometry: leg)
            legNode.position = SCNVector3(x, 0.09, 0.02)
            root.addChildNode(legNode)
        }

        IslandSceneArt.attachContactShadow(to: root, radius: 0.36, opacity: 0.2)
        return root
    }

    private static func makeLamp() -> SCNNode {
        if let model = SceneUSDZLoader.loadContentNode(
            named: streetlampResourceName,
            targetHeight: streetlampTargetHeight,
            alignFeetToGround: true
        ) {
            let root = SCNNode()
            root.name = "streetlamp"
            root.addChildNode(model)
            IslandSceneArt.attachContactShadow(to: root, radius: 0.32, opacity: 0.2)
            return root
        }
        return makeFallbackLamp()
    }

    /// USDZ 載入失敗時的 primitive 備援。
    private static func makeFallbackLamp() -> SCNNode {
        let root = SCNNode()

        let pole = SCNCylinder(radius: 0.04, height: 0.7)
        pole.materials = [clay(IslandSceneColors.lampMetal, roughness: 0.82)]
        let poleNode = SCNNode(geometry: pole)
        poleNode.position = SCNVector3(0, 0.35, 0)
        root.addChildNode(poleNode)

        let head = SCNBox(width: 0.16, height: 0.1, length: 0.16, chamferRadius: 0.03)
        let headMat = clay(IslandSceneColors.lampGlow, roughness: 0.45)
        headMat.emission.contents = IslandSceneColors.lampGlow.withAlphaComponent(0.4)
        head.materials = [headMat]
        let headNode = SCNNode(geometry: head)
        headNode.position = SCNVector3(0, 0.72, 0)
        root.addChildNode(headNode)

        IslandSceneArt.attachContactShadow(to: root, radius: 0.28, opacity: 0.2)
        return root
    }

    private static func clay(_ color: UIColor, roughness: CGFloat = 0.9) -> SCNMaterial {
        IslandSceneArt.clayMaterial(color: color, roughness: roughness)
    }
}
