//
//  TasksView.swift
//  Come_Talk
//
//  任務分頁 — 待實作內容。
//

import SwiftUI

struct TasksView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                Text("任務內容即將登場")
                    .font(.system(size: 15))
                    .foregroundStyle(AppTheme.onSurfaceVariant)
                    .padding(.top, 40)
            }
            .padding(.horizontal, 28)
            .padding(.top, 48)
            .padding(.bottom, 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.surface)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("任務")
                .font(.system(size: 28, weight: .light, design: .serif))
                .foregroundStyle(AppTheme.onSurface)
            Text("每日與成長目標")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    TasksView()
}
