// APC40 mkII bindings for the Ndef channel strips in ndef-channel-16s.scd.
// Mirrors ~apcMixBind from mixer-channel-16s.scd, adapted for NodeProxy
// named controls (.set) instead of MixerChannel (.level_/.pan_).
//
// NOT loaded by default. Load AFTER ndef-channel-16s.scd:
//   "_includes/ndef-channel-apc.scd".loadRelative;
//
// Globals: ~apcNdefChanBind
// Layout mirrors mixer-channel-16s.scd's APC scheme:
//   Bank 1: ins1-8 (fader + pan row1 + HPF row2 + LPF row3)
//   Bank 2: ins9-12, fxsVerb, fxsDelay (no pan on returns)
(
~apcNdefChanBind = { |bank, strip, name, pan = true|
    var b = "b" ++ bank ++ "_s" ++ strip;
    ~apcBindParam.((b ++ "_f").asSymbol, { |x| Ndef(name).set(\amp, x) });
    if(pan) {
        ~apcBindParam.((b ++ "_r1").asSymbol, { |x| Ndef(name).set(\pan, x.linlin(0, 1, -1, 1)) });
    };
    ~apcBindParam.((b ++ "_r2").asSymbol, { |x| Ndef(name).set(\hpfreq, x.linexp(0.001, 1.0, 20, 2000)) });
    ~apcBindParam.((b ++ "_r3").asSymbol, { |x| Ndef(name).set(\lpfreq, x.linexp(0.001, 1.0, 200, 20000)) });
};

if(~apcBindParam.notNil) {
    "Binding APC40 mkII controls to Ndef channels...".postln;

    ~apcBindParam.(\master_f, { |x| Ndef(\master).set(\amp, x.linlin(0, 1, 0, 4.0)) });

    // Bank 1: ins1-8
    ~apcNdefChanBind.(1, 1, \ins1);  ~apcNdefChanBind.(1, 2, \ins2);
    ~apcNdefChanBind.(1, 3, \ins3);  ~apcNdefChanBind.(1, 4, \ins4);
    ~apcNdefChanBind.(1, 5, \ins5);  ~apcNdefChanBind.(1, 6, \ins6);
    ~apcNdefChanBind.(1, 7, \ins7);  ~apcNdefChanBind.(1, 8, \ins8);

    // Bank 2: ins9-12, returns (no pan)
    ~apcNdefChanBind.(2, 1, \ins9);   ~apcNdefChanBind.(2, 2, \ins10);
    ~apcNdefChanBind.(2, 3, \ins11);  ~apcNdefChanBind.(2, 4, \ins12);
    ~apcNdefChanBind.(2, 5, \fxsVerb,  false);
    ~apcNdefChanBind.(2, 6, \fxsDelay, false);

    "APC40 mkII bindings complete (Ndef channels, banks 1-2).".postln;
} {
    "APC40 mkII not detected, skipping Ndef channel bindings.".postln;
};
)
