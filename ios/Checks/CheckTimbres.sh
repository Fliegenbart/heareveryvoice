#!/bin/bash
# Render the first three measures of BWV 779 with the same renderer as on iOS.
set -eu
cd "$(dirname "$0")/.."
d="$(mktemp -d -t BachTimbres)"
cp HearEveryVoice/Resources/{Library,Questions}.json "$d/"
sed -n '/^struct Note:/,/^}/p' HearEveryVoice/Chorale.swift > "$d/Notes.swift"
sed '/^struct Lesson {/,$d' HearEveryVoice/Repertoire.swift > "$d/Library.swift"
sed '/^@Observable @MainActor/,$d' HearEveryVoice/ListeningPlayer.swift > "$d/Render.swift"
xcrun clang -O2 -c HearEveryVoice/Pipes.c -o "$d/Pipes.o"
xcrun swiftc -parse-as-library -import-objc-header HearEveryVoice/Pipes.h "$d/Pipes.o" "$d/"*.swift Checks/TimbreCheck.swift -o "$d/TimbreCheck"
"$d/TimbreCheck"
echo "PCM Float32, mono, 44100 Hz: $d"
