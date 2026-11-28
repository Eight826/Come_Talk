//
//  TasksView.swift
//  Come_Talk
//
//  任務分頁 — 今日心情打卡、每日／里程碑任務與領取 XP。
//

import SwiftUI

struct TasksView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

    @State private var viewModel = TasksViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                checkinCard

                if viewModel.isLoading {
                    ProgressView()
                        .tint(AppTheme.primary)
                        .padding(.top, 24)
                } else if viewModel.definitions.isEmpty {
                    Text("目前沒有進行中的任務")
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.onSurfaceVariant)
                        .padding(.top, 24)
                } else {
                    taskSection(title: "每日任務", type: .daily)
                    taskSection(title: "成長里程碑", type: .milestone)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 48)
            .padding(.bottom, 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.surface)
        .onAppear {
            if let userId = session.userId {
                viewModel.start(userId: userId)
            }
        }
        .onChange(of: session.userId) { _, newValue in
            viewModel.stop()
            if let newValue {
                viewModel.start(userId: newValue)
            }
        }
        .onDisappear { viewModel.stop() }
        .overlay(alignment: .top) { toast }
        .alert(
            "發生錯誤",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("確定", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 8) {
            Text("任務")
                .font(.system(size: 28, weight: .light, design: .serif))
                .foregroundStyle(AppTheme.onSurface)
            Text("每日與成長目標 · Lv.\(islandGrowth.level)")
                .font(.system(size: 14))
                .foregroundStyle(AppTheme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity)
    }

    private var checkinCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("今天心情打卡")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.onSurface)
                Spacer()
                if viewModel.hasCheckedInToday {
                    Label("已打卡", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.primary)
                }
            }

            HStack(spacing: 10) {
                ForEach(MascotMood.allCases) { mood in
                    Button {
                        guard let userId = session.userId else { return }
                        Task { await viewModel.checkIn(mood: mood, userId: userId) }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: mood.systemImageName)
                                .font(.system(size: 20))
                            Text(mood.rawValue)
                                .font(.system(size: 12))
                        }
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .foregroundStyle(
                            viewModel.todayCheckinMood == mood ? Color.white : AppTheme.primary
                        )
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(viewModel.todayCheckinMood == mood
                                      ? AppTheme.primary
                                      : AppTheme.primary.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.hasCheckedInToday || viewModel.isCheckingIn)
                    .accessibilityLabel("心情打卡：\(mood.rawValue)")
                }
            }
            .opacity(viewModel.hasCheckedInToday && viewModel.todayCheckinMood == nil ? 0.5 : 1)
        }
        .padding(18)
        .background(AppTheme.surfaceContainerLowest)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.primary.opacity(0.1), lineWidth: 1)
        }
    }

    @ViewBuilder
    private func taskSection(title: String, type: TaskType) -> some View {
        let items = viewModel.definitions.filter { $0.type == type }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.onSurfaceVariant)
                ForEach(items) { definition in
                    taskRow(definition)
                }
            }
        }
    }

    private func taskRow(_ definition: TaskDefinition) -> some View {
        let progress = viewModel.progress(for: definition)
        let current = min(progress?.progress ?? 0, definition.goal)
        let completed = progress?.completed ?? false
        let claimed = progress?.claimed ?? false
        let isClaiming = viewModel.isClaiming(definition)

        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(definition.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.onSurface)
                ProgressView(value: Double(current), total: Double(definition.goal))
                    .tint(AppTheme.primary)
                Text("\(current)/\(definition.goal) · +\(definition.rewardXP) XP")
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.onSurfaceVariant)
            }

            Button {
                guard let userId = session.userId else { return }
                Task {
                    let reward = await viewModel.claim(definition, userId: userId)
                    islandGrowth.applyXPGain(reward)
                }
            } label: {
                Group {
                    if isClaiming {
                        ProgressView().tint(.white)
                    } else {
                        Text(claimed ? "已領取" : (completed ? "領取" : "未完成"))
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
                .frame(minWidth: 68, minHeight: 34)
                .foregroundStyle(completed && !claimed ? Color.white : AppTheme.onSurfaceVariant)
                .background(
                    Capsule().fill(completed && !claimed
                                   ? AppTheme.primary
                                   : AppTheme.onSurfaceVariant.opacity(0.12))
                )
            }
            .buttonStyle(.plain)
            .disabled(!completed || claimed || isClaiming)
            .accessibilityLabel(claimed ? "已領取" : "領取 \(definition.rewardXP) XP")
        }
        .padding(16)
        .background(AppTheme.surfaceContainerLowest)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.primary.opacity(0.1), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var toast: some View {
        if let message = viewModel.toastMessage {
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(AppTheme.primary))
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task(id: message) {
                    try? await Task.sleep(for: .seconds(2))
                    viewModel.toastMessage = nil
                }
        }
    }
}

#Preview {
    TasksView()
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
}
