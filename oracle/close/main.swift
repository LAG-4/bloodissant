// Sends Escape to one process and nothing else, then says whether that process still runs. Usage: close PID
import CoreGraphics
import Foundation
let p = pid_t(CommandLine.arguments[1])!
for down in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: down)!.postToPid(p) }
usleep(600_000)
exit(kill(p, 0) == 0 ? 0 : 1)
