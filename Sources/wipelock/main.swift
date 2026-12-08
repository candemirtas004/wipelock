import AppKit
import WipelockCore

let version = "0.1.0"

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("wipelock: \(message)\n".utf8))
    exit(1)
}

let options: Options
do {
    switch try parseArguments(Array(CommandLine.arguments.dropFirst())) {
    case .help:
        print(usage)
        exit(0)
    case .version:
        print("wipelock \(version)")
        exit(0)
    case .run(let parsed):
        options = parsed
    }
} catch {
    fail("\(error)\n\n\(usage)")
}

guard Accessibility.isTrusted(prompt: false) else {
    Accessibility.openSettings()
    let terminal = Accessibility.terminalName ?? "your terminal app"
    fail("""
    Accessibility permission is required to block the keyboard.

      I opened System Settings → Privacy & Security → Accessibility for you.
      1. Turn on “\(terminal)” (if it isn't listed, click + and add it from /Applications).
      2. Quit \(terminal) completely (⌘Q), reopen it, and run wipelock again.
    """)
}

final class Session {
    private let options: Options
    private let blackout: Blackout
    private let sleepBlocker = DisplaySleepBlocker()
    private var blocker: InputBlocker!
    private var timeoutTimer: Timer?
    private let capsLockWasOn = CapsLock.isOn
    private var finished = false

    init(options: Options) {
        self.options = options
        self.blackout = Blackout(phraseLength: options.phrase.count)
        self.blocker = InputBlocker(
            phrase: options.phrase,
            keyboardOnly: options.keyboardOnly,
            onProgress: { [weak self] in self?.blackout.setProgress($0) },
            onUnlock: { [weak self] in self?.finish(reason: "unlocked") }
        )
    }

    func start() {
        guard blocker.start() else {
            fail("could not create the event tap. Check Accessibility permission for your terminal app.")
        }
        sleepBlocker.start()

        var hint = "Type “\(options.phrase)” to unlock"
        if options.timeout > 0 {
            hint += " · auto-unlocks in \(formatDuration(options.timeout))"
        }
        blackout.show(hint: hint)

        if options.timeout > 0 {
            timeoutTimer = Timer.scheduledTimer(withTimeInterval: options.timeout, repeats: false) { [weak self] _ in
                self?.finish(reason: "timeout reached")
            }
        }

        let what = options.keyboardOnly ? "Keyboard" : "Keyboard and trackpad"
        print("\(what) locked. Type “\(options.phrase)” to unlock.")
    }

    func finish(reason: String) {
        guard !finished else { return }
        finished = true
        timeoutTimer?.invalidate()
        blocker.stop()
        sleepBlocker.stop()
        if CapsLock.isOn != capsLockWasOn { CapsLock.set(capsLockWasOn) }
        print("Done (\(reason)).")
        blackout.hide { exit(0) }
        // Safety net in case the animation's completion never fires.
        DispatchQueue.main.asyncAfter(deadline: .now() + Blackout.fadeDuration + 1) { exit(0) }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let s = Int(seconds)
        if s % 60 == 0 { return "\(s / 60) min" }
        return s >= 60 ? "\(s / 60) min \(s % 60) s" : "\(s) s"
    }
}

// Clean up if killed from another terminal (e.g. `pkill wipelock`).
var signalSources: [DispatchSourceSignal] = []

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let session = Session(options: options)

for sig in [SIGINT, SIGTERM, SIGHUP] {
    signal(sig, SIG_IGN)
    let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
    source.setEventHandler { session.finish(reason: "signal \(sig)") }
    source.resume()
    signalSources.append(source)
}

DispatchQueue.main.async { session.start() }
app.run()
