#!/bin/bash
# Rebuilds app/data/scores.json from the Mutopia Project's LilyPond files.
# Usage: tools/scores/extract.sh /path/to/MutopiaProject
# Needs: pip install lilypond. Sources: https://github.com/MutopiaProject/MutopiaProject (commit 6cf8b654c687601ac4d1142184ace165f72d8cb8)
set -e
HERE=$(cd "$(dirname "$0")" && pwd); MUTOPIA=$(cd "${1:?path to a MutopiaProject checkout}" && pwd); OUT=$HERE/build; TMP=$(mktemp -d)
BIN=${LILYPOND_BIN:-$(python3 -c 'import lilypond,os;print(os.path.dirname(lilypond.executable()))' 2>/dev/null || dirname "$(command -v lilypond)")}
mkdir -p "$OUT"
one() { local src=$1 dir name; name=$(basename "$src" .ly); dir=$TMP/$name; mkdir -p "$dir"; cp -r "$(dirname "$MUTOPIA/$src")/." "$dir"
  cd "$dir"; python3 "$BIN/convert-ly" -e "$name.ly" >/dev/null 2>&1 || true
  "$BIN/lilypond" --loglevel=ERROR -dinclude-settings="$HERE/logger.ly" -dbackend=null -dno-point-and-click -o "$TMP/out_$name" "$name.ly" >"$OUT/$name.log" 2>&1 || true; }
python3 -c 'import csv,sys;[print(r["path"]) for r in csv.DictReader(open(sys.argv[1]))]' "$HERE/sources.csv" | while read -r f; do echo "$f"; one "$f" </dev/null; done
python3 "$HERE/read_notes.py" && python3 "$HERE/write_scores.py"; rm -rf "$TMP"
