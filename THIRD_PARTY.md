# Third-party material

| Part | Source | Licence | What it asks for |
|---|---|---|---|
| 64 scores in `app/data/scores.json` | Mutopia Project, https://github.com/MutopiaProject/MutopiaProject | CC0 1.0, stated in every source file | Nothing. We credit the project anyway. `tools/scores/sources.csv` lists each file and typesetter. |
| `app/sound/piano.mp3` | Salamander Grand Piano by Alexander Holm, via npm `@audio-samples/piano-velocity8` 1.0.5 | CC BY 3.0, https://creativecommons.org/licenses/by/3.0/ | Credit, link to the licence, note of changes. The notes were trimmed, levelled and joined into one file. |
| All other files in `app/sound/` | Versilian Studios Chamber Orchestra 2 Community Edition, https://github.com/sgossner/VSCO-2-CE | CC0 1.0 | Nothing |
| Clefs and accidentals in `app/js/glyphs.js` | Bravura, © Steinberg Media Technologies GmbH | SIL OFL 1.1, `licences/Bravura-OFL.txt` | Ship the licence text |
| `app/fonts/` | Schibsted Grotesk | SIL OFL 1.1, `licences/Schibsted-Grotesk-OFL.txt` | Ship the licence text |

The npm package of the piano recordings names MIT for itself. Treat the recordings as CC BY 3.0, as their author licensed them.

Before the app is sold, have a lawyer confirm this list.

## Native iPhone app and listening demos

The iPhone app uses [37 CC0 scores from the web collection](ios/Checks/sources.csv). Its additional Bach transcriptions use the nineteenth-century Bach-Gesellschaft editions. See the [score notes](ios/README.md#herkunft) and the [sources for the 20 exam excerpts](ios/Checks/EncodeTrials.py). The Bravura licence is bundled in [the app resources](ios/HearEveryVoice/Resources/Bravura-OFL.txt). The app synthesises its own audio. The standalone exercises and rendered examples in [prototypes/](prototypes/) are separate from the browser app's sampled instruments.
