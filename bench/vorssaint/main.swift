// The same readings and timings from Vorssaint's own code. See bench/run.sh.
import CoreGraphics
import Darwin
import Foundation
import IOKit

func show(_ n: String, _ v: Double?) { print("\(n)\t" + (v.map { String(format: "%.3f", $0) } ?? "-")) }

// Both are private in SystemMonitor.swift, so their bodies are repeated here.
var before: (busy: UInt64, total: UInt64)?
func cpu() -> Double? {
    var info = host_cpu_load_info()
    var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / MemoryLayout<integer_t>.stride)
    let host = mach_host_self()
    defer { mach_port_deallocate(mach_task_self_, host) }
    let kr = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count) } }
    guard kr == KERN_SUCCESS else { return nil }
    let busy = UInt64(info.cpu_ticks.0) + UInt64(info.cpu_ticks.1) + UInt64(info.cpu_ticks.3), total = busy + UInt64(info.cpu_ticks.2)
    defer { before = (busy, total) }
    guard let b = before, total > b.total else { return nil }
    return Double(busy - b.busy) / Double(total - b.total)
}
func gpu() -> Double? {
    var iterator = io_iterator_t()
    guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == kIOReturnSuccess else { return nil }
    defer { IOObjectRelease(iterator) }
    while case let entry = IOIteratorNext(iterator), entry != 0 {
        defer { IOObjectRelease(entry) }
        guard let ref = IORegistryEntryCreateCFProperty(entry, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0),
              let stats = ref.takeRetainedValue() as? [String: Any], let u = stats["Device Utilization %"] as? Int else { continue }
        return Double(u) / 100
    }
    return nil
}
func pressure() -> Int32 { var level: Int32 = 0, size = 4; sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0); return level }

/// As in `SystemMonitor.prepareIfNeeded`.
let platform = TemperatureSensorSelector.currentPlatform()
func discover(_ smc: SMCClient) -> [SMCClient.Key] {
    let all = smc.keys { TemperatureSensorSelector.isCPUTemperatureKey($0, platform: platform) || $0.hasPrefix("Tg")
        || $0.range(of: "^TB[0-9]T$", options: .regularExpression) != nil }
    return all.filter { TemperatureSensorSelector.isCPUCoreKey($0.name, platform: platform) }
}
let smc = SMCClient()!
let keys = discover(smc)
func cpuTemperature() -> Double? {
    TemperatureSensorSelector.displayedCPUTemperature(readings: keys.compactMap { k in smc.readValue(k).map { (k.name, $0) } }, platform: platform)
}
let power = PowerSampler(smc: nil), powerSMC = PowerSampler(smc: smc), net = NetworkSampler()

if CommandLine.arguments.count < 2 {
    _ = cpu(); usleep(1_000_000)
    show("cpu", cpu()); show("gpu", gpu())
    let m = SystemInfo.memoryUsage()!
    print("memory used, app, compressed, cached\t\(m.used) \(m.appUsed) \(m.compressed) \(m.cached)")
    print("swap, pressure\t\(m.swapUsed ?? 0) \(pressure())")
    let p = powerSMC.sample()
    show("system watts", p.systemWatts); show("cpu temp", cpuTemperature())
    print("battery\t\(p.chargePercent ?? -1)% charging \(p.isCharging) plugged \(p.externalConnected) cycles \(p.cycleCount ?? -1) left \(p.timeRemainingSeconds.flatMap(BatteryTimeSupport.formatted) ?? "-")")
    exit(0)
}
var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
func time(_ name: String, _ n: Int, _ f: () -> Void) {
    var all: [UInt64] = []
    for _ in 0..<n { let a = mach_absolute_time(); f(); all.append((mach_absolute_time() - a) * UInt64(tb.numer) / UInt64(tb.denom)) }
    all.sort()
    print("\(name)\t" + String(format: "%.2f", Double(all[n / 2]) / 1000))
}
time("sensor discovery (once)", 5) { _ = discover(smc) }
time("cpu", 2000) { _ = cpu() }
time("memory, swap, pressure", 2000) { _ = SystemInfo.memoryUsage(); _ = pressure() }
time("gpu", 500) { _ = gpu() }
var t = 1.0
time("network", 500) { t += 1; _ = net.sample(now: t) }
time("disk counters", 300) { _ = DiskSampler.readCounters() }
time("battery", 200) { _ = power.sample() }
time("cpu temperature", 100) { _ = cpuTemperature() }

// What the wheel tap does per event with both axes inverted and the speed key on.
let d = UserDefaults.standard
d.setVolatileDomain(["featureAvailable.scrollInverter": true, "featureAvailable.scrollSpeed": true, DefaultsKey.scrollInverterEnabled: true,
    DefaultsKey.scrollInverterHorizontalEnabled: true, DefaultsKey.scrollSpeedEnabled: true, DefaultsKey.scrollSpeedModifier: "option"], forName: UserDefaults.argumentDomain)
let e = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: 5, wheel2: 0, wheel3: 0)!
time("wheel rules, 1000 events", 50) {
    for _ in 0..<1000 {
        let direction = ScrollDirectionPreferences(defaults: d)
        let zoom = direction.zoom.action(for: e)
        let key = ScrollSpeedPreferences(defaults: d).matchingModifier(for: e, horizontalModifier: direction.horizontalModifier, isExcepted: false, targetsOwnWindow: false)
        let lines = ScrollWheelSupport.linearLinesPerNotch(defaults: d, isAvailable: false, isExcepted: { false })
        if zoom == nil, key == nil, lines == nil {
            ScrollWheelSupport.applyDirection(to: e, isContinuous: false, invertVertical: direction.invertVertical, invertHorizontal: direction.invertHorizontal,
                horizontalModifier: direction.horizontalModifier, speedMultiplier: 1, targetsOwnWindow: false)
        }
    }
}

// PortManagerService.snapshot: every process's start time, then lsof and its parser.
func ports() -> [PortManagerEntry] {
    var pids = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 32)
    let n = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, Int32($0.count)) }
    for pid in pids.prefix(Int(n)) { var i = proc_bsdinfo(); _ = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &i, Int32(MemoryLayout<proc_bsdinfo>.size)) }
    let p = Process(), pipe = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof"); p.arguments = PortManagerSupport.lsofArguments
    p.standardOutput = pipe; p.standardError = FileHandle.nullDevice
    try! p.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return PortManagerSupport.parseLsof(String(decoding: data, as: UTF8.self))
}
time("listening ports", 10) { _ = ports() }
let usb = USBDeviceSampler()
time("USB devices", 50) { _ = usb.sample() }
let rules = URLCleaning.rules(globalNames: "ref", siteNames: "example.com|q", disabledNames: "x.com|t")
time("clean 1000 links", 50) { for _ in 0..<1000 { _ = URLCleaning.clean("https://www.youtube.com/watch?v=abc&si=xyz&utm_source=a&list=1", rules: rules) } }
// Sums go into `sink`, so the compiler can't drop the work.
var sink = 0.0
time("1000 window layouts", 200) {
    for i in 0..<1000 {
        let r = WindowLayoutGeometry.rect(for: WindowLayoutAction.allCases[i % 41], current: CGRect(x: Double(i), y: 80, width: 900, height: 600), visibleFrame: CGRect(x: 0, y: 25, width: 1710, height: 1050), windowGap: 8, screenGap: 8, marginPercent: 5)
        sink += r.minX + r.minY + r.width + r.height
    }
}
let samples = ["max_tokens = 5 in the config file", "password: hunter2", "123e4567-e89b-12d3-a456-426614174000", "sk-abc123def456ghi789xyz", "A sentence of ordinary words that somebody copied from a page."]
time("password check, 1000 texts", 50) { for i in 0..<1000 { sink += ClipboardHistorySensitiveText.looksSensitive(samples[i % 5]) ? 1 : 0 } }
let page = (0..<40).map { RecognizedLine(text: "Line \($0) of the page", x: Double($0 % 3) / 4, y: 1 - Double($0 / 3) / 20) }
time("joining 40 read lines", 500) { sink += Double(joinedRecognizedText(page, removingLineBreaks: true).utf8.count) }
if sink < 0 { print("") }
