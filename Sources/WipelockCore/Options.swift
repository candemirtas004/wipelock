import Foundation

public struct Options: Equatable {
    public var phrase = "unlock"
    /// Auto-unlock after this many seconds. 0 disables the safety timeout.
    public var timeout: TimeInterval = 600
    /// When true, only the keyboard is locked; mouse/trackpad keep working.
    public var keyboardOnly = false

    public init() {}
}

public enum Command: Equatable {
    case run(Options)
    case help
    case version
}

public struct OptionsError: Error, Equatable, CustomStringConvertible {
    public let description: String
}

public let usage = """
wipelock — lock keyboard & trackpad and black out the screen while you clean your Mac.

USAGE:
  wipelock [options]

OPTIONS:
  -p, --phrase <word>    Word to type to unlock (default: unlock).
                         Letters/digits only, at least 4 characters.
  -t, --timeout <sec>    Auto-unlock after <sec> seconds (default: 600, 0 = never).
  -k, --keyboard-only    Lock only the keyboard; mouse/trackpad stay usable.
  -h, --help             Show this help.
  -v, --version          Show version.

To unlock, type the phrase one key at a time (each key pressed on its own,
no more than 2 seconds between keys).
"""

public func parseArguments(_ args: [String]) throws -> Command {
    var options = Options()
    var i = 0

    func value(for flag: String) throws -> String {
        i += 1
        guard i < args.count else { throw OptionsError(description: "\(flag) needs a value") }
        return args[i]
    }

    while i < args.count {
        let arg = args[i]
        switch arg {
        case "-h", "--help":
            return .help
        case "-v", "--version":
            return .version
        case "-k", "--keyboard-only":
            options.keyboardOnly = true
        case "-p", "--phrase":
            let phrase = try value(for: arg).lowercased()
            guard phrase.count >= 4, phrase.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else {
                throw OptionsError(description: "phrase must be at least 4 ASCII letters/digits")
            }
            options.phrase = phrase
        case "-t", "--timeout":
            let raw = try value(for: arg)
            guard let seconds = TimeInterval(raw), seconds >= 0 else {
                throw OptionsError(description: "timeout must be a non-negative number of seconds")
            }
            options.timeout = seconds
        default:
            throw OptionsError(description: "unknown option: \(arg)")
        }
        i += 1
    }
    return .run(options)
}
