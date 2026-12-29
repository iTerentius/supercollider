# Synths from Strudel

Every control of every playable SynthDef: range, starting value, what it does.
Effects are in [effects.md](effects.md).

```javascript
$: note("c2 g2").s("moogLead").filterCutoff("<800 3000>").filterRes(.5).amp(.4)
```

**Jump to:** [moogLead](#mooglead) · [prophetLead](#prophetlead) · [junoChord](#junochord) ·
[sh101Lead](#sh101lead) · [ms20Bass](#ms20bass) · [acidBass](#acidbass) · [modelD](#modeld) ·
[neutron](#neutron) · [thickPad](#thickpad) · [harpy1](#harpy1) · [dk](#dk) · [cello](#cello) ·
[fmSaw](#fmsaw) · [fm3](#fm3) · [st_fm3](#st_fm3) · [kik808](#kik808) · [sn808](#sn808) · [hh808](#hh808)

## Reading the tables

- **Range** is the useful range. Values outside it are mostly allowed, but get silent, harsh or loud.
- `0 or 1` is a switch. `0 1 2 3` is a list of modes. "Blends" means in-between values work too.
- **Start** is the value you get if you don't set it.

## True for every synth

| | |
|---|---|
| Pitch | Always give a `note` (`sn808` and `hh808` have no pitch, but `note` does no harm) |
| `.amp()` | 0 to 1. Strudel sends 1 unless you set it. `fmSaw` and `fm3` have none: use `.gain()` |
| `.gain()` | Works on everything |
| `.pan()` | 0 to 1, 0.5 = centre. No effect on `modelD neutron harpy1 dk fmSaw fm3`: pan their `ins` instead |
| Note length | A synth stops when its event ends. `.clip(.5)` is shorter, `.clip(2)` longer |
| Tail | `.release(.5)` adds a half-second fade after the event. With it, `.amp()` counts twice (.5 sounds like .25) |
| LFOs | Restart with every note. `lfoRate` and `lfoShape` need an `lfoTo...` control to be heard |
| Loudest | `junoChord kik808 dk`: start at `.amp(.3)`. Quietest: `fmSaw fm3` |

**Release controls.** `ampRelease` only does something on `fm3 st_fm3 kik808 sn808 hh808`. On the others the
note never reaches its release stage, so use `.release()` for a tail. `filterRelease` never does anything.
Shape notes with attack, decay and sustain: `.ampDecay(.2).ampSustain(0)` is a pluck.

`.lpf() .attack() .release()` etc. are Strudel's own, added after the synth.
`.filterCutoff() .ampAttack()` etc. are inside the synth.

---

## moogLead

Three saws into a ladder filter.

```javascript
$: note("c2 eb2 g2 bb1").s("moogLead").osc2Detune(.1).osc3Detune(-12)
  .filterCutoff(400).filterEnvAmt(2500).filterDecay(.2).filterSustain(.1).filterRes(.5).amp(.4)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `osc1Level` | 0 to 1 | 0.7 | |
| `osc2Level` | 0 to 1 | 0.5 | |
| `osc3Level` | 0 to 1 | 0.3 | |
| `osc2Detune` | -24 to 24 | 0 | semitones; 0.1 = fat, 7 = fifth |
| `osc3Detune` | -24 to 24 | 0 | semitones |
| `filterCutoff` | 20 to 20000 | 2000 | Hz |
| `filterRes` | 0 to 1 | 0.3 | near 1 it whistles |
| `filterEnvAmt` | -5000 to 10000 | 3000 | Hz added to the cutoff at the envelope's peak |
| `filterAttack` | 0 to 2 | 0.01 | seconds |
| `filterDecay` | 0 to 2 | 0.3 | seconds |
| `filterSustain` | 0 to 1 | 0.5 | level |
| `ampAttack` | 0 to 2 | 0.01 | seconds |
| `ampDecay` | 0 to 2 | 0.3 | seconds |
| `ampSustain` | 0 to 1 | 0.7 | level |
| `lfoRate` | 0.1 to 20 | 5 | Hz |
| `lfoToPitch` | 0 to 0.1 | 0 | fraction: 0.01 = light vibrato, 0.06 = a semitone |
| `lfoToFilter` | 0 to 3000 | 0 | Hz |

## prophetLead

Two oscillators with blendable shapes, sync, one LFO to everything.

```javascript
$: note("c3 g3").s("prophetLead").osc1Shape(2).osc2Detune(2).lfoToPWM(.3).lfoRate(.5)
  .filterCutoff(1200).amp(.5)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `osc1Shape` | 0 to 2 | 0 | 0 saw, 1 triangle, 2 pulse. Blends |
| `osc2Shape` | 0 to 2 | 0 | same |
| `osc2Detune` | -10 to 10 | 0.02 | **Hz**, not semitones; 1 to 3 = slow beating |
| `osc2Semitones` | -24 to 24 | 0 | semitones |
| `oscMix` | 0 to 1 | 0.5 | 0 = osc 1 only, 1 = osc 2 only |
| `sync` | 0 or 1 | 0 | hard sync; change `osc2Semitones` to hear it. Replaces `osc2Shape`. Blends |
| `filterCutoff` | 20 to 20000 | 4000 | Hz |
| `filterRes` | 0 to 1 | 0.4 | |
| `filterEnvAmt` | -5000 to 10000 | 3500 | Hz |
| `filterAttack` | 0 to 2 | 0.05 | seconds |
| `filterDecay` | 0 to 2 | 0.4 | seconds |
| `filterSustain` | 0 to 1 | 0.3 | level |
| `ampAttack` | 0 to 2 | 0.05 | seconds |
| `ampDecay` | 0 to 2 | 0.4 | seconds |
| `ampSustain` | 0 to 1 | 0.7 | level |
| `lfoRate` | 0.1 to 20 | 4 | Hz |
| `lfoShape` | 0 or 1 | 0 | 0 triangle, 1 square. Blends |
| `lfoToOsc1` | 0 to 0.1 | 0 | fraction of pitch: 0.06 = a semitone |
| `lfoToOsc2` | 0 to 0.1 | 0 | same |
| `lfoToFilter` | 0 to 3000 | 0 | Hz |
| `lfoToPWM` | 0 to 0.45 | 0 | needs a pulse shape (2) |

## junoChord

Pulse with moving width, sub oscillator, built-in chorus.

```javascript
$: note("<[c3,eb3,g3] [ab2,c3,eb3]>").s("junoChord").ampAttack(.3).filterCutoff(900).release(1).amp(.3)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `pulseWidth` | 0.05 to 0.95 | 0.5 | 0.5 = square |
| `pwmRate` | 0.05 to 10 | 0.2 | Hz |
| `pwmDepth` | 0 to 0.45 | 0.4 | how far the width moves |
| `subLevel` | 0 to 1 | 0.3 | one octave down |
| `filterCutoff` | 20 to 20000 | 3000 | Hz |
| `filterRes` | 0 to 1 | 0.2 | |
| `filterEnvAmt` | -2000 to 10000 | 2000 | Hz |
| `filterAttack` | 0 to 2 | 0.01 | seconds |
| `filterDecay` | 0 to 2 | 0.5 | seconds |
| `filterSustain` | 0 to 1 | 0.3 | level |
| `ampAttack` | 0 to 2 | 0.01 | seconds |
| `ampDecay` | 0 to 2 | 0.5 | seconds |
| `ampSustain` | 0 to 1 | 0.6 | level |
| `chorusDepth` | 0 to 1 | 0.4 | |

## sh101Lead

Pulse plus a deep sub. One envelope drives both volume and filter.

```javascript
$: note("c3*8").s("sh101Lead").filterCutoff(500).envMod(.8).ampDecay(.15).ampSustain(.1).amp(.4)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `pulseWidth` | 0.05 to 0.95 | 0.5 | |
| `subLevel` | 0 to 1 | 0.4 | two octaves down |
| `filterCutoff` | 20 to 20000 | 2500 | Hz |
| `filterRes` | 0 to 1 | 0.5 | |
| `envMod` | -1 to 1 | 0.6 | envelope to filter; 1 = +5000 Hz |
| `ampAttack` | 0 to 2 | 0.01 | seconds; also the filter's |
| `ampDecay` | 0 to 2 | 0.3 | seconds; also the filter's |
| `ampSustain` | 0 to 1 | 0.6 | level; also the filter's |
| `lfoRate` | 0.1 to 20 | 5 | Hz |
| `lfoDelay` | 0 to 2 | 0.2 | seconds before the LFO fades in |
| `lfoToPitch` | 0 to 0.1 | 0 | fraction: 0.06 = a semitone |
| `lfoToFilter` | 0 to 3000 | 0 | Hz |
| `lfoToPWM` | 0 to 0.45 | 0 | |

## ms20Bass

Saw and pulse with ring mod, high-pass into low-pass.

```javascript
$: note("c1 c1 eb1 g1").s("ms20Bass").osc2Detune(0).hpfCutoff(60).filterCutoff(300).filterRes(.8).amp(.4)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `osc1Level` | 0 to 1 | 0.7 | saw |
| `osc2Level` | 0 to 1 | 0.5 | pulse |
| `osc2Detune` | -24 to 24 | 7 | semitones; **starts a fifth up**, set 0 for unison |
| `ringMod` | 0 to 1 | 0 | |
| `hpfCutoff` | 20 to 5000 | 100 | Hz; removes lows |
| `hpfRes` | 0 to 1 | 0.2 | |
| `filterCutoff` | 20 to 20000 | 2000 | Hz |
| `filterRes` | 0 to 1 | 0.6 | |
| `filterEnvAmt` | -5000 to 10000 | 3000 | Hz |
| `eg2ToHPF` | 0 to 1 | 0 | how much of the filter envelope reaches the high-pass |
| `eg2ToLPF` | 0 to 1 | 1 | same for the low-pass |
| `filterAttack` | 0 to 2 | 0.01 | seconds |
| `filterDecay` | 0 to 2 | 0.5 | seconds |
| `filterSustain` | 0 to 1 | 0.2 | level |
| `ampAttack` | 0 to 2 | 0.01 | seconds |
| `ampDecay` | 0 to 2 | 0.3 | seconds |
| `ampSustain` | 0 to 1 | 0.6 | level |

## acidBass

303 style. The volume envelope is fixed, so use `.clip()` for note length.

```javascript
$: note("c2 c2 eb2 c3 c2 g1 bb1 c2").s("acidBass").filterCutoff(sine.range(200,1500).slow(4))
  .filterRes(.85).accent("0 0 1 0").clip(.6).amp(.5)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `waveform` | 0 or 1 | 0 | 0 saw, 1 square |
| `filterCutoff` | 20 to 20000 | 800 | Hz; 200 to 1500 is the classic area |
| `filterRes` | 0 to 1 | 0.6 | stops rising at 0.95 |
| `envMod` | 0 to 1 | 0.7 | envelope to filter; 1 = +8000 Hz |
| `filterDecay` | 0.05 to 2 | 0.2 | seconds |
| `accent` | 0 to 1 | 0 | louder, brighter, more resonant. Blends |

No effect from Strudel: `slide`, `slideTime` (every note is a new synth, so there is nothing to slide from).

## modelD

Minimoog style: three oscillators, noise, ladder filter.

```javascript
$: note("c1 c1 g1 eb1").s("modelD").osc2Detune(.08).filterCutoff(300).filterRes(.3).envMod(.6)
  .filterDecay(.3).filterSustain(0).drive(.3).amp(.7)
```

**Waves** for `osc1Wave osc2Wave osc3Wave`: 0 triangle, 1 falling saw, 2 rising saw, 3 square,
4 wide pulse (25%), 5 narrow pulse (10%). Blends.
Waves 1 and 2 are mirror images: one on each of osc 1 and 2, same pitch and level, **cancel to silence**.
Detune osc 2 a little (`.osc2Detune(.1)`).

| Control | Range | Start | Notes |
|---|---|---|---|
| `osc1Wave` | 0 1 2 3 4 5 | 2 | see waves above |
| `osc2Wave` | 0 1 2 3 4 5 | 2 | |
| `osc3Wave` | 0 1 2 3 4 5 | 0 | |
| `osc1Oct` | -3 to 3 | 0 | octaves, whole numbers |
| `osc2Oct` | -3 to 3 | 0 | |
| `osc3Oct` | -3 to 3 | 0 | |
| `osc2Detune` | -12 to 12 | 0 | semitones |
| `osc3Detune` | -12 to 12 | 0 | semitones |
| `osc1Level` | 0 to 1 | 0.7 | |
| `osc2Level` | 0 to 1 | 0.7 | |
| `osc3Level` | 0 to 1 | 0 | **off at the start** |
| `noiseLevel` | 0 to 1 | 0 | |
| `noiseType` | 0 or 1 | 0 | 0 white, 1 pink |
| `osc3KbdTrack` | 0 or 1 | 1 | 1 = follows the note, 0 = runs at `osc3Freq` as an LFO |
| `osc3Freq` | 0.1 to 20 | 1 | Hz; needs `osc3KbdTrack(0)` |
| `filterCutoff` | 20 to 20000 | 1000 | Hz |
| `filterRes` | 0 to 1 | 0.2 | whistles above about 0.88 |
| `envMod` | -1 to 1 | 0.5 | envelope to filter; 1 = 4 octaves up |
| `keyTrack` | 0 to 1 | 0.5 | 1 = cutoff follows the note |
| `drive` | 0 to 1 | 0 | before the filter |
| `filterAttack` | 0 to 2 | 0.001 | seconds |
| `filterDecay` | 0 to 2 | 0.3 | seconds |
| `filterSustain` | 0 to 1 | 0.5 | level |
| `ampAttack` | 0 to 2 | 0.001 | seconds |
| `ampDecay` | 0 to 2 | 0.3 | seconds |
| `ampSustain` | 0 to 1 | 0.9 | level |
| `modWheel` | 0 to 1 | 0 | modulation depth; needs `modToOsc` or `modToFilter` |
| `modToOsc` | 0 or 1 | 0 | modulate pitch, up to 5 semitones. Blends |
| `modToFilter` | 0 or 1 | 0 | modulate cutoff, up to 2 octaves. Blends |
| `modSource` | 0 or 1 | 0 | 0 oscillator 3, 1 noise. Blends |
| `cvOsc1` | -12 to 12 | 0 | extra semitones |
| `cvOsc2` | -12 to 12 | 0 | extra semitones |
| `cvOsc3` | -12 to 12 | 0 | extra semitones |
| `cvFilt` | -4 to 4 | 0 | extra cutoff, in **octaves** |
| `cvAmp` | 0 to 1 | 1 | extra volume |

No effect from Strudel: `glide`, `decayOn`.

Vibrato: `.osc3KbdTrack(0).osc3Freq(5).modToOsc(1).modWheel(.1)`

## neutron

Two oscillators, sub, multimode filter, overdrive, delay.

```javascript
$: note("c2 g1").s("neutron").osc1Blend(1).lfoRate(.4).lfoToPW1(.8).filterCutoff(700)
  .filterRes(.4).drive(.3).delMix(.3).release(.5).amp(.6)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `osc1Blend` | 0 to 1 | 0 | 0 saw, 1 pulse |
| `osc2Blend` | 0 to 1 | 0 | 0 saw, 0.5 pulse, 1 triangle |
| `osc1PW` | 0.01 to 0.99 | 0.5 | pulse width; needs a pulse blend |
| `osc2PW` | 0.01 to 0.99 | 0.5 | |
| `osc1Oct` | -3 to 3 | 0 | octaves, whole numbers |
| `osc2Oct` | -3 to 3 | 0 | |
| `osc2Semitones` | -11 to 12 | 0 | only 0 and 12 are in tune, see below |
| `osc2Fine` | -100 to 100 | 0 | cents; 5 to 10 = fat |
| `sync` | 0 or 1 | 0 | hard sync, saw part of osc 2 only. Blends |
| `osc2Track` | 0 or 1 | 1 | leave at 1; 0 drops osc 2 to a slow click |
| `osc1Level` | 0 to 1 | 0.7 | |
| `osc2Level` | 0 to 1 | 0.7 | |
| `subLevel` | 0 to 1 | 0 | square, one octave down |
| `noiseLevel` | 0 to 1 | 0 | |
| `lfoRate` | 0.1 to 2000 | 1 | Hz; above 20 it becomes FM |
| `lfoShape` | 0 1 2 3 4 | 0 | sine, triangle, rising saw, falling saw, square |
| `lfoToOsc1` | -1 to 1 | 0 | 1 = 5% of pitch, a bit under a semitone |
| `lfoToOsc2` | -1 to 1 | 0 | |
| `lfoToPW1` | -1 to 1 | 0 | opposite signs on PW1 and PW2 = wide |
| `lfoToPW2` | -1 to 1 | 0 | |
| `lfoToFilt` | -1 to 1 | 0 | 1 = 2 octaves each way |
| `filterCutoff` | 20 to 20000 | 2000 | Hz |
| `filterRes` | 0 to 1 | 0.2 | above 0.88 it adds its own sine tone |
| `filterMode` | 0 1 2 | 0 | low-pass, band-pass, high-pass. Blends |
| `keyTrack` | 0 to 1 | 0 | 1 = cutoff follows the note |
| `envMod` | -1 to 1 | 0.5 | envelope to filter; 1 = 3 octaves up |
| `filterAttack` | 0 to 2 | 0.01 | seconds |
| `filterDecay` | 0 to 2 | 0.3 | seconds |
| `filterSustain` | 0 to 1 | 0.5 | level |
| `ampAttack` | 0 to 2 | 0.01 | seconds |
| `ampDecay` | 0 to 2 | 0.1 | seconds |
| `ampSustain` | 0 to 1 | 0.9 | level |
| `drive` | 0 to 1 | 0 | overdrive amount and mix |
| `driveTone` | 0 to 1 | 1 | 0 dark, 1 bright; needs `drive` |
| `driveLevel` | 0 to 1 | 0.5 | needs `drive` |
| `delMix` | 0 to 1 | 0 | delay; repeats stop with the note, so add `.release()` |
| `delTime` | 0.001 to 2 | 0.25 | seconds |
| `delFB` | 0 to 0.95 | 0.3 | feedback |
| `cvOsc1` | -11 to 12 | 0 | extra pitch, same tuning caveat |
| `cvOsc2` | -11 to 12 | 0 | extra pitch, same tuning caveat |
| `cvFilt` | -48 to 48 | 0 | extra cutoff, in **semitones** |
| `cvPW1` | -0.5 to 0.5 | 0 | added to the pulse width |
| `cvPW2` | -0.5 to 0.5 | 0 | |
| `cvAmp` | 0 to 1 | 1 | extra volume |

**Tuning.** `osc2Semitones`, `cvOsc1` and `cvOsc2` go up in equal steps of Hz, so intervals between 0 and 12
come out sharp (7 is almost a semitone sharp of a fifth). For a true fifth use 5.98, for a fourth 4.02.

## thickPad

Eight drifting pulses in stereo. **Attack starts at 2 seconds**, so short notes are nearly silent.

```javascript
$: note("<[c3,g3] [ab2,eb3]>/2").s("thickPad").ampAttack(.8).filterCutoff(1500).release(2).amp(.4)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `ampAttack` | 0.01 to 8 | 2 | seconds; the filter opens over 1.5 times this |
| `filterCutoff` | 20 to 20000 | 1200 | Hz |
| `filterRes` | 0 to 1 | 0.6 | |
| `detune` | 0 to 0.05 | 0.005 | drift; 0.05 is nearly a semitone |

## harpy1

Hollow, gated sine.

```javascript
$: note("c3 e3 g3 b3").s("harpy1").freqmod("<1 3>").amp(.5)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `freqmod` | 0 to 4 | 1 | flutter speed **and** level: 0 is silent, higher is louder |

## dk

Three ringing sines, stepped by a slow square LFO.

```javascript
$: note("c3 g2").s("dk").lfoRate(4).lfoDepth(.3).amp(.4)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `lfoRate` | 0.1 to 20 | 0.3 | Hz |
| `lfoDepth` | 0 to 1 | 0.15 | how far the pitches jump; 0 = steady |
| `ampAttack` | 0 to 2 | 0.01 | seconds |

## cello

Filtered saw with vibrato that grows over the note.

```javascript
$: note("c2 g2").s("cello").ampAttack(.2).ampSustain(.8).rq(.3).amp(1)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `rq` | 0.05 to 1 | 0.1 | filter width: **lower = more resonant** |
| `ampAttack` | 0 to 2 | 0.01 | seconds |
| `ampDecay` | 0 to 2 | 0.1 | seconds |
| `ampSustain` | 0 to 1 | 0.5 | level |
| `maxDur` | 0.1 to 10 | 2 | seconds; **longer notes are cut here** |

## fmSaw

Saw with three FM modulators. No `amp`: use `.gain()` or `pgain`.

```javascript
$: note("c2 eb2").s("fmSaw").f0ratio("<2 3 5>").modInd0(.5).onepole(.5)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `f0ratio` | 0.5 to 12 | 2 | modulator pitch as a multiple of the note; whole numbers = in tune |
| `f1ratio` | 0.5 to 12 | 2 | |
| `f2ratio` | 0.5 to 12 | 4 | |
| `modInd0` | 0 to 5 | 1 | modulator depth; higher = brighter |
| `modInd1` | 0 to 5 | 0.6 | |
| `modInd2` | 0 to 5 | 0.3 | |
| `midEQratio` | 1 to 12 | 5 | where the EQ dip sits, as a multiple of the note |
| `boostAtten` | -40 to 12 | -32 | dB at that point; negative = dip |
| `rq` | 0.1 to 5 | 3.5 | EQ width; higher = wider |
| `onepole` | 0 to 0.98 | 0.8 | darkness: 0 bright, 0.98 very dark |
| `pgain` | 0 to 0.5 | 0.1 | level |
| `vel` | 0 to 1 | 0.7 | level and brightness together |
| `ampAttack` | 0.001 to 2 | 0.015 | seconds |
| `curve` | -8 to 8 | -4 | bend of the attack |

## fm3

The same with a sine carrier: softer, and it dies away by itself. Quiet, so raise `pgain`.

```javascript
$: note("c3 g3 eb4").s("fm3").f0ratio(3).ampRelease(1.5).pgain(.3)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `f0ratio` | 0.5 to 12 | 2 | as in fmSaw |
| `f1ratio` | 0.5 to 12 | 2 | |
| `f2ratio` | 0.5 to 12 | 4 | |
| `modInd0` | 0 to 5 | 1 | |
| `modInd1` | 0 to 5 | 0.6 | |
| `modInd2` | 0 to 5 | 0.3 | |
| `midEQratio` | 1 to 12 | 5 | |
| `boostAtten` | -40 to 12 | -32 | dB |
| `rq` | 0.1 to 5 | 3.5 | |
| `onepole` | 0 to 0.98 | 0.8 | darkness |
| `pgain` | 0 to 0.5 | 0.1 | level |
| `vel` | 0 to 1 | 0.7 | level and brightness together |
| `ampAttack` | 0.001 to 2 | 0.015 | seconds |
| `ampRelease` | 0.05 to 8 | 4.02 | seconds to die away |
| `curve` | -8 to 8 | -4 | bend of the fade; -8 = short and plucky |

## st_fm3

fm3 rebuilt for Strudel, with `amp` and `pan`. **`curve` and `boostAtten` are written as positive numbers here.**

```javascript
$: note("c3 g3 eb4").s("st_fm3").f0ratio("<3 4 5>").modInd2(1).ampRelease(1.5).amp(.7)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `f0ratio` | 0.5 to 12 | 2 | |
| `f1ratio` | 0.5 to 12 | 2 | |
| `f2ratio` | 0.5 to 12 | 4 | |
| `modInd0` | 0 to 5 | 1 | |
| `modInd1` | 0 to 5 | 1.4 | |
| `modInd2` | 0 to 5 | 2.5 | |
| `midEQratio` | 1 to 12 | 5 | |
| `boostAtten` | -12 to 40 | 32 | dB of dip |
| `rq` | 0.1 to 5 | 0.5 | |
| `onepole` | 0 to 0.98 | 0.8 | darkness |
| `pgain` | 0 to 0.5 | 0.1 | level |
| `ampAttack` | 0.001 to 2 | 0.015 | seconds |
| `ampRelease` | 0.05 to 8 | 4.02 | seconds to die away |
| `curve` | -8 to 8 | 4 | bend of the fade; 8 = short and plucky |

No effect: `vel`.

## kik808

Tuned by `note`: `g1` is about the original 808 pitch.

```javascript
$: note("g1*4").s("kik808").pitchMod(6).ampRelease(.4).drive(2).amp(.7)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `ampRelease` | 0.05 to 3 | 0.8 | seconds; longer than the event is cut, so add `.clip(2)` |
| `pitchMod` | 1 to 12 | 4 | how high the pitch drop starts, as a multiple; 1 = no drop |
| `pitchRel` | 0.01 to 0.5 | 0.1 | seconds of pitch drop |
| `clickAmp` | 0 to 1 | 0.2 | |
| `subAmp` | 0 to 1 | 0.4 | steady low sine |
| `drive` | 0.5 to 10 | 1.5 | saturation; higher is louder too |

## sn808

```javascript
$: note("~ c3 ~ c3").s("sn808").snappy(.8).toneFreq(200).amp(.6)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `toneFreq` | 80 to 500 | 180 | Hz; the drum's pitch |
| `snappy` | 0 to 2 | 0.5 | noise amount |
| `snapRel` | 0.02 to 1 | 0.2 | seconds of noise, limited by `ampRelease` |
| `ampAttack` | 0 to 0.1 | 0.001 | seconds |
| `ampRelease` | 0.03 to 1 | 0.15 | seconds |

## hh808

```javascript
$: note("c3*8").s("hh808").ampRelease("<.04 .04 .04 .25>*8").amp(.4)
```

| Control | Range | Start | Notes |
|---|---|---|---|
| `hpfCutoff` | 1000 to 9000 | 3000 | Hz; brightness |
| `ampAttack` | 0 to 0.1 | 0.001 | seconds |
| `ampRelease` | 0.01 to 1 | 0.05 | seconds; 0.04 closed, 0.25 open |
