//
//  ChatSummaryReportSheet.swift
//  Come_Talk
//
//  統整分析報告 — 列點式重點預覽。
//

import SwiftUI

struct ChatSummaryReportSheet: View {
    let summary: String
    let savedAt: Date
    var isLegacyFormat: Bool = false
    var onComplete: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(HistoryViewModel.formattedSavedAt(savedAt))
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.onSurfaceVariant)

                    if isLegacyFormat {
                        Text("此為舊版對話紀錄，僅供參考。")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.primary.opacity(0.8))
                    }

                    Text(summary)
                        .font(.system(size: 16))
                        .foregroundStyle(AppTheme.onSurface)
                        .lineSpacing(6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(24)
            }
            .background(AppTheme.surface)
            .navigationTitle("對話重點")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成", action: onComplete)
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    ChatSummaryReportSheet(
        summary: "• 使用者提到近期睡眠不佳。\n• 對課業壓力感到焦慮。",
        savedAt: Date(),
        onComplete: {}
    )
}
