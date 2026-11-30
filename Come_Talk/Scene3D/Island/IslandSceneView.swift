//
//  IslandSceneView.swift
//  Come_Talk
//
//  SwiftUI 包裝 SceneKit 空島場景。
//

import SceneKit
import SwiftUI
import UIKit

struct IslandSceneView: UIViewRepresentable {
    let isHatched: Bool
    let mascotMood: MascotMood
    let displayBlocks: [VoxelCoord]
    let existingBlocks: [VoxelCoord]
    let scenerySessionCount: Int
    let mergePhase: IslandMergePhase
    let satelliteBlocks: [VoxelCoord]
    let highlightBlocks: Set<VoxelCoord>
    let isMergeAnimationActive: Bool
    var placements: [IslandDecorationPlacement] = []
    var placementCandidateBlocks: Set<VoxelCoord> = []
    /// 是否允許使用者拖曳／縮放島嶼（登入頁可關閉）
    var allowsUserInteraction: Bool = true
    /// 是否允許點格放置／收回（登入頁關閉）
    var allowsBlockTaps: Bool = false
    /// 是否自動慢速自轉
    var autoRotate: Bool = false
    /// 畫面不可見時暫停渲染與動畫（例如切到其他分頁）
    var isPaused: Bool = false
    /// 每秒影格數；裝飾小圖或登入頁可降到 30
    var preferredFramesPerSecond: Int = 60
    /// 反鋸齒；小畫面用 2x 即可
    var antialiasingMode: SCNAntialiasingMode = .multisampling4X
    var onTapBlock: ((VoxelCoord) -> Void)?
    var onLongPressBlock: ((VoxelCoord) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = context.coordinator.controller.scene
        view.backgroundColor = .clear
        view.isOpaque = false
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = antialiasingMode
        view.preferredFramesPerSecond = preferredFramesPerSecond

        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        context.coordinator.panGesture = pan

        let pinch = UIPinchGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePinch(_:))
        )
        pinch.delegate = context.coordinator
        view.addGestureRecognizer(pinch)
        context.coordinator.pinchGesture = pinch

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        tap.delegate = context.coordinator
        view.addGestureRecognizer(tap)
        context.coordinator.tapGesture = tap

        let longPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )
        longPress.minimumPressDuration = 0.35
        longPress.delegate = context.coordinator
        view.addGestureRecognizer(longPress)
        context.coordinator.longPressGesture = longPress

        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.onTapBlock = onTapBlock
        context.coordinator.onLongPressBlock = onLongPressBlock
        context.coordinator.controller.sync(
            isHatched: isHatched,
            mascotMood: mascotMood,
            blocks: displayBlocks,
            existingBlocks: existingBlocks,
            scenerySessionCount: scenerySessionCount,
            mergePhase: mergePhase,
            satelliteBlocks: satelliteBlocks,
            highlightBlocks: highlightBlocks,
            isMergeAnimationActive: isMergeAnimationActive,
            placements: placements,
            placementCandidateBlocks: placementCandidateBlocks
        )

        let gesturesEnabled = allowsUserInteraction && !isMergeAnimationActive
        context.coordinator.panGesture?.isEnabled = gesturesEnabled
        context.coordinator.pinchGesture?.isEnabled = gesturesEnabled
        let blockGesturesEnabled = allowsBlockTaps && !isMergeAnimationActive
        context.coordinator.tapGesture?.isEnabled = blockGesturesEnabled
        context.coordinator.longPressGesture?.isEnabled = blockGesturesEnabled
        context.coordinator.controller.setAutoRotationEnabled(autoRotate)

        if let scene = uiView.scene, scene.isPaused != isPaused {
            scene.isPaused = isPaused
        }

        if context.coordinator.lastMood != mascotMood {
            context.coordinator.lastMood = mascotMood
            context.coordinator.controller.updateMascotMood(mascotMood)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let controller = IslandSceneController()
        var lastMood: MascotMood?
        var onTapBlock: ((VoxelCoord) -> Void)?
        var onLongPressBlock: ((VoxelCoord) -> Void)?
        weak var panGesture: UIPanGestureRecognizer?
        weak var pinchGesture: UIPinchGestureRecognizer?
        weak var tapGesture: UITapGestureRecognizer?
        weak var longPressGesture: UILongPressGestureRecognizer?
        private var lastPinchScale: CGFloat = 1.0
        private var didHandleLongPress = false

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view else { return }

            switch gesture.state {
            case .changed:
                let translation = gesture.translation(in: view)
                let deltaRadians = Float(translation.x) * 0.01
                controller.applyYawRotation(deltaRadians: deltaRadians)
                gesture.setTranslation(.zero, in: view)
            case .ended, .cancelled:
                gesture.setTranslation(.zero, in: view)
            default:
                break
            }
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            switch gesture.state {
            case .began:
                lastPinchScale = gesture.scale
            case .changed:
                let delta = Float(gesture.scale / lastPinchScale)
                lastPinchScale = gesture.scale
                controller.applyPinchDelta(delta)
            case .ended, .cancelled:
                lastPinchScale = 1.0
            default:
                break
            }
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended,
                  let view = gesture.view as? SCNView else { return }
            if didHandleLongPress {
                didHandleLongPress = false
                return
            }
            let point = gesture.location(in: view)
            guard let coord = controller.hitCoord(at: point, in: view) else { return }
            onTapBlock?(coord)
        }

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard let view = gesture.view as? SCNView else { return }
            switch gesture.state {
            case .began:
                let point = gesture.location(in: view)
                guard let coord = controller.hitCoord(at: point, in: view) else { return }
                didHandleLongPress = true
                onLongPressBlock?(coord)
            case .ended, .cancelled, .failed:
                // 略延遲清除，避免同一次 touch-up 的 tap 仍觸發收回。
                DispatchQueue.main.async { [weak self] in
                    self?.didHandleLongPress = false
                }
            default:
                break
            }
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            let isPanPinch =
                (gestureRecognizer is UIPanGestureRecognizer && otherGestureRecognizer is UIPinchGestureRecognizer)
                || (gestureRecognizer is UIPinchGestureRecognizer && otherGestureRecognizer is UIPanGestureRecognizer)
            return isPanPinch
        }
    }
}

#Preview("SceneKit 空島") {
    IslandSceneView(
        isHatched: true,
        mascotMood: .normal,
        displayBlocks: IslandLayoutBuilder.baseBlocks,
        existingBlocks: IslandLayoutBuilder.baseBlocks,
        scenerySessionCount: 0,
        mergePhase: .idle,
        satelliteBlocks: [],
        highlightBlocks: [],
        isMergeAnimationActive: false
    )
    .frame(height: 320)
    .background(AppTheme.surface)
}
