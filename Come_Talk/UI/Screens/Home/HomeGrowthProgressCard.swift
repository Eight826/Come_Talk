//
//  HomeGrowthProgressCard.swift
//  Come_Talk
//
//  首頁小島成長等級與 XP 進度卡。
//

import SwiftUI

struct HomeGrowthProgressCard: View {
    let progress: IslandGrowthProgress

    private let progressGradient = LinearGradient(
        colors: [Color(hex: 0xF472B6), Color(hex: 0xFB923C)],
        startPoint: .leading,
        endPoint: .trailing
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("等級 \(progress.level)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.onSurface)

                Spacer(minLength: 8)

                Text("\(progress.xpToNextLevel) XP 升級")
                    .font(.caption)
                    .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppTheme.primary.opacity(0.1))

                    Capsule()
                        .fill(progressGradient)
                        .frame(width: max(geo.size.width * progress.fraction, progress.fraction > 0 ? 8 : 0))
                }
            }
            .frame(height: 8)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.82))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.55), lineWidth: 1)
                }
                .shadow(color: AppTheme.primary.opacity(0.06), radius: 14, y: 5)
        }
    }
}

#Preview {
    HomeGrowthProgressCard(progress: .from(sessionCount: 5))
        .padding()
        .background(AppTheme.surface)
}
