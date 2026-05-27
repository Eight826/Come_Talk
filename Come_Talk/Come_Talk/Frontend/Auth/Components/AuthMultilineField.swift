//
//  AuthMultilineField.swift
//  Come_Talk
//

import SwiftUI

struct AuthMultilineField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var lineLimit: ClosedRange<Int> = 3...6

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.8))

            TextField(placeholder, text: $text, axis: .vertical)
                .lineLimit(lineLimit)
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
