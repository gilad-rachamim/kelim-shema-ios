import SwiftUI
import UIKit

struct NusachSheet: View {
    @AppStorage("nusach") private var nusachRaw = Nusach.ashkenaz.rawValue
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(Nusach.allCases) { n in
                Button {
                    nusachRaw = n.rawValue
                    dismiss()
                } label: {
                    HStack {
                        Text(n.title).foregroundStyle(Color.silver)
                        Spacer()
                        if n.rawValue == nusachRaw {
                            Image(systemName: "checkmark").accessibilityLabel("נבחר")
                        }
                    }
                    .frame(minHeight: 44)
                }
            }
            .navigationTitle("באיזה נוסח?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

struct SettingsSheet: View {
    @AppStorage("textScale") private var textScale = 1.0
    @AppStorage("dim") private var dim = 0.0
    @AppStorage("warm") private var warm = false
    @AppStorage("rubrics") private var rubrics = true
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("remind") private var remind = false
    @AppStorage("remindAt") private var remindAt = 22 * 60 + 30
    @AppStorage("skipFriday") private var skipFriday = true
    @State private var denied = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("תזכורת לילה") {
                    Toggle("להזכיר לי כל לילה", isOn: $remind)
                    if remind {
                        DatePicker("בשעה", selection: time, displayedComponents: .hourAndMinute)
                        Toggle("בלי תזכורת בליל שבת", isOn: $skipFriday)
                        Text("חגים אינם מזוהים אוטומטית.").font(.footnote).foregroundStyle(Color.mist)
                    }
                    if denied {
                        Text("ההתראות חסומות. אפשר לאשר אותן בהגדרות הטלפון.").font(.footnote).foregroundStyle(Color.warm)
                        Button("לפתוח את הגדרות הטלפון") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        }
                    }
                }
                Section("לקריאה בחושך") {
                    VStack(alignment: .leading) {
                        Text("עמעום")
                        Slider(value: $dim, in: 0...0.6).accessibilityLabel("עמעום")
                    }
                    Toggle("אותיות בגוון חם", isOn: $warm)
                    Toggle("המסך נשאר דולק בזמן הקריאה", isOn: $keepAwake)
                }
                Section("הטקסט") {
                    VStack(alignment: .leading) {
                        Text("גודל האותיות")
                        Slider(value: $textScale, in: 0.85...1.5).accessibilityLabel("גודל האותיות")
                    }
                    Toggle("הוראות מהסידור", isOn: $rubrics)
                }
                Section("מקורות") {
                    ForEach(Nusach.allCases) { n in
                        let s = Library.siddur(n)
                        Text(n.title + ": " + s.version + ", דרך Sefaria.org, רישיון " + s.license)
                            .font(.footnote)
                    }
                    Text("האפליקציה אינה פוסקת הלכה. בכל שאלה של מנהג או הלכה שואלים רב.").font(.footnote)
                }
                Section {
                    Text("מיזם הכלים של גילעד רחמים").font(.footnote.weight(.semibold))
                    Text("בחינם, בלי פרסומות ובלי הרשמה. שום מידע לא יוצא מהטלפון.").font(.footnote)
                }
            }
            .navigationTitle("הגדרות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
            .onChange(of: remind) { apply() }
            .onChange(of: remindAt) { apply() }
            .onChange(of: skipFriday) { apply() }
        }
    }

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: remindAt / 60, minute: remindAt % 60, second: 0, of: Date()) ?? Date()
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            remindAt = (c.hour ?? 22) * 60 + (c.minute ?? 30)
        }
    }

    private func apply() {
        guard remind else {
            Reminder.cancel()
            return
        }
        Task { @MainActor in
            if await Reminder.schedule(minutes: remindAt, skipFriday: skipFriday) {
                denied = false
            } else {
                denied = true
                remind = false
            }
        }
    }
}

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("nusach") private var nusachRaw = Nusach.ashkenaz.rawValue

    private let pages: [(icon: String, title: String, text: String)] = [
        ("moon.stars.fill", "לילה טוב מתחיל כאן", "קריאת שמע שעל המיטה בגלילה אחת, על מסך חשוך שלא מסנוור."),
        ("star.fill", "הכוכבים נדלקים", "ככל שמתקדמים הירח מתכהה והשמיים מתמלאים. פסוק שאומרים שלוש פעמים: נוגעים בכוכבים וסופרים."),
        ("bell.fill", "מתי ובאיזה נוסח", "בוחרים נוסח. תזכורת לילה אפשר להפעיל בהגדרות, ורק אז הטלפון יבקש רשות להתראות.")
    ]

    var body: some View {
        ZStack {
            Color.midnight.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("דלג", action: done).frame(minWidth: 60, minHeight: 44)
                }
                ScrollView {
                    VStack(spacing: 20) {
                        // at very large text the picture makes way, so all three nusach choices stay on screen
                        if !typeSize.isAccessibilitySize {
                            Image(systemName: pages[page].icon).font(.system(size: 72)).foregroundStyle(Color.lavender)
                                .padding(.top, 40).accessibilityHidden(true)
                        }
                        Text(pages[page].title).font(.title.weight(.bold)).multilineTextAlignment(.center)
                        Text(pages[page].text).font(.title3).foregroundStyle(Color.silver).multilineTextAlignment(.center)
                        if page == pages.count - 1 {
                            ForEach(Nusach.allCases) { n in
                                Button { nusachRaw = n.rawValue } label: {
                                    Label(n.title, systemImage: n.rawValue == nusachRaw ? "largecircle.fill.circle" : "circle")
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                }
                                .accessibilityAddTraits(n.rawValue == nusachRaw ? .isSelected : [])
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                Button {
                    if page < pages.count - 1 { page += 1 } else { done() }
                } label: {
                    Text(page < pages.count - 1 ? "הלאה" : "לקריאה")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.midnight)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Color.lavender, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
    }
}
