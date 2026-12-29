import XCTest
@testable import HearEveryVoice

final class EnsembleTests: XCTestCase {
    func testSixDrillsAndSoundKeys() {
        for drill in Drill.allCases {
            for size in 2...3 {
                for long in [false,true] {
                    for _ in 0..<90 {
                        let s=Study.make(drill,voices:size,longer:long,pace:74)
                        XCTAssertEqual(s.lines.count,drill == .conduct ? 2:size)
                        XCTAssertEqual(s.prompt.ticks,drill.comparison ? s.repeatAt+s.original.ticks:s.original.ticks)
                        for (i,p) in s.original.parts.enumerated() {
                            XCTAssertEqual(p.first?.s,0)
                            XCTAssertEqual(p.last?.end,s.original.ticks)
                            let original=(0..<s.steps).map { j in p.first(where:{$0.s<=48*j && $0.end>48*j})!.m }
                            let copy=s.variant.parts[i]
                            for j in 1..<s.steps {
                                XCTAssertEqual((original[j]-original[j-1]).signum(),(s.lines[i][j]-s.lines[i][j-1]).signum())
                            }
                            if drill.comparison {
                                let prompt=s.prompt.parts[i]
                                XCTAssertEqual(prompt.filter { $0.s>=s.repeatAt }.map(\.m),copy.map(\.m))
                                XCTAssertEqual(prompt.filter { $0.s<s.repeatAt }.map(\.m),original)
                            }
                            switch drill {
                            case .parallel:
                                XCTAssertEqual(original[0],original.last)
                                XCTAssertEqual(s.choices[s.keys[i]],s.lines[i])
                            case .freeze:
                                XCTAssertEqual(s.keys[i],1+(original.last!-original[s.steps-2]).signum())
                            case .inner:
                                if !s.targets.contains(i) { XCTAssertEqual(p,copy);continue }
                                XCTAssertEqual(s.targets.count,2)
                                XCTAssertFalse(copy.contains { s.gap.contains($0.s/48) })
                                let back=copy.first { $0.s==48*s.gap.upperBound }!
                                XCTAssertEqual(back.m-original[s.gap.upperBound],(s.keys[i]-1)*2)
                            case .double:
                                XCTAssertEqual(s.keys.filter { $0>0 }.count,2)
                                XCTAssertEqual(p.indices.filter { p[$0] != copy[$0] },s.keys[i]<0 ? []:[s.keys[i]])
                            case .conduct:
                                XCTAssertEqual(p.count,long ? 6:5)
                            case .draw:
                                XCTAssertTrue(zip(original,original.dropFirst()).allSatisfy { $0 != $1 })
                            }
                        }
                    }
                }
            }
        }
    }

    func testLockedTouchesAndReplacement() {
        var ids=HandOwners<Int>()
        XCTAssertEqual(ids.begin(7,right:false),1)
        XCTAssertNil(ids.begin(7,right:true))
        XCTAssertNil(ids.begin(9,right:false))
        XCTAssertEqual(ids.begin(2,right:true),0)
        XCTAssertEqual(ids.lane(7),1)
        XCTAssertEqual(ids.end(2),0)
        XCTAssertNil(ids.lane(2))
        XCTAssertEqual(ids.begin(4,right:true),0)
        XCTAssertEqual(ids.end(7),1)
        XCTAssertEqual(ids.lane(4),0)
    }

    func testConductTimingJitterHoldsAndDirection() {
        var high=FingerTrace(),low=FingerTrace()
        let upper=[0,1,1,0,1], lower=[0,-1,0,-1,-2]
        for j in 0...4 {
            high.put(beat:Double(j)+0.50,height:0.47+Double(upper[j])*0.11)
            low.put(beat:Double(j)+0.64,height:0.62+Double(lower[j])*0.09)
        }
        XCTAssertTrue(high.measure(upper).perfect)
        XCTAssertTrue(low.measure(lower).perfect)
        XCTAssertEqual(low.measure(upper).firstMiss,2)
        XCTAssertEqual(high.measure([0,1,1,0,-1]).firstMiss,5)
        var tremor=FingerTrace()
        tremor.put(beat:0,height:0.55)
        tremor.put(beat:1.55,height:0.56)
        XCTAssertTrue(tremor.measure([0,0]).perfect)
        XCTAssertEqual(tremor.measure([0,1]).correct,0)
        XCTAssertEqual(tremor.measure(lower).correct,0)
    }

    func testDrawInterpolationAndRedraw() throws {
        var pencil=PencilLine()
        pencil.add(x:0.35,y:0.7,first:true)
        XCTAssertNil(pencil.sample(4))
        pencil.add(x:0,y:0.2,first:true)
        pencil.add(x:0.65,y:0.9,first:false)
        pencil.add(x:0.98,y:0.1,first:false)
        let values=try XCTUnwrap(pencil.sample(4))
        XCTAssertTrue(MotionReport(line:[0,1,2,1],heights:values,tolerance:0.045).perfect)
        pencil.add(x:0.01,y:0.1,first:true)
        XCTAssertNil(pencil.sample(4))
    }

    @MainActor
    func testStudioDoesNotReplaceDailySession() throws {
        let suite=try XCTUnwrap(UserDefaults(suiteName:"v3Test"+UUID().uuidString))
        let player=ListeningPlayer()
        let trainer=Trainer(library:try Repertoire(),player:player,settings:suite)
        trainer.start(.follow)
        let id=try XCTUnwrap(trainer.round?.currentID)
        trainer.close()
        let st=trainer.studio
        for d in Drill.allCases {
            st.begin(d)
            st.changeSize(3)
            st.changeLength(true)
            XCTAssertFalse(st.canSubmit)
            st.submit()
            XCTAssertFalse(st.finished)
            XCTAssertEqual(st.size,d == .conduct ? 2:3)
            st.close()
        }
        XCTAssertEqual(trainer.round?.currentID,id)
        XCTAssertTrue(st.history.outcomes.isEmpty)
        st.begin(.conduct)
        XCTAssertTrue(TouchBoard(frame:.zero).isMultipleTouchEnabled)
        st.down(1,0.5)
        XCTAssertFalse(st.ready)
        st.down(0,0.5)
        XCTAssertTrue(st.ready)
        st.lift(1)
        XCTAssertFalse(st.ready)
        st.interrupt()
        XCTAssertFalse(st.engaged)
        XCTAssertFalse(st.finished)
        XCTAssertFalse(player.running)
    }

    func testCompleteAndPerHandResults() throws {
        var history=EnsembleHistory()
        let right=MotionReport(line:[0,1,0],heights:[0.5,0.6,0.5],tolerance:0.036)
        let left=MotionReport(line:[0,-1,0],heights:[0.5,0.5,0.6],tolerance:0.036)
        history.record(.conduct,hits:[true,false],reports:[right,left])
        let copy=try JSONDecoder().decode(EnsembleHistory.self,from:JSONEncoder().encode(history))
        XCTAssertEqual(copy.outcomes["Conduct"]?.hits,0)
        XCTAssertEqual(copy.hands["Left"]?.hits,1)
        XCTAssertEqual(copy.hands["Right"]?.hits,2)
    }
}
