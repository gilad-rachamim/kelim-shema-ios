import SwiftUI

@main
struct ShemaApp: App {
    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] == "1", let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ReaderView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .preferredColorScheme(.dark)
                .tint(Color.lavender)
        }
    }
}

extension Color {
    static let midnight = Color(red: 0.027, green: 0.022, blue: 0.066)
    static let dusk = Color(red: 0.085, green: 0.065, blue: 0.170)
    static let lavender = Color(red: 0.773, green: 0.710, blue: 0.933)
    static let silver = Color(red: 0.875, green: 0.882, blue: 0.925)
    static let warm = Color(red: 0.965, green: 0.800, blue: 0.560)
    static let mist = Color(red: 0.690, green: 0.680, blue: 0.775)
}
