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
    let mergePhase: IslandMergePhase
    let satelliteBlocks: [VoxelCoord]
    let highlightBlocks: Set<VoxelCoord>
    let isMergeAnimationActive: Bool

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
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60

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

        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.controller.sync(
            isHatched: isHatched,
            mascotMood: mascotMood,
            blocks: displayBlocks,
            existingBlocks: existingBlocks,
            mergePhase: mergePhase,
            satelliteBlocks: satelliteBlocks,
            highlightBlocks: highlightBlocks,
            isMergeAnimationActive: isMergeAnimationActive
        )

        let gesturesEnabled = !isMergeAnimationActive
        context.coordinator.panGesture?.isEnabled = gesturesEnabled
        context.coordinator.pinchGesture?.isEnabled = gesturesEnabled

        if context.coordinator.lastMood != mascotMood {
            context.coordinator.lastMood = mascotMood
            context.coordinator.controller.updateMascotMood(mascotMood)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let controller = IslandSceneController()
        var lastMood: MascotMood?
        weak var panGesture: UIPanGestureRecognizer?
        weak var pinchGesture: UIPinchGestureRecognizer?
        private var lastPinchScale: CGFloat = 1.0

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view else { return }

            switch gesture.state {
            case .changed:
                let translation = gesture.translation(in: view)
                let deltaRadians = -Float(translation.x) * 0.01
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
        mergePhase: .idle,
        satelliteBlocks: [],
        highlightBlocks: [],
        isMergeAnimationActive: false
    )
    .frame(height: 320)
    .background(AppTheme.surface)
}
