import XCTest
@testable import HearEveryVoice

final class LiveEnsembleTests: XCTestCase {
    @MainActor
    func testConductFromTwoContactsToReplay() async throws {
        let suite=try XCTUnwrap(UserDefaults(suiteName:"conduct-"+UUID().uuidString))
        let player=ListeningPlayer()
        let studio=Studio(player:player,settings:suite)
        studio.begin(.conduct)
        defer { studio.close() }
        studio.down(1,0.5)
        studio.down(0,0.5)
        XCTAssertTrue(studio.ready)
        let deadline=Date().addingTimeInterval(18)
        var last = 0
        while !studio.finished && Date()<deadline {
            try await Task.sleep(for:.milliseconds(25))
            guard studio.audio == .conduct else { continue }
            let index=min(studio.study.steps-1,Int(studio.beat))
            if index>last && studio.beat-Double(index)>0.26 {
                for lane in 0...1 {
                    studio.move(lane,0.5+Double(studio.study.lines[lane][index])*0.14)
                }
                last=index
            }
        }
        XCTAssertNil(player.error)
        XCTAssertTrue(studio.finished)
        XCTAssertEqual(studio.reports.count,2)
        XCTAssertTrue(studio.allCorrect)
        XCTAssertEqual(studio.history.hands["Left"]?.hits,4)
        XCTAssertEqual(studio.history.hands["Right"]?.hits,4)
        XCTAssertFalse(studio.engaged)
        studio.play(.mix)
        XCTAssertTrue(player.running)
        studio.retry()
        XCTAssertTrue(studio.practice)
        XCTAssertFalse(studio.finished)
        XCTAssertFalse(player.running)
        let restored=Studio(player:player,settings:suite)
        XCTAssertEqual(restored.history.outcomes["Conduct"]?.hits,1)
    }

    @MainActor
    func testAllOtherExercisesFromAudioToAnswers() async throws {
        let suite=try XCTUnwrap(UserDefaults(suiteName:"together-"+UUID().uuidString))
        let player=ListeningPlayer()
        let studio=Studio(player:player,settings:suite)
        defer { studio.close() }
        for kind in Drill.allCases where kind != .conduct {
            studio.begin(kind)
            studio.changeSize(3)
            let s=studio.study
            studio.play(.task)
            XCTAssertTrue(player.running)
            XCTAssertFalse(studio.canSubmit)
            let deadline=Date().addingTimeInterval(s.prompt.duration+7)
            while !studio.heard && Date()<deadline { try await Task.sleep(for:.milliseconds(100)) }
            XCTAssertTrue(studio.heard,kind.rawValue)
            for i in s.targets {
                if kind == .draw {
                    for j in 0..<s.steps {
                        studio.draw(i,x:Double(j)/Double(s.steps-1),y:0.5+Double(s.lines[i][j])*0.15,first:j==0)
                    }
                } else { studio.choose(i,s.keys[i]) }
            }
            XCTAssertTrue(studio.canSubmit,kind.rawValue)
            studio.submit()
            studio.submit()
            XCTAssertTrue(studio.allCorrect,kind.rawValue)
            XCTAssertEqual(studio.history.outcomes[kind.id]?.tries,1)
            studio.retry()
            XCTAssertTrue(studio.practice)
            studio.next()
            XCTAssertFalse(studio.practice)
            XCTAssertFalse(studio.heard)
        }
    }
}
