//
//  PlaceholderTabContent.swift
//  Come_Talk
//
//  分頁佔位內容 — 顯示「待開發」。
//

import SwiftUI

struct PlaceholderTabContent: View {
    var body: some View {
        ZStack {
            AppTheme.surface
                .ignoresSafeArea()

            Text("待開發")
                .font(.title3.weight(.medium))
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.5))
        }
    }
}

#Preview {
    PlaceholderTabContent()
}
