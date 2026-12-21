import SwiftUI

/// Tidal Compass colours (from the Deal widget): each element keeps one colour everywhere.
enum Theme {
    static let navy = Color(red: 0x20 / 255, green: 0x24 / 255, blue: 0x3F / 255)       // text, Swell box
    static let tideSchoolYellow = Color(red: 1, green: 0xD7 / 255, blue: 0)              // background
    static let wind = Color(red: 1, green: 0xD7 / 255, blue: 0)                          // yellow, navy outline
    static let stream = Color(red: 0x9F / 255, green: 0xE4 / 255, blue: 1)               // light blue
    static let swell = Color(red: 0x0C / 255, green: 0x28 / 255, blue: 0x5A / 255)       // navy
    static let tide = Color.white
    static let sand = Color(red: 0xE9 / 255, green: 0xC6 / 255, blue: 0x86 / 255)
    static let intensity = Color(red: 0.80, green: 0.27, blue: 0.24)                      // calm red gauge
}
