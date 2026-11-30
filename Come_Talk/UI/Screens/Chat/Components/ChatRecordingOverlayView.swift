//
//  ChatRecordingOverlayView.swift
//  Come_Talk
//
//  語音錄製狀態覆蓋層 — 本階段僅 UI 切換。
//

import SwiftUI

struct ChatRecordingOverlayView: View {
    var onStopRecording: () -> Void

    @State private var pulse = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 32) {
                waveformBars

                Text("正在聆聽…")
                    .font(AppFont.title2)
                    .foregroundStyle(AppTheme.label)
                    .scaleEffect(pulse ? 1.1 : 1)
                    .opacity(pulse ? 0.8 : 1)

                Button(action: onStopRecording) {
                    Image(systemName: "mic.fill")
                        .font(.title)
                        .foregroundStyle(.white)
                        .frame(width: 80, height: 80)
                        .background {
                            Circle()
                                .fill(AppTheme.primary)
                                .shadow(radius: 20)
                        }
                        .scaleEffect(1.25)
                }
                .buttonStyle(PressableButtonStyle(scale: 0.94))
                .accessibilityLabel("停止錄音")
                .padding(.top, 24)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var waveformBars: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(0..<7, id: \.self) { index in
                WaveformBar(delay: Double(index) * 0.1)
            }
        }
        .frame(height: 48)
    }
}

private struct WaveformBar: View {
    let delay: Double
    @State private var animating = false

    var body: some View {
        RoundedRectangle(cornerRadius: 99)
            .fill(AppTheme.primary)
            .frame(width: 3, height: animating ? 24 : 12)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 1)
                    .repeatForever(autoreverses: true)
                    .delay(delay)
                ) {
                    animating = true
                }
            }
    }
}

#Preview {
    ChatRecordingOverlayView(onStopRecording: {})
}
