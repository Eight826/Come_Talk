//
//  IslandVoxelNodeFactory.swift
//  Come_Talk
//
//  建立 SceneKit 方塊節點。
//

import SceneKit

enum IslandVoxelNodeFactory {
    static func makeBlockNode(
        at block: VoxelCoord,
        allBlocks: [VoxelCoord],
        highlighted: Bool
    ) -> SCNNode {
        let box = makeBlockGeometry(chamferRadius: 0.04)
        applyMaterials(to: box, highlighted: highlighted, approaching: false)

        let node = SCNNode(geometry: box)
        let position = IslandSceneLayout.worldPosition(for: block, blocks: allBlocks)
        node.position = blockScenePosition(from: position)
        node.name = blockKey(block)
        return node
    }

    static func makeApproachingBlockNode(
        at block: VoxelCoord,
        position: SCNVector3
    ) -> SCNNode {
        let box = makeBlockGeometry(chamferRadius: 0.06)
        applyMaterials(to: box, highlighted: true, approaching: true)

        let node = SCNNode(geometry: box)
        node.position = blockScenePosition(from: position)
        node.name = blockKey(block)

        let glow = SCNNode(geometry: SCNPlane(width: 1.1, height: 1.1))
        if let glowMaterial = glow.geometry?.firstMaterial {
            glowMaterial.diffuse.contents = IslandSceneColors.approachGlow
            glowMaterial.emission.contents = IslandSceneColors.approachGlow
            glowMaterial.isDoubleSided = true
            glowMaterial.transparency = 0.6
            glowMaterial.lightingModel = .constant
        }
        glow.eulerAngles.x = -.pi / 2
        glow.position = SCNVector3(0, -0.48, 0)
        node.addChildNode(glow)

        return node
    }

    static func makeIslandNode(
        blocks: [VoxelCoord],
        highlightedBlocks: Set<VoxelCoord> = []
    ) -> SCNNode {
        let root = SCNNode()
        root.name = "islandRoot"
        for block in blocks {
            let blockNode = makeBlockNode(
                at: block,
                allBlocks: blocks,
                highlighted: highlightedBlocks.contains(block)
            )
            root.addChildNode(blockNode)
        }
        return root
    }

    static func makeApproachingIslandNode(
        blocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        direction: (x: Float, z: Float),
        atAttachPositions: Bool
    ) -> SCNNode {
        let root = SCNNode()
        root.name = "satelliteRoot"
        for block in blocks {
            let worldPos: SCNVector3
            if atAttachPositions {
                worldPos = IslandSceneLayout.worldPosition(for: block, blocks: existingBlocks)
            } else {
                worldPos = IslandSceneLayout.approachStartPosition(
                    for: block,
                    existingBlocks: existingBlocks,
                    direction: direction
                )
            }
            let blockNode = makeApproachingBlockNode(at: block, position: worldPos)
            root.addChildNode(blockNode)
        }
        return root
    }

    static func blockKey(_ block: VoxelCoord) -> String {
        "block_\(block.x)_\(block.y)_\(block.z)"
    }

    static func setHighlighted(_ highlighted: Bool, on node: SCNNode) {
        guard let box = node.geometry as? SCNBox else { return }
        applyMaterials(to: box, highlighted: highlighted, approaching: false)
    }

    // MARK: - Private

    private static func makeBlockGeometry(chamferRadius: CGFloat) -> SCNBox {
        SCNBox(
            width: CGFloat(IslandSceneLayout.blockUnit),
            height: CGFloat(IslandSceneLayout.blockUnit),
            length: CGFloat(IslandSceneLayout.blockUnit),
            chamferRadius: chamferRadius
        )
    }

    private static func blockScenePosition(from worldPosition: SCNVector3) -> SCNVector3 {
        SCNVector3(
            worldPosition.x,
            worldPosition.y + IslandSceneLayout.blockUnit / 2,
            worldPosition.z
        )
    }

    private static func applyMaterials(to box: SCNBox, highlighted: Bool, approaching: Bool) {
        let topColor = highlighted ? IslandSceneColors.highlightTop : IslandSceneColors.secondaryContainer
        let sideColor = highlighted ? IslandSceneColors.primaryContainer : IslandSceneColors.primaryDim
        let frontColor = highlighted ? IslandSceneColors.primaryFixedDim : IslandSceneColors.primaryFixedDim

        let topMaterial = material(topColor, roughness: 0.45)
        if approaching {
            topMaterial.emission.contents = IslandSceneColors.highlightTop.withAlphaComponent(0.3)
        }

        box.materials = [
            material(topColor, roughness: 0.55),
            material(sideColor, roughness: 0.65),
            material(frontColor, roughness: 0.65),
            material(sideColor, roughness: 0.65),
            topMaterial,
            material(IslandSceneColors.primaryDim, roughness: 0.75),
        ]
    }

    private static func material(_ color: UIColor, roughness: CGFloat) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.roughness.contents = roughness
        material.metalness.contents = 0.05
        material.lightingModel = .physicallyBased
        return material
    }
}
