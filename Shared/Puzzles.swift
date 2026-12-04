import Foundation

struct Dice {
  var state: UInt64
  init(_ seed: Int) { state = UInt64(truncatingIfNeeded: seed) &+ 97 }
  mutating func next(_ limit: Int) -> Int {
    state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Int((state >> 32) % UInt64(limit))
  }
}
struct Board {
  let size: Int, start: Int, end: Int
  let open: Set<Int>
  let solution: [Int]

  static func adjacent(_ p: Int, _ n: Int) -> [Int] {
    [
      p % n > 0 ? p - 1 : -1, p % n < n - 1 ? p + 1 : -1, p >= n ? p - n : -1,
      p < n * (n - 1) ? p + n : -1,
    ].filter { $0 >= 0 }
  }
  func stops(_ p: Int) -> [Int] {
    Self.adjacent(p, size).filter(open.contains).map { first in
      let delta = first - p
      var q = first
      while Self.adjacent(q, size).contains(q + delta) && open.contains(q + delta) { q += delta }
      return q
    }
  }
  static func garden(_ day: Int, _ tier: Int) -> Board {
    var rng = Dice(day)
    for _ in 0..<120 {
      let n = tier >= 4 ? 6 : 5
      let start = rng.next(n * n)
      var cells = Set(0..<n * n)
      for _ in 0..<(6 + tier) { cells.remove(rng.next(n * n)) }
      cells.insert(start)
      let board = Board(size: n, start: start, end: start, open: cells, solution: [])
      var paths = [[Int]()]
      var points = [start]
      var seen: Set<Int> = [start]
      var i = 0
      while i < points.count {
        for q in board.stops(points[i]) where seen.insert(q).inserted {
          let path = paths[i] + [q]
          if path.count == 3 + tier {
            return Board(size: n, start: start, end: q, open: cells, solution: path)
          }
          paths.append(path)
          points.append(q)
        }
        i += 1
      }
    }
    return Board(
      size: 5, start: 0, end: 16, open: [0, 1, 2, 7, 12, 11, 16], solution: [2, 12, 11, 16])
  }
  static func pitch(_ seed: Int, _ tier: Int) -> Board {
    var rng = Dice(seed)
    let size = tier >= 4 ? 5 : 4
    let length = 6 + tier * 2
    func extend(_ path: [Int]) -> [Int]? {
      if path.count == length { return path }
      var options = adjacent(path.last!, size).filter { !path.contains($0) }
      while !options.isEmpty {
        let cell = options.remove(at: rng.next(options.count))
        if let result = extend(path + [cell]) { return result }
      }
      return nil
    }
    let path = extend([rng.next(size * size)])!
    return Board(
      size: size, start: path[0], end: path.last!, open: Set(path),
      solution: Array(path.dropFirst()))
  }
  static func rally(_ seed: Int, _ tier: Int) -> Board {
    var rng = Dice(seed)
    let path = (0..<(3 + tier)).map { _ in rng.next(6) }
    return Board(size: 3, start: -1, end: -1, open: Set(0..<6), solution: path)
  }
}

extension Board {
  var lanterns: [Int] { Array(solution.dropLast().prefix(2)) }
  func gardenChoices(_ moves: [Int], mode: Int) -> [Int] {
    let p = moves.last ?? start
    return stops(p).filter { target in
      if mode == 1 && target == end { return lanterns.allSatisfy(moves.contains) }
      if mode == 2 { return target != start && !moves.contains(target) }
      return true
    }
  }

  // The marked receiver plays first time to the runner; both shirts count.
  var combination: (sender: Int, pivot: Int, runner: Int) {
    let path = [start] + solution
    let i = path.count / 2
    return (path[i - 1], path[i], path[i + 1])
  }
  func pressing(_ moves: [Int]) -> Int? {
    let p = moves.last ?? start
    let candidates = Self.adjacent(p, size).filter {
      open.contains($0) && $0 != end && $0 != start && !moves.contains($0)
    }
    guard candidates.count > 1 else { return nil }
    let safe = moves.count < solution.count ? solution[moves.count] : end
    return candidates.first { $0 != safe }
  }
  func pitchPasses(_ moves: [Int], mode: Int) -> [Int: [Int]] {
    let p = moves.last ?? start
    var passes = [Int: [Int]]()
    for q in Self.adjacent(p, size) where open.contains(q) && q != start && !moves.contains(q) {
      if q == end && moves.count != open.count - 2 { continue }
      if mode == 1 && q == combination.pivot { continue }
      if mode == 2 && q == pressing(moves) { continue }
      passes[q] = [q]
    }
    let c = combination
    if mode == 1 && p == c.sender && !moves.contains(c.pivot) && !moves.contains(c.runner)
      && (c.runner != end || moves.count == open.count - 3)
    {
      passes[c.runner] = [c.pivot, c.runner]
    }
    return passes
  }
  func echoAnswer(_ mode: Int) -> [Int] {
    if mode == 1 { return solution.map { ($0 / 3) * 3 + 2 - ($0 % 3) } }
    if mode == 2 { return Array(solution.reversed()) }
    return solution
  }
}
