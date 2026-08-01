//
//  HomeViewModel.swift
//  Come_Talk
//
//  首頁狀態 — 天氣、時段與吉祥物表情。
//

import Foundation

@MainActor
@Observable
final class HomeViewModel {
    var mascotMood: MascotMood = .normal
    var weather: WeatherType = .sunny
    var timeOfDay: TimeOfDay = .day
}
