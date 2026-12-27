(
// stemDiskStart v10  — captureMidi re-implemented via Event.parentEvents[\default][\callback]
//
// NOT loaded by default. Load manually before use:
//   "_includes/mixer-channel-stem-record.scd".loadRelative;
//
// New kwargs (both default false):
//   captureHistory: saves a .history.scd alongside stems (History.start/end/write)
//   captureMidi:    captures all note events during recording → .mid file
//                   Hooks Event.parentEvents[\default][\callback] (called by play: AFTER each note event
//                   type fires). Does NOT wrap Event.eventTypes[\note], so no
//                   OutOfContextReturnError. ~stemMidiUnpatch.() is an emergency restore.
//
// ~stemMidiWrite is also a standalone helper — call it manually to snapshot patterns.

// =============================================================================
// MIDI FILE WRITER — standalone helper
// =============================================================================
// ~stemMidiWrite.(path, tracksEvents, bpm, ppq)
//   tracksEvents : Array of Arrays.
//                  Each inner Array is one MIDI track (one voice).
//                  Each event is an Event with keys:
//                    \tick  (integer ticks from recording start)
//                    \pitch (0–127)
//                    \dur   (ticks, note-on to note-off)
//                    \vel   (1–127)
//                  Any order; notes may overlap.
//   bpm          : tempo to embed in MIDI tempo track
//   ppq          : ticks per quarter note (default 96)
//   trackNames   : optional Array of names, one per track
//
// Returns true on success, false on failure (logs error to post window).

~stemMidiWrite = { |path, tracksEvents, bpm=120, ppq=96, trackNames|
    var microspb, mkTrackBytes, tempoBytes, allTrackBytes, numTracks, f, ok;

    microspb = (60000000.0 / bpm).asInteger;

    // Build one track's bytes as Array.
    // Note on immediately, note off after dur ticks (running events aren't sorted back here —
    // for pattern-based capture events per voice rarely overlap, so this is fine).
    mkTrackBytes = { |events, name|
        var b = List.new;
        var lastTick = 0;

        // Append variable-length encoded integer
        var vl = { |n|
            var v = n.max(0).asInteger;
            var chunks = [];
            chunks = chunks.add(v.bitAnd(0x7F));
            v = v >> 7;
            while { v > 0 } {
                chunks = [(v.bitAnd(0x7F)) | 0x80] ++ chunks;
                v = v >> 7;
            };
            chunks.do { |byte| b.add(byte.bitAnd(0xFF)) };
        };

        // Every note becomes two messages with absolute times, sorted, so note
        // lengths never shift later notes and notes can overlap. At the same tick
        // an off goes before an on. A repeated pitch ends the previous one.
        var msgs = List.new, sounding = Dictionary.new;
        events.copy.sort { |x, y| x[\tick] <= y[\tick] }.do { |ev|
            var pitch = ev[\pitch].clip(0, 127).asInteger;
            var prev = sounding[pitch], off;
            if(prev.notNil and: { prev[0] > ev[\tick] }) { prev[0] = ev[\tick] };
            off = [ev[\tick] + ev[\dur].max(1), 0, 0x80, pitch, 0];
            // two hits of one pitch at the same tick: keep the first
            if(prev.isNil or: { prev[5] != ev[\tick] }) {
                sounding[pitch] = off.add(ev[\tick]);
                msgs.add([ev[\tick], 1, 0x90, pitch, ev[\vel].clip(1, 127).asInteger]);
                msgs.add(sounding[pitch]);
            } {
                prev[0] = prev[0].max(off[0]);
            };
        };
        if(name.notNil) {
            var str = name.asString.keep(127);
            b.addAll([0, 0xFF, 0x03, str.size]);
            str.do { |ch| b.add(ch.ascii.bitAnd(0x7F)) };
        };
        msgs.asArray.sort { |x, y|
            if(x[0] == y[0]) { x[1] <= y[1] } { x[0] < y[0] }
        }.do { |m|
            vl.(m[0] - lastTick);
            lastTick = m[0];
            b.addAll(m[2..4]);
        };
        // end-of-track meta event
        b.add(0); b.add(0xFF); b.add(0x2F); b.add(0x00);
        b.asArray
    };

    // Tempo track (track 0): just a tempo event + end-of-track
    tempoBytes = [
        0,                                      // delta 0
        0xFF, 0x51, 0x03,                       // set tempo meta
        (microspb >> 16).bitAnd(0xFF),
        (microspb >> 8).bitAnd(0xFF),
        microspb.bitAnd(0xFF),
        0, 0xFF, 0x2F, 0x00                     // end-of-track
    ];

    allTrackBytes = [tempoBytes] ++ tracksEvents.collect { |evs, i| mkTrackBytes.(evs, trackNames !? { trackNames[i] }) };
    numTracks = allTrackBytes.size;

    ok = try {
        f = File.new(path, "wb");
        if(f.isNil) { Error("Cannot open for write: " ++ path).throw };

        // MIDI header chunk
        "MThd".do { |c| f.putInt8(c.ascii) };
        f.putInt32(6, 'big');            // always 6
        f.putInt16(1, 'big');            // format 1 (multi-track)
        f.putInt16(numTracks, 'big');
        f.putInt16(ppq, 'big');

        // Track chunks
        allTrackBytes.do { |tb|
            "MTrk".do { |c| f.putInt8(c.ascii) };
            f.putInt32(tb.size, 'big');
            tb.do { |byte| f.putInt8(byte.bitAnd(0xFF)) };
        };

        f.close;
        ("[stemMidiWrite] written: " ++ path).postln;
        true
    } { |err|
        ("[stemMidiWrite] failed: " ++ err.errorString).warn;
        f.tryPerform(\close);
        false
    };
    ok
};

// Emergency restore if recording stops unexpectedly while MIDI spy is active.
// Safe to call even if no spy is active.
~stemMidiUnpatch = {
    // ~stemMidiOrigCallback is set to a Function or nil (nil = no spy active)
    // We use the midiActive-via-global flag: check if callback was patched
    Event.parentEvents[\default][\callback] = ~stemMidiOrigCallback;  // nil is fine (clears it)
    ~stemMidiOrigCallback = nil;
    "[stemRec] Event.default[\\callback] restored (or cleared).".postln;
};

// =============================================================================
// MAIN RECORDING FUNCTION
// =============================================================================
~stemDiskStart = { |tracks=#[], returns=#[], fileBase="take", dirPath="",
                    clock=nil, addAction=\addToTail, autoSplit=true, splitCodec=\pcm_s24le,
                    captureHistory=false, captureMidi=false, captureCC=false,
                    encodeMp3=true, deleteMixWav=true, startLatency=nil|

    var tIdx, rIdx, idxs, numChans, buf, defName, d, dstr, fullPath, baseName, sessionDir, baseDir, c, startBeat, synth;
    var names, sidecarPath, stemsDir, midiDir, ffmpegPath, ccLogPath;
    var sanitize, writeSidecar, doSplit, mkDirIfNeeded, findBin, debug, makeFinalize, finalize, didFinalize;
    // MIDI capture state
    var midiLog, midiStartBeat, midiEndTick, bpmAtStart, ppqn, midiActive, midiCbOrig, midiCbCount;
    var midiPath, begin;

    debug = true;
    didFinalize = false;
    ppqn = 96;

    sanitize = { |str|
        var s;
        s = str.asString;
        s = s.collect({ |ch| if(ch.isAlphaNum or: { [$_, $., $-, $ ].includes(ch) }) { ch } { $_ } }).join.replace(" ", "_");
        s
    };

    names = (tracks.collect({ |mc| var n; n = { mc.name }.try({ nil }); (n ?? { mc.asString }).asString }))
          ++ (returns.collect({ |mc| var n; n = { mc.name }.try({ nil }); (n ?? { mc.asString }).asString }));

    tIdx = tracks.collect({ |mc, i|
        { mc.inbus.index }.try({ |err|
            ("[stemRec] track '" ++ names[i] ++ "' failed to resolve inbus.index — DROPPED from recording: " ++ err.errorString).warn;
            nil
        })
    }).reject(_.isNil);
    rIdx = returns.collect({ |mc, i|
        { mc.inbus.index }.try({ |err|
            ("[stemRec] return '" ++ names[tracks.size + i] ++ "' failed to resolve inbus.index — DROPPED from recording: " ++ err.errorString).warn;
            nil
        })
    }).reject(_.isNil);
    idxs = tIdx ++ rIdx;

    if(idxs.isEmpty) {
        "stemDiskStart - no valid stem buses".warn;
        { |beats=0| nil }
    } {

    if(dirPath.isNil or: { dirPath == "" }) {
        dirPath = (~stemBaseDir ? (Platform.userHomeDir +/+ "recordings"));
    };
    dirPath = dirPath.asString.standardizePath;
    if(File.exists(dirPath).not) { File.mkdir(dirPath); ("created " ++ dirPath).postln; };

    d = Date.getDate;
    dstr = d.year.asString
        ++ "-" ++ d.month.asString.padLeft(2, "0")
        ++ "-" ++ d.day.asString.padLeft(2, "0")
        ++ "_" ++ d.hour.asString.padLeft(2, "0")
        ++ "-" ++ d.minute.asString.padLeft(2, "0")
        ++ "-" ++ d.second.asString.padLeft(2, "0");

    baseName   = fileBase ++ "_" ++ dstr;
    sessionDir = dirPath +/+ baseName;           // master session folder
    baseDir    = sessionDir;
    fullPath   = sessionDir +/+ (baseName ++ ".wav");

    sidecarPath = sessionDir +/+ (baseName ++ ".stemnames.txt");
    stemsDir    = sessionDir +/+ "stems";
    midiDir     = sessionDir +/+ "midi";
    midiPath    = midiDir +/+ (baseName ++ ".mid");
    ccLogPath   = sessionDir +/+ (baseName ++ ".cc.scd");

    mkDirIfNeeded = { |path| if(File.exists(path).not) { File.mkdir(path) } };

    writeSidecar = {
        var f;
        f = File(sidecarPath, "w");
        names.do { |nm| f.write(nm.asString ++ "\n") };
        f.close;
        ("wrote stem name sidecar: " ++ sidecarPath).postln;
    };

    findBin = { |cands|
        var p, whichPath;
        p = cands.detect { |p0| File.exists(p0) };
        if(p.isNil) {
            whichPath = ("which " ++ cands.last).unixCmdGetStdOut.tryPerform(\trim);
            if(whichPath.notNil and: { whichPath.size > 0 } and: { File.exists(whichPath) }) { p = whichPath };
        };
        p
    };

    ffmpegPath  = findBin.([ "/opt/homebrew/bin/ffmpeg",  "/usr/local/bin/ffmpeg",  "/usr/bin/ffmpeg",  "ffmpeg" ]);

    doSplit = {
        var chCount, pairs, key, keySafe, lch, rch, outName, mp3Name, gainStr, evenChans, oddChans, mixFilter, codec, scriptLines, scriptPath, scriptStr, i;
        if(ffmpegPath.isNil) {
            "autoSplit: ffmpeg not found on PATH; skipped".warn;
            ^nil
        };

        // Channel count is already known from the recording setup (numChans,
        // set when the buffer/synth were created) — no need to re-derive it by
        // probing the finished file. Probing was a race: even after the b_close
        // /done reply confirms the file is closed server-side, ffprobe could
        // still fail against a multi-GB file for a stretch afterward for
        // reasons unrelated to our own bookkeeping (e.g. filesystem writeback
        // settling), and there is nothing to gain by re-deriving a value we
        // already have with certainty.
        if(File.exists(fullPath).not) {
            ("[split] wav not found on disk, skipped: " ++ fullPath).warn;
            ("[split] rescue: run doSplit again later via ~stemRec[\\rescueSplit].()").postln;
            ^nil
        };
        chCount = numChans;
        if(chCount.odd) { ("[split] odd channel count " ++ chCount ++ " last channel ignored").warn };
        pairs = chCount div: 2;

        mkDirIfNeeded.(stemsDir);
        codec = splitCodec.asString;

        // Build a shell script so all ffmpeg commands run sequentially and
        // deleteMixWav fires only after all encoding is complete.
        scriptLines = List.with("#!/bin/sh");

        i = 0;
        pairs.do {
            lch = i * 2;
            rch = i * 2 + 1;
            key     = (i < names.size).if({ names[i] }, { "t" ++ (i + 1).asString });
            keySafe = sanitize.(key);
            outName = stemsDir +/+ (baseName ++ "_t" ++ (i + 1).asString ++ "__" ++ keySafe ++ ".wav");
            scriptLines.add(
                ffmpegPath
                ++ " -y -i " ++ fullPath.escapeChar($ )
                ++ " -filter_complex 'pan=stereo|FL=c" ++ lch ++ "|FR=c" ++ rch ++ "'"
                ++ " -c:a " ++ codec
                ++ " -metadata title=" ++ key.asString.escapeChar($ )
                ++ " " ++ outName.escapeChar($ )
            );
            (" -> " ++ outName ++ "  L=c" ++ lch ++ " R=c" ++ rch ++ " key=" ++ key).postln;
            i = i + 1;
        };

        // Mix-down MP3: sum all channel pairs to stereo with auto-normalisation (<)
        if(encodeMp3) {
            gainStr   = (1.0 / pairs).round(0.001).asString;
            evenChans = Array.series(pairs, 0, 2).collect { |ch| gainStr ++ "*c" ++ ch }.join("+");
            oddChans  = Array.series(pairs, 1, 2).collect { |ch| gainStr ++ "*c" ++ ch }.join("+");
            mixFilter = "[0:a]pan=stereo|FL=" ++ evenChans ++ "|FR=" ++ oddChans ++ ",loudnorm=I=-14:TP=-1[mix]";
            mp3Name = sessionDir +/+ (baseName ++ "_mix.mp3");
            scriptLines.add(
                ffmpegPath
                ++ " -y -i " ++ fullPath.escapeChar($ )
                ++ " -filter_complex '" ++ mixFilter ++ "'"
                ++ " -map '[mix]' -codec:a libmp3lame -b:a 320k"
                ++ " " ++ mp3Name.escapeChar($ )
            );
            (" -> mix-down MP3: " ++ mp3Name).postln;
        };

        if(deleteMixWav) { scriptLines.add("rm -- " ++ fullPath.escapeChar($ )) };

        scriptStr  = scriptLines.join("\n");
        scriptPath = "/tmp/stemrec_" ++ Date.getDate.rawSeconds.asInteger.asString ++ ".sh";
        if(debug) { ("[split] script:\n" ++ scriptStr).postln };
        File.new(scriptPath, "w").write(scriptStr).close;
        ("chmod +x " ++ scriptPath).unixCmdGetStdOut;
        scriptPath.unixCmd({ |exitCode|
            if(exitCode == 0) {
                ("stems written to " ++ stemsDir
                    ++ if(encodeMp3) { "\nmix MP3: " ++ mp3Name } { "" }).postln;
            } {
                ("[split] script exited with code " ++ exitCode ++ " — check post window").warn;
            };
            File.delete(scriptPath);
        });
        nil
    };

    makeFinalize = {
        finalize = {
            if(didFinalize) { "[finalize] already ran, skipping".postln; ^nil };
            didFinalize = true;
            // notes sent ahead of time for after the stop are left out below
            if(captureMidi) { midiEndTick = ((c.beats - midiStartBeat) * ppqn).round.asInteger };
            Routine({
                ("[finalize] stopping writer").postln;
                if(synth.notNil) { synth.free };
                s.sync;

                ("[finalize] closing buffer").postln;
                // s.sync after buf.close is NOT sufficient: /b_close is an async
                // command whose actual sf_close()/fclose() runs on the server's
                // NRT thread — /sync only confirms the command was dispatched,
                // not that the disk-thread finished closing the file. Wait for
                // the specific /done, /b_close, <bufnum> reply instead, which the
                // server sends only once the close (incl. header rewrite) is done.
                if(buf.notNil) {
                    var closeCond = Condition.new;
                    var closed = false;
                    var closeWatcher = OSCFunc({ |msg|
                        if(msg[1] == '/b_close' and: { msg[2] == buf.bufnum }) {
                            closed = true;
                            closeCond.test = true;
                            closeCond.signal;
                        };
                    }, '/done', s.addr);
                    buf.close;
                    Routine({
                        10.wait;
                        if(closed.not) {
                            "[finalize] /done reply for b_close not received within 10s — proceeding anyway".warn;
                            closeCond.test = true;
                            closeCond.signal;
                        };
                    }).play(AppClock);
                    closeCond.wait;
                    closeWatcher.free;
                };
                s.sync;

                // --- History save ---
                if(captureHistory) {
                    try {
                        var histPath = baseDir +/+ (baseName ++ ".history.scd");
                        History.end;
                        // saveStory writes directly to a supplied path (logFolder is read-only)
                        History.saveStory(histPath);
                        ("[stemRec] History saved: " ++ histPath).postln;
                    } { |e| ("[stemRec] History save failed: " ++ e.errorString).warn };
                };

                // --- CC logger close ---
                if(captureCC) { ~ccLogClose !? { ~ccLogClose.() } };

                // --- MIDI write ---
                if(captureMidi) {
                    // Stop capture first so no new events sneak in
                    midiActive = false;
                    // Restore Event.parentEvents[\default][\callback]
                    Event.parentEvents[\default][\callback] = ~stemMidiOrigCallback;  // nil is fine
                    ~stemMidiOrigCallback = nil;
                    ("[stemRec] MIDI spy fired " ++ midiCbCount ++ " times, tracks=" ++ midiLog.size).postln;
                    if(midiLog.notNil and: { midiLog.size > 0 }) {
                        // One .mid file per voice, named after the mixer channel.
                        var busToName = Dictionary.new;
                        idxs.do { |idx, i| busToName[idx] = names[i] };
                        "[stemRec] Writing " ++ midiLog.size ++ " MIDI files.".postln;
                        midiLog.keys.asArray.sort.do { |busIdx|
                            var vName = busToName[busIdx] ?? { "track_" ++ busIdx };
                            var vPath = midiDir +/+ (baseName ++ "_" ++ sanitize.(vName) ++ ".mid");
                            // one MIDI track per sound (Strudel), or one for the voice
                            var bySound = Dictionary.new, sounds;
                            midiLog[busIdx].do { |ev|
                                var key = (ev[\sound] ? vName).asSymbol;
                                if(ev[\tick] < midiEndTick) {
                                    ev[\dur] = ev[\dur].min(midiEndTick - ev[\tick]);
                                    bySound[key] = bySound[key].add(ev);
                                };
                            };
                            sounds = bySound.keys.asArray.sort;
                            if(sounds.notEmpty) {
                                ~stemMidiWrite.(vPath, sounds.collect { |k| bySound[k] }, bpmAtStart, ppqn, sounds);
                            };
                        };
                    } {
                        "[stemRec] MIDI capture: no events recorded.".postln;
                    };
                };

                if(autoSplit) {
                    ("[finalize] splitting in 0.3s").postln;
                    0.3.wait;
                    doSplit.();
                }{
                    ("autoSplit false; sidecar at " ++ sidecarPath).postln;
                };

                ("[finalize] freeing buffer").postln;
                if(buf.notNil) { buf.free };
                ("[finalize] done").postln;
            }).play(AppClock);
            nil
        };
        nil
    };

    c = clock ?? { thisThread.clock ?? TempoClock.default };
    startBeat = c.beats.ceil(1.0);
    bpmAtStart = (c.tempo * 60).round(0.01);

    defName = \__stemDiskOut__;
    SynthDef(defName, { |bufnum=0|
        var sig, ins;
        ins = Array.fill(idxs.size, { |j| In.ar(idxs[j], 2) });
        sig = ins.flat;
        DiskOut.ar(bufnum, sig);
    }).add;

    numChans = idxs.size * 2;

    begin = {
        mkDirIfNeeded.(sessionDir);
        mkDirIfNeeded.(midiDir);
        buf = Buffer.alloc(s, 65536, numChans);
        buf.write(
            path: fullPath,
            headerFormat: "WAV",
            sampleFormat: "int24",
            numFrames: 0,
            startFrame: 0,
            leaveOpen: true
        );
        writeSidecar.();
        // Place DiskOut at the root node tail — AFTER the default group and all
        // MixerChannel fadergroups (including post-send synths), so In.ar reads
        // current-block values written by sends/FX rather than zeroed bus state.
        // startLatency (seconds): set up now, start writing exactly that far ahead.
        if(startLatency.isNil) {
            synth = Synth.new(defName, [\bufnum, buf], RootNode(s), \addToTail);
        } {
            s.makeBundle(startLatency, {
                synth = Synth.new(defName, [\bufnum, buf], RootNode(s), \addToTail);
            });
        };
        makeFinalize.();

        // --- History start ---
        if(captureHistory) {
            try { History.start } { |e| ("[stemRec] History.start failed: " ++ e.errorString).warn };
            "[stemRec] History recording started.".postln;
        };

        // --- CC logger open ---
        if(captureCC) {
            if(~ccLogOpen.isNil) {
                "[stemRec] captureCC: cc-logger.scd not loaded — load _includes/cc-logger.scd first".warn;
            } {
                ~ccLogOpen.(ccLogPath);
                "[stemRec] CC logger active: ".post; ccLogPath.postln;
            };
        };

        // --- MIDI spy setup ---
        // Hook Event.parentEvents[\default][\callback] — called by play: AFTER the note event type fires,
        // so we never call the #{...} note handler via .value (no OutOfContextReturnError).
        if(captureMidi) {
            // midiLog: Dictionary busIndex -> List of events (one entry per active voice/channel)
            midiLog = Dictionary.new;
            // the beat where the audio file starts
            midiStartBeat = c.beats + ((startLatency ? 0) * c.tempo);
            midiActive = true;
            midiCbCount = 0;
            midiCbOrig = Event.parentEvents[\default][\callback];
            ~stemMidiOrigCallback = midiCbOrig;
            Event.parentEvents[\default][\callback] = { |ev|
                midiCbOrig !? { midiCbOrig.value(ev) };
                midiCbCount = midiCbCount + 1;
                if(midiCbCount <= 3) {
                    ("[MIDI spy] cb #" ++ midiCbCount
                        ++ " midiActive=" ++ midiActive
                        ++ " isRest=" ++ ev.isRest
                        ++ " type=" ++ ev[\type]
                        ++ " out=" ++ ev[\out]
                        ++ " freqClass=" ++ ev[\freq].class).postln;
                };
                // Only capture note-type events (skip \set, \rest, etc.)
                if(midiActive and: { ev.isRest.not } and: {
                    var t = ev[\type]; t.isNil or: { t == \note }
                }) {
                    var freq = ev[\freq];
                    if(freq.isKindOf(Number) or: { freq.isKindOf(SequenceableCollection) and: { freq.size > 0 } and: { freq.first.isKindOf(Number) } }) {
                        var outIdxRaw, outIdx, track, startBeats, durBeats, freqs, amps;
                        outIdxRaw = ev[\out];
                        outIdx = if(outIdxRaw.isKindOf(Number)) { outIdxRaw.asInteger } { -1 };
                        track = midiLog[outIdx];
                        if(track.isNil) { track = List.new; midiLog[outIdx] = track };
                        // \onset: the exact beat it sounds (Strudel sends notes ahead of time)
                        startBeats = (ev[\onset] ?? { c.beats + ((startLatency ? 0) * c.tempo) }) - midiStartBeat;
                        durBeats = (ev[\dur] ? 1).asFloat;
                        freqs = freq.asArray;
                        amps = ev[\amp].asArray;
                        freqs.do { |f, i|
                            if(f.isKindOf(Number) and: { startBeats > -0.02 }) {
                                var mn = f.cpsmidi.round.asInteger.clip(0, 127);
                                var vel = (amps.wrapAt(i).asFloat * 127).clip(1, 127).round.asInteger;
                                var tick = (startBeats * ppqn).round.asInteger.max(0);
                                var durTick = (durBeats * ppqn).round.asInteger.max(1);
                                track.add((tick: tick, pitch: mn, vel: vel, dur: durTick, sound: ev[\sound]));
                            };
                        };
                    };
                };
            };
            // Strudel notes that arrived before this but sound after the start
            ~strudelMidiRecent.do { |ev|
                if(ev[\onset] >= (midiStartBeat - 0.02)) {
                    Event.parentEvents[\default][\callback].value(ev);
                };
            };
            "[stemRec] MIDI capture active.".postln;
        };

        ("stemDisk start " ++ startBeat ++ " -> " ++ fullPath ++ "  chans " ++ numChans).postln;

        ~stemRec = (
            baseName:    baseName,
            sessionDir:  sessionDir,
            fullPath:    fullPath,
            stemsDir:    stemsDir,
            midiDir:     midiDir,
            sidecarPath: sidecarPath,
            midiPath:    midiPath,
            finalize:    { finalize.() },
            // Manual rescue if autoSplit failed (e.g. ffprobe raced a huge file
            // and exhausted retries) — re-runs the split against the .wav that's
            // already on disk. Safe to call any time after the recording stopped.
            rescueSplit: { Routine({ doSplit.() }).play(AppClock) }
        );
        nil
    };
    if(startLatency.isNil) { c.schedAbs(startBeat, begin) } { begin.value };

    { |beats=1|
        var stopBeat;
        stopBeat = c.beats + beats;
        ("stemDisk stop scheduled at " ++ stopBeat ++ " on " ++ c).postln;
        c.schedAbs(stopBeat, {
            ("stemDisk stop firing at " ++ stopBeat).postln;
            finalize.();
            nil
        })
    }

    } // end if(idxs.isEmpty) else
};

~stemStopNow = {
    if(~stemRec.isNil) {
        "stemStopNow: no active stem recording".warn;
    } {
        ("stemStopNow called").postln;
        if(~stemRec[\finalize].notNil) { ~stemRec[\finalize].value } { "stemStopNow: no finalize closure".warn };
    };
    nil
};
)
