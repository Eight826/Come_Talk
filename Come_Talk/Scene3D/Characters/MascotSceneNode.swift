//
//  MascotSceneNode.swift
//  Come_Talk
//
//  SceneKit 吉祥物 — Models/*.usdz + 島上行走。
//

import SceneKit
import UIKit

@MainActor
final class MascotSceneNode {
    let rootNode = SCNNode()
    private let visualRoot = SCNNode()
    private var walkingTask: Task<Void, Never>?
    private var currentBlock: VoxelCoord?
    private var blocks: [VoxelCoord] = []
    private var placements: [IslandDecorationPlacement] = []
    private var lastMoveLocalDelta = SCNVector3(0, 0, 1)
    private var isWalkingEnabled = true
    private var currentMood: MascotMood?

    init() {
        rootNode.name = "mascotRoot"
        visualRoot.name = "mascotVisual"
        rootNode.renderingOrder = 20
        rootNode.addChildNode(visualRoot)
    }

    func configure(
        mood: MascotMood,
        blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement],
        walkingEnabled: Bool
    ) {
        self.blocks = blocks
        self.placements = placements
        self.isWalkingEnabled = walkingEnabled
        rebuildBody(mood: mood)
        syncPosition(animated: false)
        startIdleAnimation(for: mood)
        restartWalkingLoop()
    }

    func updateMood(_ mood: MascotMood) {
        guard mood != currentMood else { return }
        rebuildBody(mood: mood)
        startIdleAnimation(for: mood)
    }

    func updateBlocks(
        _ blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement],
        animated: Bool
    ) {
        self.blocks = blocks
        self.placements = placements
        syncPosition(animated: animated)
    }

    func setWalkingEnabled(_ enabled: Bool) {
        isWalkingEnabled = enabled
        if enabled {
            restartWalkingLoop()
        } else {
            walkingTask?.cancel()
            walkingTask = nil
        }
    }

    /// 3D 角色隨島旋轉，不再抵消 yaw；保留 API 以相容控制器。
    func updateIslandYaw(_ yawRadians: Float) {
        _ = yawRadians
    }

    func cleanup() {
        walkingTask?.cancel()
        walkingTask = nil
        visualRoot.removeAllActions()
        visualRoot.childNodes.forEach { $0.removeFromParentNode() }
        currentMood = nil
    }

    // MARK: - Body

    private func rebuildBody(mood: MascotMood) {
        let facingY = visualRoot.eulerAngles.y
        visualRoot.childNodes.forEach { $0.removeFromParentNode() }
        let body = MascotBodyFactory.makeBody(mood: mood)
        visualRoot.addChildNode(body)
        visualRoot.eulerAngles.y = facingY
        currentMood = mood
        applyFacing()
    }

    private func applyFacing() {
        let dx = lastMoveLocalDelta.x
        let dz = lastMoveLocalDelta.z
        guard abs(dx) > 0.001 || abs(dz) > 0.001 else { return }
        // 身體面向 +Z；依島上移動方向轉向
        visualRoot.eulerAngles.y = atan2(dx, dz)
    }

    // MARK: - Position / walk

    private func syncPosition(animated: Bool) {
        let walkable = IslandSceneLayout.walkableBlocks(from: blocks, placements: placements)
        guard !walkable.isEmpty else { return }

        let block: VoxelCoord
        if let current = currentBlock, walkable.contains(current) {
            block = current
        } else if let start = IslandSceneLayout.preferredStartBlock(in: walkable) {
            block = start
            currentBlock = start
        } else {
            return
        }

        let target = IslandSceneLayout.mascotStandPosition(for: block, blocks: blocks)
        if animated {
            let move = SCNAction.move(to: target, duration: 0.5)
            move.timingMode = .easeInEaseOut
            rootNode.runAction(move)
        } else {
            rootNode.position = target
        }
    }

    private func startIdleAnimation(for mood: MascotMood) {
        visualRoot.removeAction(forKey: "idleBounce")
        visualRoot.position = SCNVector3Zero

        let amplitude: Float
        let duration: Double
        switch mood {
        case .normal:
            amplitude = 0.03
            duration = 0.85
        case .happy:
            amplitude = 0.055
            duration = 0.55
        case .sad:
            amplitude = 0.018
            duration = 1.1
        case .angry:
            amplitude = 0.025
            duration = 0.35
        }

        let up = SCNAction.moveBy(x: 0, y: CGFloat(amplitude), z: 0, duration: duration)
        let down = SCNAction.moveBy(x: 0, y: CGFloat(-amplitude), z: 0, duration: duration)
        up.timingMode = .easeInEaseOut
        down.timingMode = .easeInEaseOut

        if mood == .angry {
            let shakeL = SCNAction.moveBy(x: 0.02, y: 0, z: 0, duration: 0.07)
            let shakeR = SCNAction.moveBy(x: -0.04, y: 0, z: 0, duration: 0.07)
            let shakeReset = SCNAction.moveBy(x: 0.02, y: 0, z: 0, duration: 0.07)
            visualRoot.runAction(
                .repeatForever(.sequence([up, down, shakeL, shakeR, shakeReset])),
                forKey: "idleBounce"
            )
        } else {
            visualRoot.runAction(.repeatForever(.sequence([up, down])), forKey: "idleBounce")
        }
    }

    private func restartWalkingLoop() {
        walkingTask?.cancel()
        guard isWalkingEnabled else { return }

        walkingTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 1.8...3.2)))
                guard !Task.isCancelled else { break }
                await walkToNextBlock()
            }
        }
    }

    @MainActor
    private func walkToNextBlock() async {
        guard isWalkingEnabled else { return }
        let walkable = IslandSceneLayout.walkableBlocks(from: blocks, placements: placements)
        guard !walkable.isEmpty else { return }

        let fromBlock: VoxelCoord
        if let current = currentBlock, walkable.contains(current) {
            fromBlock = current
        } else if let start = IslandSceneLayout.preferredStartBlock(in: walkable) {
            fromBlock = start
            currentBlock = start
        } else {
            return
        }

        let neighbors = IslandSceneLayout.walkableNeighbors(of: fromBlock, in: walkable)
        guard let next = neighbors.randomElement() else { return }

        let fromPosition = IslandSceneLayout.mascotStandPosition(for: fromBlock, blocks: blocks)
        let targetPosition = IslandSceneLayout.mascotStandPosition(for: next, blocks: blocks)
        let localDelta = SCNVector3(
            targetPosition.x - fromPosition.x,
            0,
            targetPosition.z - fromPosition.z
        )
        if abs(localDelta.x) > 0.001 || abs(localDelta.z) > 0.001 {
            lastMoveLocalDelta = localDelta
        }
        applyFacing()

        let move = SCNAction.move(to: targetPosition, duration: 0.85)
        move.timingMode = .easeInEaseOut
        await rootNode.runAction(move)
        currentBlock = next

        try? await Task.sleep(for: .milliseconds(850))
    }
}
