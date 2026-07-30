import SwiftUI

struct LightBulbView: View {
    let state: WidgetState
    let shape: String
    let animationsEnabled: Bool

    @State private var pulse: Bool = false

    var body: some View {
        Group {
            if shape == "square" {
                RoundedRectangle(cornerRadius: 6)
                    .fill(state.color)
                    .opacity(pulseOpacity)
                    .scaleEffect(pulseScale)
                    .shadow(color: state.color.opacity(0.6), radius: pulse ? 10 : 4)
            } else {
                Circle()
                    .fill(state.color)
                    .opacity(pulseOpacity)
                    .scaleEffect(pulseScale)
                    .shadow(color: state.color.opacity(0.6), radius: pulse ? 10 : 4)
            }
        }
        .animation(currentAnimation, value: pulse)
        .onChangeCompat(of: state) { restartAnimation() }
        .onChangeCompat(of: animationsEnabled) { restartAnimation() }
        .onAppear { restartAnimation() }
    }

    private var pulseOpacity: Double {
        guard animationsEnabled else { return 1.0 }
        switch state {
        case .idle:     return pulse ? 0.5 : 1.0
        case .thinking: return pulse ? 0.35 : 1.0
        case .pending:  return pulse ? 0.3 : 1.0
        case .offline:  return 1.0
        }
    }

    private var pulseScale: CGFloat {
        guard animationsEnabled && state == .pending else { return 1.0 }
        return pulse ? 1.08 : 1.0
    }

    private var currentAnimation: Animation? {
        guard animationsEnabled else { return nil }
        switch state {
        case .idle:     return .easeInOut(duration: 3.0).repeatForever(autoreverses: true)
        case .thinking: return .linear(duration: 0.8).repeatForever(autoreverses: true)
        case .pending:  return .linear(duration: 0.3).repeatForever(autoreverses: true)
        case .offline:  return nil
        }
    }

    private func restartAnimation() {
        pulse = false
        guard animationsEnabled && state != .offline else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(currentAnimation) { pulse = true }
        }
    }
}

// Routes to the non-deprecated two-parameter form on macOS 14+,
// and the deprecated single-parameter form on macOS 13 (only path available there).
extension View {
    @ViewBuilder
    func onChangeCompat<V: Equatable>(of value: V, perform: @escaping () -> Void) -> some View {
        if #available(macOS 14.0, *) {
            self.onChange(of: value) { _, _ in perform() }
        } else {
            self.onChange(of: value) { _ in perform() }
        }
    }
}
