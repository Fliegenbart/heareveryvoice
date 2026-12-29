import XCTest
@testable import HearEveryVoice

final class ExamTests: XCTestCase {
    func testTwentyUnseenScoresAndFourForms() throws {
        let bank = try ExamBank()
        let known = Set(try Repertoire().works.map(\.number)+["BWV 847","BWV 527","BWV 529","BWV 530"])
        XCTAssertEqual(bank.works.count,20)
        XCTAssertEqual(Set(bank.works.values.map(\.number)).count,20)
        for w in bank.works.values {
            XCTAssertFalse(known.contains(w.number))
            XCTAssertEqual(w.parts.count,3)
            for line in w.parts {
                XCTAssertTrue(line.allSatisfy { $0.d > 0 && $0.s >= 0 && $0.end <= w.end && (30...90).contains($0.m) })
                XCTAssertTrue(zip(line,line.dropFirst()).allSatisfy { a,b in a.end <= b.s })
            }
            for mode in EarTest.allCases {
                let q = try ExamQuestion.make(w,mode:mode,practice:false)
                XCTAssertTrue((4...6).contains(q.original.duration))
                XCTAssertNil(q.grade([:],identified:nil,singing:nil,hands:nil))
                let answers = Dictionary(uniqueKeysWithValues:q.lanes.map { ($0,q.shapes[$0]) })
                XCTAssertEqual(q.grade(answers,identified:q.target,singing:nil,hands:true)?.passed,true)
                if mode == .missing {
                    for i in 0..<3 {
                        if i == q.target {
                            XCTAssertFalse(q.withGap.parts[i].isEmpty)
                            XCTAssertLessThan(q.withGap.parts[i].count,q.original.parts[i].count)
                            XCTAssertLessThanOrEqual(q.withGap.parts[i].last!.end,q.endings[i][1].s)
                        } else { XCTAssertEqual(q.withGap.parts[i],q.original.parts[i]) }
                    }
                    XCTAssertEqual(q.grade(answers,identified:(q.target+1)%3,singing:nil,hands:nil)?.passed,false)
                }
                if mode == .surprise {
                    let g = q.grade(answers,identified:nil,singing:false,hands:nil)
                    XCTAssertEqual(g?.passed,true)
                    XCTAssertEqual(g?.singing,false)
                    XCTAssertNil(q.grade(answers,identified:nil,singing:nil,hands:nil)?.singing)
                }
            }
        }
    }

    func testExamAudioInEachPart() throws {
        for w in try ExamBank().works.values {
            let t = try ExamQuestion(w,.freeze).original
            let length = Int(t.duration*StemRenderer.rate)+5100
            for lane in 0..<3 {
                let buffer = try StemRenderer.render(t,lane:lane,offset:0,count:length,stops:.blended,finish:length)
                let ptr = try XCTUnwrap(buffer.floatChannelData?[0])
                var peak: Float = 0
                for frame in stride(from:0,to:length,by:16) {
                    let amplitude = abs(ptr[frame])
                    if !amplitude.isFinite { XCTFail(w.id); break }
                    peak = max(peak,amplitude)
                }
                XCTAssertGreaterThan(peak,0.008,w.id)
                XCTAssertLessThan(peak,1,w.id)
            }
        }
    }

    func testScheduleAndSameTrialScore() throws {
        let works = try ExamBank().works
        var history = ExamHistory()
        let start = Date(timeIntervalSince1970:1780000000)
        for wave in 0..<4 {
            let date = Calendar.current.date(byAdding:.day,value:[0,14,28,56][wave],to:start)!
            if wave > 0 {
                XCTAssertFalse(history.available(Calendar.current.date(byAdding:.day,value:-1,to:date)!))
            }
            for n in 0..<5 {
                XCTAssertTrue(history.available(date))
                XCTAssertEqual(history.nextMode,[EarTest.freeze,.missing,.surprise,.conduct,.freeze][n])
                let q = try ExamQuestion(try XCTUnwrap(works[history.nextID!]),history.nextMode)
                XCTAssertTrue(history.begin(q,now:date))
                XCTAssertFalse(history.begin(q,now:date))
                var answers = Dictionary(uniqueKeysWithValues:q.lanes.map { ($0,q.shapes[$0]) })
                if n == 0 { answers[1] = EarShape(rawValue:(q.shapes[1].rawValue+1)%4) }
                let value = try XCTUnwrap(q.grade(answers,identified:q.target,singing:nil,hands:true))
                XCTAssertTrue(history.finish(q.score.id,grade:value))
                XCTAssertFalse(history.finish(q.score.id,grade:nil))
            }
            XCTAssertEqual(history.freezes(wave).label,"1/2")
            XCTAssertEqual(history.freezes(wave,lane:1).label,"1/2")
            XCTAssertEqual(history.freezes(wave,lane:0).label,"2/2")
        }
        XCTAssertFalse(history.available(.distantFuture))
        XCTAssertNil(history.nextID)
        XCTAssertEqual(Set(history.entries.map(\.id)).count,20)
    }

    func testInterruptedAndFamiliarEntriesConsumeOnlyExposure() throws {
        let bank = try ExamBank()
        var history = ExamHistory()
        for i in 0...1 {
            let q = try ExamQuestion(bank.works[history.nextID!]!,history.nextMode)
            XCTAssertTrue(history.begin(q,now:Date()))
            if i == 1 { XCTAssertTrue(history.finish(q.score.id,grade:nil)) }
            history = try JSONDecoder().decode(ExamHistory.self,from:JSONEncoder().encode(history))
            XCTAssertFalse(history.begin(q,now:Date()))
            XCTAssertEqual(history.freezes(0).count,0)
            XCTAssertNil(history.unlock(1))
            XCTAssertEqual(history.nextMode,EarTest.allCases[i+1])
        }
        XCTAssertEqual(history.entries.map(\.status),[.interrupted,.familiar])
    }

    func testFifthSlotReplacesASkippedForm() throws {
        let bank = try ExamBank()
        var history = ExamHistory()
        for mode in EarTest.allCases {
            let q = try ExamQuestion(bank.works[history.nextID!]!,mode)
            XCTAssertTrue(history.begin(q,now:Date()))
            let answers = Dictionary(uniqueKeysWithValues:q.lanes.map { ($0,q.shapes[$0]) })
            let grade = q.grade(answers,identified:q.target,singing:nil,hands:true)
            XCTAssertTrue(history.finish(q.score.id,grade:mode == .missing ? nil:grade))
        }
        XCTAssertEqual(history.nextMode,.missing)
        XCTAssertEqual(history.scored(0).count,3)
    }

    func testTrackingRequiresBothHandsAndThirdAnswer() throws {
        let bank = try ExamBank()
        let practice = try Repertoire().byID["bwv528ii"]!
        for w in Array(bank.works.values)+[practice] {
            let q = try ExamQuestion.make(w,mode:.conduct,practice:w.id == practice.id)
            // Map the actual excerpt into the pad as in the other Conduct exercises.
            let notes = [2,0].flatMap { q.original.parts[$0].map(\.m) }
            let bottom = (notes.min() ?? 36)-2
            let range = Double((notes.max() ?? 80)-bottom+2)
            let exact = [2,0].map { i in
                var trace = BachTrace()
                for n in q.original.parts[i] {
                    for t in n.s..<n.end { trace.add(Double(t+q.span.lowerBound), Double(n.m-bottom)/range) }
                }
                return trace
            }
            var flat = BachTrace()
            for t in q.span { flat.add(Double(t),0.5) }
            XCTAssertFalse(q.assess([flat,flat]).accepted,w.id)
            XCTAssertFalse(q.assess([exact[0],BachTrace()]).accepted,w.id)
            let r = q.assess(exact)
            XCTAssertTrue(r.accepted,w.id+" "+r.title)
            XCTAssertEqual(q.grade([1:q.shapes[1]],identified:nil,singing:nil,hands:false)?.passed,false)
            XCTAssertEqual(q.grade([1:EarShape(rawValue:(q.shapes[1].rawValue+1)%4)!],identified:nil,singing:nil,hands:true)?.passed,false)
        }
    }

    func testSingingRelativePitchAndQuiet() {
        func stable(_ tones: [Double]) -> [Reading] {
            tones.flatMap { tone in (0..<8).map { Reading(t:Double($0)*0.035,midi:tone) } }
        }
        let target = [62,64,61]
        XCTAssertEqual(SungEnding.judge(stable([50,51.9,49]),target:target),true)
        XCTAssertEqual(SungEnding.judge(stable([50,48,49]),target:target),false)
        XCTAssertNil(SungEnding.judge([],target:target))
        XCTAssertNil(SungEnding.judge(stable([50,50,50]),target:target))
        XCTAssertNil(SungEnding.judge(stable([50,52]),target:target))
        XCTAssertNil(SungEnding.judge(stable([50,52,49,60]),target:target))
    }

    @MainActor func testContinuousMotionStartsOnlyOnTwoContacts() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName:UUID().uuidString))
        let course = try BachCourse(library:Repertoire(),player:ListeningPlayer(),settings:defaults)
        let s = try ExamSession(course:course)
        defer { s.leave() }
        s.prepare(.conduct)
        s.begin()
        s.fingers([0:0.35])
        try await Task.sleep(for:.milliseconds(500))
        XCTAssertEqual(s.phase,.pad)
        for k in 0..<18 {
            let y = 0.25 + Double(k)/40
            s.fingers([0:y,1:1-y])
            try await Task.sleep(for:.milliseconds(38))
        }
        XCTAssertEqual(s.phase,.listening)
        XCTAssertTrue(s.player.running)
        XCTAssertTrue(s.history.entries.isEmpty)
    }

    @MainActor func testPracticeNeverSpendsAnExam() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName:UUID().uuidString))
        let course = try BachCourse(library:Repertoire(),player:ListeningPlayer(),settings:defaults)
        let s = try ExamSession(course:course)
        for mode in EarTest.allCases {
            s.prepare(mode)
            let q = try XCTUnwrap(s.question)
            XCTAssertEqual(q.score.id,"bwv528ii")
            s.phase = .answering
            s.choices = Dictionary(uniqueKeysWithValues:q.lanes.map { ($0,q.shapes[$0]) })
            s.missing = q.target
            s.choices[3] = q.shapes[q.target]
            if mode == .conduct { s.report = q.assess([]) }
            s.submit()
            XCTAssertEqual(s.phase,.result)
            s.leave()
            XCTAssertTrue(s.history.entries.isEmpty)
            XCTAssertNil(defaults.data(forKey:ExamSession.key))
        }
        s.prepare()
        XCTAssertEqual(s.question?.score.id,ExamHistory.batches[0][0])
        s.leave()
        XCTAssertNil(defaults.data(forKey:ExamSession.key))
    }
}
