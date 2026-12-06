import SwiftUI

struct AriaPortrait: View {
    private enum Eyes { case open, half, closed }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var eyes = Eyes.open
    @State private var breathing = false

    var body: some View {
        Image("AriaNormal")
            .resizable().scaledToFit()
            .overlay {
                if eyes != .open {
                    Canvas { context, size in
                        // 眼皮座標對應 1254 × 1254 的原圖。
                        context.scaleBy(x: size.width / 1254, y: size.height / 1254)
                        for x: CGFloat in [386, 826] {
                            var lid = context
                            lid.translateBy(x: x, y: 648)
                            lid.fill(Path(CGRect(x: -54, y: -69, width: 108, height: 133)),
                                     with: .color(Color(hex: 0xF7C8EE)))
                            var shape = Path()
                            if eyes == .half {
                                shape.addRect(CGRect(x: -34, y: -13, width: 68, height: 34))
                                shape.addRect(CGRect(x: -18, y: 21, width: 36, height: 13))
                            } else {
                                shape.addRect(CGRect(x: -77, y: -6, width: 30, height: 30))
                                shape.addRect(CGRect(x: -47, y: 11, width: 94, height: 30))
                                shape.addRect(CGRect(x: 47, y: -6, width: 30, height: 30))
                            }
                            lid.fill(shape, with: .color(.black))
                        }
                    }
                }
            }
            .offset(y: breathing && !reduceMotion ? -3 : 0)
            .animation(reduceMotion ? nil : .easeInOut(duration: 2.5).repeatForever(), value: breathing)
            .task(id: reduceMotion) {
                eyes = .open
                breathing = !reduceMotion
                guard !reduceMotion else { return }
                do {
                    while !Task.isCancelled {
                        try await Task.sleep(for: .milliseconds(Int.random(in: 3000...6000)))
                        try await blink()
                        if Int.random(in: 0..<6) == 0 {
                            try await Task.sleep(for: .milliseconds(135))
                            try await blink()
                        }
                    }
                } catch {
                    eyes = .open
                }
            }
    }

    private func blink() async throws {
        eyes = .half
        try await Task.sleep(for: .milliseconds(42))
        eyes = .closed
        try await Task.sleep(for: .milliseconds(78))
        eyes = .half
        try await Task.sleep(for: .milliseconds(50))
        eyes = .open
    }
}
