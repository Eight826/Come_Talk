//
//  ProfileCompletionViewModel.swift
//  Come_Talk
//

import Foundation

@MainActor
@Observable
final class ProfileCompletionViewModel {
    /// 分步填寫：一頁一題
    enum Step: Int, CaseIterable {
        case name, age, gender, reason

        var title: String {
            switch self {
            case .name: "想怎麼稱呼你？"
            case .age: "你今年幾歲？"
            case .gender: "你的性別是？"
            case .reason: "是什麼讓你來到這裡？"
            }
        }

        var subtitle: String {
            switch self {
            case .name: "Aria 會用這個名字跟你聊天"
            case .age: "讓陪伴的語氣更適合你"
            case .gender: "如果不想說，也完全沒關係"
            case .reason: "沒有標準答案，選最接近的就好"
            }
        }
    }

    var step: Step = .name
    var displayName = ""
    var selectedAge = 25
    var selectedGender: GenderOption?
    var selectedReason: ReasonForUseOption?
    var reasonOtherText = ""

    private(set) var isLoading = false
    var errorMessage: String?

    private let authService = AuthService()
    private let userRepository = UserRepository()
    private let userId: String

    init(userId: String) {
        self.userId = userId
    }

    var isLastStep: Bool { step == Step.allCases.last }

    /// 目前這一步是否已填好
    var canAdvance: Bool {
        switch step {
        case .name:
            !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .age:
            (13...120).contains(selectedAge)
        case .gender:
            selectedGender != nil
        case .reason:
            switch selectedReason {
            case .none: false
            case .other: reasonOtherText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
            case .some: true
            }
        }
    }

    func goForward() {
        errorMessage = nil
        guard let next = Step(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    func goBack() {
        errorMessage = nil
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    /// 帶入已存在的資料：第三方登入的名稱，或編輯個人資料時的全部欄位
    func prefillFromExistingProfile() async {
        guard let profile = try? await userRepository.fetchProfile(userId: userId) else { return }
        if displayName.isEmpty, let name = profile.displayName, !name.isEmpty {
            displayName = name
        }
        if let age = profile.age, (13...120).contains(age) {
            selectedAge = age
        }
        if selectedGender == nil, let raw = profile.gender {
            selectedGender = GenderOption(rawValue: raw)
        }
        if selectedReason == nil, let reason = profile.reasonForUse, !reason.isEmpty {
            if let option = ReasonForUseOption.allCases.first(where: { $0 != .other && $0.label == reason }) {
                selectedReason = option
            } else {
                selectedReason = .other
                reasonOtherText = reason
            }
        }
    }

    func submit() async -> Bool {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let profileInput = try authService.validateProfileRegistration(
                displayName: displayName,
                age: selectedAge,
                gender: selectedGender,
                reason: selectedReason,
                reasonOtherText: reasonOtherText
            )
            try await userRepository.completeProfile(
                userId: userId,
                input: profileInput
            )
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
            return false
        }
    }
}
