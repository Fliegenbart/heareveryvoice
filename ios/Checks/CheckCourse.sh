#!/bin/bash
# Model-only exercise of the shipped Swift code. Audio completion is simulated.
set -eu
cd "$(dirname "$0")/.."
check_dir="$(mktemp -d -t BachCourseCheck)"
cp HearEveryVoice/Resources/{BachCourse,Questions,Library,BWV847}.json "$check_dir/"
sed -n '/^struct Note:/,/^}/p' HearEveryVoice/Chorale.swift > "$check_dir/Types.swift"
sed -n '/^enum Stops:/,/^enum StemRenderer/ { /^enum StemRenderer/!p; }' HearEveryVoice/ListeningPlayer.swift >> "$check_dir/Types.swift"
sed '/^struct Lesson {/,$d' HearEveryVoice/Repertoire.swift > "$check_dir/Bundle.swift"
xcrun swiftc -parse-as-library Checks/StateCheck.swift "$check_dir/Bundle.swift" "$check_dir/Types.swift" HearEveryVoice/{BachCourse,BachCoach,BachRouting,ConductAnalysis,LongNotes,TrioScore,TrioStudy}.swift -o "$check_dir/CourseCheck"
"$check_dir/CourseCheck" "$@"
