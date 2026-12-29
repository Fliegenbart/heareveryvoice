import XCTest
@testable import HearEveryVoice

final class BachTests: XCTestCase {
    @MainActor private func model() throws -> BachCourse {
        try BachCourse(library:Repertoire(),player:ListeningPlayer(),settings:XCTUnwrap(UserDefaults(suiteName:UUID().uuidString)))
    }

    @MainActor func testEveryLessonAndPassage() throws {
        let c = try model()
        XCTAssertEqual(c.chapters.count,10)
        XCTAssertEqual(c.lessons.count,13)
        for i in c.lessons.indices {
            c.open(i)
            XCTAssertTrue(c.row.valid(c.score))
            for span in [c.row.hearing,c.row.theme,c.row.motion] {
                let t = c.track(span)
                XCTAssertEqual(t.parts.count,c.row.voices.count)
                XCTAssertEqual(t.ticks,span.count)
                XCTAssertTrue(t.parts.flatMap{$0}.allSatisfy{ $0.s>=0 && $0.d>0 && $0.end<=span.count })
            }
            for lane in c.row.hand { XCTAssertTrue(c.available.contains(lane)) }
            let cue = c.track(c.row.cue,solo:c.row.entries[0].lane)
            XCTAssertEqual(cue.parts.filter { !$0.isEmpty }.count,1)
            let full = c.track(0..<c.score.end,natural:true)
            XCTAssertEqual(c.score.parts,full.parts)
            XCTAssertEqual(full.bpm,Double(c.score.bpm))
            for mode in BachMode.allCases {
                c.open(i,mode)
                if mode == .theme { XCTAssertEqual(c.following?.1,c.nextInWork ? .whole : .concert) }
            }
        }
        XCTAssertNil(c.following)
        c.next()
        XCTAssertNil(c.index)
    }

    @MainActor func testMusicalLandmarks() throws {
        let c = try model()
        func note(_ id:String,_ lane:Int,_ tick:Int) -> Int? {
            c.scores[id]?.parts[lane].first { $0.s<=tick && $0.end>tick }?.m
        }
        XCTAssertEqual([0,1].map{ note("inv8",$0,288) },[65,65])
        XCTAssertGreaterThan(try XCTUnwrap(note("inv8",0,312)),65)
        XCTAssertLessThan(try XCTUnwrap(note("inv8",1,312)),65)
        XCTAssertEqual([720,768].map{note("c269",0,$0)},[72,71])
        XCTAssertEqual([720,768].map{note("c269",1,$0)},[66,67])
        XCTAssertEqual(c.scores["sin1"]?.parts[0].first{$0.s==192}?.d,144)
        XCTAssertNil(note("wtk10",0,340))
        XCTAssertNotNil(note("wtk10",1,340))
        XCTAssertEqual(c.scores["wtk2"]?.nBars,31)
        XCTAssertEqual(c.scores["wtk2"]?.parts.map{$0.first?.s},[408,24,1176])
        XCTAssertEqual(c.scores["wtk2"]?.parts.map{$0.last?.end},[5952,5952,5952])
        XCTAssertEqual(c.scores["wtk2"]?.parts.map{$0.last?.m},[64,60,55])
        XCTAssertEqual(c.scores["wtk2"]?.parts[1].prefix(27).suffix(7).map(\.m),[72,71,69,67,65,63,62])
        for (v,t) in [(1,0),(0,768),(3,1536),(2,2304)] { XCTAssertNotNil(note("kdf1",v,t)) }
    }

    @MainActor func testOverlappingEntriesAndUnmatchedTaps() throws {
        let c = try model()
        for row in c.lessons {
            let marked = row.entries.map{BachEntry(lane:$0.lane,tick:$0.tick+14)}
            XCTAssertEqual(BachEntry.match(marked,to:row.entries,speed:45),row.entries.indices.map{Optional($0)})
        }
        let entries = c.lessons[10].entries
        XCTAssertEqual(entries[1].tick-entries[0].tick,48)
        let taps = [BachEntry(lane:0,tick:1179),BachEntry(lane:0,tick:1186),BachEntry(lane:1,tick:1232)]
        XCTAssertEqual(BachEntry.match(taps,to:entries,speed:48),[0,2])
        XCTAssertEqual(BachEntry.match([taps[2]],to:entries,speed:48),[nil,0])
    }

    @MainActor func testTempoHandsCustomSelectionAndInterrupt() async throws {
        let c = try model()
        c.open(4,.conduct)
        c.select(span:0..<c.score.end,voices:[2,3])
        XCTAssertEqual(c.lanes,[3,2])
        XCTAssertEqual(c.range,0..<c.score.end)
        c.select(span:0..<96,voices:[1,1])
        XCTAssertEqual(c.lanes,[3,2])
        c.down(0,0.2); c.down(0,0.8)
        XCTAssertFalse(c.ready)
        c.down(1,0.9)
        XCTAssertTrue(c.ready)
        c.interrupt()
        try await Task.sleep(for:.milliseconds(850))
        XCTAssertFalse(c.player.running)
        XCTAssertTrue(c.fingers.isEmpty)
        XCTAssertFalse(c.reviewed)
        c.open(1,.follow)
        c.rate = 0.55
        c.emphasis = 1
        XCTAssertGreaterThan(c.mix.gain(0),0)
        XCTAssertLessThan(c.mix.gain(0),c.mix.gain(1))
        XCTAssertEqual(c.track(c.range).bpm,Double(c.score.bpm)*0.55)
        c.select(span:0..<144,voices:[1])
        XCTAssertEqual(c.lanes,[0])
    }

    @MainActor func testSoundAndGuidedProgress() async throws {
        let settings = try XCTUnwrap(UserDefaults(suiteName:UUID().uuidString))
        let lib = try Repertoire()
        let c = try BachCourse(library:lib,player:ListeningPlayer(),settings:settings)
        defer { c.leave() }
        c.open(2)
        c.rate = 1
        c.choose(0)
        XCTAssertNil(c.choice)
        c.play(.question)
        XCTAssertTrue(c.player.running)
        let deadline = Date().addingTimeInterval(38)
        while !c.heard && Date()<deadline { try await Task.sleep(for:.milliseconds(70)) }
        XCTAssertTrue(c.heard)
        c.choose(0)
        let restored = try BachCourse(library:lib,player:ListeningPlayer(),settings:settings)
        XCTAssertEqual(restored.resumeIndex,2)
        XCTAssertEqual(restored.progress.mode,.follow)
        for n in 1...2 {
            c.next()
            XCTAssertEqual(c.lanes.count,n)
            for i in 0..<n { c.down(i,0.5) }
            XCTAssertTrue(c.ready)
            while !c.reviewed && Date()<deadline {
                try await Task.sleep(for:.milliseconds(45))
                if c.audio == .motion {
                    c.move(0,c.player.tick/Double(c.range.count))
                    if n == 2 { c.move(1,1-c.player.tick/Double(c.range.count)) }
                    c.sample()
                }
            }
            XCTAssertTrue(c.reviewed)
            for i in 0..<n { XCTAssertGreaterThan(c.traces[i].marks.count,10) }
        }
        c.next()
        XCTAssertEqual(c.mode,.theme)
        XCTAssertTrue(c.entryResults.isEmpty)
        c.play(.theme)
        var k = 0
        while !c.reviewed && Date()<deadline {
            try await Task.sleep(for:.milliseconds(35))
            if k < c.row.entries.count && Int(c.time) >= c.row.entries[k].tick {
                c.tap(c.row.entries[k].lane); k += 1
            }
        }
        XCTAssertEqual(c.matches,[0,1])
        XCTAssertEqual(c.entryResults.map(\.tapped),[0,1])
        XCTAssertEqual(c.journal.visited.count,4)
        XCTAssertEqual(c.progress.completed.count,2)
        XCTAssertFalse(c.done(2,.follow))
        XCTAssertFalse(c.done(2,.conduct))
        XCTAssertTrue(c.nextInWork)
        c.next()
        XCTAssertEqual(c.index,3)
        XCTAssertTrue(c.entryResults.isEmpty)
        c.open(3,.concert)
        c.play(.concert)
        XCTAssertTrue(c.player.running)
        c.leave()
        XCTAssertFalse(c.player.running)
        XCTAssertFalse(c.done(3,.concert))
        c.open(11,.conduct)
        c.leave()
        XCTAssertEqual(c.score.id,"kdf1")
        XCTAssertGreaterThan(c.scale.upperBound,c.scale.lowerBound)
    }
}
