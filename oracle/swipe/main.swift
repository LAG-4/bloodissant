import Foundation
var seed: UInt64 = 2035
func random(_ n: Int) -> Int {
    seed = seed &* 6364136223846793005 &+ 1442695040888963407
    return Int((seed >> 24) % UInt64(n))
}
var s = NotchGestureSupport()
var time = 0.0
for _ in 0..<Int(CommandLine.arguments[1])! {
    let x = random(61)-30, y = random(61)-30
    let flags = random(512)
    func bit(_ n: Int) -> Bool { flags & n != 0 }
    time += Double(random(20)==0 ? -4 : random(13)) / 32
    let result = s.handle(x:Double(x), y:Double(y), timestamp:time, began:bit(1), ended:bit(2),
                          momentum:bit(4), precise:bit(8), hasPhase:bit(16), allowVertical:bit(32),
                          allowHorizontal:bit(64), panels:bit(128), expanded:bit(256))
    print(x,y,Int(time*32),flags,result.map { String(describing:$0) } ?? "-")
}
