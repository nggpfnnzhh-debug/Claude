import SwiftUI

struct HomeView: View {
    let onSelect: (Game) -> Void

    /// Begrüßt wird nur beim ersten Erscheinen nach dem App-Start.
    private static var didGreetThisSession = false

    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.layoutScale) private var scale
    @State private var showParents = false
    @State private var showStarSky = false
    @State private var showCalendar = LaunchOptions.screenshotScreen == "adventCalendar"
    @State private var tipGame: Game?
    @State private var showNicknamePicker = false
    @State private var isFirstLaunch = false
    @AppStorage(SettingsKey.childName) private var childName = ""
    @AppStorage(SettingsKey.childAdjective) private var childAdjective = "Kleine"
    @AppStorage(SettingsKey.childEmoji) private var childEmoji = ChildProfile.defaultEmoji
    @AppStorage(SettingsKey.didAskNickname) private var didAskNickname = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 1.0, green: 0.95, blue: 0.80), Color(red: 0.85, green: 0.93, blue: 1.0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20 * scale) {
                    header
                    gameGrid(Game.basics)
                    Label("Vorschule", systemImage: "graduationcap.fill")
                        .font(.system(size: 22 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(red: 0.25, green: 0.2, blue: 0.4))
                        .padding(.top, 8 * scale)
                        .accessibilityAddTraits(.isHeader)
                    gameGrid(Game.preschool)
                }
                .padding(24)
                .frame(maxWidth: 900 * scale)
                .frame(maxWidth: .infinity)
            }

            // Über den Kacheln, damit man es sieht – reagiert aber nicht auf Tippen.
            if let seasonal = Seasonal.active, !seasonal.decorations.isEmpty {
                SeasonalDecorView(emojis: seasonal.decorations)
            }
        }
        .onAppear {
            tipGame = LaunchOptions.screenshotScreen == nil ? HuhuTip.today(progress: progress) : nil
            if !didAskNickname && LaunchOptions.screenshotScreen == nil {
                didAskNickname = true
                isFirstLaunch = true
                showNicknamePicker = true
            } else if Self.didGreetThisSession {
                // Zurück aus einem Spiel: nicht noch einmal begrüßen.
                Speaker.shared.say(Lines.homeNext)
            } else {
                greet()
            }
            Self.didGreetThisSession = true
        }
        .fullScreenCover(isPresented: $showCalendar) {
            AdventCalendarView(today: AdventCalendar.day() ?? 1) {
                Speaker.shared.stop()
                showCalendar = false
            }
            .modifier(AdaptiveLayoutScale())
        }
        .sheet(isPresented: $showParents) {
            ParentArea()
                .environmentObject(progress)
        }
    }

    private func greet() {
        let hello = ChildProfile.recordedSpokenName(name: childName, adjective: childAdjective).map(Lines.hello) ?? "Huhu!"
        let announcement = Seasonal.active?.announcement.map { " \($0)" } ?? ""
        let tip = tipGame.map { " \(HuhuTip.intro) \(HuhuTip.suggestion(for: $0))" } ?? ""
        Speaker.shared.say("\(hello)\(announcement)\(tip) \(Lines.homeQuestion)")
    }

    /// iPhone: zwei Spalten. iPad: Grundspiele in drei, Vorschulspiele in vier Spalten –
    /// so gehen beide Bereiche ohne einzelne Kachel in der letzten Reihe auf.
    private func gameGrid(_ games: [Game]) -> some View {
        let count = scale > 1 ? (games.count % 4 == 0 ? 4 : 3) : 2
        // Bliebe in der letzten Reihe eine Kachel allein, bekommt sie die ganze Breite.
        let lonely = games.count % count == 1 ? games.last : nil
        let gridGames = lonely == nil ? games : Array(games.dropLast())
        return VStack(spacing: 20 * scale) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 20 * scale), count: count), spacing: 20 * scale) {
                ForEach(gridGames) { game in
                    gameButton(game)
                }
            }
            if let lonely {
                gameButton(lonely)
            }
        }
    }

    private func gameButton(_ game: Game) -> some View {
        Button {
            HuhuTip.playingTip = game == tipGame
            progress.markPlayed(game)
            onSelect(game)
        } label: {
            GameTile(game: game, isTip: game == tipGame)
        }
        .buttonStyle(BouncyButtonStyle())
        .accessibilityLabel(game.title)
    }

    /// Kopfzeile in zwei Reihen, damit auch auf kleinen iPhones nichts gequetscht wird:
    /// oben Kind + Elternbereich, darunter Huhu und das Sternenhimmel-Banner.
    private var header: some View {
        VStack(spacing: 14 * scale) {
            HStack(alignment: .center, spacing: 12) {
                Button {
                    showNicknamePicker = true
                } label: {
                    HStack(spacing: 10) {
                        Text(childEmoji)
                            .font(.system(size: 52 * scale))
                        Text(ChildProfile.title(name: childName, adjective: childAdjective))
                            .font(.system(size: 30 * scale, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(red: 0.25, green: 0.2, blue: 0.4))
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(BouncyButtonStyle())
                .accessibilityLabel("Namen aussuchen")
                .sheet(isPresented: $showNicknamePicker, onDismiss: { isFirstLaunch = false }) {
                    NicknamePickerView(introduceOwl: isFirstLaunch)
                }
                Spacer(minLength: 8)
                Button {
                    showParents = true
                } label: {
                    Label("Eltern", systemImage: "lock.fill")
                        .font(.system(size: 13 * scale, weight: .semibold))
                        .foregroundColor(.secondary)
                        .fixedSize()
                        .padding(.horizontal, 12 * scale)
                        .padding(.vertical, 8 * scale)
                        .background(Capsule().fill(Color.white.opacity(0.7)))
                }
            }

            HStack(spacing: 12 * scale) {
                // Huhu, die Eule – tippt das Kind sie an, begrüßt sie es noch einmal.
                Button(action: greet) {
                    Text("🦉")
                        .font(.system(size: 50 * scale))
                        .overlay(alignment: .bottomTrailing) {
                            if let accessory = Seasonal.active?.owlAccessory {
                                Text(accessory)
                                    .font(.system(size: 22 * scale))
                                    .offset(x: 6 * scale, y: 2 * scale)
                            }
                        }
                }
                .buttonStyle(BouncyButtonStyle())
                .accessibilityLabel("Huhu, die Eule")

                Button {
                    showStarSky = true
                } label: {
                    StarSkyBanner(starCount: progress.totalStars)
                }
                .buttonStyle(BouncyButtonStyle())
                .accessibilityLabel("Huhus Sternenhimmel, \(progress.totalStars) Sterne")
                .sheet(isPresented: $showStarSky) {
                    StarSkyView(starCount: progress.totalStars)
                }
            }

            if let seasonal = Seasonal.active, seasonal.adventCandles > 0, seasonal.festival != .christmas {
                AdventWreathView(candles: seasonal.adventCandles)
            }

            // Adventskalender vom 1. bis 26. Dezember (mit „Feste & Jahreszeiten“ abschaltbar).
            if Seasonal.active != nil, let day = AdventCalendar.day() {
                Button {
                    showCalendar = true
                } label: {
                    Label("Adventskalender", systemImage: "gift.fill")
                        .font(.system(size: 18 * scale, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color(red: 0.80, green: 0.18, blue: 0.20))
                                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                        )
                }
                .buttonStyle(BouncyButtonStyle())
                .accessibilityLabel("Huhus Adventskalender, heute ist der \(day). Dezember")
            }
        }
    }
}

/// Breites Banner zum Sternenhimmel – ein kleiner Nachthimmel mit Sternen.
private struct StarSkyBanner: View {
    let starCount: Int

    /// Zuletzt angezeigte Sternzahl – ist seitdem ein Stern dazugekommen, leuchtet das Banner kurz auf.
    private static var lastShownCount: Int?

    @Environment(\.layoutScale) private var scale
    @State private var glow = false

    var body: some View {
        HStack(spacing: 10) {
            Text("✨")
                .font(.system(size: 26 * scale))
            Text("Sternenhimmel")
                .font(.system(size: 20 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Text("⭐️ \(starCount)")
                .font(.system(size: 17 * scale, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
                .fixedSize()
                .scaleEffect(glow ? 1.35 : 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12 * scale)
        .frame(maxWidth: .infinity, minHeight: 56 * scale)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.12, green: 0.14, blue: 0.38), Color(red: 0.32, green: 0.24, blue: 0.58)],
                    startPoint: .leading,
                    endPoint: .trailing
                ))
                .shadow(color: glow ? Color.yellow.opacity(0.8) : .black.opacity(0.15), radius: glow ? 16 : 6, y: 3)
        )
        .onAppear {
            defer { Self.lastShownCount = starCount }
            guard let last = Self.lastShownCount, starCount > last else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.4).delay(0.3)) { glow = true }
            withAnimation(.easeOut(duration: 0.6).delay(1.3)) { glow = false }
        }
    }
}

struct GameTile: View {
    let game: Game
    /// Huhus Tipp für heute: leuchtender Rand und kleine Eule.
    var isTip = false

    @Environment(\.layoutScale) private var scale
    @State private var glow = false

    var body: some View {
        VStack(spacing: 8) {
            Text(game.icon)
                .font(.system(size: 64 * scale))
            Text(game.title)
                .font(.system(size: 22 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .lineLimit(2)
                .frame(minHeight: 56 * scale)
        }
        .padding(.vertical, 18 * scale)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [game.tint.opacity(0.85), game.tint], startPoint: .top, endPoint: .bottom))
                .shadow(color: isTip ? Color.yellow.opacity(glow ? 0.9 : 0.4) : game.tint.opacity(0.4), radius: isTip ? 14 : 8, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.yellow.opacity(isTip ? (glow ? 1 : 0.5) : 0), lineWidth: 5)
        )
        .overlay(alignment: .topTrailing) {
            if isTip {
                Text("🦉")
                    .font(.system(size: 30 * scale))
                    .padding(6)
                    .background(Circle().fill(Color.white))
                    .shadow(radius: 3)
                    .offset(x: 8, y: -8)
                    .accessibilityLabel("Huhus Tipp")
            }
        }
        .onAppear {
            guard isTip else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { glow = true }
        }
    }
}
