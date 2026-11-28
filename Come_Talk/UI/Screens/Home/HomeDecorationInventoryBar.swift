//
//  HomeDecorationInventoryBar.swift
//  Come_Talk
//
//  首頁裝飾物數量列 — 大框容器 + 可點擊選取進入放置模式。
//

import SwiftUI

struct HomeDecorationInventoryBar: View {
    let inventory: IslandDecorationInventory
    @Binding var selectedKind: DecorationThumbnailKind?

    private let compactCardSize: CGFloat = 40
    private let expandedCardSize: CGFloat = 60

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("裝飾物")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))

                if selectedKind != nil {
                    Text("點島上格子放置 · 再點取消")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.primaryDim.opacity(0.85))
                } else {
                    Text("點一下收回 · 長按旋轉 90°")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.55))
                }
            }
            .padding(.horizontal, 2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(DecorationThumbnailKind.allCases) { kind in
                        inventoryCard(
                            kind: kind,
                            count: kind.count(in: inventory),
                            isSelected: selectedKind == kind
                        )
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 4)
                .animation(.spring(response: 0.32, dampingFraction: 0.82), value: selectedKind)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.42))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(
                            selectedKind != nil
                                ? AppTheme.primary.opacity(0.35)
                                : Color.white.opacity(0.6),
                            lineWidth: selectedKind != nil ? 1.5 : 1
                        )
                }
                .shadow(color: AppTheme.primary.opacity(0.06), radius: 10, y: 4)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.black.opacity(0.06), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 6)
                .offset(y: 10)
                .allowsHitTesting(false)
        }
    }

    private func inventoryCard(
        kind: DecorationThumbnailKind,
        count: Int,
        isSelected: Bool
    ) -> some View {
        let size = isSelected ? expandedCardSize : compactCardSize
        let isEnabled = count > 0

        return Button {
            guard isEnabled || isSelected else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                selectedKind = isSelected ? nil : kind
            }
        } label: {
            VStack(spacing: isSelected ? 5 : 2) {
                ZStack {
                    RoundedRectangle(cornerRadius: isSelected ? 12 : 10, style: .continuous)
                        .fill(Color.white.opacity(isSelected ? 0.62 : 0.4))
                        .overlay {
                            RoundedRectangle(cornerRadius: isSelected ? 12 : 10, style: .continuous)
                                .stroke(
                                    AppTheme.primary.opacity(isSelected ? 0.4 : 0.08),
                                    lineWidth: isSelected ? 1.5 : 1
                                )
                        }

                    DecorationThumbnailSceneView(kind: kind, isExpanded: isSelected)
                        .opacity(isEnabled ? 1 : 0.35)
                        .allowsHitTesting(false)
                }
                .frame(width: size, height: size)
                .overlay(alignment: .topTrailing) {
                    Text("\(count)")
                        .font(.system(size: isSelected ? 10 : 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, isSelected ? 5 : 4)
                        .padding(.vertical, isSelected ? 2 : 1)
                        .background {
                            Capsule()
                                .fill(
                                    count > 0
                                        ? AppTheme.primaryDim
                                        : AppTheme.primary.opacity(0.35)
                                )
                        }
                        .offset(x: isSelected ? 4 : 3, y: isSelected ? -4 : -3)
                }

                Text(kind.title)
                    .font(.system(size: 9, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(
                        AppTheme.onSurfaceVariant.opacity(isSelected ? 0.9 : 0.65)
                    )
            }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled && !isSelected)
    }
}

#Preview("收合") {
    ZStack {
        AppTheme.surface.ignoresSafeArea()
        HomeDecorationInventoryBar(
            inventory: IslandDecorationInventory(
                benchCount: 1,
                lampCount: 2,
                pathCount: 3,
                treeCount: 2
            ),
            selectedKind: .constant(nil)
        )
    }
}
