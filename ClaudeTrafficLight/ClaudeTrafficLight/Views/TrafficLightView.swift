import SwiftUI

struct TrafficLightView: View {
    let state: WidgetState
    @EnvironmentObject var settings: AppSettings

    // Fixed order: red (top) → yellow (middle) → green (bottom)
    private let lights: [(WidgetState, Color)] = [
        (.pending,  Color(red: 0.95, green: 0.23, blue: 0.23)),
        (.thinking, Color(red: 1.00, green: 0.75, blue: 0.00)),
        (.idle,     Color(red: 0.18, green: 0.80, blue: 0.44)),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(lights, id: \.0.rawValue) { (lightState, color) in
                BulbView(
                    color: color,
                    isActive: isActive(lightState),
                    currentState: state,
                    shape: settings.lightShape,
                    animationsEnabled: settings.animationsEnabled
                )
                .aspectRatio(1, contentMode: .fit)  // force square cell
                .frame(maxWidth: .infinity)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: settings.widgetSize * 0.45)
                .fill(Color(white: 0.10).opacity(0.85))
        )
    }

    private func isActive(_ lightState: WidgetState) -> Bool {
        state != .offline && lightState == state
    }
}

// MARK: - Single bulb

private struct BulbView: View {
    let color: Color
    let isActive: Bool
    let currentState: WidgetState
    let shape: String
    let animationsEnabled: Bool

    @State private var pulse: Bool = false

    var body: some View {
        Group {
            if shape == "square" {
                RoundedRectangle(cornerRadius: 4)
                    .fill(isActive ? color : color.opacity(0.15))
                    .shadow(color: isActive ? color.opacity(0.7) : .clear,
                            radius: isActive && pulse ? 10 : 4)
            } else {
                Circle()
                    .fill(isActive ? color : color.opacity(0.15))
                    .shadow(color: isActive ? color.opacity(0.7) : .clear,
                            radius: isActive && pulse ? 10 : 4)
            }
        }
        .opacity(isActive ? activeOpacity : 1.0)
        .scaleEffect(isActive ? activeScale : 1.0)
        .padding(6)
        .animation(isActive ? currentAnimation : nil, value: pulse)
        .onChangeCompat(of: isActive)  { restartAnimation() }
        .onChangeCompat(of: animationsEnabled) { restartAnimation() }
        .onAppear { restartAnimation() }
    }

    private var activeOpacity: Double {
        guard animationsEnabled else { return 1.0 }
        switch currentState {
        case .idle:     return pulse ? 0.55 : 1.0
        case .thinking: return pulse ? 0.35 : 1.0
        case .pending:  return pulse ? 0.30 : 1.0
        default:        return 1.0
        }
    }

    private var activeScale: CGFloat {
        guard animationsEnabled && currentState == .pending else { return 1.0 }
        return pulse ? 1.08 : 1.0
    }

    private var currentAnimation: Animation? {
        guard animationsEnabled else { return nil }
        switch currentState {
        case .idle:     return .easeInOut(duration: 3.0).repeatForever(autoreverses: true)
        case .thinking: return .linear(duration: 0.8).repeatForever(autoreverses: true)
        case .pending:  return .linear(duration: 0.3).repeatForever(autoreverses: true)
        default:        return nil
        }
    }

    private func restartAnimation() {
        pulse = false
        guard isActive && animationsEnabled else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(currentAnimation) { pulse = true }
        }
    }
}

extension Notification.Name {
    static let widgetDidMove = Notification.Name("widgetDidMove")
}
