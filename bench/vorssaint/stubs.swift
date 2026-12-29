// Names the borrowed files need from the rest of the app.
import CoreGraphics
import Foundation

enum AppFeature: String { case scrollInverter, scrollHorizontal, scrollZoom, scrollSpeed
    var availabilityKey: String { "featureAvailable.\(rawValue)" }
    var isAvailable: Bool { UserDefaults.standard.bool(forKey: availabilityKey) }
    func isAvailable(in d: UserDefaults) -> Bool { d.bool(forKey: availabilityKey) } }
enum WindowServerSupport {
    static func onScreenWindowInfo() -> [[String: Any]] { [] }
    static func bounds(from: [String: Any]) -> CGRect? { nil } }
enum DefaultsKey {
    static let windowLayoutMarginPercent = "windowLayoutMarginPercent", pinchZoomEnabled = "pinchZoomEnabled", pinchZoomModifier = "pinchZoomModifier", scrollInverterEnabled = "scrollInverterEnabled",
        scrollInverterHorizontalEnabled = "scrollInverterHorizontalEnabled", scrollHorizontalEnabled = "scrollHorizontalEnabled",
        scrollHorizontalModifier = "scrollHorizontalModifier", linearScrollEnabled = "linearScrollEnabled", linearScrollLines = "linearScrollLines",
        scrollSpeedEnabled = "scrollSpeedEnabled", scrollSpeedModifier = "scrollSpeedModifier", scrollSpeedMultiplier = "scrollSpeedMultiplier",
        networkSpeedUnit = "networkSpeedUnit", menuBarDiskStyle = "menuBarDiskStyle" }
