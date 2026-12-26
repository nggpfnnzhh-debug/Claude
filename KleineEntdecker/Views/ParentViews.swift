import StoreKit
import SwiftUI

/// Elternschranke (Apple-Vorgabe für die Kategorie „Kinder"): eine Rechenaufgabe,
/// die ein Vorschulkind nicht lösen kann. Eingabe über eigene Tasten statt Systemtastatur.
struct ParentGateView: View {
    let onSuccess: () -> Void
    let onCancel: () -> Void

    @State private var a = Int.random(in: 6...9)
    @State private var b = Int.random(in: 3...9)
    @State private var input = ""
    @State private var showError = false

    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "OK"]

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Spacer()
                Button("Abbrechen", action: onCancel)
            }
            Image(systemName: "lock.fill")
                .font(.system(size: 36))
                .foregroundColor(.secondary)
            Text("Nur für Eltern")
                .font(.title2.bold())
            Text("Bitte löse die Aufgabe, um fortzufahren.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Text("Wie viel ist \(a) × \(b)?")
                .font(.title.bold())
            Text(input.isEmpty ? " " : input)
                .font(.system(size: 36, weight: .bold, design: .monospaced))
                .frame(minWidth: 140)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.4), lineWidth: 2))
            Text(showError ? "Leider falsch – hier ist eine neue Aufgabe." : " ")
                .font(.footnote)
                .foregroundColor(.red)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(keys, id: \.self) { key in
                    Button {
                        press(key)
                    } label: {
                        Text(key)
                            .font(.title2.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(key == "⌫" ? "Löschen" : key)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: 420)
        .onAppear { Speaker.shared.stop() }
    }

    private func press(_ key: String) {
        switch key {
        case "⌫":
            if !input.isEmpty { input.removeLast() }
        case "OK":
            check()
        default:
            if input.count < 3 { input.append(key) }
        }
    }

    private func check() {
        if Int(input) == a * b {
            onSuccess()
        } else {
            input = ""
            showError = true
            a = Int.random(in: 6...9)
            b = Int.random(in: 3...9)
        }
    }
}

struct ParentArea: View {
    @State private var unlocked = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if unlocked {
            ParentSettingsView()
        } else {
            ParentGateView(onSuccess: { unlocked = true }, onCancel: { dismiss() })
        }
    }
}

struct ParentSettingsView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    @AppStorage(SettingsKey.parentAreaVisits) private var parentAreaVisits = 0
    @AppStorage(SettingsKey.reviewRequestedVersion) private var reviewRequestedVersion = ""
    @AppStorage(SettingsKey.speechEnabled) private var speechEnabled = true
    @AppStorage(SettingsKey.seasonalThemes) private var seasonalThemes = true
    @AppStorage(SettingsKey.breakMinutes) private var breakMinutes = SettingsDefault.breakMinutes
    @AppStorage(SettingsKey.childName) private var childName = ""
    @AppStorage(SettingsKey.childAdjective) private var childAdjective = "Kleine"
    @AppStorage(SettingsKey.childEmoji) private var childEmoji = ChildProfile.defaultEmoji
    @State private var confirmReset = false
    @State private var calendarPreviewDay: Int?

    /// Öffnet im App Store direkt das Formular „Bewertung schreiben“.
    static let reviewURL = URL(string: "https://apps.apple.com/app/id6823758861?action=write-review")!

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    private var childTitle: String {
        "\(childEmoji) \(ChildProfile.title(name: childName, adjective: childAdjective))"
    }

    var body: some View {
        NavigationStack {
            Form {
                overviewSection
                gamesSection
                settingsSection
                aboutSection
                Section {
                    Button("Fortschritt zurücksetzen …", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Elternbereich")
            .task { await askForReviewIfDue() }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .confirmationDialog("Fortschritt löschen?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Zurücksetzen", role: .destructive) {
                    progress.reset()
                    EnglishWords.resetProgress()
                }
            } message: {
                Text("Sterne, Schwierigkeitsstufen und Übungsergebnisse aller Spiele werden gelöscht.")
            }
        }
        // Außerhalb des Formulars: In einer Formularzeile verschwindet ein Vollbild sofort wieder.
        .fullScreenCover(item: Binding(
            get: { calendarPreviewDay.map(PreviewDay.init) },
            set: { calendarPreviewDay = $0?.day }
        )) { preview in
            AdventCalendarView(today: preview.day, isPreview: true) {
                Speaker.shared.stop()
                calendarPreviewDay = nil
            }
            .modifier(AdaptiveLayoutScale())
        }
    }

    // MARK: - Abschnitte

    private var overviewSection: some View {
        Section("Überblick") {
            HStack {
                Text(childTitle).font(.headline)
                Spacer()
                Text("\(progress.totalStars) ⭐️").foregroundColor(.secondary)
            }
            let today = ParentOverview.playedToday(progress)
            Label(today.isEmpty ? "Heute noch nicht gespielt"
                                : "Heute: " + today.map(\.title).joined(separator: ", "),
                  systemImage: "calendar")
                .foregroundColor(today.isEmpty ? .secondary : .primary)
            ForEach(ParentOverview.practiceGames(progress).prefix(2)) { game in
                NavigationLink {
                    GameParentDetail(game: game)
                } label: {
                    Label("Gemeinsam üben: \(game.icon) \(game.title)", systemImage: "lightbulb")
                        .foregroundColor(.orange)
                }
            }
        }
    }

    private var gamesSection: some View {
        Section {
            ForEach(ParentOverview.gamesByLastPlayed(progress)) { game in
                NavigationLink {
                    GameParentDetail(game: game)
                } label: {
                    GameParentRow(game: game)
                }
            }
        } header: {
            Text("Spiele")
        } footer: {
            Text("Die Schwierigkeit passt sich automatisch an. Antippen für Lerninhalte und Ideen zum gemeinsamen Üben.")
        }
    }

    private var settingsSection: some View {
        Section {
            NavigationLink {
                ChildNameSettings()
            } label: {
                HStack {
                    Text("Name des Kindes")
                    Spacer()
                    Text(childTitle).foregroundColor(.secondary).lineLimit(1)
                }
            }
            Toggle("Sprachausgabe", isOn: $speechEnabled)
            Toggle("Feste & Jahreszeiten", isOn: $seasonalThemes)
            Picker("Pausen-Erinnerung", selection: $breakMinutes) {
                Text("Aus").tag(0)
                ForEach([10, 15, 20, 30], id: \.self) { minutes in
                    Text("nach \(minutes) Minuten").tag(minutes)
                }
            }
            if ParentOverview.showsAdventCalendar() {
                NavigationLink {
                    AdventCalendarSettings { calendarPreviewDay = $0 }
                } label: {
                    Label("Adventskalender", systemImage: "gift")
                }
            }
        } header: {
            Text("Einstellungen")
        } footer: {
            Text("Nach der Pause geht es nur über die Elternschranke weiter. Ideal sind 10–15 Minuten am Stück.")
        }
    }

    private var aboutSection: some View {
        Section("Über Huhu Eule") {
            Button {
                openURL(Self.reviewURL)
            } label: {
                Label("Huhu Eule im App Store bewerten", systemImage: "star.bubble")
            }
            NavigationLink {
                AboutAppView()
            } label: {
                Label("Datenschutz & Stimme", systemImage: "hand.raised")
            }
            HStack {
                Text("Version")
                Spacer()
                Text(Self.appVersion).foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Bewertung

    private func askForReviewIfDue() async {
        parentAreaVisits += 1
        guard ReviewPrompt.shouldAsk(visits: parentAreaVisits, stars: progress.totalStars,
                                     lastAskedVersion: reviewRequestedVersion, currentVersion: Self.appVersion) else { return }
        // Kurz warten, damit sich der Elternbereich erst aufbaut.
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        guard !Task.isCancelled else { return }
        reviewRequestedVersion = Self.appVersion
        requestReview()
    }
}

private struct PreviewDay: Identifiable {
    let day: Int
    var id: Int { day }
}

/// Eine Zeile in der Spieleliste: Name, Stufe, zuletzt gespielt.
private struct GameParentRow: View {
    @EnvironmentObject private var progress: ProgressStore
    let game: Game

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(game.icon)  \(game.title)")
                Text("\(ParentOverview.levelText(game, progress: progress)) · \(ParentOverview.playedText(progress.lastPlayed(game)))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if progress.needsPractice(game) {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(.orange)
                    .accessibilityLabel("Gemeinsam üben")
            }
        }
    }
}

/// Alles zu einem Spiel: Lernstand, was es fördert und Ideen zum gemeinsamen Üben.
private struct GameParentDetail: View {
    @EnvironmentObject private var progress: ProgressStore
    let game: Game

    var body: some View {
        Form {
            Section {
                row("Schwierigkeit", ParentOverview.levelText(game, progress: progress))
                row("Sterne", "\(progress.stars(for: game)) ⭐️")
                row("Zuletzt gespielt", ParentOverview.playedText(progress.lastPlayed(game)))
                row("Beim ersten Versuch richtig",
                    ParentOverview.firstTryText(game, progress: progress) ?? "noch zu wenig gespielt")
            } header: {
                Text("Lernstand")
            } footer: {
                if progress.needsPractice(game) {
                    Text("Hier macht gemeinsames Üben gerade besonders Spaß. Kurze Spielrunden sind keine Diagnose – jedes Kind entwickelt sich in seinem eigenen Tempo.")
                } else {
                    Text("Ab 8 von 10 richtigen Aufgaben wird es schwerer, unter 5 von 10 wieder leichter.")
                }
            }

            Section("Was lernt mein Kind?") {
                Text(game.parentInfo)
            }

            Section("Ideen zum gemeinsamen Üben") {
                ForEach(game.tips, id: \.self) { tip in
                    Label(tip, systemImage: "lightbulb")
                }
            }
        }
        .navigationTitle("\(game.icon) \(game.title)")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundColor(.secondary).multilineTextAlignment(.trailing)
        }
    }
}

private struct ChildNameSettings: View {
    @AppStorage(SettingsKey.childName) private var childName = ""
    @AppStorage(SettingsKey.childAdjective) private var childAdjective = "Kleine"
    @AppStorage(SettingsKey.childEmoji) private var childEmoji = ChildProfile.defaultEmoji

    var body: some View {
        Form {
            Section {
                TextField("Name, z. B. Max", text: $childName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                Picker("Anrede", selection: $childAdjective) {
                    ForEach(ChildProfile.adjectives, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                HStack {
                    Text("Anzeige")
                    Spacer()
                    Text("\(childEmoji) \(ChildProfile.title(name: childName, adjective: childAdjective))")
                        .foregroundColor(.secondary)
                }
            } footer: {
                Text("Ihr Kind kann sich auch selbst einen Tiernamen aussuchen: auf dem Startbildschirm oben links tippen. Tiernamen spricht Huhu laut aus, ein eingetippter Name wird nur angezeigt. Der Name bleibt auf diesem Gerät.")
            }
            .onChange(of: childName) { newValue in
                if newValue.count > ChildProfile.maxNameLength {
                    childName = String(newValue.prefix(ChildProfile.maxNameLength))
                }
            }

            if !childName.isEmpty {
                Section {
                    Button("Name entfernen", role: .destructive) {
                        childName = ""
                        childEmoji = ChildProfile.defaultEmoji
                    }
                }
            }
        }
        .navigationTitle("Name des Kindes")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AdventCalendarSettings: View {
    let onPreview: (Int) -> Void
    @State private var previewDay = AdventCalendar.day() ?? 1
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section {
                Stepper("Tag: \(previewDay). Dezember", value: $previewDay, in: 1...26)
                Button("Vorschau öffnen") { onPreview(previewDay) }
            } footer: {
                Text("Vom 1. bis 26. Dezember ist der Kalender auf dem Startbildschirm zu sehen. In der Vorschau werden geöffnete Türchen nicht gespeichert – die Überraschung bleibt erhalten.")
            }
            Section {
                Button("Geöffnete Türchen zurücksetzen", role: .destructive) { confirmReset = true }
            }
        }
        .navigationTitle("Adventskalender")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Alle geöffneten Türchen wieder schließen?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Türchen schließen", role: .destructive) { AdventCalendar.resetOpenedDoors() }
        }
    }
}

private struct AboutAppView: View {
    var body: some View {
        Form {
            Section("Datenschutz") {
                Text("Keine Werbung, keine In-App-Käufe, kein Tracking. Es werden keine Daten erhoben oder übertragen – Fortschritt und Name bleiben auf diesem Gerät.")
                Text("Für Kinder gibt es keine Links nach außen. Nur im geschützten Elternbereich führt „Huhu Eule bewerten“ in den App Store.")
            }
            Section("Huhus Stimme") {
                Text("Die Stimme von Huhu ist eine künstliche Stimme, erzeugt mit der Sprachsynthese von Microsoft Azure. Alle Sätze sind fest in der App enthalten – es wird nichts übers Internet geladen.")
            }
            Section("Huhus Tipp") {
                Text("Einmal am Tag empfiehlt Huhu auf dem Startbildschirm ein Spiel (leuchtender Rand mit Eule) – bevorzugt eines, das länger nicht gespielt wurde oder bei dem Üben gerade guttut. Ihr Kind darf trotzdem frei wählen.")
            }
            Section("Feste & Jahreszeiten") {
                Text("Die App schmückt sich passend zum Datum, z. B. mit fallenden Blättern im Herbst, Kürbissen zu Halloween oder Feuerwerk zu Silvester, und bringt passende Motive in die Spiele.")
            }
        }
        .font(.subheadline)
        .navigationTitle("Über Huhu Eule")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BreakView: View {
    let onResume: () -> Void

    @State private var showGate = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.18, green: 0.22, blue: 0.45), Color(red: 0.35, green: 0.30, blue: 0.60)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Text("🦉💤")
                    .font(.system(size: 100))
                Text("Zeit für eine Pause!")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                Text("Leg das Gerät zur Seite und spiel etwas anderes. Bis später!")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                Button {
                    showGate = true
                } label: {
                    Label("Eltern: weiterspielen", systemImage: "lock.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().stroke(Color.white.opacity(0.5)))
                }
                .padding(.top, 24)
            }
            .padding(32)
        }
        .sheet(isPresented: $showGate) {
            ParentGateView(
                onSuccess: {
                    showGate = false
                    onResume()
                },
                onCancel: { showGate = false }
            )
        }
    }
}
