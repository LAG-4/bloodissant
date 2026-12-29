import AppKit
// Prints the number of the open menu window that belongs to a process.
let pid = Int32(CommandLine.arguments[1])!
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
let menu = all.first { $0[kCGWindowOwnerPID as String] as? Int32 == pid && ($0[kCGWindowLayer as String] as? Int ?? 0) >= 100 }
guard let number = menu?[kCGWindowNumber as String] as? Int else { exit(1) }
print(number)
