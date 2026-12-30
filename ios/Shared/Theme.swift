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
    static let warning = Color(red: 0xE8 / 255, green: 0xB1 / 255, blue: 0x0C / 255)     // Risk Awareness triangle (navy "!")
    static let info = Color(red: 0x3F / 255, green: 0x7F / 255, blue: 0xBF / 255)        // i lines
}

// From the web app's style.css (shared with the widgets).
extension Theme {
    static let ink2 = navy.opacity(0xD9 / 255.0)        // --ink2: softer text for numbers
    static let boxFill = Color.white.opacity(0x59 / 255.0)
    static let boxLine = navy.opacity(0x33 / 255.0)
    static let accent = Color(red: 0x12 / 255, green: 0x45 / 255, blue: 0x9C / 255)   // --accent: the tide curve
    static let fav = Color(red: 0xF0 / 255, green: 0x78 / 255, blue: 0)              // --fav: favourite star
}

/// Every pop-up has an X box at the top right to exit quickly (William, 23 Dec 2026). It stays put while the content scrolls.
struct CloseBox: View {
    var ink: Color = Theme.navy
    var fill: Color = .clear   // behind the X, where the content scrolls under it
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark").font(.system(size: 16, weight: .bold))
                .frame(width: 34, height: 34)
                .background(fill, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(ink, lineWidth: 1.5))
                .contentShape(Rectangle())
        }
        .foregroundStyle(ink)
        .padding(12)
        .accessibilityLabel("Close")
    }
}

extension View {
    /// Adds the top-right X box over a pop-up.
    func closeBox(ink: Color = Theme.navy, fill: Color = .clear, _ action: @escaping () -> Void) -> some View {
        overlay(alignment: .topTrailing) { CloseBox(ink: ink, fill: fill, action: action) }
    }
}
