// Native bridge. The selection is deterministic so a singer can repeat the very same bar.
function loadScore(text) {
  Music.init([JSON.parse(text)]);
  const p = Music.byId.c269;
  return !!p && p.voices.length === 4 && p.end === 3024 && p.bar === 144 && p.up === 48;
}
function lines(a, b) { return Music.byId.c269.voices.map(v => Music.cut(v, a, b, 0)); }
function extract(a, b) { return JSON.stringify(lines(a, b)); }

function analyse(json, me, a, b) {
  const frames = JSON.parse(json), parts = lines(a, b);
  const r = Pitch.score(frames, parts, me);
  // Don't blame a part merely because it was the first octave-equivalent match.
  // Require a sustained, unique match in several notes and a clear lead.
  const votes = [0, 0, 0, 0];
  const distance = (x, y) => Math.abs((((x - y) % 12) + 18) % 12 - 6);
  for (const {n, state} of r.res) {
    if (state !== 'miss') continue;
    const audible = frames.filter(f => f.t >= n.s + n.d * .3 && f.t <= n.s + n.d * .9 && f.midi !== null);
    const counts = [0, 0, 0, 0];
    for (const f of audible) {
      const match = [];
      parts.forEach((v, k) => {
        const note = Music.at(v, f.t);
        if (note && distance(f.midi, note.m) < .5) match.push(k);
      });
      if (match.length === 1 && match[0] !== me) counts[match[0]]++;
    }
    counts.forEach((n, k) => { if (n >= 2 && n > audible.length * .55) votes[k]++; });
  }
  const [first, second] = votes.slice().sort((x, y) => y - x);
  r.drift = first >= 2 && first >= second + 2 ? votes.indexOf(first) : null;
  return JSON.stringify(r);
}
