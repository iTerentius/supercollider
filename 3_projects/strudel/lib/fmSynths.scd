// fmSynths.scd — restore Strudel FM (.fm/.fmh, .fm2/.fmh2, .fm3/.fmh3 + per-
// operator envelopes) for nvim-strudel's OSC backend.
//
// Why: nvim-strudel's OSC backend sends fmi/fmh/fmattack.. (it renames
// .fm -> fmi, server/src/osc-output.ts), but since commit b838a65 ("Migrate
// oscillator synths to StrudelDirt backend") the plugin no longer defines its
// own oscillator SynthDefs, and the StrudelDirt quark's \sine \triangle
// \sawtooth \pulse (library/strudel-synths.scd) have no FM args at all —
// SuperDirt silently drops the params, so .fm() did nothing.
//
// Numbered operators (.fm2/.fm3, .fmh2, .fmattack2 ...) need @strudel/core
// >= 1.2.6 in the plugin (1.2.5 has no such methods -> eval TypeError).
//
// Operator model — mirrors superdough 1.3.0 applyFM (helpers.mjs):
//   op N: SinOsc at  carrier * fmhN  (+ input from op N+1)
//         output  =  osc * envN * fmiN * (carrier * fmhN)   [Hz deviation]
//   chain:  op3 -> op2 freq -> op1 freq -> carrier freq
//   (suffix "" for op 1: fmi, fmh, fmattack...; "2"/"3" for the others)
// An operator with fmiN = 0 contributes exactly nothing.
// Not implemented: matrix routing (fm13 etc.), fmwave (string param), fmenv.
//
// Envelope: like superdough, only engages if any of fmattackN/fmdecayN/
// fmsustainN/fmreleaseN is set (unset = -1 sentinel here), with
// superdough's getADSRValues defaults: sustain = 1 if decay unset, else
// 0.001; attack/decay >= 0.001; release >= 0.01. Gate closes at the end of
// the event (SuperDirt's `sustain`), then the release runs.
//
// These redefine StrudelDirt's names with otherwise identical signal/gain
// (DirtFreqScale, StrudelUtils.synthGain, pulse z1/z2/z3 PWM).
//
// Must run AFTER SuperDirt(...) has loaded StrudelDirt's synths (i.e. after
// startup.scd / strudel-superdirt.scd) — re-adding a SynthDef with the same
// name replaces it. Re-creating ~dirt (re-running strudel-superdirt.scd)
// reinstalls the FM-less originals; just reload this file afterwards.

(
var numChannels = (~dirt !? { ~dirt.numChannels }) ? 2;
var numOps = 3;

// Per-operator envelope (superdough getADSRValues semantics, see header).
var fmEnv = { |suffix, sustain|
    var a = ("fmattack"  ++ suffix).asSymbol.kr(-1);
    var d = ("fmdecay"   ++ suffix).asSymbol.kr(-1);
    var s = ("fmsustain" ++ suffix).asSymbol.kr(-1);
    var r = ("fmrelease" ++ suffix).asSymbol.kr(-1);
    var anySet = ((a >= 0) + (d >= 0) + (s >= 0) + (r >= 0)) > 0;
    var sus = Select.kr(s >= 0, [Select.kr(d >= 0, [1, 0.001]), s]).min(1);
    var gate = Line.kr(1, 0, sustain) > 0;
    Select.kr(anySet, [
        1,
        EnvGen.kr(Env.adsr(a.max(0.001), d.max(0.001), sus, r.max(0.01), curve: -4), gate)
    ]);
};

// Full operator chain. Returns op 1's output: Hz to add to the carrier.
var fmChain = { |basefreq, sustain|
    var input = 0;
    numOps.reverseDo { |i|
        var suffix = if(i == 0) { "" } { (i + 1).asString };
        var fmi = ("fmi" ++ suffix).asSymbol.kr(0);
        var opFreq = basefreq * ("fmh" ++ suffix).asSymbol.kr(1);
        input = SinOsc.ar(opFreq + input) * fmEnv.(suffix, sustain) * fmi * opFreq;
    };
    input
};

// SynthDef function around an oscillator function { |freq| ... }.
var makeOsc = { |oscFunc|
    { |out, sustain = 1, pan, accelerate, freq = 130.8, speed = 1|
        var basefreq = freq * DirtFreqScale.kr(speed, accelerate, sustain);
        var sound = oscFunc.(basefreq + fmChain.(basefreq, sustain)) * StrudelUtils.synthGain;
        Out.ar(out, DirtPan.ar(sound, numChannels, pan));
    }
};

if(~dirt.isNil) {
    "[fmSynths] ~dirt is nil — SuperDirt not started; StrudelDirt will overwrite these when it loads. Reload this file after startup.".warn;
};

SynthDef(\sine,     makeOsc.({ |f| SinOsc.ar(f) })).add;
SynthDef(\triangle, makeOsc.({ |f| LFTri.ar(f) })).add;
SynthDef(\sawtooth, makeOsc.({ |f| SawDPW.ar(f) })).add;

// Pulse keeps StrudelDirt's PWM controls (z1 width, z2 mod speed, z3 mod depth).
SynthDef(\pulse, { |out, sustain = 1, pan, accelerate, freq = 130.8, speed = 1,
                    z1 = 0.5, z2 = 0, z3 = 0.65, cycle, cps|
    var basefreq = freq * DirtFreqScale.kr(speed, accelerate, sustain);
    var phaseoffset = (((cycle / cps) * z2) % 1) * 4;
    var mod = LFTri.ar(z2, iphase: phaseoffset).range(-0.5, 0.5) * z3;
    var width = clip(mod + z1, 0.01, 0.99);
    var sound = Pulse.ar(basefreq + fmChain.(basefreq, sustain), width) * 0.8 * StrudelUtils.synthGain;
    Out.ar(out, DirtPan.ar(sound, numChannels, pan));
}).add;

"[fmSynths] FM sine/triangle/sawtooth/pulse loaded (% operators: fm/fmh, fm2/fmh2 ...).".format(numOps).postln;
)
