import Foundation

extension BachCourse {
    func saveJournal() {
        settings.set(try? JSONEncoder().encode(journal),forKey:"bach.v5.journal")
    }
    var releaseOpacity: Double {
        if audio == .demo { return 1 }
        switch aid {
        case .guided: return 1
        case .fade: return max(0,min(1,(0.46-player.tick/Double(range.count))*7))
        case .blind,.transfer: return 0
        }
    }
    var transferSpan: Range<Int>? {
        if row.work == "bwv528ii" { return 6720..<7296 }
        if row.work == "inv8" { return 2304..<2592 }
        let width = min(row.motion.count,score.bar*4)
        guard score.end > width else { return nil }
        var previous:Range<Int>?
        for start in stride(from:score.barStart(2),through:score.end-width,by:score.bar) {
            let span=start..<(start+width)
            if lessons.contains(where: { $0.work == row.work && $0.hearing.overlaps(span) }) { continue }
            let parts=score.cut(lanes,span.lowerBound,span.upperBound)
            if parts.allSatisfy({ part in Set(part.map(\.m)).count>=4 && part.reduce(0){$0+$1.d}>=width*2/3 }) {
                if !journal.seenTransfers.contains("\(index ?? 0)-\(start)") { return span }
                previous=span
            }
        }
        return previous
    }
    var focusSpan: Range<Int> {
        let start = chart.lowerBound, end = chart.upperBound
        var tick = report?.spot ?? row.focus[0]
        if mode == .theme {
            tick = entryResults.first(where: { $0.tapped != $0.event.lane })?.event.tick ?? row.entries[0].tick
        }
        let a = max(start,min(tick-72,end-144))
        return a..<min(end,max(a+120,tick+96))
    }
    var isRepeat: Bool { journal.seenTransfers.contains("\(index ?? 0)-\(range.lowerBound)") }
    var lessonPosition: String {
        if trio.active { return "Andante  ·  "+trio.positionText }
        if let stage { return "Hörstunde  ·  \(stage.rawValue+1) / \(FirstStage.allCases.count)" }
        if !daily.isEmpty { return "Heute  ·  \(dailyIndex+1) / \(daily.count)" }
        return "Kapitel \(step)  ·  BWV \(row.bwv)"
    }
    var boardAdvice:String {
        if trio.active { return trio.step.instruction }
        if stage == .model { return "Schau auf die Abstände. Wo die Kreise auf gleicher Höhe ankommen, hörst du für einen Moment nur ein F." }
        if mode == .follow && aid.independent { return "Führe die gewählte Stimme nach Gehör. Zeige die großen Bögen, auch wenn die anderen Stimmen übernehmen." }
        if aid == .transfer { return "Beide Felder bleiben leer. Zeige die großen Bögen und höre, wie sich der Abstand der Stimmen verändert." }
        if aid == .blind { return "Beginne links tief und rechts hoch. Hör auf beide Stimmen und führe ihre Bögen aus dem Gedächtnis und nach Gehör." }
        if aid == .fade { return "Die Kreise verschwinden nach dem ersten Teil. Führe die Linien nach Gehör weiter, ohne die Finger abzuheben." }
        if mode == .follow { return "Gleite mit deiner Stimme auf und ab. Bleib bei ihr, auch wenn eine andere Stimme die Figur übernimmt." }
        return explanation
    }
    func switchAid(_ a:Aid) {
        guard mode.gesture, !engaged else { return }
        let wasTransfer = aid == .transfer
        let span = a == .transfer ? transferSpan : nil
        if a == .transfer && span == nil { return }
        repeatGesture()
        if let span { range = span }
        else if wasTransfer { range = row.motion }
        aid = a
    }
    func beginStage(_ step: FirstStage) {
        stop(); stageList=false; daily = []; todayDone=false; stage=step; topic=nil
        journal.session=step.rawValue
        present(step.task)
        if step == .model || step == .hands { rate = 0.65 }
        else if step == .opening || step == .release { rate = 0.8 }
        if step == .model { play(.demo) }
    }
    func beginDaily() {
        stage=nil; todayDone=false; dailyIndex=0; daily=journal.plan(lessons)
        if let first=daily.first { presentDaily(first) }
    }
    func presentDaily(_ job:PracticeTask) {
        present(job)
        if let m=journal.memory[job.id], !m.passed {
            rate = m.attempts > 2 ? 0.55 : 0.65
        } else { rate=0.8 }
    }
    func answerTransfer(_ answer:Int) {
        guard transferPending, !reviewed else { return }; stop()
        transferAnswer=answer; transferPending=false; complete()
    }
    func retry() {
        if mode.gesture {
            if attempt?.passed == false { rate = rate>0.8 ? 0.8 : (rate>0.65 ? 0.65 : 0.55) }
            repeatGesture()
        } else if let i=index { present(PracticeTask(lesson:i,mode:mode)) }
    }
    func startTopic(_ item:AcademyTopic) {
        leave(); topic=item; topicHeard=false; topicAnswer=nil; topicReference=false
    }
    func answerTopic(_ answer:Int) {
        guard let topic, topicHeard, topic.comparison == nil || topicReference, topicAnswer == nil else { return }
        stop(); topicAnswer = answer
        if answer == topic.correct { journal.academy.insert(topic.id); saveJournal() }
    }
    func practiceTopic(_ item:AcademyTopic) {
        leave(); present(item.task)
        if item.id == "suspension" { select(span:item.span,voices:[3,1]) }
        if item.id == "pedal" { select(span:item.span,voices:[3,0]) }
    }
    func evaluateAttempt() -> EarAttempt {
        let i=index ?? 0
        let task = PracticeTask(lesson:i,mode:mode,aid:mode.gesture ? aid : .blind)
        var skills = [ListeningAbility:Bool]()
        let supported = mode.gesture && !aid.independent
        var passed = false
        var note = row.finding
        switch mode {
        case .whole:
            passed = choice == row.yes
            skills[.relations] = passed
            note=passed ? row.finding : "Hörfrage noch einmal versuchen"
        case .follow,.conduct:
            if let report {
                passed=report.accepted
                note=report.title
                for line in report.lines {
                    let skill:ListeningAbility = line.voice == 0 ? .top : line.voice == row.voices.count-1 ? .bass : .inner
                    skills[skill]=line.passed
                }
                if report.lines.count == 2 { skills[.pair]=report.accepted }
                if report.contrary>0 { skills[.contrary] = !report.mirrored && report.contraryHits*2>=report.contrary }
                if report.encounter != nil { skills[.together]=report.met && !report.mirrored && report.lines.allSatisfy(\.moved) }
                if stage == .transfer {
                    skills[.relations] = transferAnswer == 1
                    passed = passed && transferAnswer == 1
                    if transferAnswer != 1 { note="Begegnung noch einmal hören" }
                }
                if aid == .transfer { skills[.transfer]=passed }
            }
        case .theme:
            passed = marks.count == row.entries.count && entryResults.count == row.entries.count &&
                entryResults.allSatisfy { $0.tapped == $0.event.lane }
            skills[.theme]=passed
            note=passed ? "Alle Einsätze erkannt" : "Einsätze nachhören"
        case .concert:
            passed = true; note="Ganzes Stück gehört"
        }
        return EarAttempt(date:Date(),task:task,key:keyFor(i,mode),supported:supported,passed:passed,skills:skills,
                          from:chart.lowerBound,to:chart.upperBound,comment:note)
    }
}
