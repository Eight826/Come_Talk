//
//  AuthGenderPicker.swift
//  Come_Talk
//

import SwiftUI

struct AuthGenderPicker: View {
    let title: String
    @Binding var selection: GenderOption?

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.8))

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(GenderOption.allCases) { option in
                    genderChip(option: option)
                }
            }
        }
    }

    private func genderChip(option: GenderOption) -> some View {
        let isSelected = selection == option

        return Button {
            selection = option
        } label: {
            Text(option.label)
                .font(.system(size: 14, weight: .medium))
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
