//
//  MascotSceneNode.swift
//  Come_Talk
//
//  SceneKit 吉祥物 — 像素圖 billboard + 島上行走。
//

import SceneKit
import UIKit

@MainActor
final class MascotSceneNode {
    let rootNode = SCNNode()
    private let spriteNode = SCNNode()
    private static let spriteSize: CGFloat = 0.9
    private var walkingTask: Task<Void, Never>?
    private var currentBlock: VoxelCoord?
    private var blocks: [VoxelCoord] = []
    private var lastMoveLocalDelta = SCNVector3(1, 0, 0)
    private var islandYawRadians: Float = 0
    private var isWalkingEnabled = true

    /// 固定相機在 XZ 平面的右方向（對應 IslandSceneController 主相機）。
    private static let cameraRightXZ: (x: Float, z: Float) = {
        let viewX: Float = -6
        let viewZ: Float = -8
        let length = sqrt(viewX * viewX + viewZ * viewZ)
        return (viewZ / length, -viewX / length)
    }()

    private static let textureFlipTransform: SCNMatrix4 = {
        let flip = SCNMatrix4MakeScale(-1, 1, 1)
        let offset = SCNMatrix4MakeTranslation(1, 0, 0)
        return SCNMatrix4Mult(offset, flip)
    }()

    init() {
        rootNode.name = "mascotRoot"
        spriteNode.name = "mascotSprite"
        // root 對齊方塊頂面（腳底）；plane 預設以中心為原點，需上移半高才不會埋入方塊
        spriteNode.position = SCNVector3(0, Float(Self.spriteSize / 2), 0)
        spriteNode.renderingOrder = 100
        rootNode.renderingOrder = 100
        rootNode.addChildNode(spriteNode)
    }

    func configure(mood: MascotMood, blocks: [VoxelCoord], walkingEnabled: Bool) {
        self.blocks = blocks
        self.isWalkingEnabled = walkingEnabled
        updateTexture(mood: mood)
        syncPosition(animated: false)
        startIdleAnimation()
        restartWalkingLoop()
    }

    func updateMood(_ mood: MascotMood) {
        updateTexture(mood: mood)
    }

    func updateBlocks(_ blocks: [VoxelCoord], animated: Bool) {
        self.blocks = blocks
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

    func updateIslandYaw(_ yawRadians: Float) {
        islandYawRadians = yawRadians
        // 抵消 islandContainer 的 Y 旋轉，避免 billboard 與父節點旋轉疊加後側對相機而消失
        rootNode.eulerAngles.y = -yawRadians
        applyFacing()
    }

    func cleanup() {
        walkingTask?.cancel()
        walkingTask = nil
        spriteNode.removeAllActions()
    }

    // MARK: - Private

    private func updateTexture(mood: MascotMood) {
        let image = UIImage(named: mood.assetName)
        let plane = SCNPlane(width: Self.spriteSize, height: Self.spriteSize)
        let material = SCNMaterial()
        material.diffuse.contents = image
        material.isDoubleSided = true
        material.diffuse.magnificationFilter = .nearest
        material.diffuse.minificationFilter = .nearest
        // 避免旋轉島嶼時方塊從相機方向遮擋吉祥物
        material.readsFromDepthBuffer = false
        material.writesToDepthBuffer = false
        plane.materials = [material]

        spriteNode.geometry = plane
        let billboard = SCNBillboardConstraint()
        // 只繞 Y 軸朝向相機，保持直立，避免與 islandContainer 旋轉疊加後側面消失
        billboard.freeAxes = .Y
        spriteNode.constraints = [billboard]
        applyFacing()
    }

    private func applyFacing() {
        guard let plane = spriteNode.geometry as? SCNPlane,
              let material = plane.firstMaterial else { return }

        let facesScreenRight = Self.screenSpaceFacesRight(
            localDelta: lastMoveLocalDelta,
            yawRadians: islandYawRadians
        )
        material.diffuse.contentsTransform = facesScreenRight
            ? SCNMatrix4Identity
            : Self.textureFlipTransform
    }

    private static func screenSpaceFacesRight(localDelta: SCNVector3, yawRadians: Float) -> Bool {
        let cosYaw = cos(yawRadians)
        let sinYaw = sin(yawRadians)
        let worldDx = localDelta.x * cosYaw + localDelta.z * sinYaw
        let worldDz = -localDelta.x * sinYaw + localDelta.z * cosYaw
        let screenDot = worldDx * cameraRightXZ.x + worldDz * cameraRightXZ.z
        return screenDot <= 0
    }

    private func syncPosition(animated: Bool) {
        let walkable = IslandSceneLayout.surfaceBlocks(from: blocks)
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

    private func startIdleAnimation() {
        let up = SCNAction.moveBy(x: 0, y: 0.03, z: 0, duration: 0.8)
        let down = SCNAction.moveBy(x: 0, y: -0.03, z: 0, duration: 0.8)
        up.timingMode = .easeInEaseOut
        down.timingMode = .easeInEaseOut
        spriteNode.runAction(.repeatForever(.sequence([up, down])), forKey: "idleBounce")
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
        let walkable = IslandSceneLayout.surfaceBlocks(from: blocks)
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
