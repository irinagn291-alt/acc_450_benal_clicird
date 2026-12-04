import SwiftUI

struct MoveEffect: View {
  let source: Int, target: Int, columns: Int
  var pivot: Int? = nil
  let start: Date, accent: Color, skin: String, win: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced

  var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60)) { tick in
      Canvas { ctx, size in
        let elapsed = max(0, tick.date.timeIntervalSince(start))
        let duration = pivot == nil ? 0.40 : 0.56
        let t = min(1, elapsed / duration)
        let cell = (size.width - CGFloat(columns - 1) * 5) / CGFloat(columns)
        func point(_ i: Int) -> CGPoint {
          CGPoint(
            x: cell / 2 + CGFloat(i % columns) * (cell + 5),
            y: cell / 2 + CGFloat(i / columns) * (cell + 5))
        }
        let b = point(target)
        func flight(_ progress: Double) -> CGPoint {
          let mid = pivot.map(point)
          let a = progress < 0.5 ? point(source) : mid ?? point(source)
          let b = progress < 0.5 ? mid ?? point(target) : point(target)
          let t = mid == nil ? progress : progress < 0.5 ? progress * 2 : (progress - 0.5) * 2
          let u = t * t * (3 - 2 * t)
          #if MOONBURROW
            let lift = sin(t * .pi) * cell * 0.48
          #elseif RALLYECHO
            let lift = abs(sin(t * .pi * 1.5)) * cell * 0.34 * (1 - t)
          #else
            let lift = sin(t * .pi) * cell * 0.14
          #endif
          return CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u - lift)
        }
        if !reduced && t < 1 {
          for j in 1...9 {
            let p = flight(max(0, t - Double(j) * 0.025))
            let r = CGFloat(10 - j) * 0.85
            ctx.fill(
              Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)),
              with: .color(accent.opacity(Double(10 - j) / 14)))
          }
          let p = flight(t)
          var glyph = ctx.resolve(Image(systemName: skin))
          glyph.shading = .color(.white)
          let side = cell * 0.4
          ctx.draw(
            glyph, in: CGRect(x: p.x - side / 2, y: p.y - side / 2, width: side, height: side))
        }
        let impact = max(0, elapsed - (reduced ? 0 : duration - 0.08))
        if impact < 0.55 {
          let r = cell * (0.17 + impact * 0.78)
          ctx.stroke(
            Path(ellipseIn: CGRect(x: b.x - r, y: b.y - r, width: 2 * r, height: 2 * r)),
            with: .color(accent.opacity(max(0, 0.86 - impact * 1.55))), lineWidth: 2)
        }
        if win && !reduced && elapsed > 0.35 {
          let u = min(1, (elapsed - 0.35) / 1.05)
          for i in 0..<42 {
            let angle = Double(i) * 2.39996
            let speed = cell * Double(2 + i % 5) * 0.65
            let x = b.x + cos(angle) * speed * u
            let y = b.y + sin(angle) * speed * u + cell * 1.3 * u * u
            ctx.fill(
              Path(
                roundedRect: CGRect(
                  x: x, y: y, width: 3 + CGFloat(i % 4), height: 4 + CGFloat(i % 6)),
                cornerRadius: 2),
              with: .color((i.isMultiple(of: 3) ? Color.white : accent).opacity(1 - u)))
          }
        }
      }
    }.allowsHitTesting(false).accessibilityHidden(true)
  }
}
