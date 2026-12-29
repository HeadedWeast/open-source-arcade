/// How new pieces are chosen. Every game has these three.
enum DealStyle: String, CaseIterable, Codable {
    /// Any piece is as likely as any other.
    case random
    /// Mostly pieces that help.
    case helpful
    /// Helpful to begin with, and random by the time you match your best score.
    case startsEasy

    /// The most often a piece is chosen to help. The rest keep things varied.
    static let mostHelp = 0.85

    /// How likely a piece is to be chosen to help, from 0 to 1.
    /// - Parameter firstGoal: stands in for the best score until there's a higher one, so
    ///   that first games start easy too.
    func help(score: Int, best: Int, firstGoal: Int) -> Double {
        switch self {
        case .random: 0
        case .helpful: Self.mostHelp
        case .startsEasy: Self.mostHelp * max(0, 1 - Double(score) / Double(max(best, firstGoal)))
        }
    }
}
