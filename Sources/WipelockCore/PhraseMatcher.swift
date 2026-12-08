import Foundation

/// Detects the unlock phrase in a stream of key presses.
///
/// A key only counts when it is pressed *cleanly*: no other key held down and
/// no command/control/option modifier. Wiping the keyboard with a cloth presses
/// many keys at once, so it cannot produce a clean, ordered sequence.
public struct PhraseMatcher {
    public let phrase: [Character]
    /// Maximum seconds allowed between two consecutive phrase keys.
    public let maxGap: TimeInterval

    public private(set) var progress = 0
    private var lastTime: TimeInterval?

    public init(phrase: String, maxGap: TimeInterval = 2.0) {
        self.phrase = Array(phrase.lowercased())
        self.maxGap = maxGap
    }

    public mutating func reset() {
        progress = 0
        lastTime = nil
    }

    /// Feeds one key press. Returns `true` when the full phrase has been typed.
    public mutating func feed(_ character: Character?, at time: TimeInterval, clean: Bool) -> Bool {
        guard clean, let raw = character, !phrase.isEmpty else {
            reset()
            return false
        }
        let ch = Character(raw.lowercased())

        if let last = lastTime, time - last > maxGap {
            progress = 0
        }
        lastTime = time

        if ch == phrase[progress] {
            progress += 1
        } else {
            progress = (ch == phrase[0]) ? 1 : 0
        }

        if progress == phrase.count {
            reset()
            return true
        }
        return false
    }
}
