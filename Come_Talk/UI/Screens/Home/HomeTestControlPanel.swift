//
//  HomeTestControlPanel.swift
//  Come_Talk
//
//  開發用測試控制面板 — 快速切換首頁狀態預覽（僅 DEBUG）。
//

#if DEBUG
import SwiftUI

/// 測試控制面板 — 可摺疊，用於切換 isHatched / weather / mascotMood / timeOfDay
struct HomeTestControlPanel: View {
    @Binding var isHatched: Bool
    @Binding var weather: WeatherType
    @Binding var mascotMood: MascotMood
    @Binding var timeOfDay: TimeOfDay
    var onSimulateIslandGrowth: (() -> Void)? = nil

    @State private var isExpanded = false

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.35)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                    Text("開發測試面板")
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                }
                .foregroundStyle(AppTheme.onSurfaceVariant)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: $isHatched) {
                        Label(
                            isHatched ? "已孵化（吉祥物）" : "未孵化（蛋）",
                            systemImage: isHatched ? "bird.fill" : "oval.fill"
                        )
                        .font(.subheadline)
                    }
                    .tint(AppTheme.primary)

                    if let onSimulateIslandGrowth {
                        Divider()

                        Button(action: onSimulateIslandGrowth) {
                            Label("模擬統整成長（+1 空島）", systemImage: "plus.square.fill.on.square.fill")
                                .font(.subheadline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.secondary)
                    }

                    if isHatched {
                        Divider()

                        Text("吉祥物")
                            .font(.caption)
                            .foregroundStyle(AppTheme.onSurfaceVariant)

                        HStack(spacing: 8) {
                            ForEach(MascotMood.allCases) { mood in
                                testChip(
                                    title: mood.rawValue,
                                    icon: mood.systemImageName,
                                    isSelected: mascotMood == mood
                                ) {
                                    mascotMood = mood
                                }
                            }
                        }
                    }

                    Divider()

                    Text("天氣")
                        .font(.caption)
                        .foregroundStyle(AppTheme.onSurfaceVariant)

                    HStack(spacing: 8) {
                        ForEach(WeatherType.allCases) { type in
                            testChip(
                                title: type.rawValue,
                                icon: type.systemImageName,
                                isSelected: weather == type
                            ) {
                                weather = type
                            }
                        }
                    }

                    Text("時段")
                        .font(.caption)
                        .foregroundStyle(AppTheme.onSurfaceVariant)

                    HStack(spacing: 8) {
                        ForEach(TimeOfDay.allCases) { period in
                            testChip(
                                title: period.rawValue,
                                icon: period == .day ? "sun.max.fill" : "moon.stars.fill",
                                isSelected: timeOfDay == period
                            ) {
                                timeOfDay = period
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        }
        .padding(.horizontal, 12)
    }

    private func testChip(
        title: String,
        icon: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background {
                Capsule()
                    .fill(isSelected ? AppTheme.primary.opacity(0.2) : Color.gray.opacity(0.1))
            }
            .overlay {
                Capsule()
                    .stroke(isSelected ? AppTheme.primary : Color.clear, lineWidth: 1.5)
            }
            .foregroundStyle(isSelected ? AppTheme.primary : AppTheme.onSurfaceVariant)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State private var isHatched = true
        @State private var weather: WeatherType = .sunny
        @State private var mascotMood: MascotMood = .normal
        @State private var timeOfDay: TimeOfDay = .day

        var body: some View {
            HomeTestControlPanel(
                isHatched: $isHatched,
                weather: $weather,
                mascotMood: $mascotMood,
                timeOfDay: $timeOfDay
            )
            .padding()
        }
    }
    return PreviewWrapper()
}
#endif
