//
//  AuthAgePicker.swift
//  Come_Talk
//

import SwiftUI

struct AuthAgePicker: View {
    let title: String
    @Binding var selection: Int

    private let ages = Array(13...120)
    private let itemWidth: CGFloat = 56

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.8))

            GeometryReader { geometry in
                let horizontalInset = max(0, (geometry.size.width - itemWidth) / 2)

                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppTheme.primary.opacity(0.25), lineWidth: 1.5)
                        .frame(width: itemWidth + 12, height: 52)

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 0) {
                            ForEach(ages, id: \.self) { age in
                                Text("\(age)")
                                    .font(.system(
                                        size: age == selection ? 28 : 18,
                                        weight: age == selection ? .semibold : .regular
                                    ))
                                    .foregroundStyle(
                                        age == selection
                                            ? AppTheme.primary
                                            : AppTheme.onSurfaceVariant.opacity(0.35)
                                    )
                                    .frame(width: itemWidth, height: 52)
                                    .id(age)
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .contentMargins(.horizontal, horizontalInset, for: .scrollContent)
                    .scrollTargetBehavior(.viewAligned)
                    .scrollPosition(id: scrollPositionBinding)
                }
            }
            .frame(height: 60)
            .background(AppTheme.surfaceContainerLowest)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppTheme.primary.opacity(0.12), lineWidth: 1)
            }
        }
    }

    private var scrollPositionBinding: Binding<Int?> {
        Binding(
            get: { selection },
            set: { newValue in
                if let newValue {
                    selection = newValue
                }
            }
        )
    }
}
