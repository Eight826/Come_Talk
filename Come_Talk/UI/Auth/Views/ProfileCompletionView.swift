//
//  ProfileCompletionView.swift
//  Come_Talk
//
//  登入後完成個人資料：一頁一題，共 4 步（暱稱／年紀／性別／使用原因）。
//

import SwiftUI

struct ProfileCompletionView: View {
    let userId: String
    /// 從個人頁「編輯」開啟：可隨時關閉，最後一步顯示「儲存」
    var isEditing = false
    var onCancel: () -> Void = {}
    var onCompleted: () -> Void

    @State private var viewModel: ProfileCompletionViewModel
    @FocusState private var focus: FocusField?

    private enum FocusField { case name, reasonOther }

    init(userId: String, isEditing: Bool = false, onCancel: @escaping () -> Void = {}, onCompleted: @escaping () -> Void) {
        self.userId = userId
        self.isEditing = isEditing
        self.onCancel = onCancel
        self.onCompleted = onCompleted
        _viewModel = State(initialValue: ProfileCompletionViewModel(userId: userId))
    }

    private var stepCount: Int { ProfileCompletionViewModel.Step.allCases.count }

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)

            VStack(alignment: .leading, spacing: AppSpacing.xxl) {
                header

                VStack(alignment: .leading, spacing: AppSpacing.s) {
                    Text(viewModel.step.title)
                        .font(AppFont.largeTitle)
                        .foregroundStyle(AppTheme.label)
                        .accessibilityAddTraits(.isHeader)
                    Text(viewModel.step.subtitle)
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                .id(viewModel.step)
                .transition(.opacity.combined(with: .move(edge: .trailing)))

                ScrollView {
                    stepContent
                        .id(viewModel.step)
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                        .padding(.bottom, AppSpacing.l)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)

                VStack(spacing: AppSpacing.m) {
                    AuthMessageView(errorMessage: viewModel.errorMessage, infoMessage: nil)
                    PrimaryCapsuleButton(
                        title: viewModel.isLastStep ? (isEditing ? "儲存" : "開始使用") : "繼續",
                        isLoading: viewModel.isLoading,
                        isEnabled: viewModel.canAdvance,
                        action: advance
                    )
                }
                .padding(.bottom, AppSpacing.l)
            }
            .padding(.horizontal, AppSpacing.page)
            .padding(.top, AppSpacing.s)
            .frame(maxWidth: 520)
        }
        .animation(AppMotion.standard, value: viewModel.step)
        .animation(AppMotion.standard, value: viewModel.errorMessage)
        .task {
            await viewModel.prefillFromExistingProfile()
            if viewModel.step == .name && !isEditing { focus = .name }
        }
    }

    // MARK: - 頂部：返回 + 進度

    private var header: some View {
        HStack(spacing: AppSpacing.m) {
            Button {
                focus = nil
                viewModel.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: AppSpacing.minTouch, height: AppSpacing.minTouch)
            }
            .opacity(viewModel.step == .name ? 0 : 1)
            .disabled(viewModel.step == .name)
            .accessibilityLabel("上一步")

            GradientProgressBar(progress: Double(viewModel.step.rawValue + 1) / Double(stepCount))

            Text("\(viewModel.step.rawValue + 1)/\(stepCount)")
                .font(AppFont.footnote.monospacedDigit())
                .foregroundStyle(AppTheme.secondaryLabel)
                .frame(width: 32, alignment: .trailing)
                .accessibilityLabel("第 \(viewModel.step.rawValue + 1) 步，共 \(stepCount) 步")

            if isEditing {
                Button("取消", action: onCancel)
                    .font(AppFont.body)
                    .foregroundStyle(AppTheme.accent)
                    .frame(minHeight: AppSpacing.minTouch)
            }
        }
    }

    // MARK: - 每一步的內容

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.step {
        case .name:
            GlassTextField(
                title: "暱稱",
                placeholder: "例如：小晴",
                text: $viewModel.displayName,
                focus: $focus,
                field: .name,
                textContentType: .nickname,
                submitLabel: .next,
                onSubmit: advance
            )
        case .age:
            Picker("年紀", selection: $viewModel.selectedAge) {
                ForEach(13...120, id: \.self) { age in
                    Text("\(age) 歲").tag(age)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)
            .frame(height: 200)
            .glassSurface(cornerRadius: AppRadius.card)
        case .gender:
            LazyVGrid(columns: [GridItem(.flexible(), spacing: AppSpacing.m), GridItem(.flexible())], spacing: AppSpacing.m) {
                ForEach(GenderOption.allCases) { option in
                    choiceTile(title: option.label, isSelected: viewModel.selectedGender == option) {
                        viewModel.selectedGender = option
                    }
                }
            }
        case .reason:
            VStack(spacing: AppSpacing.m) {
                ForEach(ReasonForUseOption.allCases) { option in
                    choiceRow(title: option.label, isSelected: viewModel.selectedReason == option) {
                        viewModel.selectedReason = option
                        if option == .other { focus = .reasonOther } else { focus = nil }
                    }
                }
                if viewModel.selectedReason == .other {
                    GlassTextField(
                        title: "其他原因",
                        placeholder: "簡單說說就好",
                        text: $viewModel.reasonOtherText,
                        focus: $focus,
                        field: .reasonOther,
                        submitLabel: .done
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .animation(AppMotion.standard, value: viewModel.selectedReason)
        }
    }

    private func choiceTile(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.headline)
                .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.label)
                .frame(maxWidth: .infinity, minHeight: 64)
                .glassSurface(cornerRadius: AppRadius.card, shadow: false)
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                        .strokeBorder(AppTheme.primary.opacity(isSelected ? 0.6 : 0), lineWidth: 2)
                }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: isSelected)
    }

    private func choiceRow(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(AppFont.body)
                    .foregroundStyle(AppTheme.label)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? AppTheme.primary : AppTheme.secondaryLabel.opacity(0.5))
            }
            .padding(.horizontal, AppSpacing.l)
            .frame(minHeight: 56)
            .glassSurface(cornerRadius: AppRadius.card, shadow: false)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: isSelected)
    }

    // MARK: - 動作

    private func advance() {
        guard viewModel.canAdvance else { return }
        if viewModel.isLastStep {
            focus = nil
            Task {
                if await viewModel.submit() {
                    onCompleted()
                }
            }
        } else {
            viewModel.goForward()
            focus = nil
        }
    }
}

#Preview {
    ProfileCompletionView(userId: "preview") {}
}
