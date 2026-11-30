//
//  HistoryView.swift
//  Come_Talk
//
//  歷史分頁 — 依月份列出過往統整報告，可用心情篩選。
//

import SwiftUI

struct HistoryView: View {
    /// 是否為目前顯示的分頁；切回來時重新整理，才看得到剛完成的統整
    var isActive: Bool = true

    @Environment(SessionManager.self) private var session

    @State private var viewModel = HistoryViewModel()
    @State private var selectedSession: ChatHistorySession?
    @State private var sessionToDelete: ChatHistorySession?

    var body: some View {
        ZStack {
            AmbientOrbBackground(isActive: isActive)

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.l) {
                    header
                    moodFilterBar

                    if viewModel.isLoading && viewModel.sessions.isEmpty {
                        ProgressView()
                            .tint(AppTheme.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else if let errorMessage = viewModel.errorMessage {
                        messageState(icon: "exclamationmark.triangle", text: errorMessage)
                    } else if viewModel.sessions.isEmpty {
                        messageState(
                            icon: "leaf",
                            text: viewModel.moodFilter.map { "還沒有「\($0.rawValue)」的統整報告" }
                                ?? "聊完按「統整」，報告就會出現在這裡"
                        )
                    } else {
                        sessionList
                    }
                }
                .padding(.horizontal, AppSpacing.page)
                .padding(.top, AppSpacing.s)
                .padding(.bottom, AppSpacing.xxl)
            }
            .scrollIndicators(.hidden)
            .refreshable { await reload() }
        }
        .task(id: session.userId) { await reload() }
        .onChange(of: isActive) { _, active in
            if active { Task { await reload() } }
        }
        .sheet(item: $selectedSession) { item in
            ChatSummaryReportSheet(
                summary: item.displaySummary,
                savedAt: item.savedAt,
                mood: item.mood,
                isLegacyFormat: item.isLegacyFormat,
                completeTitle: "關閉",
                onComplete: { selectedSession = nil }
            )
        }
        .confirmationDialog(
            "確定要刪除這份統整嗎？",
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
        } message: {
            Text("刪除後無法復原。")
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

    private func reload() async {
        guard let userId = session.userId else { return }
        await viewModel.loadHistory(userId: userId)
    }

    // MARK: - 標題與篩選

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("歷史")
                .font(AppFont.largeTitle)
                .foregroundStyle(AppTheme.label)
                .accessibilityAddTraits(.isHeader)
            Text("每一次聊天後的統整")
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
        }
    }

    private var moodFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.s) {
                filterChip(title: "全部", mood: nil)
                ForEach(MascotMood.allCases) { mood in
                    filterChip(title: mood.rawValue, mood: mood)
                }
            }
            .padding(.horizontal, AppSpacing.page)
        }
        .padding(.horizontal, -AppSpacing.page)
        .accessibilityLabel("依心情篩選")
    }

    private func filterChip(title: String, mood: MascotMood?) -> some View {
        FilterChip(title: title, isSelected: viewModel.moodFilter == mood) {
            guard let userId = session.userId else { return }
            Task { await viewModel.setMoodFilter(mood, userId: userId) }
        }
    }

    private func messageState(icon: String, text: String) -> some View {
        VStack(spacing: AppSpacing.s) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundStyle(AppTheme.tertiary)
            Text(text)
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }

    // MARK: - 列表（依月份分組；最後一列出現時載入下一頁）

    private var monthGroups: [(title: String, items: [ChatHistorySession])] {
        let calendar = Calendar.current
        var groups: [(title: String, items: [ChatHistorySession])] = []
        for item in viewModel.sessions {
            let parts = calendar.dateComponents([.year, .month], from: item.savedAt)
            let title = "\(parts.year ?? 0) 年 \(parts.month ?? 0) 月"
            if groups.last?.title == title {
                groups[groups.count - 1].items.append(item)
            } else {
                groups.append((title, [item]))
            }
        }
        return groups
    }

    private var sessionList: some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(monthGroups, id: \.title) { group in
                SectionCaption(title: group.title)
                    .padding(.top, AppSpacing.xs)
                ForEach(group.items) { item in
                    historyRow(item)
                        .onAppear {
                            guard let userId = session.userId else { return }
                            Task {
                                await viewModel.loadNextPageIfNeeded(userId: userId, currentSession: item)
                            }
                        }
                }
            }

            if viewModel.isLoadingMore {
                ProgressView()
                    .tint(AppTheme.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppSpacing.m)
            } else if !viewModel.hasMore, viewModel.sessions.count >= HistoryViewModel.pageSize {
                Text("已經是最早的紀錄了")
                    .font(AppFont.footnote)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppSpacing.s)
            }
        }
    }

    private func historyRow(_ item: ChatHistorySession) -> some View {
        let isDeleting = viewModel.deletingSessionId == item.id

        return Button {
            selectedSession = item
        } label: {
            HStack(alignment: .top, spacing: AppSpacing.m) {
                Circle()
                    .fill(item.mood?.tint ?? AppTheme.secondaryLabel.opacity(0.4))
                    .frame(width: 10, height: 10)
                    .padding(.top, 6)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(HistoryViewModel.formattedSavedAt(item.savedAt))
                            .font(AppFont.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.label)
                        Spacer(minLength: 4)
                        if let mood = item.mood {
                            Text(mood.rawValue)
                                .font(AppFont.footnote)
                                .foregroundStyle(AppTheme.secondaryLabel)
                        }
                    }
                    Text(item.summaryPreview)
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isDeleting {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.secondaryLabel.opacity(0.6))
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, AppSpacing.l)
            .padding(.vertical, 14)
            .glassSurface(cornerRadius: 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.98))
        .disabled(isDeleting)
        .contextMenu {
            Button(role: .destructive) {
                sessionToDelete = item
            } label: {
                Label("刪除", systemImage: "trash")
            }
        }
        .accessibilityHint("點兩下查看統整，長按可刪除")
    }
}

#Preview {
    HistoryView()
        .environment(SessionManager())
}
