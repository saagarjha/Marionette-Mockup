import SwiftUI

struct Computer: Identifiable, Equatable {
    var id = UUID()
    var name = ""
    var address = ""
    var username = ""
    var port = ""
    var mode = "Automatic"
    var viewOnly = false
    var tunnel = false
    var tunnelHost = ""
    var tunnelPort = ""
    var tunnelUsername = ""
    var tunnelKey = "None"
    var displaySizing = DisplaySizing.original
    var retina = true
    var secondDisplay = false
    var quality = "Adaptive"
    var sound = true
    var clipboard = false
    var protectPassword = false
    var excludeFromBackups = false
    var wallpaper: Wallpaper?
    var lastSeen: String?
    var online = false

    var title: String { name.isEmpty ? address : name }
    var subtitle: String { lastSeen ?? (name.isEmpty ? "Never connected" : address) }
}

enum DisplaySizing: String, CaseIterable, Identifiable {
    case original = "Use Original"
    case resizeToFit = "Resize to Fit"

    var id: Self { self }
}

enum Wallpaper: String, CaseIterable {
    case coast, dusk, hills

    var colors: [Color] {
        switch self {
        case .coast: [Color(red: 0.11, green: 0.39, blue: 0.63), Color(red: 0.27, green: 0.70, blue: 0.60), Color(red: 0.78, green: 0.84, blue: 0.64)]
        case .dusk: [Color(red: 0.19, green: 0.18, blue: 0.49), Color(red: 0.57, green: 0.33, blue: 0.61), Color(red: 0.97, green: 0.64, blue: 0.47)]
        case .hills: [Color(red: 0.20, green: 0.44, blue: 0.43), Color(red: 0.56, green: 0.69, blue: 0.41), Color(red: 0.90, green: 0.79, blue: 0.53)]
        }
    }
}

enum SampleData {
    static let saved: [Computer] = [
        Computer(name: "Studio Mac", address: "studio-mac.local", wallpaper: .coast, lastSeen: "Connected yesterday", online: true),
        Computer(name: "MacBook Pro", address: "macbook-pro.local", displaySizing: .resizeToFit, wallpaper: .dusk, lastSeen: "Connected 3 days ago"),
        Computer(name: "Mac mini", address: "mac-mini.example", wallpaper: .hills, lastSeen: "Connected last week")
    ]
    static let nearby: [Computer] = [
        Computer(name: "Office iMac", address: "office-imac.local"),
        Computer(name: "Living Room Mac", address: "living-room-mac.local")
    ]
}

struct MockPreferences {
    var input = InputPanel.systemKeyboard
    var naturalScrolling = true
    var speed = 1.0
    var displayEdge = "Right"
    var clipboard = "On Request"
    var showNearby = true
    var toolbarTools = SessionTool.allCases
}

enum InputPanel: String, CaseIterable, Identifiable {
    case systemKeyboard = "System Keyboard"
    case macKeyboard = "Mac Keyboard"
    case trackpad = "Trackpad"

    var id: Self { self }
    var icon: String {
        switch self {
        case .systemKeyboard: "keyboard"
        case .macKeyboard: "command.square"
        case .trackpad: "rectangle.and.hand.point.up.left"
        }
    }
}
