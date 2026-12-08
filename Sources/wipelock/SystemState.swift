import AppKit
import ApplicationServices
import CoreGraphics
import IOKit
import IOKit.hidsystem
import IOKit.pwr_mgt

enum Accessibility {
    /// Checks Accessibility permission, showing the system prompt if missing.
    static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    static func openSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    /// Human-readable name of the terminal wipelock is running in, if known.
    static var terminalName: String? {
        switch ProcessInfo.processInfo.environment["TERM_PROGRAM"] {
        case "Apple_Terminal": return "Terminal"
        case "iTerm.app": return "iTerm"
        case "ghostty": return "Ghostty"
        case "WarpTerminal": return "Warp"
        case "vscode": return "Visual Studio Code"
        case "WezTerm": return "WezTerm"
        default: return nil
        }
    }
}

/// Keeps the display awake while cleaning.
final class DisplaySleepBlocker {
    private var assertionID: IOPMAssertionID = 0
    private var active = false

    func start() {
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "wipelock: cleaning in progress" as CFString,
            &assertionID
        )
        active = result == kIOReturnSuccess
    }

    func stop() {
        if active { IOPMAssertionRelease(assertionID) }
        active = false
    }
}

/// Caps Lock is toggled by the HID driver before our event tap sees it, so
/// wiping the keyboard can flip it. We remember the original state and restore it.
enum CapsLock {
    static var isOn: Bool {
        CGEventSource.flagsState(.hidSystemState).contains(.maskAlphaShift)
    }

    static func set(_ on: Bool) {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }

        var connection: io_connect_t = 0
        guard IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connection) == KERN_SUCCESS else { return }
        defer { IOServiceClose(connection) }

        IOHIDSetModifierLockState(connection, Int32(kIOHIDCapsLockState), on)
    }
}
