//
//  RecordsView.swift
//  Come_Talk
//
//  已改為 HistoryView；保留型別名稱供預覽或舊引用。
//

import SwiftUI

struct RecordsView: View {
    var body: some View {
        HistoryView()
    }
}

#Preview {
    RecordsView()
        .environment(SessionManager())
}
