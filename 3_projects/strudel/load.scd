
// score.scd — evaluate to load project
// Load order: samples → s.sync → config → fx → slots → parts → bindings
(
var dir = thisProcess.nowExecutingPath.dirname;
var safeLoad = { |path|
    try {
        (dir +/+ path).load;
    } { |err|
        ("Score: FAILED " ++ path).postln;
        err.errorString.postln;
    };
};
{
    // (dir +/+ "lib/samples.scd").load;
    // s.sync;  // wait for Buffer.read /done callbacks
    // --- StrudelDirt overrides: FM-enabled oscillators (.fm/.fmh in OSC mode) ---
    safeLoad.("lib/fmSynths.scd");
    // --- automation Pdefs (FX control, tempo, etc.) ---
    safeLoad.("lib/fxSends.scd");
    safeLoad.("lib/fxKnobs.scd");   // APC40 device knobs, one page per fx
    safeLoad.("lib/insSlots.scd");
    // --- parts (one per voice, in any order) ---
    // --- bindings last (reads ~slots + ~autoSlots + ~phrFns populated by parts) ---
    // safeLoad.("lib/bindings.scd");
    // --- optional: stem recording (loads ~stemDiskStart, ~stemMidiWrite) ---
    // "_includes/mixer-channel-stem-record.scd".loadRelative;
    "Score loaded.".postln;
}.fork(AppClock);
)
