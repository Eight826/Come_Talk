//
//  HistoryView.swift
//  Come_Talk
//
//  歷史分頁 — 以儲存時間列出過往統整報告。
//

import SwiftUI

struct HistoryView: View {
    @Environment(SessionManager.self) private var session

    @State private var viewModel = HistoryViewModel()
    @State private var selectedSession: ChatHistorySession?
    @State private var sessionToDelete: ChatHistorySession?

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                moodFilterBar

                if viewModel.isLoading {
                    ProgressView()
                        .tint(AppTheme.primary)
                        .padding(.top, 40)
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.primary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 24)
                } else if viewModel.sessions.isEmpty {
                    Text(viewModel.moodFilter == nil ? "尚無歷史對話" : "沒有「\(viewModel.moodFilter!.rawValue)」的報告")
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.onSurfaceVariant)
                        .padding(.top, 40)
                } else {
                    sessionList
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 48)
            .padding(.bottom, 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.surface)
        .task(id: session.userId) {
            guard let userId = session.userId else { return }
            await viewModel.loadHistory(userId: userId)
        }
        .sheet(item: $selectedSession) { session in
            ChatSummaryReportSheet(
                summary: session.displaySummary,
                savedAt: session.savedAt,
                isLegacyFormat: session.isLegacyFormat,
                onComplete: { selectedSession = nil }
            )
        }
        .confirmationDialog(
            "確定要刪除這筆歷史對話嗎？",
            isPresented: Binding(
                get: { sessionToDelete != nil },
                set: { if !$0 { sessionToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("刪除", role: .destructive) {
                guard let target = sessionToDelete,
                      let userId = session.userId else { return }
                sessionToDelete = nil
                Task {
                    await viewModel.deleteSession(userId: userId, session: target)
                }
            }
            Button("取消", role: .cancel) {
                sessionToDelete = nil
            }
        }
        .alert(
            "刪除失敗",
            isPresented: Binding(
                get: { viewModel.deleteErrorMessage != nil },
                set: { if !$0 { viewModel.deleteErrorMessage = nil } }
            )
        ) {
            Button("確定", role: .cancel) {
                viewModel.deleteErrorMessage = nil
            }
        } message: {
            if let message = viewModel.deleteErrorMessage {
                Text(message)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("歷史")
                .font(.system(size: 28, weight: .light, design: .serif))
                .foregroundStyle(AppTheme.onSurface)
            Text("過往對話統整")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity)
    }

    private var moodFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "全部", systemImage: nil, mood: nil)
                ForEach(MascotMood.allCases) { mood in
                    filterChip(title: mood.rawValue, systemImage: mood.systemImageName, mood: mood)
                }
            }
        }
        .accessibilityLabel("依心情篩選")
    }

    private func filterChip(title: String, systemImage: String?, mood: MascotMood?) -> some View {
        let isSelected = viewModel.moodFilter == mood
        return Button {
            guard let userId = session.userId else { return }
            Task { await viewModel.setMoodFilter(mood, userId: userId) }
        } label: {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(.system(size: 13, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(isSelected ? Color.white : AppTheme.primary)
            .background(
                Capsule().fill(isSelected ? AppTheme.primary : AppTheme.primary.opacity(0.08))
            )
        }
        .buttonStyle(.plain)
    }

    /// LazyVStack：最後一列出現時載入下一頁（每頁 20 筆）
    private var sessionList: some View {
        LazyVStack(spacing: 12) {
            ForEach(viewModel.sessions) { item in
                historyRow(session: item)
                    .onAppear {
                        guard let userId = session.userId else { return }
                        Task {
                            await viewModel.loadNextPageIfNeeded(userId: userId, currentSession: item)
                        }
                    }
            }

            if viewModel.isLoadingMore {
                ProgressView()
                    .tint(AppTheme.primary)
                    .padding(.vertical, 12)
            } else if !viewModel.hasMore, viewModel.sessions.count >= HistoryViewModel.pageSize {
                Text("已顯示全部紀錄")
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))
                    .padding(.vertical, 8)
            }
        }
    }

    private func historyRow(session: ChatHistorySession) -> some View {
        let isDeleting = viewModel.deletingSessionId == session.id

        return HStack(spacing: 0) {
            Button {
                selectedSession = session
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "clock")
                            .font(.system(size: 16))
                            .foregroundStyle(AppTheme.primary.opacity(0.7))
                        Text(HistoryViewModel.formattedSavedAt(session.savedAt))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(AppTheme.onSurface)
                        if let mood = session.mood {
                            Image(systemName: mood.systemImageName)
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.primary.opacity(0.8))
                                .accessibilityLabel(mood.rawValue)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.6))
                    }

                    Text(session.summaryPreview)
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.onSurfaceVariant)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.leading, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .disabled(isDeleting)

            Button {
                sessionToDelete = session
            } label: {
                Group {
                    if isDeleting {
                        ProgressView()
                            .tint(AppTheme.onSurfaceVariant)
                    } else {
                        Image(systemName: "trash")
                            .font(.system(size: 16))
                            .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))
                    }
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .disabled(isDeleting)
            .accessibilityLabel("刪除歷史對話")
            .padding(.trailing, 12)
        }
        .background(AppTheme.surfaceContainerLowest)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.primary.opacity(0.1), lineWidth: 1)
        }
    }
}

#Preview {
    HistoryView()
        .environment(SessionManager())
}
