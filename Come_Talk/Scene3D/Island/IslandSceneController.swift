//
//  IslandSceneController.swift
//  Come_Talk
//
//  SceneKit 空島場景控制器 — 管理相機、燈光、島嶼、吉祥物、併入動畫。
//

import SceneKit

@MainActor
final class IslandSceneController {
    let scene = SCNScene()

    private let islandContainer = SCNNode()
    private let contentContainer = SCNNode()
    private var cameraNode: SCNNode?
    private var islandNode: SCNNode?
    private var satelliteNode: SCNNode?
    private var eggNode: SCNNode?
    private let mascot = MascotSceneNode()

    private var lastBlocks: [VoxelCoord] = []
    private var lastPlacements: [IslandDecorationPlacement] = []
    private var lastPlacementCandidates: Set<VoxelCoord> = []
    private var lastScenerySessionCount: Int = -1
    private var lastMergePhase: IslandMergePhase = .idle
    private var isPlayingMergeAnimation = false
    private var lastMascotMood: MascotMood?
    private var lastWalkingEnabled = true
    private var lastMascotBlocks: [VoxelCoord] = []
    private var lastMascotPlacements: [IslandDecorationPlacement] = []
    private var yawRadians: Float = 0
    private var userZoomFactor: Float = 1.0
    private var lastAutoScale: Float = 1.0
    private var mergeExistingBlocks: [VoxelCoord] = []
    private var pendingPlaceAnimationCoord: VoxelCoord?
    private(set) var isRotationEnabled = true
    private var isAutoRotating = false

    private static let minUserZoom: Float = 0.65
    private static let maxUserZoom: Float = 1.9
    /// 自動旋轉一圈所需秒數（登入頁用）
    private static let autoRotateDuration: TimeInterval = 120

    init() {
        setupScene()
    }

    func sync(
        isHatched: Bool,
        mascotMood: MascotMood,
        blocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        scenerySessionCount: Int,
        mergePhase: IslandMergePhase,
        satelliteBlocks: [VoxelCoord],
        highlightBlocks: Set<VoxelCoord>,
        isMergeAnimationActive: Bool,
        placements: [IslandDecorationPlacement],
        placementCandidateBlocks: Set<VoxelCoord>
    ) {
        let scaleBlocks = scaleReferenceBlocks(
            displayBlocks: blocks,
            existingBlocks: existingBlocks,
            mergePhase: mergePhase,
            isMergeAnimationActive: isMergeAnimationActive
        )
        updateContentScale(
            blocks: scaleBlocks,
            hasApproachingChunk: mergePhase == .satelliteApproach
        )

        updateIsland(
            blocks: blocks,
            existingBlocks: existingBlocks,
            scenerySessionCount: scenerySessionCount,
            highlightBlocks: highlightBlocks,
            mergePhase: mergePhase,
            placements: placements,
            placementCandidateBlocks: placementCandidateBlocks
        )

        if isHatched {
            showMascot(
                mood: mascotMood,
                blocks: blocks,
                placements: placements,
                walkingEnabled: !isMergeAnimationActive
            )
            hideEgg()
        } else {
            showEgg()
            hideMascot()
        }

        handleMergeAnimation(
            phase: mergePhase,
            satelliteBlocks: satelliteBlocks,
            existingBlocks: existingBlocks
        )
    }

    /// 從 SCNView 觸點解析頂層格子座標（方塊或裝飾節點）。
    func hitCoord(at point: CGPoint, in view: SCNView) -> VoxelCoord? {
        let hits = view.hitTest(point, options: [
            .searchMode: NSNumber(value: SCNHitTestSearchMode.all.rawValue),
            .boundingBoxOnly: false,
        ])

        for hit in hits {
            var node: SCNNode? = hit.node
            while let current = node {
                if let name = current.name {
                    if let coord = IslandVoxelNodeFactory.parseBlockKey(name) {
                        return VoxelCoord(x: coord.x, y: 1, z: coord.z)
                    }
                    if let coord = parseDecorationKey(name) {
                        return coord
                    }
                }
                node = current.parent
            }
        }
        return nil
    }

    func applyPinchDelta(_ delta: Float) {
        let newFactor = min(max(userZoomFactor * delta, Self.minUserZoom), Self.maxUserZoom)
        userZoomFactor = newFactor
        applyScale(lastAutoScale * userZoomFactor)
    }

    // MARK: - Scene Setup

    private func setupScene() {
        scene.background.contents = UIColor.clear

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 42
        camera.camera?.zNear = 0.1
        camera.camera?.zFar = 100
        camera.position = SCNVector3(6, 5.9, 8)
        camera.look(at: SCNVector3(0, 1.2, 0))
        camera.name = "mainCamera"
        scene.rootNode.addChildNode(camera)
        cameraNode = camera

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.92, green: 0.90, blue: 0.96, alpha: 1)
        ambient.light?.intensity = 420
        scene.rootNode.addChildNode(ambient)

        let directional = SCNNode()
        directional.light = SCNLight()
        directional.light?.type = .directional
        directional.light?.color = UIColor(red: 1.0, green: 0.98, blue: 0.94, alpha: 1)
        directional.light?.intensity = 980
        directional.light?.castsShadow = false
        // 左上 45° 主光源
        directional.eulerAngles = SCNVector3(-Float.pi / 4, -Float.pi / 4, 0)
        scene.rootNode.addChildNode(directional)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .directional
        fill.light?.color = UIColor(red: 0.85, green: 0.88, blue: 0.98, alpha: 1)
        fill.light?.intensity = 280
        fill.eulerAngles = SCNVector3(-Float.pi / 6, Float.pi / 3, 0)
        scene.rootNode.addChildNode(fill)

        islandContainer.name = "islandContainer"
        contentContainer.name = "contentContainer"
        islandContainer.addChildNode(contentContainer)

        let islandShadow = IslandSceneArt.makeGroundShadowNode(radius: 2.8, opacity: 0.25)
        islandShadow.position = SCNVector3(0.15, 0.04, 0.2)
        islandShadow.name = "islandGroundShadow"
        islandContainer.addChildNode(islandShadow)

        scene.rootNode.addChildNode(islandContainer)

        startFloatingAnimation()
    }

    private func startFloatingAnimation() {
        let up = SCNAction.moveBy(x: 0, y: 0.15, z: 0, duration: 1.5)
        let down = SCNAction.moveBy(x: 0, y: -0.15, z: 0, duration: 1.5)
        up.timingMode = .easeInEaseOut
        down.timingMode = .easeInEaseOut
        islandContainer.runAction(.repeatForever(.sequence([up, down])), forKey: "float")
    }

    // MARK: - Scaling

    private func scaleReferenceBlocks(
        displayBlocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        mergePhase: IslandMergePhase,
        isMergeAnimationActive: Bool
    ) -> [VoxelCoord] {
        if isMergeAnimationActive, mergePhase == .satelliteApproach {
            return existingBlocks
        }
        return displayBlocks
    }

    private func updateContentScale(blocks: [VoxelCoord], hasApproachingChunk: Bool) {
        let autoScale = IslandSceneLayout.contentScale(
            for: blocks,
            includeApproachMargin: hasApproachingChunk
        )
        lastAutoScale = autoScale
        applyScale(autoScale * userZoomFactor)
    }

    private func applyScale(_ scale: Float) {
        contentContainer.scale = SCNVector3(scale, scale, scale)
    }

    // MARK: - Island

    private func updateIsland(
        blocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        scenerySessionCount: Int,
        highlightBlocks: Set<VoxelCoord>,
        mergePhase: IslandMergePhase,
        placements: [IslandDecorationPlacement],
        placementCandidateBlocks: Set<VoxelCoord>
    ) {
        if mergePhase == .satelliteApproach {
            guard blocks != lastBlocks
                || scenerySessionCount != lastScenerySessionCount
                || placements != lastPlacements
                || islandNode == nil else {
                return
            }
            lastBlocks = blocks
            lastScenerySessionCount = scenerySessionCount
            lastPlacements = placements
            lastPlacementCandidates = []
            rebuildIsland(
                blocks: blocks,
                placements: placements,
                mergeHighlightBlocks: [],
                placementCandidateBlocks: []
            )
            return
        }

        if mergePhase == .merging {
            guard blocks != lastBlocks
                || scenerySessionCount != lastScenerySessionCount
                || placements != lastPlacements
                || islandNode == nil else {
                return
            }
            lastBlocks = blocks
            lastScenerySessionCount = scenerySessionCount
            lastPlacements = placements
            lastPlacementCandidates = []
            animateBlocksMerge(
                allBlocks: blocks,
                existingBlocks: mergeExistingBlocks.isEmpty ? existingBlocks : mergeExistingBlocks,
                placements: placements,
                highlightBlocks: highlightBlocks
            )
            return
        }

        let layoutChanged =
            blocks != lastBlocks
            || scenerySessionCount != lastScenerySessionCount
            || placements != lastPlacements
            || islandNode == nil
        let candidatesChanged = placementCandidateBlocks != lastPlacementCandidates

        guard layoutChanged || candidatesChanged else { return }

        if layoutChanged {
            let animateCoord: VoxelCoord?
            if let pending = pendingPlaceAnimationCoord {
                animateCoord = pending
                pendingPlaceAnimationCoord = nil
            } else if placements.count == lastPlacements.count + 1 {
                let previous = Set(lastPlacements)
                animateCoord = placements.first(where: { !previous.contains($0) })?.coord
            } else {
                animateCoord = nil
            }
            lastBlocks = blocks
            lastScenerySessionCount = scenerySessionCount
            lastPlacements = placements
            lastPlacementCandidates = placementCandidateBlocks
            rebuildIsland(
                blocks: blocks,
                placements: placements,
                mergeHighlightBlocks: highlightBlocks,
                placementCandidateBlocks: placementCandidateBlocks,
                animatePlacementCoord: animateCoord
            )
        } else {
            lastPlacementCandidates = placementCandidateBlocks
            refreshHighlights(
                mergeHighlightBlocks: highlightBlocks,
                placementCandidateBlocks: placementCandidateBlocks,
                blocks: blocks,
                placements: placements
            )
        }
    }

    private func rebuildIsland(
        blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement],
        mergeHighlightBlocks: Set<VoxelCoord>,
        placementCandidateBlocks: Set<VoxelCoord>,
        animatePlacementCoord: VoxelCoord? = nil
    ) {
        islandNode?.removeFromParentNode()
        let newIsland = IslandVoxelNodeFactory.makeIslandNode(
            blocks: blocks,
            placements: placements,
            mergeHighlightBlocks: mergeHighlightBlocks,
            placementCandidateBlocks: placementCandidateBlocks,
            animatePlacementCoord: animatePlacementCoord
        )
        islandNode = newIsland
        newIsland.position = SCNVector3Zero
        contentContainer.addChildNode(newIsland)
    }

    private func refreshHighlights(
        mergeHighlightBlocks: Set<VoxelCoord>,
        placementCandidateBlocks: Set<VoxelCoord>,
        blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement]
    ) {
        guard let islandNode else { return }
        for block in blocks {
            guard let node = islandNode.childNode(
                withName: IslandVoxelNodeFactory.blockKey(block),
                recursively: false
            ) else { continue }
            let surface = IslandDecorLayout.surfaceType(for: block, placements: placements)
            let highlight: IslandBlockHighlight
            if mergeHighlightBlocks.contains(block) {
                highlight = .merge
            } else if placementCandidateBlocks.contains(block) {
                highlight = .placementCandidate
            } else {
                highlight = .none
            }
            IslandVoxelNodeFactory.setHighlight(highlight, on: node, surface: surface)
        }
    }

    private func parseDecorationKey(_ name: String) -> VoxelCoord? {
        let parts = name.split(separator: "_")
        guard parts.count == 4, parts[0] == "decor",
              let x = Int(parts[1]), let y = Int(parts[2]), let z = Int(parts[3]) else {
            return nil
        }
        return VoxelCoord(x: x, y: y, z: z)
    }

    // MARK: - Egg & Mascot

    private func showEgg() {
        guard eggNode == nil else { return }
        let egg = EggSceneNode.makeNode()
        // 腳底對齊島面頂部，再略微上浮
        egg.position = SCNVector3(
            0,
            EggSceneNode.islandSurfaceY + EggSceneNode.hoverOffset,
            0
        )
        eggNode = egg
        contentContainer.addChildNode(egg)
    }

    private func hideEgg() {
        eggNode?.removeFromParentNode()
        eggNode = nil
    }

    private func showMascot(
        mood: MascotMood,
        blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement],
        walkingEnabled: Bool
    ) {
        if mascot.rootNode.parent == nil {
            contentContainer.addChildNode(mascot.rootNode)
            mascot.configure(
                mood: mood,
                blocks: blocks,
                placements: placements,
                walkingEnabled: walkingEnabled
            )
            mascot.updateIslandYaw(yawRadians)
            lastMascotMood = mood
            lastWalkingEnabled = walkingEnabled
            lastMascotBlocks = blocks
            lastMascotPlacements = placements
            return
        }

        if mood != lastMascotMood {
            mascot.updateMood(mood)
            lastMascotMood = mood
        }
        if walkingEnabled != lastWalkingEnabled {
            mascot.setWalkingEnabled(walkingEnabled)
            lastWalkingEnabled = walkingEnabled
        }
        if blocks != lastMascotBlocks || placements != lastMascotPlacements {
            mascot.updateBlocks(blocks, placements: placements, animated: false)
            lastMascotBlocks = blocks
            lastMascotPlacements = placements
        }
    }

    private func hideMascot() {
        mascot.cleanup()
        mascot.rootNode.removeFromParentNode()
        lastMascotMood = nil
        lastMascotBlocks = []
        lastMascotPlacements = []
    }

    func updateMascotMood(_ mood: MascotMood) {
        mascot.updateMood(mood)
    }

    // MARK: - Rotation

    func applyYawRotation(deltaRadians: Float) {
        guard isRotationEnabled else { return }
        yawRadians += deltaRadians
        islandContainer.eulerAngles.x = 0
        islandContainer.eulerAngles.y = yawRadians
        mascot.updateIslandYaw(yawRadians)
    }

    func setRotationEnabled(_ enabled: Bool) {
        isRotationEnabled = enabled
    }

    func setAutoRotationEnabled(_ enabled: Bool) {
        guard isAutoRotating != enabled else { return }
        isAutoRotating = enabled
        contentContainer.removeAction(forKey: "autoYaw")
        guard enabled else { return }

        let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: Self.autoRotateDuration)
        contentContainer.runAction(.repeatForever(spin), forKey: "autoYaw")
    }

    // MARK: - Merge Animation

    private func handleMergeAnimation(
        phase: IslandMergePhase,
        satelliteBlocks: [VoxelCoord],
        existingBlocks: [VoxelCoord]
    ) {
        guard phase != lastMergePhase else { return }
        lastMergePhase = phase

        switch phase {
        case .idle:
            removeSatellite()
            isPlayingMergeAnimation = false
            mergeExistingBlocks = []
            setRotationEnabled(true)

        case .satelliteApproach:
            guard !satelliteBlocks.isEmpty, !isPlayingMergeAnimation else { return }
            isPlayingMergeAnimation = true
            mergeExistingBlocks = existingBlocks
            setRotationEnabled(false)
            spawnSatellite(newBlocks: satelliteBlocks, existingBlocks: existingBlocks)

        case .merging:
            setRotationEnabled(false)

        case .complete:
            removeSatellite()
            isPlayingMergeAnimation = false
            mergeExistingBlocks = []
            setRotationEnabled(true)
        }
    }

    private func spawnSatellite(newBlocks: [VoxelCoord], existingBlocks: [VoxelCoord]) {
        removeSatellite()

        let direction = IslandSceneLayout.expansionDirection(
            newBlocks: newBlocks,
            existingBlocks: existingBlocks
        )
        let satellite = IslandVoxelNodeFactory.makeApproachingIslandNode(
            blocks: newBlocks,
            existingBlocks: existingBlocks,
            direction: direction,
            atAttachPositions: false
        )
        satellite.opacity = 0
        satelliteNode = satellite
        contentContainer.addChildNode(satellite)

        let fadeIn = SCNAction.fadeIn(duration: 0.4)
        satellite.runAction(fadeIn)
        animateBlocksApproaching(
            satellite: satellite,
            newBlocks: newBlocks,
            existingBlocks: existingBlocks
        )
    }

    private func animateBlocksApproaching(
        satellite: SCNNode,
        newBlocks: [VoxelCoord],
        existingBlocks: [VoxelCoord]
    ) {
        for block in newBlocks {
            guard let node = satellite.childNode(
                withName: IslandVoxelNodeFactory.blockKey(block),
                recursively: false
            ) else { continue }

            let attachWorld = IslandSceneLayout.worldPosition(for: block, blocks: existingBlocks)
            let attachScene = SCNVector3(
                attachWorld.x,
                attachWorld.y + IslandSceneLayout.blockUnit / 2,
                attachWorld.z
            )

            let move = SCNAction.move(to: attachScene, duration: 1.4)
            move.timingMode = .easeInEaseOut
            let bobUp = SCNAction.moveBy(x: 0, y: 0.05, z: 0, duration: 0.35)
            let bobDown = SCNAction.moveBy(x: 0, y: -0.05, z: 0, duration: 0.35)
            bobUp.timingMode = .easeInEaseOut
            bobDown.timingMode = .easeInEaseOut
            let bob = SCNAction.repeat(.sequence([bobUp, bobDown]), count: 2)
            node.runAction(.group([move, bob]))
        }
    }

    private func animateBlocksMerge(
        allBlocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        placements: [IslandDecorationPlacement],
        highlightBlocks: Set<VoxelCoord>
    ) {
        let oldCenter = IslandSceneLayout.boundingCenter(for: existingBlocks)
        let newCenter = IslandSceneLayout.boundingCenter(for: allBlocks)
        let holdOffset = IslandSceneLayout.recenterOffset(from: newCenter, to: oldCenter)

        removeSatellite()

        islandNode?.removeFromParentNode()
        let mergedIsland = IslandVoxelNodeFactory.makeIslandNode(
            blocks: allBlocks,
            placements: placements,
            mergeHighlightBlocks: highlightBlocks,
            placementCandidateBlocks: []
        )
        mergedIsland.position = holdOffset
        islandNode = mergedIsland
        contentContainer.addChildNode(mergedIsland)

        for block in highlightBlocks {
            guard let node = mergedIsland.childNode(
                withName: IslandVoxelNodeFactory.blockKey(block),
                recursively: false
            ) else { continue }

            let fadeHighlight = SCNAction.customAction(duration: 0.6) { node, elapsed in
                let progress = min(elapsed / 0.6, 1.0)
                if progress >= 1.0 {
                    // 擴張新地為草地
                    IslandVoxelNodeFactory.setHighlight(.none, on: node, surface: .grass)
                }
            }
            node.runAction(fadeHighlight)
        }

        let recenter = SCNAction.move(to: SCNVector3Zero, duration: 0.3)
        recenter.timingMode = SCNActionTimingMode.easeInEaseOut
        mergedIsland.runAction(recenter)

        mascot.updateBlocks(allBlocks, placements: placements, animated: true)
        lastMascotBlocks = allBlocks
        lastMascotPlacements = placements
    }

    private func removeSatellite() {
        satelliteNode?.removeFromParentNode()
        satelliteNode = nil
    }
}
