import AppKit
import Testing
@testable import PasteTrove

// Fake keys, built from parts so no scanner mistakes this file for a leak.
let fakeSecrets = [
    "ghp_" + String(repeating: "a1B2", count: 9),
    "github_pat_" + String(repeating: "Ab3_", count: 20),
    "sk-ant-api03-" + String(repeating: "xY9-", count: 20),
    "sk-proj-" + String(repeating: "Qw3_", count: 12),
    "AKIA" + "IOSFODNN7EXAMPLE",
    "glpat-" + String(repeating: "x9Z_", count: 5),
    "npm_" + String(repeating: "N7p", count: 12),
    "hf_" + String(repeating: "h4F", count: 12),
    "SG." + String(repeating: "s", count: 21) + "1." + String(repeating: "G2", count: 21) + "g",
    "xoxb-" + "1234567890-0987654321-" + String(repeating: "aB", count: 12),
    "sk_live_" + String(repeating: "4eC3", count: 6),
    "eyJhbGciOiJIUzI1NiJ9" + ".eyJzdWIiOiIxMjM0NTY3ODkwIn0" + ".dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
    // Scheme names are case-insensitive, and a payload written with spaces does not start with eyJ.
    "bearer " + "eyJhbGciOiJIUzI1NiJ9" + ".ewogICJzdWIiOiAiMTIzIgp9" + ".dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
    "Bearer " + "eyJhbGciOiJIUzI1NiJ9" + ".eyJzdWIiOiIxMjM0NTY3ODkwIn0" + ".dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
    "-----BEGIN OPENSSH PRIVATE KEY-----\n" + String(repeating: "b3BlbnNzaC1rZXk", count: 4) + "\n-----END OPENSSH PRIVATE KEY-----",
    "-----BEGIN PGP PRIVATE KEY BLOCK-----\n\n" + String(repeating: "lQdGBGX", count: 8) + "\n-----END PGP PRIVATE KEY BLOCK-----",
]

let sshKey = fakeSecrets.first { $0.contains("OPENSSH") }!

@Test(arguments: fakeSecrets)
func secretsAreKnown(secret: String) {
    #expect(Monitor.isSecret(secret))
    #expect(Monitor.isSecret("  \(secret)\n"))
}

@Test(arguments: [
    "Weekly sync on Thursday",
    "my key is " + fakeSecrets[0],
    "GITHUB_TOKEN=" + fakeSecrets[0] + "\nDEBUG=1",
    "10a0c92e5f4b3c2d1a0b9c8d7e6f5a4b3c2d1e0f",
    "123e4567-e89b-12d3-a456-426614174000",
    "sk-",
    "sk-learn is a library",
    "eyJ.eyJ.x",
    "AKIA",
    "sk-make-the-checkout-page-load-faster-on-mobile",
    "-----BEGIN PUBLIC KEY-----\nMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE\n-----END PUBLIC KEY-----",
    // Two keys with a note between them are a note: a key inside other text is kept.
    [sshKey, "Rotate these on Friday.", sshKey].joined(separator: "\n"),
    "-----BEGIN CERTIFICATE-----\nMIIBszCCAVmgAwIBAgIU\n-----END CERTIFICATE-----",
])
func ordinaryTextIsNotASecret(text: String) {
    #expect(!Monitor.isSecret(text))
}

@Test func aLongCopyIsCheckedQuickly() {
    let start = Date()
    #expect(!Monitor.isSecret("-----BEGIN RSA PRIVATE KEY-----\n" + String(repeating: "A", count: 10_000)))
    #expect(Date().timeIntervalSince(start) < 0.05)
}

@Test func aCopiedKeyIsNotSavedUnlessAllowed() throws {
    let store = try Store(directory: URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-test-\(UUID().uuidString)"))
    let pasteboard = NSPasteboard(name: .init("pastetrove-test-\(UUID().uuidString)"))
    defer { pasteboard.releaseGlobally() }
    let monitor = Monitor(store: store, pasteboard: pasteboard)
    func copy(_ text: String, rich: Bool = false) -> Capture? {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        // A copy from a web page carries rich text too.
        if rich { pasteboard.setData(Data("{\\rtf1 \(text)}".utf8), forType: .rtf) }
        return monitor.read(pasteboard.types?.map(\.rawValue) ?? [])
    }
    let before = Settings.skipSecrets
    defer { Settings.skipSecrets = before }
    Settings.skipSecrets = true
    #expect(copy(fakeSecrets[0]) == nil)
    #expect(copy(fakeSecrets[0], rich: true) == nil)
    #expect(copy("a note") != nil)
    Settings.skipSecrets = false
    #expect(copy(fakeSecrets[0])?.text == fakeSecrets[0])
}
