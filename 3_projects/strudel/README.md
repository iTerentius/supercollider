# Strudel + SuperCollider + ndef-mixer

The current setup on one page. Last checked against the code 2026-12-27.

## Signal flow

```
Strudel .orbit(0..11) -> ins1..ins12 --------------------------> dry_bus --> master -> out
                           |                                                  ^
                           +-> insN_to_sM -> sM_sum -> fxs* ----> wet_bus ----+
                               (send amount)            | ^
                                                        +-+ fxsA_into_fxsB (effect into effect)
```

Everything is an Ndef, so everything takes `.set`, `.map`, or `nd()` from Strudel.
Orbits count from 0 and ins from 1: `.orbit(2)` is `ins3`.

| Send | Effect | Contains |
|---|---|---|
| `\s1` | `\fxsGreyhole` | reverb |
| `\s2` | `\fxsMod` | chorus |
| `\s3` | `\fxsDistort` | biscuit, then bitcrush, then wavefolder |
| `\s4` | `\fxsGlitch` | stutter, then spectral freeze/smear |
| `\s5` `\s6` | none | free |

## Start a session

1. Start SC. `startup.scd` runs `boot.scd`: 808_kit samples, effects, knobs, starting send levels.
2. Open a `.strudel` file. `<C-CR>` evaluates, `<leader>ss` stops. The prelude loads on connect.

Per file, as ordinary lines (single quotes; repeats are ignored):

```javascript
$: loadSamples('Ghosthack/*', 'Hoarder')              // folders inside _samples/
$: record('ins1 ins2 fxsGreyhole', 'my-song')         // starts on the next cycle
$: record(0)                                          // stops; edit the line above into this
```

- `Folder/*` loads each subfolder as its own sound; `Folder` loads that one folder.
- `record(1)` records `~recDefault` (set in `boot.scd`). Stems go to `~/Music/recordings`.
- Each recorded `ins` with notes also gets a `.mid` file, one track per sound. Written notes keep
  their pitch; samples without a note become 36 + sample number. Keep the tempo fixed during a take.
- Stopping Strudel doesn't stop a recording. Use `record(0)`, or `~stemStopNow.()` in SC.

`ndef-mix.scd` is now an optional scratch file.

## Mix and route (SuperCollider)

```supercollider
// Track strip: amp, mute, pan, hpfreq, lpfreq
Ndef(\ins1).set(\amp, 0.8, \pan, -0.2, \hpfreq, 80);
Ndef(\ins1).set(\mute, 1);
Ndef(\master).set(\dry, 1, \wet, 0.8, \amp, 1);

// Track -> effect
~fxSetSend.(\ins1, \s3, 0.5);
Ndef(\ins1_to_s3).set(\amt, 0.7);            // same send, smoother for later changes

// Dry level per track. Sends come after the track's fader, so use this, not \amp,
// to hear only the effects
~fxSetDry.(\ins1, 0);                        // 0 = effects only, 1 = normal

// Effect -> effect (any of the four, either direction)
~fxRoute.(\fxsDistort, \fxsGreyhole, 0.5);
~fxRoute.(\fxsDistort, \fxsGreyhole, 0.2);   // change the amount
~fxUnroute.(\fxsDistort, \fxsGreyhole);      // remove it
~fxRouteState[\fxsGreyhole][\from];          // what feeds Greyhole now?
```

Effects also still reach the master directly when routed into another effect.

## Change an effect

```supercollider
Ndef(\fxsDistort).set(\drive, 3, \bmix, 0.8, \bbits, 5);
Ndef(\fxsDistort).set(\wet1, 0);             // bypass one stage (here biscuit); 1 = back on
Ndef(\fxsGlitch).controlNames.collect(_.name).postln;   // list the controls

// LFO: .map has no range, so give each use its own scaled Ndef
Ndef(\lfoDamp, { SinOsc.kr(0.1).range(0.1, 0.8) });
Ndef(\fxsGreyhole).map(\damp, Ndef(\lfoDamp));
Ndef(\fxsGreyhole).set(\damp, 0.5);          // .set (or a knob, or nd()) ends the LFO
```

| Effect | Main controls |
|---|---|
| Greyhole | `delayTime damp size diff feedback modDepth modFreq amp` |
| Mod | `rate depth mix amp` |
| Distort | `wet1` biscuit: `drive clock bits fxMode shape`; `wet2` bitcrush: `brate bbits bmix`; `wet3` folder: `gain wfmix`; `amp` |
| Glitch | `wet3` stutter: `rate mix amp`; `wet4` spectral: `freeze smear freezeSmear` (`mix` is shared) |

`bmix` and `wfmix` start at 0, so bitcrush and the folder are silent until raised.
`load.scd` puts LFOs on Greyhole's `size`, `diff`, `modFreq` and Glitch's `freeze`.

## Pattern it from Strudel

`nd(ndef, control, pattern)` sets any Ndef control. `scfn(name, pattern)` calls an SC function.

```javascript
$: nd('fxsGreyhole', 'size', sine.range(0.5, 3).slow(4).segment(16))
$: nd('ins1_to_s1', 'amt', "<0 0.9>")                     // a send
$: nd('dry_mix', 'ins1_dry', "<1 0>")                     // a track's dry level
$: nd('fxsDistort_into_fxsGreyhole', 'amt', "<0 0.5>")    // a route
$: scfn('tempo', "<120 90>")                              // BPM
$: scfn('distToVerb', "<0 0.7>")                          // same route, as a function
```

- Names take **single quotes**. Double quotes and backticks become patterns.
- Continuous signals (`sine`, `saw`) need `.segment(n)`.
- Sends (`ins1_to_s3`) work right away. Routes are created the first time you use them.
- The last value stays when the pattern stops.

Add your own function in SC: `~strudelFns[\name] = { |v| ... };`

Effect controls also work as functions: `fxsDistort.bbits("<8 4>")` is the same as
`nd('fxsDistort', 'bbits', "<8 4>")`.

## Play your own SynthDefs

```javascript
$: note("c3 g3").s("moogLead").filterCutoff("<800 3000>").filterRes(.5).amp(.4)
```

Always give a `note`. The controls are registered in `prelude.strudel`. Shared names:

| Control | Meaning |
|---|---|
| `ampAttack ampDecay ampSustain ampRelease` | volume envelope |
| `filterAttack filterDecay filterSustain filterRelease` | filter envelope |
| `filterCutoff filterRes` | the synth's own filter: Hz, and about 0-1 |
| `filterEnvAmt` | envelope to filter in **Hz** (moogLead, prophetLead, junoChord, ms20Bass) |
| `envMod` | the same as a **0-1** amount (acidBass, sh101Lead, modelD, neutron) |
| `osc1Level osc2Level osc3Level subLevel noiseLevel` | oscillator mix |
| `osc2Detune` | semitones (moogLead, ms20Bass, modelD), but Hz in prophetLead |
| `osc2Semitones` | semitones (prophetLead, neutron) |

`.lpf()`, `.attack()`, `.release()` etc. are Strudel's own filter and envelope, added after the synth.
Full lists: `ref_model_d.scd` and `ref_neutron.scd` in `0_startup/reference/`, or the SynthDef itself.

## Add an effect

Put this in `lib/fxSends.scd`. The name must start with `fxs`.

```supercollider
~fxRouteReg.(\fxsRing, \s5_sum, { |sig|
    ~fxg[\ringmod].(sig, \freq.kr(440), \mix.kr(1), \amp.kr(1))
});
~fxSetSend.(\ins1, \s5, 0.5);
```

Write controls as `\name.kr(default)`, or `.set` won't reach them. More ready-made effects
(`glitch`, `shimmer`, `pitchGate`...) are in `0_startup/_synthdefs/ilfx_cores.scd`.
For knobs, add a line to the table in `lib/fxKnobs.scd`.

## APC40

Keys use the bank button number: `\b2_s5_f` is bank 2, fader 5. Example:
`~apcBindParam.(\b2_s5_f, { |x| ~fxSetDry.(\ins1, x) });`

| Bank | Controls |
|---|---|
| 1 | Faders: `ins1-8` level. Knobs: pan / HPF / LPF (Pan / Sends / User buttons). Device knobs: effects |
| 2 | Faders 1-4: `ins9-12` level |
| 4 | Faders 1-4: `ins1-4` to `s1`. Faders 5-8: `ins1-4` to `s2` |
| 5 | Faders 1-4: `ins1-4` to `s3`. Faders 5-8: `ins1-4` to `s4` |

On bank 1, Record Arm picks the effect: 1 Greyhole, 2 Mod, 3 Distort, 4 Glitch.
`~fxKnobsList.()` prints the knobs.

## When something is off

| Symptom | Cause and fix |
|---|---|
| `was never registered via ~fxRouteReg` | The target isn't registered. Evaluate `load.scd`, then route again |
| Routes gone after `load.scd` | Expected: reloading clears routes and resets effect settings. Sends stay |
| Fader, pan or filters do nothing | `Ndef(\x).source =` or `Ndef(\x, {...})` wiped the strip. Use `Ndef(\x)[0] =` |
| Effect dead after `.clear` | Evaluate `load.scd` |
| Level keeps building | Two effects feed each other. `~fxUnroute` one, and start at 0.2 or lower |
| `nd()` does nothing | Misspelled Ndef names are ignored silently. Check the name, then `bmix` / `wfmix` / `amp` |
| No sound, no `SuperDirt ready` line at startup | SC lost server replies while loading. Restart SC. If it returns, add `s.sync;` between the heavy `.load` lines in `startup.scd` |
| Constant "late" messages | Clock drift after sleep, fixed in the nvim-strudel fork. If it returns, restart the Strudel server |

## Where things live

| File | Holds |
|---|---|
| `boot.scd` | what loads at startup, send levels, `record`, `loadSamples` |
| `lib/fxSends.scd` | effects, LFOs, send faders: the file to edit |
| `lib/fxKnobs.scd` | APC40 device knob table |
| `prelude.strudel` | `nd`, `scfn` and other Strudel helpers |
| `0_startup/_includes/ndef-mixer.scd` | sends and buses |
| `0_startup/_includes/ndef-fx-route.scd` | effect-to-effect routing |
| `0_startup/_includes/ndef-channel-16s.scd` | `ins1-12` strips |
| `0_startup/_includes/strudel-superdirt.scd` | orbit to `ins` wiring |
| `0_startup/_includes/strudel-ctl.scd` | SC side of `nd` / `scfn` |

Deeper detail, only if needed: `0_startup/reference/ref_ndef_mixer.scd` (submixes, stem capture, pattern control).
`ref_mixer_channels.scd` describes the older `~t1` / `~r1` mixer, which this setup doesn't use.
