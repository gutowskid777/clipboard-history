import Carbon
import AppKit

/// Global hotkeys through Carbon's RegisterEventHotKey. This needs no Accessibility permission.
final class HotKeyCenter {
    static let shared = HotKeyCenter()

    private var handlers: [UInt32: () -> Void] = [:]
    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var nextID: UInt32 = 1
    private var installed = false

    private func installHandlerIfNeeded() {
        guard !installed else { return }
        installed = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            var hk = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hk)
            HotKeyCenter.shared.handlers[hk.id]?()
            return noErr
        }, 1, &spec, nil, nil)
    }

    /// Returns false when another app already owns the combo.
    @discardableResult
    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) -> Bool {
        installHandlerIfNeeded()
        let id = nextID; nextID += 1
        var ref: EventHotKeyRef?
        let hk = EventHotKeyID(signature: OSType(0x434C4950) /* 'CLIP' */, id: id)
        let status = RegisterEventHotKey(keyCode, modifiers, hk, GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &ref)
        guard status == noErr, let ref else { NSLog("hotkey not registered, status \(status)"); return false }
        handlers[id] = handler
        refs[id] = ref
        return true
    }

    func unregisterAll() {
        for (_, ref) in refs { UnregisterEventHotKey(ref) }
        refs.removeAll(); handlers.removeAll()
    }

    static let keyV: UInt32 = 9

    static func modifiers(for hk: Settings.Hotkey) -> UInt32? {
        switch hk {
        case .ctrlOptV: return UInt32(controlKey | optionKey)
        case .hyperV: return UInt32(controlKey | optionKey | shiftKey | cmdKey)
        case .cmdShiftV: return UInt32(cmdKey | shiftKey)
        case .optCmdV: return UInt32(optionKey | cmdKey)
        case .ctrlCmdV: return UInt32(controlKey | cmdKey)
        case .off: return nil
        }
    }
}
