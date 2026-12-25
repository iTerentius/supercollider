// strudel-ctl.scd — pattern Ndef controls and SC functions from Strudel.
// Loaded by startup.scd after strudel-superdirt.scd (needs ~dirt); reload this
// file if you ever re-run that one. Strudel side: nd() and scfn() in
// 3_projects/strudel/prelude.strudel, auto-loaded on connect by the nvim config.
//
//   nd('fxsGreyhole', 'size', sine.range(0.5, 3).segment(16))  -> Ndef(\fxsGreyhole).set(\size, x)
//   scfn('tempo', "<120 90>")                                  -> ~strudelFns[\tempo].(x)
//
// They arrive as ordinary event keys: \fxsGreyhole__size, \scfn__tempo (split at
// the first double underscore). Unknown Ndefs/functions are ignored.
// Setting a control replaces any LFO mapped to it; the last value stays.
//
// Globals: ~strudelFns
(
// Global functions go here. Project-specific ones: add from the project's own
// files, or live, with ~strudelFns[\name] = { |v| ... };
// Keep them cheap: they run once per Strudel event.
~strudelFns = ~strudelFns ?? { () };   // keep project entries on reload
~strudelFns.putAll((
    tempo: { |v| ~link.tempo = v.clip(20, 300) / 60 },                  // BPM
));

if(~dirt.isNil) {
    "[strudelCtl] ~dirt is nil, SuperDirt not started. Reload this file after startup.".warn;
} {
    var fns = ~strudelFns;   // captured: ~ lookups aren't reliable inside callbacks
    var env = currentEnvironment;
    ~dirt.receiveAction = { |event|
        var latency = event[\latency] ? 0;
        event.keys.do { |key|
            var str = key.asString, i = str.find("__");
            if(i.notNil and: { i > 0 }) {
                var target = str.keep(i).asSymbol;
                var name = str.drop(i + 2).asSymbol;
                var val = event[key];
                if(event[\s].isNil) { event[\s] = '' };   // no sound: control only
                if(target == \scfn) {
                    var func = fns[name];
                    if(func.notNil) {
                        // Server messages sent by func get s.latency added again
                        SystemClock.sched((latency - s.latency).max(0), {
                            env.use {
                                try { func.value(val) } { |err|
                                    "[strudelCtl] % failed: %".format(name, err.errorString).warn;
                                };
                            };
                            nil
                        });
                    };
                } {
                    if(val.isNumber and: { Ndef.dictFor(s).envir[target].notNil }) {
                        s.makeBundle(latency, { Ndef(target).set(name, val) });
                    };
                };
            };
        };
    };
    "[strudelCtl] nd() and scfn() ready. Functions: %".format(fns.keys.asArray.sort).postln;
};
)
