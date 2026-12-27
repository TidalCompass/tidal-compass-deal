import SwiftUI
import ForecastKit

/// The beach finder (web finder): search by name, county or country; every beach in clockwise order, each shown as
/// "name, county, country code" (William, 23 Dec 2026), e.g. "Deal, Kent, UK". The list is App/Beaches.json.
struct BeachPicker: View {
    @Environment(\.dismiss) private var dismiss
    let current: String
    let pick: (String) -> Void
    @State private var query = ""

    private var shown: [BeachListing] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return q.isEmpty ? NearestBeach.list : NearestBeach.list.filter { $0.label.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            List(shown) { b in
                Button { pick(b.key); dismiss() } label: {
                    HStack {
                        Text(b.label).foregroundStyle(Theme.navy)
                        Spacer()
                        if b.key == current { Image(systemName: "checkmark").foregroundStyle(Theme.navy).accessibilityLabel("Shown now") }
                    }
                }
            }
            .listStyle(.plain)
            .overlay { if shown.isEmpty { Text("No beach called that yet.").foregroundStyle(.secondary) } }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search for a beach")
            .navigationTitle("Beaches")
            .navigationBarTitleDisplayMode(.inline)
            // The X sits in the bar, so it moves out of the way while typing and never covers the search's own Cancel
            // (it overlapped as an overlay, beta check 27 Dec 2026).
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).frame(width: 34, height: 34)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.navy, lineWidth: 1.5))
                    }
                    .foregroundStyle(Theme.navy)
                    .accessibilityLabel("Close")
                }
            }
        }
    }
}
