import Foundation
import Combine

/// Everything the user can change, saved in UserDefaults.
@MainActor
final class Settings: ObservableObject {
    static let shared = Settings()

    /// The shortcut that opens the history: V with modifiers, or nothing.
    enum Hotkey: String, CaseIterable, Identifiable {
        case ctrlOptV, hyperV, cmdShiftV, optCmdV, ctrlCmdV, off
        var id: String { rawValue }
        var label: String {
            switch self {
            case .ctrlOptV: return "⌃⌥ V"
            case .hyperV: return "Hyper V (⌃⌥⇧⌘ V)"
            case .cmdShiftV: return "⌘⇧ V"
            case .optCmdV: return "⌥⌘ V"
            case .ctrlCmdV: return "⌃⌘ V"
            case .off: return "No shortcut"
            }
        }
    }

    private let d = UserDefaults.standard

    @Published var enabled: Bool { didSet { d.set(enabled, forKey: "enabled") } }
    @Published var hotkey: Hotkey { didSet { d.set(hotkey.rawValue, forKey: "hotkey") } }
    @Published var pasteDirectly: Bool { didSet { d.set(pasteDirectly, forKey: "pasteDirectly") } }
    @Published var limit: Int { didSet { d.set(limit, forKey: "limit") } }

    private init() {
        enabled = d.object(forKey: "enabled") as? Bool ?? true
        // ⌃⌥V by default: ⌘⇧V is already "paste without formatting" in most apps.
        hotkey = Hotkey(rawValue: d.string(forKey: "hotkey") ?? "") ?? .ctrlOptV
        pasteDirectly = d.object(forKey: "pasteDirectly") as? Bool ?? true
        limit = d.object(forKey: "limit") as? Int ?? 300
    }
}
