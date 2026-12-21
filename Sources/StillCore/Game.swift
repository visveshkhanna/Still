public enum Theme: String, CaseIterable {
  case reel = "Story Reel"
  case chase = "Grand Theft Plush"
  case outage = "Production Is Down"
  case heist = "The Heist"
  case boxing = "Fight Club"
  case alien = "Alien Abduction"
  case bugs = "The Bug Hunt"
  case portals = "Portal Problems"
  case swarm = "Agent Swarm"
  case pizza = "The Last Pizza Slice"
  case drive = "Midnight Drive"

  public static let stories: [Theme] = [
    .alien, .outage, .heist, .boxing, .chase, .bugs, .portals, .swarm, .pizza, .drive,
  ]
  case brawl = "Plush Brawl"
  case showdown = "Showdown"

  public static func selection(_ stored: String?) -> String {
    guard let stored, stored != "Random" else { return "Random" }
    return Theme(rawValue: stored)?.rawValue ?? Theme.reel.rawValue
  }
}

public struct Game {
  public let order: [Int]
  public private(set) var progress = 0
  public init() { order = Array(0..<6).shuffled() }
  public mutating func visit(_ cell: Int) -> Bool {
    guard progress < order.count else { return true }
    progress = cell == order[progress] ? progress + 1 : 0
    return progress == order.count
  }
}
