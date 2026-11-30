//
//  DesignComponents.swift
//  Come_Talk
//
//  新版設計系統的基礎元件：玻璃卡片、按鈕、輸入框、篩選膠囊、進度條。
//

import SwiftUI
import UIKit

// MARK: - 玻璃表面

private struct GlassSurface: ViewModifier {
    let cornerRadius: CGFloat
    let shadow: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(shape.fill(Color(light: 0xFFFFFF, dark: 0x24203C, lightAlpha: 0.38, darkAlpha: 0.4)))
                    .overlay(shape.strokeBorder(Color(light: 0xFFFFFF, dark: 0xFFFFFF, lightAlpha: 0.7, darkAlpha: 0.1), lineWidth: 1))
                    .shadow(color: shadow ? AppTheme.primary.opacity(0.06) : .clear, radius: 15, y: 10)
            }
    }
}

extension View {
    /// 半透明玻璃底（ultraThinMaterial + 白色薄層 + 細邊框）
    func glassSurface(cornerRadius: CGFloat = AppRadius.card, shadow: Bool = true) -> some View {
        modifier(GlassSurface(cornerRadius: cornerRadius, shadow: shadow))
    }
}

/// 帶內距的玻璃卡片
struct GlassCard<Content: View>: View {
    var padding: CGFloat = AppSpacing.l
    var cornerRadius: CGFloat = AppRadius.card
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: cornerRadius)
    }
}

// MARK: - 按鈕

/// 按下時輕微縮小的回饋
struct PressableButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(AppMotion.press, value: configuration.isPressed)
    }
}

/// 主要按鈕：主色膠囊，高 50pt
struct PrimaryCapsuleButton: View {
    let title: String
    var systemImage: String?
    var isLoading = false
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.s) {
                if isLoading {
                    ProgressView().tint(.white)
                } else if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(AppFont.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Capsule().fill(AppTheme.primary))
            .shadow(color: AppTheme.primary.opacity(isEnabled ? 0.25 : 0), radius: 10, y: 8)
            .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isLoading || !isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
        .animation(AppMotion.standard, value: isLoading)
    }
}

/// 次要按鈕：玻璃膠囊，高 50pt
struct SecondaryCapsuleButton: View {
    let title: String
    var systemImage: String?
    var isLoading = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.s) {
                if isLoading {
                    ProgressView()
                } else if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(AppFont.headline)
            .foregroundStyle(AppTheme.label)
            .frame(maxWidth: .infinity, minHeight: 50)
            .glassSurface(cornerRadius: 25, shadow: false)
            .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isLoading)
    }
}

/// 圓形圖示按鈕（44pt 觸控區）
struct CircleIconButton: View {
    let systemImage: String
    let accessibilityLabel: String
    var tint: Color = AppTheme.label
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: AppSpacing.minTouch, height: AppSpacing.minTouch)
                .glassSurface(cornerRadius: AppSpacing.minTouch / 2, shadow: false)
        }
        .buttonStyle(PressableButtonStyle(scale: 0.92))
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - 輸入框

/// 標籤在上方的玻璃輸入框，高 50pt。
/// 焦點由父畫面的 @FocusState 管理，方便按「下一步」跳到下一欄。
struct GlassTextField<Field: Hashable>: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var focus: FocusState<Field?>.Binding
    let field: Field
    var isSecure = false
    var textContentType: UITextContentType?
    var keyboardType: UIKeyboardType = .default
    var submitLabel: SubmitLabel = .next
    var onSubmit: () -> Void = {}

    @State private var isRevealed = false

    private var isFocused: Bool { focus.wrappedValue == field }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(AppFont.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryLabel)
                .padding(.leading, 4)

            HStack(spacing: AppSpacing.s) {
                Group {
                    if isSecure && !isRevealed {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(keyboardType)
                    }
                }
                .textContentType(textContentType)
                .focused(focus, equals: field)
                .submitLabel(submitLabel)
                .onSubmit(onSubmit)

                if isSecure {
                    Button {
                        isRevealed.toggle()
                    } label: {
                        Image(systemName: isRevealed ? "eye.slash" : "eye")
                            .foregroundStyle(AppTheme.secondaryLabel)
                            .frame(width: 32, height: 44)
                    }
                    .accessibilityLabel(isRevealed ? "隱藏密碼" : "顯示密碼")
                }
            }
            .font(AppFont.body)
            .foregroundStyle(AppTheme.label)
            .padding(.horizontal, AppSpacing.l)
            .frame(minHeight: 50)
            .glassSurface(cornerRadius: AppRadius.small, shadow: false)
            .overlay {
                RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                    .strokeBorder(AppTheme.primary.opacity(isFocused ? 0.45 : 0), lineWidth: 1.5)
            }
            .contentShape(Rectangle())
            .onTapGesture { focus.wrappedValue = field }
            .animation(AppMotion.press, value: isFocused)
        }
    }
}

// MARK: - 篩選膠囊

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .white : AppTheme.label)
                .padding(.horizontal, AppSpacing.l)
                .frame(minHeight: 36)
                .background {
                    if isSelected {
                        Capsule().fill(AppTheme.primary)
                    } else {
                        Capsule().fill(Color(light: 0xFFFFFF, dark: 0xFFFFFF, lightAlpha: 0.7, darkAlpha: 0.12))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.95))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(AppMotion.press, value: isSelected)
    }
}

// MARK: - 進度條

struct GradientProgressBar: View {
    /// 0...1
    let progress: Double
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(light: 0x2C2F31, dark: 0xFFFFFF, lightAlpha: 0.08, darkAlpha: 0.12))
                Capsule()
                    .fill(AppTheme.progressGradient)
                    .frame(width: proxy.size.width * min(max(progress, 0), 1))
            }
        }
        .frame(height: height)
        .animation(AppMotion.standard, value: progress)
        .accessibilityElement()
        .accessibilityValue("\(Int(progress * 100))%")
    }
}

// MARK: - 進度圓環

struct ProgressRing: View {
    /// 0...1
    let progress: Double
    var lineWidth: CGFloat = 6
    var label: String?

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.primary.opacity(0.12), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(
                    AngularGradient(colors: [Color(hex: 0xF472B6), Color(hex: 0xFB923C)], center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            if let label {
                Text(label)
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(AppTheme.label)
                    .minimumScaleFactor(0.6)
                    .padding(lineWidth)
            }
        }
        .animation(AppMotion.standard, value: progress)
        .accessibilityElement()
        .accessibilityValue("\(Int(progress * 100))%")
    }
}

// MARK: - 區段標題

/// 分組列表上方的小標題（13pt）
struct SectionCaption: View {
    let title: String

    var body: some View {
        Text(title)
            .font(AppFont.footnote.weight(.semibold))
            .foregroundStyle(AppTheme.secondaryLabel)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    ZStack {
        AmbientOrbBackground()
        VStack(spacing: 16) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("等級 3").font(AppFont.headline)
                    GradientProgressBar(progress: 0.6)
                }
            }
            PrimaryCapsuleButton(title: "登入") {}
            SecondaryCapsuleButton(title: "使用 Apple 登入", systemImage: "apple.logo") {}
            HStack {
                FilterChip(title: "全部", isSelected: true) {}
                FilterChip(title: "開心", isSelected: false) {}
                CircleIconButton(systemImage: "xmark", accessibilityLabel: "關閉") {}
            }
        }
        .padding(20)
    }
}
