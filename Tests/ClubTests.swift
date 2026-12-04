import XCTest

final class ClubTests: XCTestCase {
  func testCampaignRewardAndDaily() throws {
    let app = XCUIApplication()
    app.launchEnvironment["ARCADE_SILENT_QA"] = "1"
    app.launchEnvironment["QA_RECORD_SUITE"] = "arcade.qa." + UUID().uuidString
    app.launch()
    capture(app, "Clubhouse")
    app.buttons["play"].tap()
    #if MOONBURROW
      let route = [19, 15, 5]
    #elseif FINALTHIRD
      let route = [13, 9, 8, 4, 0]
    #else
      let route = [4, 0, 1]
      XCTAssertTrue(app.staticTexts["Your return · shot 1"].waitForExistence(timeout: 15))
    #endif
    XCTAssertTrue(app.buttons["tile-\(route[0])"].waitForExistence(timeout: 5))
    capture(app, "Campaign board")
    for square in route { app.buttons["tile-\(square)"].tap() }
    XCTAssertTrue(app.staticTexts["Victory"].exists)
    let screen = XCTAttachment(screenshot: app.screenshot())
    screen.name = "Completed first stage"
    screen.lifetime = .keepAlways
    add(screen)
    app.buttons["returnHome"].tap()
    app.buttons["kit"].tap()
    let skin = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", skinName)).firstMatch
    XCTAssertTrue(skin.isEnabled)
    skin.tap()
    app.terminate()
    app.launch()
    XCTAssertTrue(app.buttons["play"].label.contains("02"))
    for (index, stageSeed) in Campaign.seeds[1...2].enumerated() {
      app.buttons["play"].tap()
      #if MOONBURROW
        let b = Board.garden(stageSeed, 0)
      #elseif FINALTHIRD
        let b = Board.pitch(stageSeed, 0)
      #else
        let b = Board.rally(stageSeed, 0)
        XCTAssertTrue(app.staticTexts["Your return · shot 1"].waitForExistence(timeout: 15))
      #endif
      for move in inputs(b, mode: index + 1) { app.buttons["tile-\(move)"].tap() }
      XCTAssertTrue(app.staticTexts["Victory"].exists)
      app.buttons["returnHome"].tap()
    }
    app.buttons["daily"].tap()
    XCTAssertTrue(
      app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'DAILY'")).firstMatch.exists)
    let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: Date())
    let seed = c.year! * 10000 + c.month! * 100 + c.day!
    #if MOONBURROW
      let daily = Board.garden(seed, 2)
    #elseif FINALTHIRD
      let daily = Board.pitch(seed, 2)
    #else
      let daily = Board.rally(seed, 2)
      XCTAssertTrue(app.staticTexts["Your return · shot 1"].waitForExistence(timeout: 15))
    #endif
    for move in inputs(daily, mode: seed % 3) { app.buttons["tile-\(move)"].tap() }
    XCTAssertTrue(app.staticTexts["Victory"].exists)
    app.buttons["returnHome"].tap()
    XCTAssertTrue(app.buttons["daily"].label.contains("completed"))
    app.buttons["honours"].tap()
    XCTAssertTrue(app.staticTexts["1 daily victory"].exists)
  }
  private func inputs(_ board: Board, mode: Int) -> [Int] {
    #if FINALTHIRD
      return mode == 1 ? board.solution.filter { $0 != board.combination.pivot } : board.solution
    #elseif RALLYECHO
      return board.echoAnswer(mode)
    #else
      return board.solution
    #endif
  }
  private func capture(_ app: XCUIApplication, _ name: String) {
    let snapshot = XCTAttachment(screenshot: app.screenshot())
    snapshot.name = name
    snapshot.lifetime = .keepAlways
    add(snapshot)
  }
  private var skinName: String {
    #if MOONBURROW
      "Clover sprite"
    #elseif FINALTHIRD
      "Club crest"
    #else
      "Sunburst"
    #endif
  }
}
