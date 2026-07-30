import SwiftUI

enum WidgetState: String, Equatable {
    case idle
    case thinking
    case pending
    case offline

    var color: Color {
        switch self {
        case .idle:     return Color(red: 0.18, green: 0.80, blue: 0.44)
        case .thinking: return Color(red: 1.00, green: 0.75, blue: 0.00)
        case .pending:  return Color(red: 0.95, green: 0.23, blue: 0.23)
        case .offline:  return Color(white: 0.55)
        }
    }

    var label: String {
        switch self {
        case .idle:     return "Idle"
        case .thinking: return "Thinking"
        case .pending:  return "Pending"
        case .offline:  return "Offline"
        }
    }
}

struct StatusPayload: Codable {
    let state: String
    let update_time: String
    let message: String
}
