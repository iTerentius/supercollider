// fxKnobs.scd — APC40 device knobs for this project's fx returns.
// Record Arm button N selects page N; the 8 device knobs then control that fx
// (while the APC is on main bank 1, i.e. keys b0_dsN_k1..k8).
//
// To add an fx: add one [\fxName, [knob, knob, ...]] entry. Its position in the
// list is its page (max 8). Each knob is [\control, min, max, warp, step];
// warp and step are optional (default \lin, 0). Max 8 knobs per fx.
// Turning a knob replaces any LFO mapped to that control until it's re-mapped.
//
// Globals: ~fxKnobs, ~fxKnobsBind, ~fxKnobsList
(
~fxKnobs = [
    [\fxsGreyhole, [
        [\delayTime, 0.1, 5.0, \exp], [\damp, 0, 1], [\size, 0.5, 5.0], [\diff, 0.01, 0.99],
        [\feedback, 0.01, 0.95], [\modDepth, 0, 1], [\modFreq, 0.01, 10.0, \exp], [\amp, 0, 1]
    ]],
    [\fxsMod, [
        [\rate, 0.05, 10.0, \exp], [\depth, 0, 0.005], [\mix, 0, 1], [\amp, 0, 1]
    ]],
    [\fxsDistort, [
        [\drive, 1, 10, \exp], [\clock, 250, 30000, \exp], [\bits, 1, 8], [\fxMode, 0, 3, \lin, 1],
        [\shape, 0, 7], [\gain, 1, 20, \exp], [\wfmix, 0, 1], [\amp, 0, 1]
    ]],
    [\fxsGlitch, [
        [\rate, 0.5, 32, \exp], [\mix, 0, 1], [\freeze, 0, 1, \lin, 1], [\smear, 0, 30, \lin, 1],
        [\freezeSmear, 0, 1], [\amp, 0, 2]
    ]],
];

~fxKnobsBind = {
    if(~apcBindParam.isNil) {
        "[fxKnobs] no APC40 loaded, skipping.".postln;
    } {
        ~fxKnobs.do { |entry, i|
            var fx = entry[0];
            entry[1].do { |k, j|
                var ctl = k[0];
                var spec = ControlSpec(k[1], k[2], k[3] ? \lin, k[4] ? 0);
                var key = ("b0_ds" ++ (i + 1) ++ "_k" ++ (j + 1)).asSymbol;
                ~apcBindParam.(key, { |x| Ndef(fx).set(ctl, spec.map(x)) }, fx ++ " " ++ ctl);
            };
        };
        ~fxKnobsList.();
    };
};

// Post the current layout
~fxKnobsList = {
    ~fxKnobs.do { |entry, i|
        "[fxKnobs] Rec Arm % = %: %".format(
            i + 1, entry[0],
            entry[1].collect { |k, j| (j + 1).asString ++ " " ++ k[0] }.join(" | ")
        ).postln;
    };
};

~fxKnobsBind.();
)
