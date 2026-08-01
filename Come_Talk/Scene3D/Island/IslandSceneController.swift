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
    private var lastMergePhase: IslandMergePhase = .idle
    private var isPlayingMergeAnimation = false
    private var lastMascotMood: MascotMood?
    private var lastWalkingEnabled = true
    private var lastMascotBlocks: [VoxelCoord] = []
    private var yawRadians: Float = 0
    private var userZoomFactor: Float = 1.0
    private var lastAutoScale: Float = 1.0
    private var mergeExistingBlocks: [VoxelCoord] = []
    private(set) var isRotationEnabled = true

    private static let minUserZoom: Float = 0.7
    private static let maxUserZoom: Float = 1.3

    init() {
        setupScene()
    }

    func sync(
        isHatched: Bool,
        mascotMood: MascotMood,
        blocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        mergePhase: IslandMergePhase,
        satelliteBlocks: [VoxelCoord],
        highlightBlocks: Set<VoxelCoord>,
        isMergeAnimationActive: Bool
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
            highlightBlocks: highlightBlocks,
            mergePhase: mergePhase
        )

        if isHatched {
            showMascot(mood: mascotMood, blocks: blocks, walkingEnabled: !isMergeAnimationActive)
            hideEgg()
        } else {
            showEgg()
            hideMascot()
        }

        handleMergeAnimation(
            phase: mergePhase,
            satelliteBlocks: satelliteBlocks,
            existingBlocks: existingBlocks,
            allBlocks: blocks,
            highlightBlocks: highlightBlocks
        )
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
        camera.position = SCNVector3(6, 7, 8)
        camera.look(at: SCNVector3(0, 1.2, 0))
        camera.name = "mainCamera"
        scene.rootNode.addChildNode(camera)
        cameraNode = camera

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(white: 0.65, alpha: 1)
        ambient.light?.intensity = 500
        scene.rootNode.addChildNode(ambient)

        let directional = SCNNode()
        directional.light = SCNLight()
        directional.light?.type = .directional
        directional.light?.color = UIColor(white: 1.0, alpha: 1)
        directional.light?.intensity = 900
        directional.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        scene.rootNode.addChildNode(directional)

        islandContainer.name = "islandContainer"
        contentContainer.name = "contentContainer"
        islandContainer.addChildNode(contentContainer)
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
        highlightBlocks: Set<VoxelCoord>,
        mergePhase: IslandMergePhase
    ) {
        if mergePhase == .satelliteApproach {
            guard blocks != lastBlocks || islandNode == nil else { return }
            lastBlocks = blocks
            rebuildIsland(blocks: blocks, highlightBlocks: [])
            return
        }

        if mergePhase == .merging {
            guard blocks != lastBlocks || islandNode == nil else { return }
            lastBlocks = blocks
            animateBlocksMerge(
                allBlocks: blocks,
                existingBlocks: mergeExistingBlocks.isEmpty ? existingBlocks : mergeExistingBlocks,
                highlightBlocks: highlightBlocks
            )
            return
        }

        guard blocks != lastBlocks || islandNode == nil else {
            refreshHighlights(highlightBlocks: highlightBlocks, blocks: blocks)
            return
        }
        lastBlocks = blocks
        rebuildIsland(blocks: blocks, highlightBlocks: highlightBlocks)
    }

    private func rebuildIsland(blocks: [VoxelCoord], highlightBlocks: Set<VoxelCoord>) {
        islandNode?.removeFromParentNode()
        let newIsland = IslandVoxelNodeFactory.makeIslandNode(
            blocks: blocks,
            highlightedBlocks: highlightBlocks
        )
        islandNode = newIsland
        newIsland.position = SCNVector3Zero
        contentContainer.addChildNode(newIsland)
    }

    private func refreshHighlights(highlightBlocks: Set<VoxelCoord>, blocks: [VoxelCoord]) {
        guard let islandNode else { return }
        for block in blocks {
            guard let node = islandNode.childNode(
                withName: IslandVoxelNodeFactory.blockKey(block),
                recursively: false
            ) else { continue }
            IslandVoxelNodeFactory.setHighlighted(highlightBlocks.contains(block), on: node)
        }
    }

    // MARK: - Egg & Mascot

    private func showEgg() {
        guard eggNode == nil else { return }
        let egg = EggSceneNode.makeNode()
        egg.position = SCNVector3(0, 2.2, 0)
        eggNode = egg
        contentContainer.addChildNode(egg)
    }

    private func hideEgg() {
        eggNode?.removeFromParentNode()
        eggNode = nil
    }

    private func showMascot(mood: MascotMood, blocks: [VoxelCoord], walkingEnabled: Bool) {
        if mascot.rootNode.parent == nil {
            contentContainer.addChildNode(mascot.rootNode)
            mascot.configure(mood: mood, blocks: blocks, walkingEnabled: walkingEnabled)
            mascot.updateIslandYaw(yawRadians)
            lastMascotMood = mood
            lastWalkingEnabled = walkingEnabled
            lastMascotBlocks = blocks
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
        if blocks != lastMascotBlocks {
            mascot.updateBlocks(blocks, animated: false)
            lastMascotBlocks = blocks
        }
    }

    private func hideMascot() {
        mascot.cleanup()
        mascot.rootNode.removeFromParentNode()
        lastMascotMood = nil
        lastMascotBlocks = []
    }

    func updateMascotMood(_ mood: MascotMood) {
        mascot.updateMood(mood)
    }

    // MARK: - Rotation

    func applyYawRotation(deltaRadians: Float) {
        guard isRotationEnabled else { return }
        yawRadians += deltaRadians
        islandContainer.eulerAngles.y = yawRadians
        mascot.updateIslandYaw(yawRadians)
    }

    func setRotationEnabled(_ enabled: Bool) {
        isRotationEnabled = enabled
    }

    // MARK: - Merge Animation

    private func handleMergeAnimation(
        phase: IslandMergePhase,
        satelliteBlocks: [VoxelCoord],
        existingBlocks: [VoxelCoord],
        allBlocks: [VoxelCoord],
        highlightBlocks: Set<VoxelCoord>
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
        highlightBlocks: Set<VoxelCoord>
    ) {
        let oldCenter = IslandSceneLayout.boundingCenter(for: existingBlocks)
        let newCenter = IslandSceneLayout.boundingCenter(for: allBlocks)
        let holdOffset = IslandSceneLayout.recenterOffset(from: newCenter, to: oldCenter)

        removeSatellite()

        islandNode?.removeFromParentNode()
        let mergedIsland = IslandVoxelNodeFactory.makeIslandNode(
            blocks: allBlocks,
            highlightedBlocks: highlightBlocks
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
                    IslandVoxelNodeFactory.setHighlighted(false, on: node)
                }
            }
            node.runAction(fadeHighlight)
        }

        let recenter = SCNAction.move(to: SCNVector3Zero, duration: 0.3)
        recenter.timingMode = SCNActionTimingMode.easeInEaseOut
        mergedIsland.runAction(recenter)

        mascot.updateBlocks(allBlocks, animated: true)
    }

    private func removeSatellite() {
        satelliteNode?.removeFromParentNode()
        satelliteNode = nil
    }
}
