//
//  ChatSummaryReportSheet.swift
//  Come_Talk
//
//  統整報告 — 聊天結束後與歷史頁共用。
//

import SwiftUI

struct ChatSummaryReportSheet: View {
    let summary: String
    let savedAt: Date
    var mood: MascotMood?
    var isLegacyFormat: Bool = false
    var completeTitle: String = "完成，回到小島"
    var onComplete: () -> Void

    @State private var appeared = false

    private var orbTint: Color { mood?.tint ?? AppTheme.tertiary }

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)

            VStack(spacing: AppSpacing.l) {
                ScrollView {
                    VStack(spacing: AppSpacing.l) {
                        header

                        if isLegacyFormat {
                            Label("這是舊版的對話紀錄，僅供參考。", systemImage: "info.circle")
                                .font(AppFont.footnote)
                                .foregroundStyle(AppTheme.secondaryLabel)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Text(summary)
                            .font(AppFont.body)
                            .foregroundStyle(AppTheme.label)
                            .lineSpacing(6)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .glassSurface(cornerRadius: AppRadius.card)
                    }
                    .padding(.top, AppSpacing.xxl)
                }
                .scrollIndicators(.hidden)

                PrimaryCapsuleButton(title: completeTitle, action: onComplete)
            }
            .padding(.horizontal, AppSpacing.page)
            .padding(.bottom, AppSpacing.l)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(AppRadius.sheet)
        .onAppear { appeared = true }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, orbTint.opacity(0.45), orbTint],
                        center: UnitPoint(x: 0.35, y: 0.3),
                        startRadius: 0,
                        endRadius: 44
                    )
                )
                .frame(width: 72, height: 72)
                .overlay {
                    if let mood {
                        Image(systemName: mood.systemImageName)
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                    }
                }
                .shadow(color: orbTint.opacity(0.3), radius: 16, y: 10)
                .scaleEffect(appeared ? 1 : 0.6)
                .opacity(appeared ? 1 : 0)
                .animation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.15), value: appeared)
                .accessibilityHidden(true)

            Text("對話統整")
                .font(AppFont.title)
                .foregroundStyle(AppTheme.label)
                .accessibilityAddTraits(.isHeader)

            Text(subtitle)
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
        }
    }

    private var subtitle: String {
        let date = HistoryViewModel.formattedSavedAt(savedAt)
        if let mood { return "\(date) · 心情：\(mood.rawValue)" }
        return date
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        ChatSummaryReportSheet(
            summary: "• 使用者提到近期睡眠不佳。\n• 對課業壓力感到焦慮。",
            savedAt: Date(),
            mood: .sad,
            onComplete: {}
        )
    }
}
