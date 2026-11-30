// Tests of Rosters during a game: fixing a team's starting batting order after some of the
// game has been scored. Everything recorded follows the batting spots.

import Foundation
import Testing
import Model
import SampleData
import Storage
@testable import Scoring

@MainActor
@Suite("Fixing the starting lineup during a game")
struct StartingLineupEditTests {

    /// The sample game scored up to its second ball in play, so the visitors' first hitters have batted.
    func sessionAfterTwoPlays(_ count: Int = 2) async throws -> GameSession {
        let storage = InMemoryStorage()
        let empty = Game(id: SampleGame.game.id, setup: SampleGame.game.setup)
        try await storage.saveGame(empty)
        let session = GameSession(game: empty, storage: storage)
        var plays = 0
        for event in SampleGame.game.events where !event.isAutomaticOut {
            if case .ballInPlay = event.kind { plays += 1 }
            if plays == count { break }
            await session.record(event)
        }
        return session
    }

    @Test("Swapping the first two hitters swaps everything they did, and the situation stays the same")
    func swapFirstTwo() async throws {
        let session = try await sessionAfterTwoPlays()
        var team = session.setup.away
        let first = team.battingOrder[0], second = team.battingOrder[1]
        let before = session.situation
        let firstLine = session.boxScore.away.batting.first { $0.player == first }
        team.battingOrder.swapAt(0, 1)

        #expect(await session.editStartingLineup(team, on: .away))

        #expect(session.setup.away.battingOrder.prefix(2) == [second, first])
        #expect(session.situation.outs == before.outs)
        #expect(session.situation.score == before.score)
        // The first spot's line now belongs to the player listed first.
        let secondLine = session.boxScore.away.batting.first { $0.player == second }
        #expect(secondLine?.stats == firstLine?.stats)
        #expect(!session.log.entries.contains { $0.needsReview })
    }

    /// The home team's starting lineup with a new player, added on the Rosters page, at pitcher.
    func withNewPitcher(_ session: GameSession) -> (team: GameTeam, starter: PlayerID, newcomer: Player) {
        var team = session.setup.home
        let starter = team.startingPitcher!
        let newcomer = Player(name: "Blaize", number: "0")
        team.roster.append(newcomer)
        team.defense = team.defense.map { $0.position == .pitcher ? FielderAssignment(position: .pitcher, player: newcomer.id) : $0 }
        return (team, starter, newcomer)
    }

    @Test("A new pitcher put in on the Rosters page after the starter has thrown can come in now")
    func newPitcherComesInNow() async throws {
        let session = try await sessionAfterTwoPlays()
        let (team, starter, newcomer) = withNewPitcher(session)
        let swap = session.startingPitcherSwap(in: team, on: .home)
        #expect(swap?.starter == starter && swap?.replacement == newcomer.id)
        let thrown = session.situation.tally(for: starter)?.pitches ?? 0

        #expect(await session.editStartingLineup(team, on: .home, pitcherTakesOverNow: true))

        // The starter keeps his start and his pitches; the new pitcher is pitching now.
        #expect(session.setup.home.startingPitcher == starter)
        #expect(session.setup.home.player(newcomer.id) != nil)
        #expect(session.situation.home.pitcher == newcomer.id)
        #expect(session.situation.tally(for: starter)?.pitches == thrown)
        #expect(session.situation.tally(for: newcomer.id)?.pitches ?? 0 == 0)
        #expect(!session.log.entries.contains { $0.needsReview })
    }

    @Test("A new pitcher put in on the Rosters page can instead have pitched from the start")
    func newPitcherFromTheStart() async throws {
        let session = try await sessionAfterTwoPlays()
        let (team, starter, newcomer) = withNewPitcher(session)

        #expect(await session.editStartingLineup(team, on: .home))

        #expect(session.setup.home.startingPitcher == newcomer.id)
        #expect(session.situation.tally(for: starter) == nil)
        #expect((session.situation.tally(for: newcomer.id)?.pitches ?? 0) > 0)
    }

    @Test("No question about the pitcher when the starter is unchanged")
    func noSwapWithoutAChange() async throws {
        let session = try await sessionAfterTwoPlays()
        #expect(session.startingPitcherSwap(in: session.setup.home, on: .home) == nil)
    }

    @Test("Adding a hitter after the order has come around is refused")
    func noLengthChangeAfterTheOrderTurns() async throws {
        let session = try await sessionAfterTwoPlays(30)
        var team = session.setup.away
        team.battingOrder = Array(team.battingOrder.prefix(2))
        #expect(!(await session.editStartingLineup(team, on: .away)))
        #expect(session.saveProblem != nil)
    }
}
