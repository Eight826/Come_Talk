//
//  AuthReasonPicker.swift
//  Come_Talk
//

import SwiftUI

struct AuthReasonPicker: View {
    let title: String
    @Binding var selection: ReasonForUseOption?
    @Binding var otherText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.8))

            VStack(spacing: 8) {
                ForEach(ReasonForUseOption.allCases) { option in
                    reasonChip(option: option)
                }
            }

            if selection == .other {
                TextField("請說明其他原因…", text: $otherText, axis: .vertical)
                    .lineLimit(2...4)
                    .font(.system(size: 16))
                    .foregroundStyle(AppTheme.onSurface)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(AppTheme.surfaceContainerLowest)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(AppTheme.primary.opacity(0.12), lineWidth: 1)
                    }
            }
        }
    }

    private func reasonChip(option: ReasonForUseOption) -> some View {
        let isSelected = selection == option

        return Button {
            selection = option
            if option != .other {
                otherText = ""
            }
        } label: {
            Text(option.label)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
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
