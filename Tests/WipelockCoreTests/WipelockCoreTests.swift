import XCTest
@testable import WipelockCore

final class PhraseMatcherTests: XCTestCase {
    private func type(_ text: String, into matcher: inout PhraseMatcher, start: TimeInterval = 0, step: TimeInterval = 0.2, clean: Bool = true) -> Bool {
        var done = false
        for (i, ch) in text.enumerated() {
            done = matcher.feed(ch, at: start + Double(i) * step, clean: clean)
        }
        return done
    }

    func testTypingPhraseUnlocks() {
        var m = PhraseMatcher(phrase: "unlock")
        XCTAssertTrue(type("unlock", into: &m))
    }

    func testIsCaseInsensitive() {
        var m = PhraseMatcher(phrase: "unlock")
        XCTAssertTrue(type("UnLoCk", into: &m))
    }

    func testPhraseAfterGarbageStillUnlocks() {
        var m = PhraseMatcher(phrase: "unlock")
        XCTAssertTrue(type("asdfuunlock", into: &m))
    }

    func testWrongCharacterResets() {
        var m = PhraseMatcher(phrase: "unlock")
        XCTAssertFalse(type("unlxck", into: &m))
        XCTAssertEqual(m.progress, 0)
    }

    func testUncleanPressResets() {
        var m = PhraseMatcher(phrase: "unlock")
        _ = type("unl", into: &m)
        XCTAssertFalse(m.feed("o", at: 1, clean: false))
        XCTAssertEqual(m.progress, 0)
        XCTAssertFalse(type("ck", into: &m, start: 1.1))
    }

    func testNonCharacterKeyResets() {
        var m = PhraseMatcher(phrase: "unlock")
        _ = type("unl", into: &m)
        XCTAssertFalse(m.feed(nil, at: 1, clean: true))
        XCTAssertEqual(m.progress, 0)
    }

    func testSlowTypingResets() {
        var m = PhraseMatcher(phrase: "unlock", maxGap: 2)
        XCTAssertFalse(type("unlock", into: &m, step: 3))
    }

    func testMatcherResetsAfterUnlock() {
        var m = PhraseMatcher(phrase: "unlock")
        XCTAssertTrue(type("unlock", into: &m))
        XCTAssertEqual(m.progress, 0)
    }
}

final class OptionsTests: XCTestCase {
    func testDefaults() throws {
        XCTAssertEqual(try parseArguments([]), .run(Options()))
    }

    func testAllFlags() throws {
        var expected = Options()
        expected.phrase = "clean42"
        expected.timeout = 90
        expected.keyboardOnly = true
        XCTAssertEqual(try parseArguments(["-p", "Clean42", "--timeout", "90", "-k"]), .run(expected))
    }

    func testHelpAndVersion() throws {
        XCTAssertEqual(try parseArguments(["--help"]), .help)
        XCTAssertEqual(try parseArguments(["-v"]), .version)
    }

    func testRejectsBadInput() {
        XCTAssertThrowsError(try parseArguments(["-p", "abc"]))
        XCTAssertThrowsError(try parseArguments(["-p", "çöşğ"]))
        XCTAssertThrowsError(try parseArguments(["-t", "-5"]))
        XCTAssertThrowsError(try parseArguments(["-t"]))
        XCTAssertThrowsError(try parseArguments(["--nope"]))
    }
}
