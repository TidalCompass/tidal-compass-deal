import SwiftUI
import AVKit

/// Sea Sense for schools (web schools.js, William's order and words, 24 Dec 2026): the problem, how it works, what schools
/// say, then a short form to register interest on behalf of a school. Every school that takes part gets the app free.
/// Answers go to the same Google Form as the web page (Tide School CIC's private sheet). Nobody is asked for a name or their
/// own email, so students can sign up their school too.
struct SeaSenseView: View {
    @Environment(\.dismiss) private var dismiss
    var school = ""
    var town = ""

    private static let form = (id: "1FAIpQLSc92Khghe6Kb1l10ayXbYdWrfow1eHtu5Eke7_LZ06QBb2neQ", who: "entry.1281159529", school: "entry.1354822166",
                               town: "entry.573168574", contact: "entry.1089680147", comments: "entry.1394405476")
    private static let who = ["Parent or carer", "Student", "School staff", "Someone else"]   // saved as plain text; the sheet counts "School staff" separately
    private static let quotes = [("This was essential learning for children living in a community by the sea.", "Headteacher"),
        ("The assembly and workshop were fantastic for our pupils. They were really engaging and taught them crucial information.", "Headteacher"),
        ("Gave children valuable knowledge they need to keep safe.", "Year 6 teacher")]
    private static let link = "https://tidalcompass.github.io/tidal-compass-deal/?schools"
    private static let lightBlue = Color(red: 0xE4 / 255, green: 0xF6 / 255, blue: 1)

    @State private var whoIs = ""
    @State private var schoolName = ""
    @State private var townName = ""
    @State private var contact = ""
    @State private var comments = ""
    @State private var message = ""
    @State private var sending = false
    @State private var done: (school: String, town: String)?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    top(proxy)
                    how
                    proof
                    book.id("book")
                }
            }
        }
        .foregroundStyle(Theme.navy).background(Self.lightBlue.ignoresSafeArea())
        .closeBox(ink: .white) { dismiss() }
        .onAppear { schoolName = school; townName = town; Counts.count("Page", "Sea Sense") }
    }

    private func top(_ proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Most of us are never taught how the sea works").font(.system(size: 32, weight: .heavy)).foregroundStyle(.white)
                Text("36,213").font(.system(size: 80, weight: .heavy)).foregroundStyle(Theme.tideSchoolYellow).padding(.top, 6)
                Text("people needed help from RNLI lifeguards on our beaches in 2025.").font(.title3.weight(.semibold)).foregroundStyle(.white)
                Text("Education can help prevent this.").font(.title3.bold()).foregroundStyle(Theme.stream).padding(.top, 4)
            }
            .padding(20).padding(.top, 36).frame(maxWidth: .infinity, alignment: .leading).background(Theme.swell)
            VStack(alignment: .leading, spacing: 10) {
                Text("That's why we teach Sea Sense in schools").font(.system(size: 28, weight: .heavy))
                Text("Children learn to read the sea and stay safe. It's free for schools.")
                Button { withAnimation { proxy.scrollTo("book", anchor: .top) } } label: {
                    Text("Sign up a school").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                }
            }
            .padding(20).background(Theme.tideSchoolYellow)
        }
    }

    private var how: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How it works").font(.title2.bold())
            Text("Our team of professional watersports coaches go into schools and teach students the essentials of **tides**, **waves**, **winds** and **currents**.")
            Text("The sessions are fun and practical, and take place in the school hall. It's all visual and engaging, so the children learn through movement.")
            WorkshopVideo().aspectRatio(900 / 720, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityLabel("Animation of four demonstrations, with captions: the tide wave, the moon, the winds, and waves and rips.")
            Text("This is knowledge that stays for life.")
        }
        .padding(20).background(Color.white)
    }

    private var proof: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What schools say").font(.title2.bold())
            (Text("95%").font(.system(size: 44, weight: .heavy)) + Text(" of school staff rated Sea Sense excellent"))
            ForEach(Self.quotes, id: \.0) { q, who in
                VStack(alignment: .leading, spacing: 4) { Text("\u{201C}\(q)\u{201D}"); Text(who).bold() }
            }
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading).background(Theme.tideSchoolYellow)
    }

    private var contactNote: String {
        whoIs == "School staff" ? "Your school email, so we can book in the Sea Sense day with you."
        : whoIs == "Student" ? "The school office's email, not your own. It's usually on the school's website."
        : "A member of staff or the school office, so we can book in the Sea Sense day. The office email is usually on the school's website."
    }

    private var book: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Get booked in").font(.title2.bold())
            Text("Anyone can sign up a school, and it's free. We look for the funding, then a local coach comes in for the morning: an all-school assembly, followed by workshops for three groups of 60 students.")
            Text("Every family also gets a free digital Book of Tides and a year of the full 3D Beach Forecast iPhone app.")
            if let d = done { thanks(d) } else { form }
        }
        .padding(20)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("I'm a").bold()
            FlowChoices(options: Self.who, chosen: $whoIs)
            Text("School").bold()
            TextField("", text: $schoolName).textInputAutocapitalization(.words).field()
            Text("Town or village").bold()
            TextField("", text: $townName).textInputAutocapitalization(.words).field()
            Text("School contact email").bold()
            Text(contactNote).font(.footnote)
            TextField("", text: $contact).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled().field()
            Text("Additional comments (optional)").bold()
            Text("Please don't include names or personal details.").font(.footnote)
            TextField("", text: $comments, axis: .vertical).lineLimit(3...6).field()
            if !message.isEmpty { Text(message).bold().accessibilityAddTraits(.updatesFrequently) }
            Button { Task { await send() } } label: {
                Text("Sign up").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
            }
            .disabled(sending)
            Text("This registers interest. It doesn't commit the school to anything.").font(.footnote)
            DisclosureGroup("How your details are used") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tide School CIC runs Sea Sense and holds what you send, in Google Forms and Sheets. Students can sign up their school too: we don't ask for your name or your own email. We use the school contact email and any comments only to arrange the Sea Sense day. We also show funders how many people want it at each school. They see school names and totals, never email addresses or comments.")
                    Text("To see or delete your details, email [enquiries@tidalcompass.com](mailto:enquiries@tidalcompass.com).")
                }
                .font(.footnote).padding(.top, 6)
            }
            .tint(Theme.navy)
        }
    }

    private func thanks(_ d: (school: String, town: String)) -> some View {
        let text = "I've signed up \(d.school) for a free Sea Sense Day, where a local coach teaches the children how the sea works. The more of us who sign up, the stronger the case for funding. It takes a minute:"
        var c = URLComponents(string: Self.link)!
        c.queryItems = [URLQueryItem(name: "schools", value: nil), URLQueryItem(name: "school", value: d.school), URLQueryItem(name: "town", value: d.town)]
        return VStack(alignment: .leading, spacing: 10) {
            Text("Thank you").font(.title3.bold())
            Text("You've signed up **\(d.school)**, \(d.town).")
            Text("**Every sign-up makes the case stronger.** Could you ask other parents and teachers to add their names?")
            if let url = c.url {
                ShareLink(item: url, message: Text(text)) {
                    Text("Share with your school community").bold().frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                }
            }
            Button("Sign up another school") { done = nil; whoIs = ""; schoolName = ""; townName = ""; contact = ""; comments = ""; message = "" }.bold()
        }
    }

    private func send() async {
        let a = (who: whoIs, school: schoolName.trimmingCharacters(in: .whitespacesAndNewlines), town: townName.trimmingCharacters(in: .whitespacesAndNewlines),
                 contact: contact.trimmingCharacters(in: .whitespacesAndNewlines), comments: comments.trimmingCharacters(in: .whitespacesAndNewlines))
        if a.who.isEmpty { message = "Please choose who you are."; return }
        if a.school.isEmpty { message = "Please add the school's name."; return }
        if a.town.isEmpty { message = "Please add the town or village."; return }
        if a.contact.isEmpty { message = "Please add a contact email for the school."; return }
        if a.contact.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#, options: .regularExpression) == nil { message = "Please check the school's email address."; return }
        sending = true; message = "Sending…"
        defer { sending = false }
        var r = URLRequest(url: URL(string: "https://docs.google.com/forms/d/e/\(Self.form.id)/formResponse")!)
        r.httpMethod = "POST"; r.httpShouldHandleCookies = false
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var c = URLComponents()
        c.queryItems = [(Self.form.who, a.who), (Self.form.school, a.school), (Self.form.town, a.town), (Self.form.contact, a.contact), (Self.form.comments, a.comments)]
            .filter { !$0.1.isEmpty }.map { URLQueryItem(name: $0.0, value: $0.1) }
        r.httpBody = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        do {
            _ = try await URLSession(configuration: .ephemeral).data(for: r)
            message = ""; done = (a.school, a.town)
        } catch {
            message = "Couldn't send. Check your signal and try again."
        }
    }
}

private extension View {
    func field() -> some View {
        padding(10).background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.navy, lineWidth: 1.5))
    }
}

/// The four "I'm a" choices, two to a row.
private struct FlowChoices: View {
    let options: [String]
    @Binding var chosen: String
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            ForEach(options, id: \.self) { o in
                Button { chosen = o } label: {
                    Text(o).font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 44)
                        .background(o == chosen ? Theme.navy : Color.white, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(o == chosen ? Color.white : Theme.navy)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.navy, lineWidth: 1.5))
                }
                .accessibilityAddTraits(o == chosen ? .isSelected : [])
            }
        }
    }
}

/// The silent 33-second loop cut from William's coach training videos (drawn figures, subtitles in the picture), bundled
/// with the app. Plays only while on screen; with Reduce Motion it waits for a tap.
private struct WorkshopVideo: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    var body: some View {
        Group {
            if let p = player { VideoPlayer(player: p) } else { Color.black.opacity(0.1) }
        }
        .onAppear {
            guard player == nil, let u = Bundle.main.url(forResource: "workshop", withExtension: "mp4", subdirectory: "Web/schools") else { return }
            let p = AVQueuePlayer(); p.isMuted = true
            looper = AVPlayerLooper(player: p, templateItem: AVPlayerItem(url: u)); player = p
            if !still { p.play() }
        }
        .onDisappear { player?.pause() }
    }
}
