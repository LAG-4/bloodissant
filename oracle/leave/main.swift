// Runs Vorssaint's own search for what belongs to an app, removing nothing, and prints what it lists.
import AppKit

// Named by the list of apps; the search never asks it.
enum MouseAppExceptionSupport {
    static func isExecutablePathIdentity(_ s: String) -> Bool { s.hasPrefix("/") }
    static func identity(bundleID: String?, executablePath: String?) -> String? { bundleID ?? executablePath }
}
struct Strings { // Only named by code this check never runs.
    let uninstallerRefusedNotApp = "", uninstallerRefusedSystemFormat = "", uninstallerRefusedSharedFormat = "", uninstallerRefusedNestedFormat = "", uninstallerRefusedSelfFormat = "", uninstallerRefusedLinkFormat = "", uninstallerRefusedUnidentifiedFormat = "", uninstallerTrashUnavailable = "", tabAdvanced = ""
}
enum Shell {
    static func run(_ path: String, _ args: [String]) -> (status: Int32, output: String) {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        p.standardOutput = pipe
        try! p.run()
        let d = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, String(decoding: d, as: UTF8.self))
    }
}
for path in CommandLine.arguments.dropFirst() {
    let start = Date()
    let url = URL(fileURLWithPath: path)
    guard let s = UninstallerSupport.selection(for: url) else { print("refused"); continue }
    for i in AppUninstaller.scan(s.url, s.bundleID) { print("\(i.category)\t\(i.size)\t\(i.confidence == .exact ? 1 : 0)\t\(i.include ? 1 : 0)\t\(i.url.path)") }
    FileHandle.standardError.write("\(Date().timeIntervalSince(start)) s\n".data(using: .utf8)!)
}
