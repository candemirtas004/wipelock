import AppKit
import CoreGraphics
import WipelockCore

/// Swallows keyboard (and optionally mouse/trackpad) events with a HID-level
/// event tap, while watching key presses for the unlock phrase.
final class InputBlocker {
    private var matcher: PhraseMatcher
    private let keyboardOnly: Bool
    private let onUnlock: () -> Void
    private let onProgress: (Int) -> Void

    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var heldKeys = Set<Int64>()
    private var unlocked = false

    init(phrase: String, keyboardOnly: Bool, onProgress: @escaping (Int) -> Void, onUnlock: @escaping () -> Void) {
        self.matcher = PhraseMatcher(phrase: phrase)
        self.keyboardOnly = keyboardOnly
        self.onProgress = onProgress
        self.onUnlock = onUnlock
    }

    /// Returns false if the event tap could not be created (usually missing
    /// Accessibility permission).
    func start() -> Bool {
        let mask: CGEventMask
        if keyboardOnly {
            let types: [UInt32] = [
                CGEventType.keyDown.rawValue,
                CGEventType.keyUp.rawValue,
                CGEventType.flagsChanged.rawValue,
                14, // NX_SYSDEFINED: brightness, volume, media keys
            ]
            mask = types.reduce(0) { $0 | (CGEventMask(1) << $1) }
        } else {
            // Everything: keys, clicks, movement, scroll, trackpad gestures.
            mask = ~CGEventMask(0)
        }

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let blocker = Unmanaged<InputBlocker>.fromOpaque(refcon).takeUnretainedValue()
            return blocker.handle(type: type, event: event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        self.tap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        tap = nil
        runLoopSource = nil
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            // macOS disables slow taps; turn ours straight back on.
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        case .keyDown:
            handleKeyDown(event)
        case .keyUp:
            heldKeys.remove(event.getIntegerValueField(.keyboardEventKeycode))
        case .flagsChanged:
            // Any modifier press breaks the phrase.
            resetProgress()
        default:
            break
        }
        return nil // swallow the event
    }

    private func handleKeyDown(_ event: CGEvent) {
        if unlocked { return }
        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
            resetProgress()
            return
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        // Drop keys whose key-up we may have missed.
        heldKeys = heldKeys.filter { CGEventSource.keyState(.hidSystemState, key: CGKeyCode($0)) }
        let othersHeld = !heldKeys.isEmpty
        heldKeys.insert(keyCode)

        let blockingModifiers: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate]
        let clean = !othersHeld && event.flags.intersection(blockingModifiers).isEmpty

        let before = matcher.progress
        let done = matcher.feed(character(of: event), at: ProcessInfo.processInfo.systemUptime, clean: clean)
        if done {
            unlocked = true
            DispatchQueue.main.async { self.onUnlock() }
        } else if matcher.progress != before {
            onProgress(matcher.progress)
        }
    }

    private func resetProgress() {
        guard matcher.progress != 0 else { return }
        matcher.reset()
        onProgress(0)
    }

    private func character(of event: CGEvent) -> Character? {
        var length = 0
        var buffer = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(maxStringLength: buffer.count, actualStringLength: &length, unicodeString: &buffer)
        guard length == 1 else { return nil }
        return String(utf16CodeUnits: buffer, count: length).first
    }
}
