import SwiftUI

struct Edition {
  let title: String, volume: String, campaign: String, rules: String, verb: String
  let emblems: [String], skins: [String], colours: [Color]
  let board: (Int, Int) -> Board
  static let current: Edition = {
    #if MOONBURROW
      Self(
        title: "Moonburrow", volume: "THE LUNAR GARDENS", campaign: "Garden trail",
        rules:
          "Choose a glowing landing stone. Your hare slides in a straight line until the next hedge or edge. Reach the crescent gate.",
        verb: "Hops", emblems: ["hare.fill", "leaf.fill", "sparkles"],
        skins: ["Ivory hare", "Clover sprite", "Stardust"],
        colours: [Color(red: 0.53, green: 0.83, blue: 0.77), .orange, .pink], board: Board.garden)
    #elseif FINALTHIRD
      Self(
        title: "Benal Clicird", volume: "THE TACTICS CLUB", campaign: "Fixture book",
        rules:
          "Pass to an adjacent unplayed shirt. Involve every teammate once, then finish at the flagged striker. Passes travel horizontally or vertically.",
        verb: "Passes", emblems: ["soccerball", "shield.fill", "bolt.fill"],
        skins: ["Match ball", "Club crest", "Lightning XI"],
        colours: [Color(red: 0.77, green: 0.92, blue: 0.48), .mint, .orange], board: Board.pitch)
    #else
      Self(
        title: "Rally Echo", volume: "THE CLAY COURT SERIES", campaign: "Tour calendar",
        rules:
          "Watch the numbered shots light up, then tap the court zones in the same order. Replay the feed whenever you need another look.",
        verb: "Returns", emblems: ["tennisball.fill", "sun.max.fill", "flame.fill"],
        skins: ["Tour felt", "Sunburst", "Fireball"],
        colours: [Color(red: 1, green: 0.73, blue: 0.51), .yellow, .mint], board: Board.rally)
    #endif
  }()
}
