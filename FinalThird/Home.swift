import SwiftUI

extension Clubhouse {
  var shelfNames: [String] { ["Fixture list", "Club records", "Dressing room"] }
  var achievementNames: [String] {
    ["Debut win", "Perfect passing", "Match of the day", "First-team regular"]
  }
  var home: some View {
    let paper = Color(red: 0.94, green: 0.92, blue: 0.83)
    let printInk = Color(red: 0.07, green: 0.13, blue: 0.10)
    return ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          Text("MATCHDAY PROGRAMME")
          Spacer()
          Text(String(format: "NO. %03d", next + 1))
        }.font(.caption.monospaced().bold())
        Rectangle().frame(height: 5)
        Text("BENAL\nCLICIRD").font(.system(size: 66, weight: .black)).italic().tracking(-5)
          .lineSpacing(-21).fixedSize(horizontal: false, vertical: true)
        HStack(alignment: .bottom, spacing: 16) {
          ShirtPrint().frame(width: 125, height: 136)
          VStack(alignment: .leading, spacing: 7) {
            Text("FIXTURE").font(.caption.monospaced().bold())
            Text(String(format: "%03d", next + 1)).font(
              .system(size: 54, weight: .black, design: .monospaced))
            Text("\(record.cleared.count) / 120 played").font(.caption.monospaced())
          }
          Spacer()
        }
        Button {
          stage(next)
        } label: {
          HStack {
            Text(String(format: "KICK OFF   %02d", next + 1))
            Spacer()
            Image(systemName: "arrow.up.right")
          }.font(.title3.bold()).padding(16).foregroundStyle(paper).background(printInk)
        }.accessibilityIdentifier("play")
        Group {
          Button {
            ticket = .daily()
          } label: {
            lineItem("01", dailyLabel)
          }.accessibilityIdentifier("daily")
          Button {
            openStages()
          } label: {
            lineItem("02", "Fixture list")
          }
          Button {
            panel = .honours
          } label: {
            lineItem("03", "Club records")
          }.accessibilityIdentifier("honours")
          Button {
            panel = .kit
          } label: {
            lineItem("04", "Dressing room")
          }.accessibilityIdentifier("kit")
        }.buttonStyle(.plain)
      }.padding(22).frame(maxWidth: 650).frame(maxWidth: .infinity)
    }.background(paper.ignoresSafeArea()).foregroundStyle(printInk).environment(
      \.colorScheme, .light)
  }
  private func lineItem(_ n: String, _ name: String) -> some View {
    VStack(spacing: 9) {
      Rectangle().frame(height: 1)
      HStack {
        Text(n).font(.caption.monospaced())
        Text(name).font(.headline)
        Spacer()
        Image(systemName: "arrow.right")
      }
    }
  }
}
private struct ShirtPrint: View {
  var body: some View {
    Canvas { ctx, size in
      let w = size.width
      let h = size.height
      var p = Path()
      let points: [CGPoint] = [
        .init(x: 0.31, y: 0.09), .init(x: 0.41, y: 0.04), .init(x: 0.50, y: 0.11),
        .init(x: 0.60, y: 0.04), .init(x: 0.72, y: 0.09), .init(x: 0.99, y: 0.30),
        .init(x: 0.83, y: 0.49), .init(x: 0.72, y: 0.42), .init(x: 0.75, y: 0.94),
        .init(x: 0.25, y: 0.94), .init(x: 0.28, y: 0.42), .init(x: 0.17, y: 0.49),
        .init(x: 0.01, y: 0.30),
      ]
      for (i, v) in points.enumerated() {
        let q = CGPoint(x: v.x * w, y: v.y * h)
        if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
      }
      p.closeSubpath()
      ctx.clip(to: p)
      ctx.fill(p, with: .color(Color(red: 0.1, green: 0.36, blue: 0.20)))
      for i in 0..<7 {
        ctx.fill(
          Path(CGRect(x: CGFloat(i) * w / 6, y: 0, width: w / 13, height: h)),
          with: .color(.mint.opacity(0.42)))
      }
      ctx.draw(
        Text("XI").font(.system(size: 38, weight: .black)).foregroundStyle(.white),
        at: CGPoint(x: w / 2, y: h * 0.56))
    }
  }
}

extension RoundView {
  var returnLabel: String { "Back to fixtures" }
  func gamePiece(_ i: Int, active: Bool, lit: Bool) -> some View {
    ZStack {
      Color.clear
      if board.open.contains(i) {
        Circle().fill(
          i == position ? .white : active ? accent : Color(red: 0.14, green: 0.29, blue: 0.17)
        ).padding(6)
        if i == position {
          Image(systemName: skin).font(.title2).foregroundStyle(.black)
        } else if i == board.end {
          Image(systemName: "flag.checkered").foregroundStyle(active ? .black : .white)
        } else {
          Text(visited(i) ? "✓" : String(format: "%02d", i + 1)).font(
            .headline.monospaced()
          ).foregroundStyle(active ? .black : .white)
        }
      }
    }.contentShape(Rectangle())
  }
}

extension Clubhouse {
  var shelfGround: Color { Color(red: 0.08, green: 0.16, blue: 0.13) }
  func awards(titles: [String], detail: [String]) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      ForEach(titles.indices, id: \.self) { i in
        Divider()
        HStack {
          Text(String(format: "%02d", i + 1)).font(.title.monospacedDigit().bold())
          VStack(alignment: .leading) {
            Text(titles[i].uppercased()).font(.headline)
            Text(detail[i]).font(.caption)
          }
          Spacer()
          Text(record.badges[i] ? "W" : "—").monospaced().foregroundStyle(accent)
        }.padding(.vertical, 14)
      }
    }
  }
}
