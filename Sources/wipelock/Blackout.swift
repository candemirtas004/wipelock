import AppKit

/// Full-screen black windows above everything (menu bar, Dock, other apps)
/// on every connected display.
final class Blackout {
    static let fadeDuration: TimeInterval = 0.4

    private var windows: [NSWindow] = []
    private var hintLabels: [NSTextField] = []
    private var progressLabels: [NSTextField] = []
    private let phraseLength: Int

    init(phraseLength: Int) {
        self.phraseLength = phraseLength
    }

    func show(hint: String) {
        for screen in NSScreen.screens {
            let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.setFrame(screen.frame, display: true)

            let content = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
            content.wantsLayer = true
            content.layer?.backgroundColor = NSColor.black.cgColor

            let hintLabel = makeLabel(hint, size: 15)
            let progressLabel = makeLabel("", size: 22)
            content.addSubview(hintLabel)
            content.addSubview(progressLabel)
            NSLayoutConstraint.activate([
                hintLabel.centerXAnchor.constraint(equalTo: content.centerXAnchor),
                hintLabel.centerYAnchor.constraint(equalTo: content.centerYAnchor),
                progressLabel.centerXAnchor.constraint(equalTo: content.centerXAnchor),
                progressLabel.topAnchor.constraint(equalTo: hintLabel.bottomAnchor, constant: 16),
            ])

            window.contentView = content
            window.alphaValue = 0
            window.orderFrontRegardless()
            windows.append(window)
            hintLabels.append(hintLabel)
            progressLabels.append(progressLabel)
        }

        NSApp.activate(ignoringOtherApps: true)
        windows.first?.makeKeyAndOrderFront(nil)
        CGDisplayHideCursor(CGMainDisplayID())

        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            windows.forEach { $0.animator().alphaValue = 1 }
        }

        // Fade the hint out so the screen is fully black for spotting dust.
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 1.5
                self?.hintLabels.forEach { $0.animator().alphaValue = 0 }
            }
        }
    }

    func setProgress(_ progress: Int) {
        let text = progress == 0 ? "" : String(repeating: "● ", count: progress) + String(repeating: "○ ", count: phraseLength - progress)
        progressLabels.forEach { $0.stringValue = text }
    }

    func hide(completion: @escaping () -> Void) {
        CGDisplayShowCursor(CGMainDisplayID())
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = Self.fadeDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            windows.forEach { $0.animator().alphaValue = 0 }
        }, completionHandler: { [weak self] in
            self?.windows.forEach { $0.orderOut(nil) }
            self?.windows.removeAll()
            completion()
        })
    }

    private func makeLabel(_ text: String, size: CGFloat) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: size, weight: .regular)
        label.textColor = NSColor(white: 1, alpha: 0.35)
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }
}
