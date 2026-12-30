import Foundation
var seed: UInt64 = 71073
func random(_ n: Int) -> Int {
    seed = seed &* 6364136223846793005 &+ 1442695040888963407
    return Int((seed >> 16) % UInt64(n))
}
var session = NotchTimerSession()
var now = 0.0
for i in 0..<Int(CommandLine.arguments[1])! {
    let op = i % 32 == 0 ? 0 : random(8)
    now += Double(random(3) == 0 ? random(1000000) : random(800)) / 8
    var args = ""
    switch op {
    case 0:
        session.cancel()
        let mode = NotchTimerMode.allCases[random(3)]
        let n = random(210)-10, f = random(200)-5, b = random(70)-5
        let l = random(70)-4, k = random(28)-2, total = random(29)-2
        let plan = NotchPomodoroConfiguration(focusMinutes:f, shortBreakMinutes:b, longBreakMinutes:l, longBreakInterval:k, totalSessions:total)
        session.start(mode:mode, minutes:n, now:now, configuration:plan)
        args = " \(mode.rawValue) \(n) \(f) \(b) \(l) \(k) \(total)"
    case 1: session.pause(at:now)
    case 2: session.resume(at:now)
    case 3,4: session.startNext(at:now)
    default: session.finishIfDue(at:now)
    }
    let r = session.reading(at:now)
    let clock = session.countsUp ? NotchTimerSupport.stopwatchText(r) : NotchTimerSupport.clockText(r)
    let state = session.isRunning ? "run" : session.isPaused ? "pause" : "done"
    print("\(op) \(Int(now*8))\(args) \(state) \(session.phase.rawValue) \(session.completedFocuses) \(Int(r*8)) \(clock)")
}
