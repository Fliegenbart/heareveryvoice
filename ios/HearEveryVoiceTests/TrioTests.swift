import XCTest
@testable import HearEveryVoice

final class TrioTests:XCTestCase {
    @MainActor private func model() throws -> BachCourse {
        try BachCourse(library: Repertoire(),player:ListeningPlayer(),settings:XCTUnwrap(UserDefaults(suiteName:UUID().uuidString)))
    }

    @MainActor func testEveryTrioStepHasCorrectAudioAndNoPrematureCredit() throws {
        let c=try model()
        c.beginStage(.sing); c.leave()
        let progress=c.progress.page
        for step in TrioStep.allCases {
            c.beginTrio(step)
            let t=c.trio
            let track=t.build(.passage)
            XCTAssertEqual(track.ticks,step.span.count)
            XCTAssertEqual(track.parts.indices.filter{!track.parts[$0].isEmpty},step.voices)
            let source=t.work.cut([0,1,2],step.span.lowerBound,step.span.upperBound)
            XCTAssertEqual(source,t.build(.together).parts)
            for i in step.voices { XCTAssertEqual(track.parts[i],source[i]) }
            for (i,q) in step.questions.enumerated() {
                XCTAssertEqual(Set(q.options).count,3)
                XCTAssertEqual(t.order[i].sorted(),[0,1,2])
                XCTAssertTrue(q.options.indices.contains(q.answer))
                t.pick(i,q.answer)
            }
            t.submit()
            XCTAssertNil(t.result)
            XCTAssertTrue(t.book.visited.isEmpty)
            if !step.hands.isEmpty {
                XCTAssertEqual(c.lanes,step.hands)
                XCTAssertEqual(Set(c.lanes+[try XCTUnwrap(step.questions.first?.lane)]),Set([0,1,2]))
                XCTAssertEqual(c.range,step.span)
            }
        }
        c.leave()
        XCTAssertTrue(c.progress.completed.isEmpty)
        XCTAssertEqual(c.progress.page,progress)
        XCTAssertEqual(c.journal.session,FirstStage.sing.rawValue)
    }

    @MainActor func testSingRemovesOnlyTheEndOfG() throws {
        let c=try model()
        c.beginTrio(.silent)
        let a=c.trio.build(.passage), b=c.trio.build(.gap)
        XCTAssertEqual(a.duration,b.duration)
        XCTAssertEqual(a.parts[1...],b.parts[1...])
        let changed=zip(a.parts[0],b.parts[0]).filter { $0 != $1 }
        XCTAssertEqual(changed.count,1)
        let pair=try XCTUnwrap(changed.first)
        XCTAssertEqual(pair.0.s,96)
        XCTAssertEqual(pair.0.m,79)
        XCTAssertEqual(pair.0.d,108)
        XCTAssertEqual(pair.1.d,16)
    }

    @MainActor func testAnswerKeysMatchRealBassAndTransferPhrases() throws {
        let t=try model().trio
        let w=t.work
        func pitches(_ v:Int,_ span:Range<Int>)->[Int] {
            w.cut([v],span.lowerBound,span.upperBound)[0].map(\.m)
        }
        XCTAssertEqual(w.parts.map{$0.first?.s},[24,408,0])
        XCTAssertEqual(pitches(0,24..<384),pitches(1,408..<768))
        XCTAssertEqual(pitches(2,2016..<2112),[59,47,49,50])
        XCTAssertEqual(pitches(2,2112..<2208),[40,52,54,55])
        XCTAssertEqual(pitches(2,2208..<2304),[57,45,47,49])
        XCTAssertEqual(pitches(2,6816..<6912),[52,52,54,55])
        XCTAssertEqual(pitches(0,2112..<2208),[79])
        XCTAssertEqual(pitches(1,2208..<2226),[73])
        XCTAssertEqual(pitches(2,TrioStep.firstCheck.span).count,4)
        XCTAssertEqual(pitches(0,TrioStep.firstCheck.span).count,8)
        XCTAssertGreaterThan(pitches(1,TrioStep.firstCheck.span).count,8)
        XCTAssertEqual(pitches(1,TrioStep.secondCheck.span),[66,64,62,60])
        XCTAssertEqual(pitches(0,TrioStep.secondCheck.span).count,16)
        XCTAssertEqual(pitches(2,TrioStep.secondCheck.span).count,8)
        XCTAssertEqual(TrioStep.concert.span,0..<w.end)
        XCTAssertEqual(TrioStep.arrival.span,TrioStep.returnHome.span)
    }

    @MainActor func testAndanteIsIndependentAndResumeIsLocal() throws {
        let c=try model()
        c.beginTrio(.firstCheck)
        c.trio.note=String(repeating:"A",count:640)
        c.leave()
        let restored=try BachCourse(library:Repertoire(),player:ListeningPlayer(),settings:c.settings)
        XCTAssertFalse(restored.trio.active)
        XCTAssertEqual(restored.trio.book.suggested,.firstCheck)
        XCTAssertEqual(restored.trio.note.count,600)
        XCTAssertTrue(restored.journal.reflection.isEmpty)
        XCTAssertTrue(restored.trio.book.visited.isEmpty)
        XCTAssertNil(restored.journal.session)
    }
}
