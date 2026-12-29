import XCTest
final class TouchCheck: XCTestCase {
    func capture(_ name:String) {
        let photo=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        photo.name=name
        photo.lifetime = .keepAlways
        add(photo)
    }

    @MainActor
    func testConductWithTwoSimulatedFingers() {
        let app=XCUIApplication()
        app.launch()
        app.buttons["Train"].tap()
        XCTAssertTrue(app.buttons["Conduct"].waitForExistence(timeout:18))
        app.buttons["Conduct"].tap()
        let pad=app.descendants(matching:.any)["conductor.board"].firstMatch
        guard pad.waitForExistence(timeout:6) else { print(app.debugDescription);XCTFail("Missing board");return }
        print("Touch board frame",pad.frame)
        pad.pinch(withScale:0.22,velocity:-0.085)
        capture("Conduct end")
        let done=app.buttons["New phrase"]
        if !done.waitForExistence(timeout:4) {
            print(app.debugDescription)
            pad.rotate(.pi*0.68,withVelocity:0.24)
            capture("Conduct rotation")
        }
        XCTAssertTrue(done.waitForExistence(timeout:5))
        if done.exists {
            app.buttons["All voices"].tap()
            done.tap()
            XCTAssertTrue(pad.waitForExistence(timeout:4))
        }
    }

    @MainActor
    func testTraceTwoDrawings() {
        let app=XCUIApplication()
        app.launch()
        app.buttons["Train"].tap()
        app.buttons["Draw the Voices"].tap()
        app.buttons["2 voices"].tap()
        app.buttons["Listen"].tap()
        for name in ["Upper","Lower"] {
            let pad=app.descendants(matching:.any)["Draw "+name].firstMatch
            guard pad.waitForExistence(timeout:16) else {print(app.debugDescription);XCTFail("No strip");return}
            let start=pad.coordinate(withNormalizedOffset:CGVector(dx:0.05,dy:0.66))
            let end=pad.coordinate(withNormalizedOffset:CGVector(dx:0.94,dy:0.3))
            start.press(forDuration:0.15,thenDragTo:end)
        }
        capture("Drawn")
        let done=app.buttons["Check all voices"]
        XCTAssertTrue(done.isEnabled)
        if done.isEnabled { done.tap();capture("Checked");XCTAssertTrue(app.buttons["New phrase"].waitForExistence(timeout:5)) }
    }
}
final class QuizCheck: XCTestCase {
    @MainActor
    func testAllThreeVoiceQuizzes() {
        let app=XCUIApplication()
        app.launch()
        app.buttons["Train"].tap()
        for (index,title) in ["Parallel Motion","Freeze","Double Error","Inner Hearing"].enumerated() {
            let item=app.buttons[title]
            guard item.waitForExistence(timeout:15) else { XCTFail("No "+title);return }
            if !item.isHittable { app.swipeUp() }
            item.tap()
            guard app.buttons["3 voices"].waitForExistence(timeout:8) else { XCTFail("Cannot choose voices in "+title);print(app.debugDescription);return }
            app.buttons["3 voices"].tap()
            app.buttons[index<2 ? "Listen":"Compare both"].tap()
            let done=app.buttons["Check all voices"]
            guard done.waitForExistence(timeout:23) else { XCTFail("Cannot answer "+title);print(app.debugDescription);return }
            let photo=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
            photo.name=title+" choices"
            photo.lifetime = .keepAlways
            add(photo)
            for i in 0...2 {
                let key=index == 2 ? i+1 : i%2
                let choice=app.buttons["choice-\(i)-\(key)"]
                if index==2 && i==2 {continue}
                if choice.exists { choice.tap() }
            }
            guard done.isEnabled else {print(app.debugDescription);XCTFail("Incomplete answers for "+title);return}
            done.tap()
            XCTAssertTrue(app.buttons["New phrase"].waitForExistence(timeout:7))
            let photo2=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
            photo2.name=title+" result"
            photo2.lifetime = .keepAlways
            add(photo2)
            app.buttons["Back to training"].tap()
        }
    }
}

final class BachFlow: XCTestCase {
    @MainActor private func save(_ name:String) {
        let photo=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        photo.name=name
        photo.lifetime = .keepAlways
        add(photo)
    }

    @MainActor private func hit(_ id:String,_ app:XCUIApplication,timeout:Double=12) {
        let b=app.buttons[id].firstMatch
        guard b.waitForExistence(timeout:timeout) else {
            save("Missing-"+id); XCTFail("Missing "+id); return
        }
        if !b.isHittable { app.swipeUp() }
        b.tap()
    }

    @MainActor func testExam() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["exam.open"].waitForExistence(timeout:35))
        save("Home6")
        hit("exam.open",app)
        XCTAssertTrue(app.buttons["exam.profile"].waitForExistence(timeout:15))
        save("Overview6")
        hit("exam.practice.Freeze",app)
        hit("exam.play",app)
        hit("exam.shape.0.0",app,timeout:20)
        hit("exam.shape.1.1",app)
        XCTAssertFalse(app.buttons["exam.submit"].isEnabled)
        hit("exam.shape.2.2",app)
        save("Answer6")
        hit("exam.submit",app)
        hit("exam.solo.1",app)
        save("Score6")
        hit("exam.done",app)
        hit("exam.practice.Missing Voice",app)
        hit("exam.play",app)
        hit("exam.missing.0",app,timeout:26)
        hit("exam.shape.3.2",app)
        hit("exam.submit",app)
        hit("exam.done",app)
        hit("exam.practice.Surprise",app)
        hit("exam.play",app)
        XCTAssertTrue(app.buttons["exam.mic"].waitForExistence(timeout:20))
        save("Surprise6")
        let shape=app.buttons.matching(NSPredicate(format:"identifier BEGINSWITH 'exam.shape.'")).firstMatch
        shape.tap()
        hit("exam.submit",app)
        hit("exam.done",app)
        hit("exam.practice.Conduct Blind",app)
        hit("exam.play",app)
        let pad=app.descendants(matching:.any)["exam.pad"].firstMatch
        XCTAssertTrue(pad.waitForExistence(timeout:10))
        save("Conduct6")
        pad.pinch(withScale:0.22,velocity:-0.085)
        hit("exam.shape.1.1",app,timeout:17)
        hit("exam.submit",app)
        hit("exam.done",app)
        hit("exam.history",app)
        save("Progress6")
        hit("exam.back",app)
        hit("exam.next",app)
        hit("exam.play",app)
        hit("exam.shape.0.2",app,timeout:20)
        hit("exam.shape.1.1",app)
        hit("exam.shape.2.0",app)
        hit("exam.submit",app)
        XCTAssertTrue(app.buttons["exam.continue"].waitForExistence(timeout:8))
        app.terminate()
        app.launch()
        hit("exam.open",app,timeout:28)
        XCTAssertTrue(app.staticTexts["Als Nächstes · Missing Voice"].waitForExistence(timeout:10))
        hit("exam.history",app)
        save("History6")
    }

    @MainActor func testTrio() {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["trio.start"].waitForExistence(timeout:30))
        save("Start52")
        hit("trio.plan",app)
        XCTAssertTrue(app.buttons["trio.step.0"].waitForExistence(timeout:8))
        save("Plan52")
        hit("trio.step.0",app)
        XCTAssertTrue(app.buttons["trio.play"].waitForExistence(timeout:7))
        save("Horen52")
        hit("trio.play",app)
        hit("trio.impression.0",app,timeout:28)
        save("Eindruck52")
        hit("trio.list",app)
        hit("trio.step.7",app)
        hit("trio.play",app)
        hit("trio.answer.0.0",app)
        hit("trio.answer.1.2",app)
        XCTAssertFalse(app.buttons["trio.check"].isEnabled)
        hit("trio.answer.2.1",app)
        save("Drei52")
        hit("trio.check",app)
        XCTAssertTrue(app.buttons["trio.next"].waitForExistence(timeout:7))
        save("Ergebnis52")
        hit("trio.solo.1",app)
        hit("trio.stop",app)
        hit("trio.next",app)
        let board=app.descendants(matching:.any)["bach.board"].firstMatch
        XCTAssertTrue(board.waitForExistence(timeout:7))
        save("Dirigieren52")
        hit("trio.back",app)
        hit("trio.start",app)
        XCTAssertTrue(board.waitForExistence(timeout:6))
        hit("trio.list",app)
        hit("trio.step.6",app)
        hit("trio.play",app)
        hit("trio.gap",app,timeout:20)
        hit("trio.answer.0.2",app,timeout:17)
        hit("trio.check",app)
        XCTAssertTrue(app.buttons["trio.next"].waitForExistence(timeout:6))
        save("Luecke52")
        hit("trio.back",app)
        hit("bach.first",app)
        XCTAssertTrue(app.buttons["bach.back"].waitForExistence(timeout:6))
    }

    @MainActor func testAndante() {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["bach.held"].waitForExistence(timeout:35))
        save("AndanteStart")
        hit("bach.held",app)
        XCTAssertTrue(app.buttons["held.start"].waitForExistence(timeout:10))
        save("Andante")
        hit("held.pitch",app)
        hit("held.start",app)
        let pad=app.descendants(matching:.any)["held.pad"].firstMatch
        XCTAssertTrue(pad.waitForExistence(timeout:8))
        save("Halten")
        pad.press(forDuration:2.7)
        XCTAssertTrue(app.buttons["held.answer.1"].waitForExistence(timeout:13))
        save("Bassfrage")
        hit("held.answer.1",app)
        XCTAssertTrue(app.buttons["held.gap"].waitForExistence(timeout:8))
        save("Haltedauer")
        hit("held.gap",app)
        hit("held.next",app)
        hit("held.conduct",app)
        XCTAssertTrue(app.descendants(matching:.any)["bach.board"].firstMatch.waitForExistence(timeout:8))
        save("AndanteConduct")
        hit("bach.back",app)
        hit("bach.held",app)
        hit("held.full",app)
        XCTAssertTrue(app.buttons["bach.concert"].waitForExistence(timeout:12))
        save("Sonate")
        hit("bach.back",app)
        hit("Explore",app)
        hit("Organ",app)
        save("Orgel")
    }

    @MainActor func testAcademy() {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["bach.first"].waitForExistence(timeout:24))
        save("Start")
        hit("bach.Akademie",app)
        XCTAssertTrue(app.buttons["bach.topic.imitation"].waitForExistence(timeout:6))
        save("Akademie")
        hit("bach.topic.imitation",app)
        hit("academy.listen",app)
        hit("academy.answer.0",app,timeout:20)
        save("Imitation")
        hit("Zurück",app)
        hit("bach.Hörprofil",app)
        XCTAssertTrue(app.buttons["Fertig"].waitForExistence(timeout:6))
        save("Profil")
        hit("Fertig",app)
        hit("bach.Heute",app)
        XCTAssertTrue(app.buttons["bach.daily"].waitForExistence(timeout:6))
        save("Heute")
        hit("bach.daily",app)
        hit("bach.back",app)
    }

    @MainActor func testFirst() {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launch()
        hit("bach.steps",app,timeout:24)
        hit("bach.step.0",app)
        XCTAssertTrue(app.buttons["bach.concert"].waitForExistence(timeout:6))
        save("Auftakt")
        hit("bach.concert",app)
        hit("bach.concert",app)
        hit("bach.skip",app)
        save("Singen")
        hit("Mit Lücke",app)
        hit("bach.next",app,timeout:18)
        hit("bach.back",app)
        hit("bach.steps",app)
        hit("bach.step.9",app)
        let board=app.descendants(matching:.any)["bach.board"].firstMatch
        XCTAssertTrue(board.waitForExistence(timeout:6))
        save("Blind")
        board.rotate(.pi*0.68,withVelocity:0.21)
        XCTAssertTrue(app.buttons["bach.focus"].waitForExistence(timeout:7))
        save("Auswertung")
        hit("bach.focus",app)
        hit("bach.retry",app)
        hit("bach.back",app)
        hit("bach.steps",app)
        hit("bach.step.11",app)
        XCTAssertTrue(board.waitForExistence(timeout:6))
        board.rotate(.pi*0.68,withVelocity:0.20)
        XCTAssertTrue(app.buttons["bach.transfer.1"].waitForExistence(timeout:8))
        save("Transfer")
        hit("bach.transfer.1",app)
        hit("bach.next",app)
        hit("bach.skip",app)
        hit("bach.finish",app)
        XCTAssertTrue(app.buttons["bach.first"].waitForExistence(timeout:9))
    }

    @MainActor
    func testLessonThroughAllModes() {
        let app = XCUIApplication()
        app.launch()
        func photo(_ name:String) {
            let item = XCTAttachment(screenshot:XCUIScreen.main.screenshot())
            item.name = name
            item.lifetime = .keepAlways
            add(item)
        }
        func hit(_ id:String, timeout:Double = 10) {
            let item = app.buttons[id]
            guard item.waitForExistence(timeout:timeout) else {
                photo("missing-"+id); XCTFail("Missing "+id); return
            }
            if !item.isHittable { app.swipeUp() }
            item.tap()
        }
        continueAfterFailure = false
        hit("bach.lesson.2",timeout:20)
        hit("bach.listen")
        hit("bach.answer.0",timeout:16)
        photo("Listening")
        hit("bach.next")
        let board = app.descendants(matching:.any)["bach.board"].firstMatch
        guard board.waitForExistence(timeout:6) else { XCTFail("Follow");return }
        photo("Follow")
        board.press(forDuration:6.8)
        hit("bach.next")
        guard board.waitForExistence(timeout:6) else { XCTFail("Conduct");return }
        hit("bach.passage")
        photo("Passage")
        hit("Üben")
        photo("Two fingers")
        board.rotate(.pi*0.68,withVelocity:0.24)
        guard app.buttons["bach.next"].waitForExistence(timeout:6) else {
            photo("No trace");XCTFail("Conduct did not finish");return
        }
        photo("Trace")
        hit("bach.next")
        photo("Subject")
        let upper = app.buttons["bach.tap.0"]
        let lower = app.buttons["bach.tap.1"]
        hit("bach.theme")
        upper.tap()
        Thread.sleep(forTimeInterval:1.55)
        if lower.exists && lower.isEnabled { lower.tap() }
        XCTAssertTrue(app.buttons["bach.next"].waitForExistence(timeout:12))
        photo("Handover")
        hit("bach.menu")
        hit("Ganzes Stück")
        hit("bach.concert")
        photo("Concert")
        hit("bach.back")
        hit("Train")
        XCTAssertTrue(app.buttons["Conduct"].waitForExistence(timeout:8))
        hit("Explore")
        hit("Sing")
        hit("Bach")
        XCTAssertTrue(app.buttons["bach.resume"].waitForExistence(timeout:8))
    }
}
