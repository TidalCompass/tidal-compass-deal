import SwiftUI
import ForecastKit

/// "Warning Flood Tide": a gentle red screen over everything (William, 23 Dec 2026; same as the web app preview).
/// "Warning" extra bold, "Flood Tide" slightly thinner below, a short description, a yellow OK; X closes it too.
struct FloodWarningView: View {
    @Environment(\.dismiss) private var dismiss
    /// nil = where the phone is ("on this beach"); a name = a place picked in the app ("at Portland Bill").
    var place: String? = nil
    private let red = Color(red: 0.86, green: 0.36, blue: 0.33)

    var body: some View {
        ZStack(alignment: .topTrailing) {
            red.ignoresSafeArea()
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.title2.weight(.semibold)).padding(20)
            }
            .accessibilityLabel("Close")
            VStack(spacing: 18) {
                Spacer()
                VStack(spacing: 2) {
                    Text(FloodWarning.title).font(.system(size: 44, weight: .heavy))
                    Text(FloodWarning.subtitle).font(.system(size: 34, weight: .semibold))
                }
                Text(FloodWarning.text(at: place)).font(.title3).multilineTextAlignment(.center).padding(.horizontal, 28)
                Button { dismiss() } label: {
                    Text("OK").font(.title3.bold()).foregroundStyle(Theme.navy)
                        .frame(minWidth: 140).padding(.vertical, 12)
                        .background(Theme.tideSchoolYellow, in: Capsule())
                }
                .padding(.top, 8)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}
