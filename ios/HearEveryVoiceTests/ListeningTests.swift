import XCTest
import AVFoundation
@testable import HearEveryVoice

final class ListeningTests: XCTestCase {
    func testLibraryAndQuestions() throws {
        let catalog = try Repertoire()
        XCTAssertEqual(catalog.works.count,38)
        XCTAssertEqual(Set(catalog.questions.map(\.piece)),Set(catalog.works.map(\.id)))
        for work in catalog.works {
            for line in work.parts {
                XCTAssertTrue(line.allSatisfy { $0.d>0 && $0.s>=0 && $0.m>=0 && $0.m<128 })
                XCTAssertEqual(line.map(\.s),line.map(\.s).sorted())
            }
            for n in 1...work.nBars {
                XCTAssertEqual(work.barNumber(work.barStart(n)),n)
                XCTAssertGreaterThan(work.barStart(n+1),work.barStart(n))
            }
        }
        for item in catalog.questions {
            let p = try XCTUnwrap(catalog.byID[item.piece])
            let l = Lesson(item,in:p)
            XCTAssertTrue(l.answers.indices.contains(l.correct))
            XCTAssertEqual(Set(l.answers).count,l.answers.count)
            let question = l.sound(.prompt)
            XCTAssertEqual(question.ticks,l.source.ticks+l.offset)
            XCTAssertTrue(question.parts.allSatisfy { !$0.isEmpty })
            XCTAssertTrue(question.parts.flatMap{$0}.allSatisfy{$0.d>0 && $0.s>=0 && $0.end<=question.ticks})
            let target = l.source.parts[item.first]
            switch item.skill {
            case .count: XCTAssertEqual(l.correct,l.source.parts.count-2)
            case .follow,.memory:
                let a = l.sound(.optionA).parts, b = l.sound(.optionB).parts
                XCTAssertNotEqual(a,b)
                XCTAssertEqual((l.correct == 0 ? a : b)[item.first],target)
                XCTAssertEqual(zip(a[item.first],b[item.first]).filter { $0.m != $1.m }.count,1)
                XCTAssertEqual(a[item.first].map(\.s),b[item.first].map(\.s))
            case .change:
                let diffs = l.source.parts.indices.filter { l.source.parts[$0] != l.altered.parts[$0] }
                XCTAssertEqual(diffs,[l.correct])
                let changes = zip(target,l.altered.parts[l.correct]).filter { $0.m != $1.m }
                XCTAssertEqual(changes.count,1)
                XCTAssertEqual(changes.first?.0.s,item.event)
            case .gap:
                let missing = l.altered.parts[item.first]
                XCTAssertFalse(missing.contains { $0.s<item.event && $0.end>item.split })
                let a = try XCTUnwrap(target.first { $0.s == item.event })
                let b = try XCTUnwrap(missing.first { $0.s == item.event })
                XCTAssertEqual(a.m == b.m, l.correct==0)
            case .switching:
                let first = target.filter { $0.s<item.split }
                let second = l.source.parts[item.second].filter { $0.end>item.split }
                for v in [first,second] {
                    XCTAssertGreaterThanOrEqual(v.count,2)
                    XCTAssertNotEqual(v.last?.m,v.dropLast().last?.m)
                }
                XCTAssertEqual(first.last!.m>first.dropLast().last!.m,l.correct<2)
                XCTAssertEqual(second.last!.m>second.dropLast().last!.m,l.correct%2==0)
            case .pair:
                let other = l.source.parts[item.second]
                XCTAssertEqual(target.last!.m>target[0].m,l.correct<2)
                XCTAssertEqual(other.last!.m>other[0].m,l.correct%2==0)
            case .subject:
                XCTAssertTrue(p.entries.contains { $0[0] == item.voices[l.correct] && $0[1] == item.start })
                XCTAssertNotNil(l.reference)
            }
        }
    }

    func testAdaptiveProgress() throws {
        var state = SkillState()
        for ok in [true,true,false,true] { state.record(ok,now:.now) }
        XCTAssertEqual(state.level,2)
        for ok in [false,true,false] { state.record(ok,now:.now) }
        XCTAssertEqual(state.level,1)
        for _ in 0..<24 { state.record(true,now:.now) }
        XCTAssertEqual(state.level,5)
        var record = ListeningRecord()
        let lib = try Repertoire()
        for q in lib.questions.prefix(5) {
            record.record(Lesson(q,in:lib.byID[q.piece]!),correct:true)
        }
        XCTAssertEqual(record.today,5)
        XCTAssertEqual(record.daily().count,10)
        XCTAssertEqual(Set(record.daily()),Set(Skill.allCases))
        XCTAssertFalse(record.daily().suffix(2).contains(.count))
    }

    @MainActor
    func testResumeAndSurvivingSingSettings() throws {
        let settings = try XCTUnwrap(UserDefaults(suiteName:"listening-test-"+UUID().uuidString))
        settings.set(3,forKey:"voice")
        settings.set(4,forKey:"phrase")
        settings.set(64,forKey:"bpm")
        let lib = try Repertoire()
        let t = Trainer(library:lib,player:ListeningPlayer(),settings:settings)
        t.start(.switching)
        XCTAssertEqual(t.round?.list.count,5)
        t.answer(0)
        XCTAssertNil(t.selected)
        t.close()
        let restored = Trainer(library:lib,player:ListeningPlayer(),settings:settings)
        restored.start(resume:true)
        XCTAssertEqual(t.round?.currentID,restored.round?.currentID)
        XCTAssertEqual(restored.progress.count,0)
        let model = try Rehearsal(music:Chorale(),settings:settings)
        XCTAssertEqual(model.voice,.bass)
        XCTAssertEqual(model.phrase,4)
        XCTAssertEqual(model.bpm,64)
    }

    @MainActor
    func testExploreMixLoopAndStorage() throws {
        let settings = try XCTUnwrap(UserDefaults(suiteName:"explore-test-"+UUID().uuidString))
        let lib = try Repertoire(), player = ListeningPlayer()
        let room = Explorer(library:lib,player:player,settings:settings)
        let p = try XCTUnwrap(lib.byID["kdf1"])
        room.open(p)
        room.favourite(p)
        room.toggleFocus(2)
        XCTAssertGreaterThan(room.mix.gain(2),room.mix.gain(1))
        room.toggleMute(2)
        XCTAssertEqual(room.mix.gain(2),0)
        room.toggleSolo(2)
        XCTAssertEqual((0..<4).map(room.mix.gain),[0,0,1,0])
        room.resetMix()
        XCTAssertEqual((0..<4).map(room.mix.gain),[1,1,1,1])
        room.jump(p.barStart(6)+15)
        room.loop(2)
        XCTAssertEqual(room.loopEnd,p.barStart(8))
        room.jump(p.end-1)
        XCTAssertEqual(room.loopEnd,p.end)
        let other = Explorer(library:lib,player:player,settings:settings)
        other.filter = "Saved"
        XCTAssertEqual(other.works.map(\.id),[p.id])
    }
    func testAllTimbresAndChunkBoundaries() throws {
        let lib = try Repertoire()
        let piece = try XCTUnwrap(lib.byID["c269"])
        let track = Track(parts:piece.parts,ticks:piece.end,bpm:80)
        for i in 0..<4 {
            let n = 44100
            let a = try StemRenderer.render(track,lane:i,offset:0,count:n,stops:.distinct,finish:2*n)
            let b = try StemRenderer.render(track,lane:i,offset:n,count:n,stops:.distinct,finish:2*n)
            let whole = try StemRenderer.render(track,lane:i,offset:0,count:2*n,stops:.distinct,finish:2*n)
            let samples = Array(UnsafeBufferPointer(start:whole.floatChannelData![0],count:2*n))
            XCTAssertGreaterThan(samples.max() ?? 0,0.02)
            XCTAssertLessThan(samples.map(abs).max() ?? 0,0.35)
            let left = Array(UnsafeBufferPointer(start:a.floatChannelData![0],count:n))
            let right = Array(UnsafeBufferPointer(start:b.floatChannelData![0],count:n))
            XCTAssertTrue(samples == left+right)
        }
    }
}
