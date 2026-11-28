//
//  IslandVoxelNodeFactory.swift
//  Come_Talk
//
//  建立 SceneKit 方塊節點。
//

import SceneKit

enum IslandBlockHighlight: Equatable {
    case none
    case merge
    case placementCandidate
}

enum IslandVoxelNodeFactory {
    static func makeBlockNode(
        at block: VoxelCoord,
        allBlocks: [VoxelCoord],
        surface: IslandSurfaceType,
        highlight: IslandBlockHighlight
    ) -> SCNNode {
        let box = makeBlockGeometry(chamferRadius: 0.05)
        applyMaterials(to: box, surface: surface, highlight: highlight, approaching: false)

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
        applyMaterials(to: box, surface: .grass, highlight: .merge, approaching: true)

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
        placements: [IslandDecorationPlacement],
        mergeHighlightBlocks: Set<VoxelCoord> = [],
        placementCandidateBlocks: Set<VoxelCoord> = [],
        animatePlacementCoord: VoxelCoord? = nil
    ) -> SCNNode {
        let root = SCNNode()
        root.name = "islandRoot"
        for block in blocks {
            let surface = IslandDecorLayout.surfaceType(for: block, placements: placements)
            let highlight: IslandBlockHighlight
            if mergeHighlightBlocks.contains(block) {
                highlight = .merge
            } else if placementCandidateBlocks.contains(block) {
                highlight = .placementCandidate
            } else {
                highlight = .none
            }
            let blockNode = makeBlockNode(
                at: block,
                allBlocks: blocks,
                surface: surface,
                highlight: highlight
            )
            root.addChildNode(blockNode)

            if block == animatePlacementCoord,
               placements.contains(where: { $0.coord == block && $0.kind == .path }) {
                playPathPlaceAnimation(on: blockNode, surface: .path)
            }
        }

        IslandDecorationNodeFactory.attach(
            decorations: placements,
            to: root,
            blocks: blocks,
            animateCoord: animatePlacementCoord
        )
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

    static func parseBlockKey(_ name: String) -> VoxelCoord? {
        let parts = name.split(separator: "_")
        guard parts.count == 4, parts[0] == "block",
              let x = Int(parts[1]), let y = Int(parts[2]), let z = Int(parts[3]) else {
            return nil
        }
        return VoxelCoord(x: x, y: y, z: z)
    }

    static func setHighlight(
        _ highlight: IslandBlockHighlight,
        on node: SCNNode,
        surface: IslandSurfaceType = .grass
    ) {
        guard let box = node.geometry as? SCNBox else { return }
        applyMaterials(to: box, surface: surface, highlight: highlight, approaching: false)
    }

    // MARK: - Private

    private static func playPathPlaceAnimation(on node: SCNNode, surface: IslandSurfaceType) {
        setHighlight(.placementCandidate, on: node, surface: surface)
        let settle = SCNAction.customAction(duration: 0.35) { node, elapsed in
            if elapsed >= 0.35 {
                setHighlight(.none, on: node, surface: surface)
            }
        }
        node.runAction(settle)
    }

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

    private static func applyMaterials(
        to box: SCNBox,
        surface: IslandSurfaceType,
        highlight: IslandBlockHighlight,
        approaching: Bool
    ) {
        let topColor: UIColor
        let sideColor: UIColor
        let bottomColor: UIColor

        switch highlight {
        case .merge:
            topColor = IslandSceneColors.highlightTop
            sideColor = IslandSceneColors.highlightSide
            bottomColor = IslandSceneColors.dirtBottom
        case .placementCandidate:
            topColor = surface == .path
                ? IslandSceneColors.pathTop
                : IslandSceneColors.placementCandidateTop
            sideColor = IslandSceneColors.dirtSide
            bottomColor = IslandSceneColors.dirtBottom
        case .none:
            if surface == .path {
                topColor = IslandSceneColors.pathTop
                sideColor = IslandSceneColors.dirtSide
                bottomColor = IslandSceneColors.dirtBottom
            } else {
                topColor = IslandSceneColors.grassTop
                sideColor = IslandSceneColors.dirtSide
                bottomColor = IslandSceneColors.dirtBottom
            }
        }

        let grassTexture = surface == .path ? nil : IslandSceneArt.grassTopTexture()
        let topRoughness: CGFloat = surface == .path ? 0.72 : 0.58

        let topMaterial = IslandSceneArt.terrainMaterial(
            color: topColor,
            brightness: IslandSceneArt.FaceBrightness.top,
            roughness: topRoughness,
            texture: grassTexture
        )
        switch highlight {
        case .merge:
            topMaterial.emission.contents = IslandSceneColors.highlightTop.withAlphaComponent(
                approaching ? 0.28 : 0.12
            )
        case .placementCandidate:
            topMaterial.emission.contents = IslandSceneColors.placementCandidateEmission
        case .none:
            break
        }

        // SCNBox: front (+Z), right (+X), back (-Z), left (-X), top (+Y), bottom (-Y)
        box.materials = [
            sideMaterial(sideColor, brightness: IslandSceneArt.FaceBrightness.front),
            sideMaterial(sideColor, brightness: IslandSceneArt.FaceBrightness.right),
            sideMaterial(sideColor, brightness: IslandSceneArt.FaceBrightness.back),
            sideMaterial(sideColor, brightness: IslandSceneArt.FaceBrightness.left),
            topMaterial,
            sideMaterial(bottomColor, brightness: IslandSceneArt.FaceBrightness.bottom, roughness: 0.82),
        ]
    }

    private static func sideMaterial(
        _ color: UIColor,
        brightness: CGFloat,
        roughness: CGFloat = 0.74
    ) -> SCNMaterial {
        IslandSceneArt.terrainMaterial(
            color: color,
            brightness: brightness,
            roughness: roughness
        )
    }
}
