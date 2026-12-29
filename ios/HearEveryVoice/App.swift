import SwiftUI
import AVFoundation

@main
struct HearEveryVoiceApp: App {
    @State private var model: Rehearsal?
    @State private var trainer: Trainer?
    @State private var explorer: Explorer?
    @State private var bach: BachCourse?
    @State private var failed = false
    var body: some Scene {
        WindowGroup {
            Group {
                if let model, let trainer, let explorer, let bach { Root(model: model, trainer: trainer, explorer: explorer, bach: bach) }
                else if failed {
                    ContentUnavailableView("Couldn’t open the chorale", systemImage: "music.note",
                        description: Text("Please reinstall the app to restore its score."))
                } else {
                    Velvet().ignoresSafeArea().overlay { ProgressView().tint(Color.ivory) }
                        .task {
                            do {
                                let music = try Repertoire()
                                let player = ListeningPlayer()
                                bach = try BachCourse(library:music,player:player)
                                trainer = Trainer(library:music,player:player)
                                explorer = Explorer(library:music,player:player)
                                model = try Rehearsal(music:Chorale())
                            } catch { failed = true }
                        }
                }
            }.tint(Color.wine)
        }
    }
}

private struct Root: View {
    @Bindable var model: Rehearsal
    @Bindable var trainer: Trainer
    let explorer: Explorer
    let bach: BachCourse
    @State private var current = Room.bach
    @Environment(\.scenePhase) var phase
    private var atHome: Bool {
        switch current {
        case .bach: !bach.trio.active && bach.index == nil && bach.topic == nil && bach.sustained == nil
        case .train: !trainer.visible && !trainer.studio.open
        case .explore: explorer.piece == nil
        case .sing: !model.inside
        }
    }
    private func silence() {
        bach.interrupt()
        trainer.studio.interrupt()
        explorer.pause()
        trainer.stop()
        model.stop()
    }
    private func interrupt() {
        if trainer.player.running { silence(); model.fail(PracticeError.interruption) }
        else { bach.interrupt(); model.interrupt() }
    }
    var body: some View {
        Group {
            switch current {
            case .bach:
                BachRoom(course:bach)
            case .train:
                if trainer.studio.open {
                    StudioScreen(studio:trainer.studio)
                } else if trainer.visible, let log = trainer.round {
                    if trainer.complete { RoundEnd(trainer:trainer,log:log) }
                    else if let task = trainer.lesson {
                        LessonScreen(trainer:trainer,lesson:task,round:log)
                            .id("\(log.index)-\(trainer.answered)")
                    }
                } else { Landing(trainer:trainer) }
            case .explore:
                if let work = explorer.piece { ListeningRoom(model:explorer,work:work) }
                else { LibraryShelf(model:explorer) }
            case .sing:
                if model.inside { PracticeView(model:model) }
                else { VoicePicker(model:model) }
            }
        }
        .safeAreaInset(edge:.bottom,spacing:0) {
            if atHome { RoomBar(current:$current) }
        }
        .onChange(of:current) { _,_ in silence() }
        .onChange(of:trainer.player.error) { _, error in
            if let error { bach.interrupt(); model.message = error; model.notice = .error; trainer.player.error = nil }
        }
        .sheet(isPresented:$trainer.profile) { ListeningProfile(trainer:trainer) }
        .background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink)
        .preferredColorScheme(current == .bach && atHome ? .light : .dark)
        .sheet(item: $model.panel) { panel in
            SettingsPanel(model: model, panel: panel).preferredColorScheme(.light)
        }
        .alert(item: $model.notice) { notice in
            switch notice {
            case .connection:
                Alert(title: Text("Headphones recommended"),
                      message: Text("The microphone may pick up the backing parts on speaker. For clearer feedback, connect headphones first."),
                      primaryButton: .default(Text("Sing anyway")) { model.play(.sing, acceptSpeaker: true) },
                      secondaryButton: .cancel())
            case .quiet:
                Alert(title: Text("Too little voice to score"),
                      message: Text("Move closer to the microphone and sing on a steady vowel. This attempt hasn’t been saved."),
                      primaryButton: .default(Text("Try again")) { model.play(.sing) },
                      secondaryButton: .cancel())
            case .permission:
                Alert(title: Text("Microphone access is off"), message: Text(PracticeError.permission.localizedDescription),
                      primaryButton: .default(Text("Open Settings")) {
                          if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                      }, secondaryButton: .cancel())
            case .error:
                Alert(title: Text("Practice paused"), message: Text(model.message), dismissButton: .default(Text("OK")))
            }
        }
        .onChange(of: phase) { _, value in
            if value == .background { silence() }
            else if value == .inactive { trainer.studio.interrupt(); bach.interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { n in
            if let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
               raw == AVAudioSession.InterruptionType.began.rawValue { interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { n in
            guard let raw = n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let reason = AVAudioSession.RouteChangeReason(rawValue: raw) else { return }
            if reason == .oldDeviceUnavailable || reason == .newDeviceAvailable { interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.mediaServicesWereResetNotification)) { _ in
            interrupt()
        }
    }
}

struct SettingsPanel: View {
    @Bindable var model: Rehearsal
    let panel: Panel
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List {
                switch panel {
                case .information: information
                case .sound: sound
                case .phrases: phrases
                }
            }
            .scrollContentBackground(.hidden).background(Color.paper)
            .navigationTitle(panel == .information ? "Hear Every Voice" : panel == .sound ? "Practice settings" : "Choose a passage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(Color.wine).presentationDragIndicator(.visible)
    }
    private var information: some View {
        Group {
            Section("Your first rehearsal") {
                Text("Choose your voice. Listen to the quartet, learn your part on its own, then sing it while the other parts play. Use any vowel or hum.")
                Text("Each coloured line follows one voice. Read from left to right. Higher lines mean higher notes. Longer bars mean longer notes.")
                Text("Tap the phrase title to choose a single bar or hear the whole chorale. Change speed with the metronome.")
            }
            Section("On this iPhone") {
                Text("The microphone is only used when you choose to sing with feedback. Audio is analysed in memory, never saved or sent. Your training, favourites, settings and best phrase scores stay on this device.")
            }
            Section("Music and notation") {
                Text("J. S. Bach · Aus meines Herzens Grunde, BWV 269. Breitkopf collection, 1784, No. 1. Mutopia transcription by Laurent Ducos, CC0. The library includes 37 scores from Mutopia (CC0) and BWV 528/2 from Bach-Gesellschaft XV, W. Rust, Leipzig 1867, pp. 43–46, with simplified ornaments. BWV 847 in the course follows Bach-Gesellschaft XIV, 1866. Sound generated on this device.")
                NavigationLink("Bravura licence") {
                    ScrollView {
                        Text(licence).font(.footnote).textSelection(.enabled).padding()
                    }.navigationTitle("SIL Open Font Licence")
                }
            }
        }
    }
    private var licence: String {
        guard let url = Bundle.main.url(forResource: "Bravura-OFL", withExtension: "txt") else { return "" }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }
    private var sound: some View {
        Group {
            Section("Tempo") {
                Stepper("\(model.bpm) beats per minute", value: $model.bpm, in: 48...100, step: 4)
                Button("Restore original tempo") { model.bpm = 80 }
            }
            Section {
                Stepper("\(model.correctionMS) ms", value: $model.correctionMS, in: -150...350, step: 25)
                Button("Reset timing") { model.correctionMS = 0 }
            } header: { Text("Timing correction") } footer: {
                Text("Leave this at zero unless your headphones introduce a delay. A positive value shifts detected notes earlier for scoring.")
            }
            Section("Feedback") {
                Text("We check the middle of each note, allowing small changes in pitch and octave. The microphone signal stays on this device.")
                Button("Try sample feedback") { dismiss(); model.exampleReport() }
            }
        }
    }
    private var phrases: some View {
        Group {
            Section {
                Button { dismiss(); model.play(.whole) } label: { Label("Play full chorale", systemImage: "play.fill") }
            }
            Section("Phrases  ·  " + model.voice.name) {
                ForEach(Passage.phrases.indices, id: \.self) { i in
                    Button { model.show(i); dismiss() } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Phrase \(i + 1)").font(.headline)
                                Text(Passage.phrases[i].label).font(.caption).foregroundStyle(Color.muted)
                            }
                            Spacer()
                            if let value = model.record(for: i) { Text("Best \(value)%").font(.subheadline) }
                            if i == model.phrase && !model.focus { Image(systemName: "checkmark") }
                        }
                    }
                }
            }
            Section("Single bar  ·  Phrase \(model.phrase + 1)") {
                ForEach(Array(Passage.phrases[model.phrase].bars), id: \.self) { bar in
                    Button { model.show(model.phrase, bar: bar); dismiss() } label: {
                        HStack {
                            Text(bar == 1 ? "Bar 1 with upbeat" : "Bar \(bar)")
                            Spacer()
                            if model.focus && model.score.span == Passage.bar(bar) { Image(systemName: "checkmark") }
                        }
                    }
                }
            }
        }
    }
}
