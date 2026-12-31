# Song structure in Strudel

How [template.strudel](template.strudel) works. To start a song, copy that file (from the repo's top folder; `-n` never overwrites):

```
:!cp -n 3_projects/strudel/reference/template.strudel 3_projects/strudel/2026/26.12.31/my-song.strudel
```

The rule: **write per section only what changes per section.**

## Form

```javascript
const sec = (name, bars) => [bars, pure(name).slow(bars)]
const form = arrange(
  sec('pA', 8),
  sec('pB', 8),
  sec('pC', 8),
)
const per = (parts) => form.pickRestart(parts)
```

- `sec('pA', 8)`: a section name and its length in bars. Names need **single quotes**.
- Repeat a section by listing it again. Comment a line out to drop it.
- `per({ pA: ..., pB: ..., pC: ... })`: one value per section. Each starts from its beginning when the section does.

## Chords

```javascript
const song = per({
  pA: chord("Dm Am Em G".slow(4)),
  pB: chord("Dm F C Am".slow(4)),
  pC: chord("G F C Am".slow(4)),
})
```

`.slow(4)` with four chords is one chord per bar. Every part below follows `song`, so chords are only written here.

## Parts

Same in every section: no `per`.

```javascript
$: n("0*8").set(song).mode("root:d3").voicing().s("bass8").orbit(2)
```

Different rhythm per section:

```javascript
$: n(per({ pA: "0*4", pB: "0 ~ 0 [0 0]", pC: "0(3,8)" }))
  .set(song).mode("root:d3").voicing().s("bass8").orbit(2)
```

Different mode per section:

```javascript
$: n("0*8").set(song)
  .mode(per({ pA: "root:d3", pB: "root:g3", pC: "root:d3" })).voicing()
  .s("bass8").orbit(2)
```

Whole chords, with a rhythm from `struct`:

```javascript
$: song.struct(per({ pA: "x", pB: "[~ x]*2", pC: "x(3,8)" }))
  .mode("root:d4").voicing().s("junoChord").orbit(3)
```

Any control:

```javascript
$: n("0 1 2 3 4 3 2 1").set(song).voicing().s("moogLead")
  .filterCutoff(per({ pA: 400, pB: 1200, pC: sine.range(400, 3000).slow(8).segment(64) }))
  .orbit(4)
```

`n` picks notes from the chord: 0 is the lowest, 1 the next. `mode("root:d3")` plays the chord's root, near d3.

## Several grooves in one section

For drums, name the grooves and pick them by letter. This is the only place a second pick is worth it.

```javascript
const bd = {
  a: n("0 ~ 0 ~").s("Bass_Drums"),
  b: n("0 ~ [~ 0] 0").s("Bass_Drums"),
  x: "~",
}
$: per({
    pA: "a".pick(bd),
    pB: "<b@7 x>".pick(bd),
    pC: "<a b>".pick(bd),
  }).orbit(0)
```

## Phrases inside a section

| Write | Get |
|---|---|
| `"<[0 ~ 0 0]!7 0*8>"` | the same bar 7 times, then a fill |
| `"<b@7 x>".pick(bd)` | groove `b` for 7 bars, then `x` |
| `"<a b>".pick(bd)` | `a` and `b` on alternate bars |

For rhythms use `!7`, which repeats. `@7` stretches one bar over seven; that is only right for picking letters.

## Watch out for

- **Keep `song` outside `per`.** `per({ pA: n("0*8").set(song) })` restarts it, so every section plays the first section's chords.
- **List every section** in each `per`. Use `"~"` for silence; a missing one is an error.
- `chords.struct is not a function`: that is a plain `{ }` list. Wrap it in `per( )` first.
- Reuse a rhythm by naming it: `const steady = "0*8"`, then `pA: steady, pC: steady`.
- Mute a part with `_$:`.

Synth controls are in [synths.md](synths.md), effects and sends in [effects.md](effects.md).
