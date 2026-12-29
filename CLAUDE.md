# Hear Every Voice

For the native iPhone app, start with [docs/IPHONE.md](docs/IPHONE.md) and [ios/README.md](ios/README.md). The following instructions cover the separate browser app.

Ear training for polyphonic listening. Static web app in `app/`: plain scripts, no framework, no build step.
Read `docs/UEBERGABE.md` first for status, decisions and next steps. Speak German with David; everything a user of the app sees is British English.

## Commands
- `npm start` serves the app on http://localhost:8080
- `npm test` runs the logic tests (about 5 minutes). Run it after any change to `music.js`, `pitch.js` or `scores.json`.
- `npm run test:browser` runs the browser tests (needs `npm install` and Chrome). Run it after any change to `app.js`, `staff.js`, `audio.js` or `index.html`. Screenshots land in `tests/e2e/shots/`; look at them after visual changes.

## Files in `app/js`, loaded in this order
- `glyphs.js` clef and accidental outlines
- `music.js` (`Music`) loads scores and invents tasks: `make(exercise, level)`. Exercises: count, moving, motion, follow, extract, subject, note, part
- `audio.js` (`Sound`) sampled instruments, tuning, temperaments, playback
- `pitch.js` (`Pitch`) pitch detection and scoring of a sung line
- `staff.js` (`Staff`) canvas score: coloured ribbons on a grand staff
- `app.js` screens, sessions, learning record, settings

## Score data
One record per piece in `scores.json`. 48 ticks are a quarter note. A voice is a flat list `start, duration, midi, step, …`; `step` is the written staff position (C4 = 0), so spelling is exact. Voices run from top to bottom. `theme.hits` lists subject entries as `[voice, start, end]`.
Never edit the file by hand. Add a piece in `tools/scores/read_notes.py` and `sources.csv`, then run `tools/scores/extract.sh`.

## Rules that must not break
- Before the answer, nothing on screen may reveal it: only the neutral sound wave is shown. The one exception is "Hold your part", where the singer sees the line up to level 6.
- A higher level removes help (louder target, stereo spread, different instruments). It never just makes the music faster.
- Never ask for something that needs perfect pitch. Give the starting note first.
- The four voice colours always mean voices and nothing else. The red stage shows music, the surface below holds words and controls.
- Only public domain or CC0 scores. No CC BY-SA and no non-commercial sources, because the app will be sold. Record every new source in `sources.csv` or `THIRD_PARTY.md`.
- Saved progress must survive updates. Key: `heareveryvoice.v4`. `upgrade()` in `app.js` still reads the older `polyphon.*` keys.
- The microphone signal is analysed on the device and never stored or sent.
- The app must work at 375 px width, in light and dark mode, and by keyboard.
- Ship the Salamander credit (CC BY 3.0) and the font licences with every release.

## Hooks for running inside Claude
The app also runs as a claude.ai artifact. `window.claude` is only used in `connect()` and `desktop()` and is always guarded; the manifest script, `<claude-comment>` and `<claude-share>` in `index.html` do nothing elsewhere. Remove them once the app has its own accounts.
