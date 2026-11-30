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
    /// 首頁不在畫面上時，選中的 3D 預覽也停止
    var isActive: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.s) {
            HStack(spacing: AppSpacing.s) {
                Text("裝飾物")
                    .font(AppFont.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.label)
                Text(selectedKind != nil ? "點島上的格子放置，再點一次取消" : "點島上的裝飾收回，長按旋轉")
                    .font(AppFont.footnote)
                    .foregroundStyle(selectedKind != nil ? AppTheme.accent : AppTheme.secondaryLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            HStack(spacing: AppSpacing.s) {
                ForEach(DecorationThumbnailKind.allCases) { kind in
                    inventoryCard(kind: kind, count: kind.count(in: inventory), isSelected: selectedKind == kind)
                }
            }
        }
        .padding(AppSpacing.m)
        .glassSurface(cornerRadius: AppRadius.card)
        .overlay {
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .strokeBorder(AppTheme.primary.opacity(selectedKind != nil ? 0.35 : 0), lineWidth: 1.5)
        }
        .animation(AppMotion.standard, value: selectedKind)
        .sensoryFeedback(.selection, trigger: selectedKind)
    }

    private func inventoryCard(kind: DecorationThumbnailKind, count: Int, isSelected: Bool) -> some View {
        let isEnabled = count > 0

        return Button {
            guard isEnabled || isSelected else { return }
            selectedKind = isSelected ? nil : kind
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                        .fill(Color(light: 0xFFFFFF, dark: 0xFFFFFF, lightAlpha: isSelected ? 0.75 : 0.45, darkAlpha: isSelected ? 0.16 : 0.08))

                    if isSelected && isActive {
                        // 只有選中的那一個用即時 3D 慢慢轉
                        DecorationThumbnailSceneView(kind: kind, isExpanded: true)
                            .allowsHitTesting(false)
                    } else if let image = DecorationThumbnailImageCache.image(for: kind) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .opacity(isEnabled ? 1 : 0.35)
                    }
                }
                .frame(height: 56)
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                        .strokeBorder(AppTheme.primary.opacity(isSelected ? 0.5 : 0), lineWidth: 1.5)
                }
                .overlay(alignment: .topTrailing) {
                    Text("\(count)")
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Capsule().fill(isEnabled ? AppTheme.primary : AppTheme.secondaryLabel.opacity(0.5)))
                        .offset(x: 4, y: -4)
                }

                Text(kind.title)
                    .font(AppFont.footnote.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.secondaryLabel)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressableButtonStyle(scale: 0.94))
        .disabled(!isEnabled && !isSelected)
        .accessibilityLabel("\(kind.title)，剩 \(count) 個")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
