import SwiftUI
#if DEBUG && targetEnvironment(simulator)
  import UIKit
#endif

private let stageCount = Campaign.seeds.count
private let edition = Edition.current
private let ink = Color(red: 0.065, green: 0.09, blue: 0.105)
private let recordKey = "club.record.1"
struct Records: Codable {
  var cleared: Set<Int> = [], dates: Set<String> = []
  var flawless = false, palette = 0, skin = 0
  var badges: [Bool] {
    [!cleared.isEmpty || !dates.isEmpty, flawless, !dates.isEmpty, cleared.count >= 8]
  }
}
struct Ticket: Identifiable {
  let id = UUID()
  let seed: Int, tier: Int, level: Int, date: String?
  var label: String { date.map { "Daily · " + $0 } ?? String(format: "Stage %02d", level + 1) }

  static func stage(_ i: Int) -> Ticket {
    Ticket(seed: Campaign.seeds[i], tier: min(7, i / 15), level: i, date: nil)
  }
  static func daily() -> Ticket {
    let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: Date())
    let key = String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    return Ticket(
      seed: Int(key.replacingOccurrences(of: "-", with: ""))!, tier: 2, level: 0, date: key)
  }
}
@main struct ArcadeApp: App {
  var body: some Scene {
    WindowGroup {
      #if DEBUG && targetEnvironment(simulator)
        if let capture = ScreenshotLaunch.current {
          Clubhouse(capture: capture)
            .defaultAppStorage(capture.defaults)
            .transaction {
              $0.animation = nil
              $0.disablesAnimations = true
            }
        } else {
          standardClubhouse
        }
      #else
        standardClubhouse
      #endif
    }
  }

  @ViewBuilder private var standardClubhouse: some View {
    #if DEBUG
      if let suite = ProcessInfo.processInfo.environment["QA_RECORD_SUITE"],
        suite.hasPrefix("arcade.qa."), let defaults = UserDefaults(suiteName: suite)
      {
        Clubhouse().defaultAppStorage(defaults)
      } else {
        Clubhouse()
      }
    #else
      Clubhouse()
    #endif
  }
}

#if DEBUG && targetEnvironment(simulator)
  @MainActor fileprivate struct ScreenshotLaunch {
    enum Screen: String, CaseIterable {
      case programme = "matchday-programme"
      case passMap = "one-two-pass-map"
      case dailyVictory = "daily-victory"
      case fixtures = "fixture-list"
      case records = "club-records"

      static func selected(by process: ProcessInfo) -> Screen? {
        let args = process.arguments
        let env = process.environment
        func value(after flag: String) -> String? {
          guard let flagIndex = args.firstIndex(of: flag),
            args.indices.contains(flagIndex + 1)
          else { return nil }
          return args[flagIndex + 1]
        }

        if args.contains("-ReviewScreen") {
          return value(after: "-ReviewScreen").flatMap(Screen.init(rawValue:))
        }
        guard args.contains("-AppStoreScreenshots") || env["APPSTORE_SCREENSHOTS"] == "1"
        else { return nil }
        let index = value(after: "-AppStoreScreenshotScreen")
          ?? env["APPSTORE_SCREENSHOT_SCREEN"] ?? "0"
        guard let index = Int(index), allCases.indices.contains(index) else { return nil }
        return allCases[index]
      }
    }

    static let current: ScreenshotLaunch? = {
      guard let screen = Screen.selected(by: .processInfo),
        let defaults = UserDefaults(suiteName: "arcade.qa.finalthird.screenshots")
      else { return nil }
      return ScreenshotLaunch(screen: screen, defaults: defaults)
    }()

    let screen: Screen
    let defaults: UserDefaults
    let panel: ClubPanel?
    let ticket: Ticket?

    private init(screen: Screen, defaults: UserDefaults) {
      self.screen = screen
      self.defaults = defaults
      var record = Records()
      switch screen {
      case .programme:
        panel = nil
        ticket = nil
      case .passMap:
        panel = nil
        ticket = .stage(1)
        record.cleared = [0]
        record.flawless = true
      case .dailyVictory:
        panel = nil
        ticket = .daily()
      case .fixtures:
        panel = .stages
        ticket = nil
        record.cleared = Set(0..<8)
      case .records:
        panel = .honours
        ticket = nil
        record.cleared = Set(0..<8)
        record.dates = [Ticket.daily().date!]
        record.flawless = true
      }
      defaults.set(try? JSONEncoder().encode(record), forKey: recordKey)
      UIView.setAnimationsEnabled(false)
    }
  }
#endif

enum ClubPanel: Int, Identifiable {
  case stages, honours, kit
  var id: Int { rawValue }
}
struct Clubhouse: View {
  @AppStorage(recordKey) private var stored = Data()
  @State var panel: ClubPanel?
  @State var ticket: Ticket?
  @State private var pendingStage: Int?
  @State private var chapter = 0
  @AppStorage("sound.enabled") private var sound = true
  @AppStorage("haptics.enabled") private var haptics = true
  var record: Records { (try? JSONDecoder().decode(Records.self, from: stored)) ?? Records() }
  var accent: Color { edition.colours[record.palette] }
  func update(_ change: (inout Records) -> Void) {
    var value = record
    change(&value)
    if let data = try? JSONEncoder().encode(value) { stored = data }
  }
  var next: Int { (0..<stageCount).first { !record.cleared.contains($0) } ?? 0 }
  func stage(_ i: Int) {
    ticket = .stage(i)
  }
  var body: some View {
    #if FINALTHIRD
      let homeScheme = ColorScheme.light
    #else
      let homeScheme = ColorScheme.dark
    #endif
    return home.tint(accent).preferredColorScheme(homeScheme)
      .sheet(
        item: $panel,
        onDismiss: {
          if let index = pendingStage {
            pendingStage = nil
            stage(index)
          }
        }
      ) { selection in
        NavigationStack {
          switch selection {
          case .stages:
            page {
              Text(shelfNames[0]).font(.largeTitle.bold())
              Text(edition.rules).font(.subheadline)
              Picker("Chapter", selection: $chapter) {
                ForEach(0..<8) { index in Text("Chapter " + String(index + 1)).tag(index) }
              }.pickerStyle(.menu)
              LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5)) {
                ForEach(chapter * 15..<(chapter + 1) * 15, id: \.self) { i in
                  Button {
                    pendingStage = i
                    panel = nil
                  } label: {
                    Text(String(format: "%02d", i + 1)).frame(maxWidth: .infinity, minHeight: 44)
                      .background(.white.opacity(0.08), in: Capsule())
                  }
                  .disabled(i > next && !record.cleared.contains(i))
                }
              }

            }
          case .honours: honours
          case .kit: kit
          }
        }
        .safeAreaInset(edge: .bottom) {
          Button("Done") { panel = nil }.buttonStyle(.borderedProminent).padding(8)
        }.tint(accent).preferredColorScheme(.dark)
      }
      .fullScreenCover(item: $ticket) { t in
        RoundView(
          ticket: t, board: edition.board(t.seed, t.tier), accent: accent,
          skin: edition.emblems[record.skin], sound: sound, haptics: haptics
        ) { clean in
          update { r in
            if let date = t.date { r.dates.insert(date) } else { r.cleared.insert(t.level) }
            r.flawless = r.flawless || clean
          }
        }
      }
  }
  var dailyLabel: String {
    record.dates.contains(Ticket.daily().date!) ? "Daily challenge · completed" : "Daily challenge"
  }
  func openStages() {
    chapter = next / 15
    panel = .stages
  }
  var honours: some View {
    page {
      Text(shelfNames[1]).font(.largeTitle.bold())
      let titles = achievementNames
      let detail = [
        "Finish a round.", "Win without a retry, replay or undo.", "Complete a daily challenge.",
        "Clear eight campaign stages.",
      ]
      awards(titles: titles, detail: detail)
      Text(record.dates.count == 1 ? "1 daily victory" : "\(record.dates.count) daily victories")
        .font(.headline)
    }
  }
  var kit: some View {
    page {
      Text(shelfNames[2]).font(.largeTitle.bold())
      Toggle("Game sounds", isOn: $sound)
      Toggle("Haptic feedback", isOn: $haptics)
      Text("Colourway").font(.title2.bold())
      ForEach(0..<3) { i in
        Button {
          update { $0.palette = i }
        } label: {
          HStack {
            Circle().fill(edition.colours[i]).frame(width: 20, height: 20)
            Text(["Original", "Edition II", "Edition III"][i])
            Spacer()
            if record.palette == i { Image(systemName: "checkmark") }
          }.wideRow()
        }
      }
      Text("Player skins").font(.title2.bold())
      ForEach(0..<3) { i in
        let unlocked = i == 0 || (i == 1 ? record.badges[0] : record.badges[2])
        Button {
          update { $0.skin = i }
        } label: {
          HStack {
            Image(systemName: edition.emblems[i])
            VStack(alignment: .leading) {
              Text(edition.skins[i])
              if !unlocked {
                Text(i == 1 ? "Win a round" : "Win a daily challenge").font(.caption)
              }
            }
            Spacer()
            Image(
              systemName: unlocked
                ? (record.skin == i ? "checkmark.circle.fill" : "circle") : "lock")
          }.wideRow()
        }.disabled(!unlocked)
      }
    }
  }
  func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16, content: content).frame(maxWidth: 620).padding(22)
        .frame(maxWidth: .infinity)
    }.background(shelfGround.ignoresSafeArea())
  }

}
#if DEBUG && targetEnvironment(simulator)
  extension Clubhouse {
    fileprivate init(capture: ScreenshotLaunch) {
      self.init()
      _panel = State(initialValue: capture.panel)
      _ticket = State(initialValue: capture.ticket)
    }
  }
#endif

extension View {
  func primaryAction(_ c: Color) -> some View {
    self.font(.headline).padding(16).frame(maxWidth: .infinity).foregroundStyle(ink).background(
      c, in: RoundedRectangle(cornerRadius: 14))
  }
  func wideRow() -> some View {
    self.padding(15).frame(maxWidth: .infinity, alignment: .leading).background(
      .white.opacity(0.075), in: RoundedRectangle(cornerRadius: 14))
  }
}
struct RoundView: View {
  let ticket: Ticket, board: Board, accent: Color, skin: String, sound: Bool, haptics: Bool,
    finish: (Bool) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var moves: [Int] = []
  @State private var turns: [Int] = []
  @State private var clean = true
  @State private var won = false
  #if RALLYECHO
    @State private var watching = true
  #else
    @State private var watching = false
  #endif
  @State private var flash: Int?
  @State private var playback = 0
  @State private var beat = 0
  @State private var message = ""
  @Environment(\.scenePhase) private var phase
  @State private var motionStart: Date?
  @State private var origin = 0
  @State private var landing = 0
  @State private var relay: Int?
  #if DEBUG && targetEnvironment(simulator)
    @State private var seededScreenshot = false

    private func seedScreenshot() {
      guard !seededScreenshot, let capture = ScreenshotLaunch.current,
        capture.ticket?.id == ticket.id
      else { return }
      seededScreenshot = true
      switch capture.screen {
      case .passMap:
        [1, 0].forEach(play)
      case .dailyVictory:
        for tile in board.solution where mode != 1 || tile != board.combination.pivot {
          play(tile)
        }
      default:
        break
      }
    }
  #endif
  private func cue(_ event: Cue, _ pitch: Int = 0) {
    #if DEBUG && targetEnvironment(simulator)
      guard ScreenshotLaunch.current == nil else { return }
    #endif
    GameFeedback.shared.fire(event, sound: sound, haptics: haptics, pitch: pitch)
  }
  private func animateMove(from: Int, to: Int) {
    relay = nil
    #if DEBUG && targetEnvironment(simulator)
      guard ScreenshotLaunch.current == nil else { return }
    #endif
    origin = max(0, from)
    landing = to
    motionStart = Date()
  }
  func visited(_ i: Int) -> Bool { moves.contains(i) || i == board.start }
  var position: Int { moves.last ?? board.start }
  var options: [Int] {
    #if MOONBURROW
      board.gardenChoices(moves, mode: mode)
    #elseif FINALTHIRD
      Array(board.pitchPasses(moves, mode: mode).keys)
    #else
      Array(0..<6)
    #endif
  }
  var count: Int {
    #if RALLYECHO
      6
    #else
      board.size * board.size
    #endif
  }
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HStack {
          Text(ticket.label.uppercased()).font(.caption.bold()).tracking(2).foregroundStyle(accent)
          Spacer()
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark.circle.fill").font(.title).frame(width: 44, height: 44)
          }.accessibilityLabel("Close round")
        }
        roundHeading
        arena
        #if RALLYECHO
          if !moves.isEmpty {
            HStack {
              ForEach(Array(moves.enumerated()), id: \.offset) { pair in
                Text(["A1", "A2", "A3", "B1", "B2", "B3"][pair.element]).font(
                  .caption.monospaced().bold()
                ).padding(4).background(.purple.opacity(0.35), in: Capsule())
              }
            }
          }
        #endif

        if won {
          Label("Round complete", systemImage: "rosette").font(.title2.bold()).foregroundStyle(
            accent)
          if ticket.date != nil {
            Text("Daily victory recorded · " + edition.skins[2] + " unlocked.")
          } else if ticket.level == 0 {
            Text(edition.skins[1] + " unlocked.")
          } else if ticket.level < stageCount - 1 {
            Text(String(format: "Stage %02d is open.", ticket.level + 2))
          } else {
            Text("Campaign complete. A new daily challenge arrives tomorrow.")
          }
          Button(returnLabel) { dismiss() }.primaryAction(accent).accessibilityIdentifier(
            "returnHome")
        } else {
          Text(status).font(.headline).accessibilityIdentifier("status")
          #if RALLYECHO
            Button("Replay feed") {
              clean = false
              moves = []
              turns = []
              message = ""
              playback += 1
            }.disabled(watching).wideRow()
          #else
            Button {
              clean = false
              let old = position
              moves.removeLast(turns.popLast() ?? 1)
              animateMove(from: old, to: position)
              cue(.rewind)
              message = ""
            } label: {
              Label("Undo move", systemImage: "arrow.uturn.backward").wideRow()
            }.disabled(moves.isEmpty)
          #endif
        }
      }.padding(20).frame(maxWidth: 570).frame(maxWidth: .infinity)
    }.background(roundGround.ignoresSafeArea()).tint(accent).preferredColorScheme(.dark)
      #if DEBUG && targetEnvironment(simulator)
        .onAppear(perform: seedScreenshot)
      #endif
      #if RALLYECHO
        .task(id: playback) {
          guard !won else { return }
          watching = true
          flash = nil
          beat = 0
          do {
            try await Task.sleep(for: .milliseconds(550))
            for (index, zone) in board.solution.enumerated() {
              beat = index + 1
              animateMove(from: index == 0 ? zone : board.solution[index - 1], to: zone)
              cue(.feed, zone)
              flash = zone
              try await Task.sleep(for: .milliseconds(850))
              flash = nil
              try await Task.sleep(for: .milliseconds(300))
            }
            message = ""
            watching = false
          } catch {}
        }
        .onChange(of: phase) { _, p in if p == .active && watching { playback += 1 } }
      #endif
  }
  var arena: some View {
    LazyVGrid(
      columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: board.size),
      spacing: 5
    ) {
      ForEach(0..<count, id: \.self) { i in tile(i) }
    }.background {
      #if FINALTHIRD
        Canvas { ctx, size in
          let step = (size.width + 5) / CGFloat(board.size)
          let half = (step - 5) / 2
          var line = Path()
          for (index, shirt) in ([board.start] + moves).enumerated() {
            let pt = CGPoint(
              x: CGFloat(shirt % board.size) * step + half,
              y: CGFloat(shirt / board.size) * step + half)
            if index == 0 { line.move(to: pt) } else { line.addLine(to: pt) }
          }
          ctx.stroke(
            line, with: .color(accent.opacity(0.85)),
            style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [5, 4]))
        }.accessibilityHidden(true)
      #endif
    }.overlay {
      if let motionStart {
        MoveEffect(
          source: origin, target: landing, columns: board.size, pivot: relay,
          start: motionStart, accent: accent, skin: skin, win: won)
      }
    }.task(id: motionStart) {
      guard motionStart != nil else { return }
      do {
        try await Task.sleep(for: .milliseconds(1450))
        motionStart = nil
      } catch {}
    }.padding(10).background { PlayingSurface() }.clipShape(RoundedRectangle(cornerRadius: 16))
  }
  var roundGround: Color {
    #if MOONBURROW
      Color(red: 0.045, green: 0.13, blue: 0.17)
    #elseif FINALTHIRD
      Color(red: 0.075, green: 0.18, blue: 0.12)
    #else
      Color(red: 0.065, green: 0.045, blue: 0.17)
    #endif
  }
  @ViewBuilder var roundHeading: some View {
    #if MOONBURROW
      HStack {
        Image(systemName: "moon.stars.fill").font(.largeTitle).foregroundStyle(.yellow)
        VStack(alignment: .leading) {
          Text(won ? "Victory" : "The moon gate").font(.system(.largeTitle, design: .serif))
          Text("Hops  " + String(moves.count) + "    ·    Par  " + String(board.solution.count))
            .foregroundStyle(accent)
        }
      }
    #elseif FINALTHIRD
      HStack(alignment: .bottom) {
        VStack(alignment: .leading) {
          Text("TOUCHLINE  /  LIVE").font(.caption.monospaced().bold())
          Text(won ? "Victory" : "PASS MAP").font(.system(size: 40, weight: .black)).italic()
        }
        Spacer()
        Text(String(format: "%02d", moves.count)).font(
          .system(size: 54, weight: .heavy, design: .monospaced))
        Text("PASS").font(.caption)
      }
      Divider()
    #else
      Text(won ? "Victory" : watching ? "Listen in" : "Return the echo").font(
        .system(size: 38, weight: .heavy, design: .rounded))
      HStack(spacing: 5) {
        ForEach(0..<board.solution.count, id: \.self) { n in
          Capsule().fill(n < (watching ? beat : moves.count) ? accent : Color.white.opacity(0.15))
            .frame(height: 10)
        }
      }
    #endif
    Text(modeRules).font(.subheadline).foregroundStyle(.secondary)
  }
  var mode: Int { (ticket.date == nil ? ticket.level : ticket.seed) % 3 }
  var modeRules: String {
    #if MOONBURROW
      [
        "Slide to the moon gate. Each hop ends at a hedge or the garden edge.",
        "Firefly hunt · Land on both fireflies to light the moon gate. Collected: "
          + String(board.lanterns.filter(moves.contains).count) + "/2.",
        "Mist trail · Each stone supports one landing. You can glide across spent stones.",
      ][mode]
    #elseif FINALTHIRD
      [
        "Use every shirt once, then find the flagged striker.",
        "One-two · Find the marked passer (S). Tap the bolt from there to play through the pivot (P) in one touch. Involve every shirt before the flag.",
        "High press · The red cross marks a covered shirt. The marker shifts after each pass. Find a safe route through the entire team.",
      ][mode]
    #else
      [
        "Direct return · Repeat the shots in order.",
        "Mirror return · Reflect each shot left to right. The middle column stays in place.",
        "Rewind return · Play the last shot first, then work backwards.",
      ][mode]
    #endif
  }
  func marker(_ i: Int) -> String? {
    #if MOONBURROW
      if mode == 1 && board.lanterns.contains(i) && !moves.contains(i) { return "✧" }
      if mode == 2 && visited(i) && i != position { return "×" }
    #elseif FINALTHIRD
      if mode == 1 && !moves.contains(board.combination.pivot) {
        if i == board.combination.sender { return "S" }
        if i == board.combination.pivot { return "P" }
        if i == board.combination.runner { return "ϟ" }
      }
      if mode == 2 && i == board.pressing(moves) { return "×" }
    #endif
    return nil
  }
  var isGarden: Bool {
    #if MOONBURROW
      true
    #else
      false
    #endif
  }
  var status: String {
    if !message.isEmpty { return message }
    #if RALLYECHO
      return watching
        ? (beat == 0 ? "Watch the feed…" : "Shot \(beat) of \(board.solution.count)")
        : "Your return · shot \(moves.count+1)"
    #else
      return options.isEmpty
        ? (isGarden ? "Trail exhausted. Undo a hop." : "Passing lane closed. Undo a move.")
        : "Choose a highlighted " + (isGarden ? "landing stone." : "shirt.")
    #endif
  }
  func tile(_ i: Int) -> some View {
    let active = options.contains(i)
    let lit = flash == i
    return Button {
      play(i)
    } label: {
      gamePiece(i, active: active, lit: lit).aspectRatio(1, contentMode: .fit).overlay(
        alignment: .topTrailing
      ) {
        if let mark = marker(i) {
          Text(mark).font(.caption.bold()).padding(4).foregroundStyle(.black).background(
            mark == "×" ? Color.orange : Color.yellow, in: Circle())
        }
      }
    }.buttonStyle(.plain).accessibilityLabel(
      "Row \(i/board.size+1), column \(i%board.size+1)" + (i == board.end ? ", goal" : "")
    )
    .accessibilityIdentifier("tile-\(i)").disabled(won || watching || !active)
  }
  func play(_ i: Int) {
    guard !won && !watching && options.contains(i) else { return }
    #if RALLYECHO
      if i != board.echoAnswer(mode)[moves.count] {
        clean = false
        watching = true
        moves = []
        turns = []
        cue(.miss)
        message = "Missed return. Watch the feed again."
        playback += 1
        return
      }
    #endif
    message = ""
    animateMove(from: position < 0 ? i : position, to: i)
    #if FINALTHIRD
      let pass = board.pitchPasses(moves, mode: mode)[i]!
      if pass.count == 2 { relay = pass.first }
      moves.append(contentsOf: pass)
      turns.append(pass.count)
    #else
      moves.append(i)
      turns.append(1)
    #endif
    #if RALLYECHO
      let complete = moves.count == board.solution.count
    #else
      let complete = i == board.end
    #endif
    #if MOONBURROW
      let pickup = mode == 1 && board.lanterns.contains(i) && !moves.dropLast().contains(i)
      cue(pickup ? .accent : mode == 2 ? .crack : .move, moves.count % 3)
    #elseif FINALTHIRD
      cue(
        pass.count == 2
          ? .accent : mode == 2 && board.pressing(Array(moves.dropLast())) != nil ? .crack : .move,
        moves.count % 3)
    #else
      cue(mode == 0 ? .move : mode == 1 ? .accent : .crack, i)
    #endif
    if complete {
      cue(.win)
      won = true
      finish(clean)
    }
  }
}

private struct PlayingSurface: View {
  var body: some View {
    Canvas { context, size in
      let bounds = CGRect(origin: .zero, size: size)
      #if MOONBURROW
        context.fill(
          Path(bounds),
          with: .linearGradient(
            Gradient(colors: [
              Color(red: 0.12, green: 0.26, blue: 0.30), Color(red: 0.08, green: 0.16, blue: 0.22),
            ]),
            startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
        for i in 1...120 {
          let x = CGFloat(i * 71 % 127) / 127 * size.width
          let y = CGFloat(i * 37 % 131) / 131 * size.height
          context.fill(
            Path(ellipseIn: CGRect(x: x, y: y, width: i.isMultiple(of: 5) ? 2 : 1, height: 2)),
            with: .color(.white.opacity(0.24)))
        }
      #elseif FINALTHIRD
        context.fill(Path(bounds), with: .color(Color(red: 0.08, green: 0.25, blue: 0.18)))
        for i in stride(from: 0, to: 8, by: 2) {
          context.fill(
            Path(
              CGRect(
                x: 0, y: size.height * CGFloat(i) / 8, width: size.width, height: size.height / 8)),
            with: .color(.white.opacity(0.045)))
        }
        let markings = GraphicsContext.Shading.color(.white.opacity(0.32))
        context.stroke(Path(bounds.insetBy(dx: 6, dy: 6)), with: markings, lineWidth: 1.4)
        let radius = size.width / 7
        context.stroke(
          Path(
            ellipseIn: CGRect(
              x: size.width / 2 - radius, y: size.height / 2 - radius, width: radius * 2,
              height: radius * 2)), with: markings, lineWidth: 1.4)
        var line = Path()
        line.move(to: CGPoint(x: 6, y: size.height / 2))
        line.addLine(to: CGPoint(x: size.width - 6, y: size.height / 2))
        context.stroke(line, with: markings, lineWidth: 1.4)
      #else
        context.fill(Path(bounds), with: .color(Color(red: 0.19, green: 0.16, blue: 0.33)))
        context.stroke(
          Path(bounds.insetBy(dx: 6, dy: 6)), with: .color(.white.opacity(0.65)), lineWidth: 2)
        var net = Path()
        net.move(to: CGPoint(x: 0, y: size.height / 2))
        net.addLine(to: CGPoint(x: size.width, y: size.height / 2))
        context.stroke(
          net, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 2, dash: [4, 2]))
      #endif
    }.accessibilityHidden(true)
  }
}
