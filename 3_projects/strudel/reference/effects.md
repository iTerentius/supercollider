# Effects from Strudel

Every control of the four send effects: range, starting value, what it does.
Synths are in [synths.md](synths.md). Routing and signal flow are in the [README](../README.md).

```javascript
$: fxsDistort.bbits("<8 4>")
$: fxsGreyhole.size(sine.range(.5, 3).slow(4).segment(16))    // continuous signals need .segment()
```

**Jump to:** [fxsGreyhole](#fxsgreyhole) · [fxsMod](#fxsmod) · [fxsDistort](#fxsdistort) · [fxsGlitch](#fxsglitch) ·
[Sends and routes](#sends-and-routes) · [Track strips](#track-strips)

- **Range** is the useful range. `0 or 1` is a switch, `0 1 2 3` a list of modes. "Blends" means in-between values work.
- **Start** is the value after `load.scd`. "LFO" means an LFO moves it; setting it yourself ends that LFO.
- The last value stays when the pattern stops.
- Controls of one effect chain: `fxsGlitch.smear(10).freezeSmear(1)`. Put `.slow()` and the like last.
- A control from another effect does nothing, and SC posts `has no control` once. So you can swap `fxsGreyhole` for `fxsDistort` and leave the rest.

## fxsGreyhole

Send `s1`. Reverb and echo.

| Control | Range | Start | Notes |
|---|---|---|---|
| `delayTime` | 0.1 to 5 | 0.25 | seconds; up to 60 works. Changing it bends the pitch |
| `size` | 0.5 to 5 | LFO | below 1 = metallic |
| `diff` | 0 to 1 | LFO | 0 separate echoes, 0.5 slow build-up, 0.7 and up smooth |
| `damp` | 0 to 1 | 0.5 | darkness of the tail |
| `feedback` | 0 to 0.95 | 0.5 | tail length; **1 never fades** |
| `modDepth` | 0 to 1 | 0.5 | wobble |
| `modFreq` | 0 to 10 | LFO | Hz, wobble speed |
| `amp` | 0 to 1 | 1 | |

LFOs: `size` 0.5 to 3, `diff` 0.1 to 0.9, `modFreq` 0.01 to 2, all over 4 seconds.

## fxsMod

Send `s2`. Stereo chorus.

| Control | Range | Start | Notes |
|---|---|---|---|
| `rate` | 0.05 to 10 | 0.25 | Hz |
| `depth` | 0 to 0.005 | 0.005 | seconds, so very small numbers |
| `mix` | 0 to 1 | 0.5 | 0 = clean, 1 = only the delayed copy |
| `amp` | 0 to 1 | 1 | |
| `wet1` | 0 or 1 | 1 | 0 = bypass. Blends |

## fxsDistort

Send `s3`. Three stages in a row: biscuit, then bitcrush, then wavefolder.
At the start only biscuit is heard, **in delay mode**.

### Biscuit

| Control | Range | Start | Notes |
|---|---|---|---|
| `wet1` | 0 or 1 | 1 | 0 = bypass biscuit. Blends |
| `drive` | 1 to 10 | 1 | input gain into soft clipping |
| `clock` | 250 to 30000 | 30000 | Hz; lower = more aliasing |
| `bits` | 1 to 8 | 8 | lower = crunchier |
| `fxMode` | 0 1 2 3 | 1 | 0 waveshaper, 1 delay, 2 pitch, 3 step filter |
| `naked` | 0 to 1 | 1 | clean level |
| `dressed` | 0 to 1 | 1 | processed level |

Only heard in the matching `fxMode`:

| Control | `fxMode` | Range | Start | Notes |
|---|---|---|---|---|
| `shape` | 0 | 0 1 2 3 4 5 6 7 | 0 | see below. Blends |
| `delTime` | 1 | 0.001 to 2 | 0.25 | seconds |
| `delFB` | 1 | 0 to 0.95 | 0.3 | feedback |
| `pitchShift` | 2 | 0 1 2 3 4 5 6 7 | 5 | semitones: -24, -19, -12, -7, -5, 0, +7, +12 |
| `stepRate` | 3 | 0.1 to 40 | 4 | steps per second |
| `sf0` | 3 | 20 to 20000 | 200 | Hz, cutoff of step 1 |
| `sf1` | 3 | 20 to 20000 | 400 | step 2 |
| `sf2` | 3 | 20 to 20000 | 800 | step 3 |
| `sf3` | 3 | 20 to 20000 | 1600 | step 4 |

**Shapes:** 0 fold, 1 bat fuzz, 2 rectify, 3 polarity flip, 4 tighter fold, 5 biscuit (a fifth down, crunchy),
6 saw that follows the pitch, 7 square that follows the pitch.

Output filter:

| Control | Range | Start | Notes |
|---|---|---|---|
| `filterType` | 0 1 2 | 0 | low-pass, band-pass, high-pass. Blends |
| `filterFreq` | 20 to 20000 | 15000 | Hz |
| `filterQ` | 0 to 1 | 0.1 | resonance |

Single bits, `b1` (smallest) to `b8` (largest):

| Control | Range | Start | Notes |
|---|---|---|---|
| `b1` | -1 0 1 | 1 | 1 pass, 0 mute, -1 invert |
| `b2` | -1 0 1 | 1 | |
| `b3` | -1 0 1 | 1 | |
| `b4` | -1 0 1 | 1 | |
| `b5` | -1 0 1 | 1 | |
| `b6` | -1 0 1 | 1 | |
| `b7` | -1 0 1 | 1 | strong |
| `b8` | -1 0 1 | 1 | very strong |

### Bitcrush

| Control | Range | Start | Notes |
|---|---|---|---|
| `bmix` | 0 to 1 | 0 | **raise this to hear the stage** |
| `bbits` | 1 to 16 | 8 | bits |
| `brate` | 100 to 44100 | 44100 | Hz |
| `mute` | 0 or 1 | 0 | 1 = turn only this stage's crushing off |
| `wet2` | 0 or 1 | 1 | 0 = bypass. Blends |

### Wavefolder

| Control | Range | Start | Notes |
|---|---|---|---|
| `wfmix` | 0 to 1 | 0 | **raise this to hear the stage** |
| `gain` | 1 to 20 | 2 | more = more folds |
| `wet3` | 0 or 1 | 1 | 0 = bypass. Blends |

### Level

| Control | Range | Start | Notes |
|---|---|---|---|
| `amp` | 0 to 1 | 1 | applied twice, so 0.5 sounds like 0.25 |

```javascript
$: fxsDistort.fxMode(0)
$: fxsDistort.shape("<0 1 5>")          // waveshaper
$: fxsDistort.clock("<30000 4000>")
```

## fxsGlitch

Send `s4`. Stutter, then spectral freeze and smear.

| Control | Range | Start | Notes |
|---|---|---|---|
| `rate` | 0.5 to 32 | 8 | repeats per second; each lasts 0.25 s, so below 4 there are gaps |
| `mix` | 0 to 1 | 1 | shared by both stages |
| `amp` | 0 to 2 | 2 | |
| `freeze` | 0 or 1 | LFO | 1 = hold the current sound |
| `smear` | 0 to 30 | 0 | whole numbers; needs `freezeSmear` above 0 |
| `freezeSmear` | 0 to 1 | 0 | 0 = hear freeze, 1 = hear smear |
| `wet3` | 0 or 1 | 1 | 0 = bypass stutter. Blends |
| `wet4` | 0 or 1 | 1 | 0 = bypass freeze and smear. Blends |

`freeze`'s LFO holds for 20 seconds, then lets go for 20.
No effect once running: `chunk` (the FFT size, 2048, is fixed when the effect starts).

```javascript
$: fxsGlitch.freeze("<0 0 0 1>")
$: fxsGlitch.smear(10).freezeSmear("<0 1>")     // smear is only heard with freezeSmear up
```

## Sends and routes

```javascript
$: nd('ins1_to_s1', 'amt', "<0 0.9>")                     // track 1 into Greyhole
$: nd('fxsDistort_into_fxsGreyhole', 'amt', "<0 0.5>")    // effect into effect
$: nd('dry_mix', 'ins1_dry', "<1 0>")                     // track 1's dry level
```

All 0 to 1. Sends and routes start at 0, dry at 1. Any track (`ins1` to `ins12`) into `s1` to `s4`, any effect into any other.
Keep effect-into-effect loops at 0.2 or lower.

## Track strips

`nd('ins1', 'pan', "<-1 1>")`, for `ins1` to `ins12`:

| Control | Range | Start | Notes |
|---|---|---|---|
| `amp` | 0 to 1 | 1 | level; sends come after it |
| `mute` | 0 or 1 | 0 | |
| `pan` | -1 to 1 | 0 | note: `.pan()` on a pattern is 0 to 1 |
| `hpfreq` | 20 to 20000 | 40 | Hz; removes lows |
| `lpfreq` | 20 to 20000 | 18000 | Hz; removes highs |

Master, with `nd('master', 'wet', 0.8)`: `dry`, `wet`, `amp`, each 0 to 1, starting at 1.
