# Hear Every Voice

Ear training for polyphonic listening. You learn to follow one line while two or three others move around it, with real music by Bach, Mendelssohn, Titelouze, Janequin and classic hymns.

Made for choir singers, organists, music students and curious listeners.

## Run it

```
npm start            # http://localhost:8080
```

The app is plain HTML, CSS and JavaScript in `app/`. There is no build step and no runtime dependency. The microphone needs `localhost` or HTTPS.

## Test it

```
npm test               # pitch detection, scoring of sung lines, 32,000 generated tasks (about 5 minutes)
npm install            # once, for the browser tests
npm run test:browser   # needs Chrome; set CHROME_PATH if it is not found
```

## Where things are

| Path | Content |
|---|---|
| `app/` | The app, ready to be served as it is |
| `tests/` | Unit and browser tests |
| `tools/scores/` | Rebuilds `app/data/scores.json` from the Mutopia Project |
| `tools/sounds/` | Rebuilds `app/sound/*.mp3` from the original recordings |
| `docs/UEBERGABE.md` | Status, decisions and next steps (German) |
| `CLAUDE.md` | Working rules for Claude Code |
| `THIRD_PARTY.md`, `licences/` | Music, sounds and fonts by others |

All rights reserved, except for the third-party parts listed in `THIRD_PARTY.md`.
