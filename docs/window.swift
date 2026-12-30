import AppKit
// Prints the number of a process's open menu, of its notice, of its settings or of its shelf.
let pid = Int32(CommandLine.arguments[1])!
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
let menu = all.first { $0[kCGWindowOwnerPID as String] as? Int32 == pid && ($0[kCGWindowLayer as String] as? Int ?? 0) > 25 }
    ?? all.first { $0[kCGWindowOwnerPID as String] as? Int32 == pid && $0[kCGWindowLayer as String] as? Int == 25 && (($0[kCGWindowBounds as String] as? [String: Any])?["Height"] as? Int ?? 0) >= 48 }
    ?? all.first { $0[kCGWindowOwnerPID as String] as? Int32 == pid && $0[kCGWindowLayer as String] as? Int == 0 }
    ?? all.first { $0[kCGWindowOwnerPID as String] as? Int32 == pid && $0[kCGWindowLayer as String] as? Int == 3 }
guard let number = menu?[kCGWindowNumber as String] as? Int else { exit(1) }
print(number)
