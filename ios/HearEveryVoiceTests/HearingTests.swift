import AVFoundation
import XCTest
@testable import HearEveryVoice

final class HearingTests: XCTestCase {
    @MainActor private func model() throws -> BachCourse {
        try BachCourse(library: Repertoire(), player: ListeningPlayer(), settings: XCTUnwrap(UserDefaults(suiteName: UUID().uuidString)))
    }

    @MainActor func testCompleteAndanteAndOverlappingHolds() throws {
        let c=try model()
        let s=try XCTUnwrap(c.scores["bwv528ii"])
        XCTAssertEqual(s.nBars,45)
        XCTAssertEqual(s.end,8640)
        XCTAssertEqual(s.parts.map(\.count),[549,505,301])
        XCTAssertEqual(s.parts.map{$0.last?.m},[59,71,47])
        for voice in s.parts {
            XCTAssertEqual(voice.last?.end,s.end)
            XCTAssertTrue(zip(voice,voice.dropFirst()).allSatisfy{ $0.end <= $1.s })
        }
        let middle=try XCTUnwrap(s.parts[1].first{$0.s==2016})
        let upper=try XCTUnwrap(s.parts[0].first{$0.s==2112})
        XCTAssertEqual([middle.m,upper.m],[74,79])
        XCTAssertEqual(middle.end-upper.s,12)
        XCTAssertEqual(upper.d,108)
        XCTAssertEqual(s.parts[2].filter{ $0.s>=upper.s && $0.s<upper.end }.map(\.m),[40,52,54,55,57])
        XCTAssertEqual(s.entries.map{$0[1]},[24,408])
        c.open(try XCTUnwrap(c.lessons.firstIndex(where:{$0.work==s.id})),.conduct)
        XCTAssertEqual(c.currentSound,.blended)
        XCTAssertEqual(c.lanes,[1,0])
        XCTAssertEqual(c.transferSpan,6720..<7296)
        XCTAssertEqual(c.track(0..<s.end,natural:true).parts,s.parts)
        c.leave()
        XCTAssertEqual(c.currentSound,.piano)
    }

    @MainActor func testLongNotesPreserveSurroundingVoices() throws {
        let c=try model()
        let studio=LongNotes(c)
        XCTAssertEqual(Set(HeldPassage.all.map(\.lane)),Set([0,1,2]))
        for (i,p) in HeldPassage.all.enumerated() {
            studio.select(i)
            let original=studio.track(.test),gap=studio.track(.inside)
            let target=try XCTUnwrap(p.target(studio.score))
            XCTAssertEqual(studio.track(.context).parts,original.parts)
            XCTAssertEqual(studio.track(.pitch).parts.flatMap{$0}.map(\.m),[p.midi])
            XCTAssertEqual(original.ticks,gap.ticks)
            for v in original.parts.indices {
                if v == p.lane {
                    let diff=zip(original.parts[v],gap.parts[v]).filter{$0 != $1}
                    XCTAssertEqual(diff.count,1)
                    XCTAssertEqual(diff.first?.0.m,p.midi)
                    XCTAssertEqual(diff.first?.0.d,target.d)
                    XCTAssertLessThan(try XCTUnwrap(diff.first?.1.d),target.d)
                } else {
                    XCTAssertEqual(original.parts[v],gap.parts[v])
                    let other=studio.score.parts[v].filter{$0.s>=target.s && $0.s<target.end}
                    XCTAssertGreaterThanOrEqual(Set(other.map(\.m)).count,3,p.title)
                }
            }
        }
    }

    @MainActor func testConductBroadArcsAndOldFalsePositive() throws {
        let c = try model()
        c.beginStage(.blind)
        func assess(_ xy:(Double)->(Double,Double)) -> ConductReport {
            var fingers = [BachTrace(),BachTrace()]
            for t in c.range {
                let (x,y) = xy(Double(t))
                fingers[0].add(Double(t),x)
                fingers[1].add(Double(t),y)
            }
            return ConductReport.assess(score:c.score,voices:c.lanes,span:c.range,traces:fingers,
                                        names:c.row.voices,ticksPerSecond:c.timing)
        }
        let oldTrick=assess { t in t<356 ? (0.32,0.89):(0.11,0.72) }
        XCTAssertFalse(oldTrick.accepted)
        XCTAssertFalse(oldTrick.met)
        XCTAssertEqual(oldTrick.encounter,288)
        let parallel = assess { t in
            let y=0.45+0.32*sin(t/31)
            return (y,y)
        }
        XCTAssertFalse(parallel.accepted)
        XCTAssertTrue(parallel.mirrored)
        let stopped = assess { _ in (0.5,0.5) }
        XCTAssertFalse(stopped.accepted)
        let arcs = assess { t in
            let dy=abs(t-304.0)/360
            return (0.5-dy,0.5+dy)
        }
        XCTAssertTrue(arcs.accepted,"\(arcs)")
        XCTAssertTrue(arcs.met)
        XCTAssertGreaterThan(arcs.contraryHits,1)
        let miss = assess { t in
            let dy=abs(t-304.0)/360
            return (0.36-dy,0.64+dy)
        }
        XCTAssertFalse(miss.accepted)
        XCTAssertEqual(miss.spot,288)
        c.beginStage(.transfer)
        XCTAssertEqual(c.range,2304..<2592)
        let g=assess { t in
            let dy=abs(t-2454)/360
            return (0.5-dy,0.5+dy)
        }
        XCTAssertEqual(g.encounter,2448)
        XCTAssertTrue(g.accepted,"\(g)")
    }

    @MainActor func testHeldBassAndChangingUpperVoice() throws {
        let c=try model()
        let pedal=try XCTUnwrap(AcademyTopic.all.first{$0.id=="pedal"})
        c.practiceTopic(pedal)
        XCTAssertEqual(c.lanes,[3,0])
        XCTAssertTrue(c.inFreePractice)
        var correct=[BachTrace(),BachTrace()],wrong=BachTrace()
        let range=c.scale
        for t in c.range {
            for (slot,v) in c.lanes.enumerated() {
                if let note=c.score.parts[v].first(where:{$0.s<=t && t<$0.end}) {
                    correct[slot].add(Double(t),Double(note.m-range.lowerBound)/Double(range.upperBound-range.lowerBound))
                }
            }
            wrong.add(Double(t),0.4+sin(Double(t)/25)*0.3)
        }
        func report(_ traces:[BachTrace]) -> ConductReport {
            .assess(score:c.score,voices:c.lanes,span:c.range,traces:traces,names:c.row.voices,ticksPerSecond:c.timing)
        }
        let pass=report(correct)
        XCTAssertTrue(pass.accepted,"\(pass)")
        let fail=report([wrong,correct[1]])
        XCTAssertFalse(fail.accepted)
        XCTAssertNotNil(fail.lines[0].holdMiss)
    }

    @MainActor func testJournalCountsIntervalsAndTransfer() throws {
        let c=try model()
        var j=PracticeJournal()
        let start=Date(timeIntervalSince1970:1_734_000_000)
        func add(_ day:Int,_ aid:Aid,_ ok:Bool) {
            let time=Calendar.current.date(byAdding:.day,value:day,to:start)!
            j.record(.init(date:time,task:.init(lesson:2,mode:.conduct,aid:aid),key:"pair",
                           supported:!aid.independent,passed:ok,skills:[.pair:ok],from:144,to:432,comment:""))
        }
        add(0,.guided,true)
        XCTAssertEqual(j.counts(.pair).1,0)
        XCTAssertTrue(j.independent.isEmpty)
        let job=try XCTUnwrap(j.plan(c.lessons,now:start).first)
        XCTAssertEqual(job.lesson,2)
        XCTAssertEqual(job.aid,.fade)
        add(0,.fade,true)
        XCTAssertEqual(j.memory[job.id]?.nextAid,.blind)
        add(0,.blind,false)
        XCTAssertEqual(j.memory[job.id]?.nextAid,.fade)
        add(0,.blind,true); add(0,.blind,true)
        XCTAssertEqual(j.memory[job.id]?.series,1)
        add(1,.blind,true)
        XCTAssertEqual(j.memory[job.id]?.due,Calendar.current.date(byAdding:.day,value:4,to:start))
        add(2,.transfer,false)
        XCTAssertEqual(j.memory[job.id]?.series,2)
        XCTAssertEqual(j.counts(.pair).0,3)
        XCTAssertEqual(j.counts(.pair).1,5)
        XCTAssertEqual(j.plan(c.lessons,now:start).count,5)
        XCTAssertTrue(j.independent.contains("pair"))
    }

    @MainActor func testRestoreWithoutAwardingLegacyPasses() throws {
        let settings=try XCTUnwrap(UserDefaults(suiteName:UUID().uuidString))
        let library=try Repertoire()
        let legacy=BachRecord(completed:["A","B"],page:nil,mode:.follow)
        try settings.set(JSONEncoder().encode(legacy),forKey:"bach.v4.course")
        let c=try BachCourse(library:library,player:ListeningPlayer(),settings:settings)
        XCTAssertEqual(c.journal.legacyCount,2)
        XCTAssertTrue(c.progress.completed.isEmpty)
        XCTAssertTrue(c.journal.independent.isEmpty)
        c.beginStage(.release)
        c.sound = .plucked
        let restored=try BachCourse(library:library,player:ListeningPlayer(),settings:settings)
        XCTAssertEqual(restored.journal.session,FirstStage.release.rawValue)
        XCTAssertEqual(restored.sound,.plucked)
        XCTAssertEqual(restored.journal.visited,legacy.completed)
        XCTAssertEqual(restored.journal.log.count,0)
        XCTAssertNotNil(settings.data(forKey:"bach.v4.course"))
    }

    @MainActor func testAcademyAndFirstLesson() throws {
        let c=try model()
        XCTAssertEqual(FirstStage.allCases.count,14)
        XCTAssertEqual(AcademyTopic.all.count,8)
        for t in AcademyTopic.all {
            let w=try XCTUnwrap(c.scores[t.work])
            XCTAssertLessThanOrEqual(t.span.upperBound,w.end)
            XCTAssertFalse(w.cut(Array(w.parts.indices),t.span.lowerBound,t.span.upperBound).flatMap{$0}.isEmpty)
            c.startTopic(t)
            c.answerTopic(t.correct)
            XCTAssertNil(c.topicAnswer)
            c.practiceTopic(t)
            XCTAssertEqual(c.score.id,t.id == "mirror" ? "kdf1":t.work)
        }
        c.beginStage(.reflect); c.next()
        XCTAssertFalse(c.journal.firstDone)
        XCTAssertTrue(c.progress.completed.isEmpty)
        c.beginStage(.blind)
        c.emphasis=1
        XCTAssertEqual(c.releaseOpacity,0)
        XCTAssertEqual(c.mix.gain(0),c.mix.gain(1))
        XCTAssertEqual(c.mix.pan(0,count:2),0)
    }

    @MainActor func testSixSoundChoicesAndChunkContinuity() throws {
        let c=try model()
        c.open(2,.conduct)
        let track=c.track(c.range)
        var signatures=Set<[Float]>()
        for sound in Stops.allCases {
            func frames(_ offset:Int,_ size:Int) throws -> [Float] {
                let data=try StemRenderer.render(track,lane:0,offset:offset,count:size,stops:sound,finish:60000)
                return Array(UnsafeBufferPointer(start:try XCTUnwrap(data.floatChannelData?[0]),count:size))
            }
            let a=try frames(0,60000)
            XCTAssertTrue(a.allSatisfy{ $0.isFinite && abs($0)<1 })
            XCTAssertGreaterThan(a.max() ?? 0,0.04)
            XCTAssertEqual(try frames(20200,39800),Array(a.dropFirst(20200)))
            signatures.insert(Array(a[1200...1300]))
        }
        XCTAssertEqual(signatures.count,6)
    }
}
