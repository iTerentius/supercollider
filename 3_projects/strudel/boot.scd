// boot.scd: the whole Strudel setup, run at the end of 0_startup/startup.scd.
// Start SC, open a .strudel file, play. To stop it auto-loading, comment out its
// line in startup.scd. Safe to re-evaluate, but that resets sends, routes and fx.
//
// Used from Strudel (helpers in prelude.strudel):
//   $: loadSamples('Ghosthack/*', 'Hoarder')          folders inside _samples/
//   $: record('ins1 ins2 fxsGreyhole', 'my-song')     start; record(0) stops
(
var dir = thisProcess.nowExecutingPath.dirname;
var sampleRoot = dir.dirname.dirname +/+ "_samples";
var loaded = Set.new, lastRec, recording = false;

// ---- always-loaded samples ----
~dirt.loadSoundFiles(sampleRoot +/+ "808s_by_SHD/808_kit/*");

// ---- effects, knobs ----
(dir +/+ "load.scd").load;

// ---- starting send levels: one row per track, s1..s4 (Greyhole Mod Distort Glitch) ----
{
    [
        [\ins1, 0.9, 0.0, 0.5, 0.8],
        [\ins2, 0.5, 0.0, 0.0, 0.9],
        [\ins3, 0.7, 0.0, 1.0, 1.0],
        [\ins4, 0.8, 0.9, 1.0, 1.0],
        [\ins5, 0.0, 0.9, 1.0, 1.0],
        [\ins9, 0.0, 0.0, 1.0, 1.0],
    ].do { |row|
        // set the taps directly: ~fxSetSend rebuilds the sum on every call
        [\s1, \s2, \s3, \s4].do { |send, i|
            Ndef(~fxTapName.(row[0], send)).set(\amt, row[i + 1]);
        };
    };
    "Strudel setup ready.".postln;
}.fork(AppClock);   // after load.scd, which also runs on AppClock

// ---- samples per .strudel file: repeats are ignored ----
~strudelFns[\samples] = { |path|
    path = path.asString;
    if(loaded.includes(path.asSymbol).not) {
        loaded.add(path.asSymbol);
        { ~dirt.loadSoundFiles(sampleRoot +/+ path) }.fork(AppClock);
    };
};

// ---- stem recording ----
// Value is 'name:ndef ndef ...', 1 (= ~recDefault) or 0 (stop). Only a CHANGE of
// value acts, so repeats are ignored. `wait` = seconds until the event sounds.
~recDefault = [\ins1, \ins2, \ins3, \ins4, \fxsGreyhole, \fxsMod, \fxsDistort, \fxsGlitch];
~strudelFns[\record] = { |val, wait = 0|
    var parts, name = "strudel", names;
    if(val != lastRec) {
        lastRec = val;
        case
        { val.isNumber and: { val <= 0 } } {
            if(recording) {
                var rec = ~stemRec;
                recording = false;
                SystemClock.sched(wait, { rec[\finalize].value; nil });
                "[record] stopping".postln;
            };
        }
        { recording } { "[record] already recording: use record(0) first".warn }
        {
            if(val.isNumber) { names = ~recDefault } {
                parts = val.asString.split($:);
                name = parts[0];
                names = parts[1].split($ ).reject(_.isEmpty).collect(_.asSymbol);
            };
            names = names.select { |nm|
                var ok = Ndef.dictFor(s).envir[nm].notNil;
                if(ok.not) { "[record] no Ndef called %, skipped".format(nm).warn };
                ok
            };
            if(names.notEmpty) {
                recording = true;
                ~stemStop = ~stemDiskStart.(
                    tracks: names.collect { |nm| ~ndefAsChan.(Ndef(nm)) },
                    fileBase: name, dirPath: "~/Music/recordings", clock: ~link,
                    captureHistory: true, captureMidi: true,
                    deleteMixWav: false,      // keep the raw take in case the split fails
                    startLatency: wait
                );
                "[record] started: %".format(names).postln;
            };
        };
    };
};
)
