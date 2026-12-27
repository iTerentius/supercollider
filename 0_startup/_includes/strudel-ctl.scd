// strudel-ctl.scd — pattern Ndef controls and SC functions from Strudel.
// Loaded by startup.scd after strudel-superdirt.scd (needs ~dirt); reload this
// file if you ever re-run that one. Strudel side: nd() and scfn() in
// 3_projects/strudel/prelude.strudel, auto-loaded on connect by the nvim config.
//
//   nd('fxsGreyhole', 'size', sine.range(0.5, 3).segment(16))  -> Ndef(\fxsGreyhole).set(\size, x)
//   scfn('tempo', "<120 90>")                                  -> ~strudelFns[\tempo].(x)
//
// They arrive as ordinary event keys: \fxsGreyhole__size, \scfn__tempo (split at
// the first double underscore). nd('fxsA_into_fxsB', 'amt', x) creates that
// fx-to-fx route if needed. Unknown Ndefs/functions are ignored.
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
                                // 2nd argument: seconds left until the event sounds
                                try { func.value(val, latency.min(s.latency).max(0)) } { |err|
                                    "[strudelCtl] % failed: %".format(name, err.errorString).warn;
                                };
                            };
                            nil
                        });
                    };
                } {
                    // 'fxsA_into_fxsB': make the route the first time it's used
                    var route = target.asString.split($_);
                    if(name == \amt and: { val.isNumber } and: { val != 0 }
                        and: { route.size == 3 } and: { route[1] == "into" }) {
                        env.use {
                            var from = route[0].asSymbol, to = route[2].asSymbol;
                            var st = ~fxRouteState !? { ~fxRouteState[to] };
                            if(st.notNil and: { st[\from].includes(from).not }
                                and: { Ndef.dictFor(s).envir[from].notNil }) {
                                ~fxRoute.(from, to, val);
                            };
                        };
                    };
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
