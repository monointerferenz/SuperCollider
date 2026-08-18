(
// ============================================================
// GLITCH / MICROTONAL SOUNDSCAPE
// Standard SuperCollider UGens only
//
// Evaluate the complete block.
// Stop with: ~stopGlitchSoundscape.();
// ============================================================

s.waitForBoot({

    // --------------------------------------------------------
    // GLOBAL CONFIGURATION
    // --------------------------------------------------------

    ~root = 43.65;        // approximately F1
    ~tempo = 1.0;
    ~mainBus = Bus.audio(s, 2);
    ~reverbBus = Bus.audio(s, 2);

    ~allRoutines = List.new;
    ~allSynths = List.new;

    // A deliberately irregular microtonal pitch lattice.
    // Values are ratios rather than twelve-tone semitones.
    ~ratios = [
        1,
        16/15,
        9/8,
        7/6,
        6/5,
        5/4,
        4/3,
        11/8,
        7/5,
        3/2,
        8/5,
        5/3,
        7/4,
        15/8,
        2
    ];

    // --------------------------------------------------------
    // SYNTH DEFINITIONS
    // --------------------------------------------------------

    SynthDef(\microTone, {
        |
        out = 0,
        freq = 220,
        amp = 0.08,
        attack = 0.01,
        sustain = 0.4,
        release = 2.0,
        pan = 0,
        brightness = 3,
        detune = 0.002,
        send = 0.25
        |

        var env;
        var drift;
        var freqs;
        var sig;

        env = EnvGen.kr(
            Env.linen(attack, sustain, release, curve: [-4, 0, -5]),
            doneAction: 2
        );

        drift = LFNoise2.kr(
            [
                Rand(0.03, 0.12),
                Rand(0.03, 0.12),
                Rand(0.03, 0.12)
            ]
        ).bipolar(detune);

        freqs = freq * (1 + drift);

        sig = SinOsc.ar(freqs, Rand(0, 2pi));

        sig = sig + (
            SinOsc.ar(freqs * 2.001, Rand(0, 2pi))
            * brightness.linlin(0, 10, 0.01, 0.12)
        );

        sig = Splay.ar(sig, spread: 0.35, center: pan);

        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\microCluster, {
        |
        out = 0,
        freq = 110,
        amp = 0.05,
        duration = 5,
        pan = 0,
        spread = 0.025,
        density = 5,
        send = 0.5
        |

        var env;
        var modulation;
        var frequencies;
        var sig;

        env = EnvGen.kr(
            Env(
                [0, 1, 0.7, 0],
                [
                    duration * 0.15,
                    duration * 0.55,
                    duration * 0.3
                ],
                [-4, 0, -5]
            ),
            doneAction: 2
        );

        modulation = LFNoise2.kr(
            Array.fill(6, {
                Rand(0.02, 0.16)
            })
        ).bipolar(spread);

        frequencies = freq * (1 + modulation);

        sig = Mix.fill(6, { |index|
            var harmonic;
            var level;

            harmonic = [1, 1.5, 2, 2.5, 3, 4].at(index);
            level = 1 / (index + 1);

            SinOsc.ar(
                frequencies[index] * harmonic,
                Rand(0, 2pi),
                level
            );
        });

        sig = sig + (
            BPF.ar(
                PinkNoise.ar(0.1),
                freq * LFNoise1.kr(0.1).range(2, 8),
                0.02
            )
        );

        sig = LeakDC.ar(sig);
        sig = Pan2.ar(sig, pan);
        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\microPerc, {
        |
        out = 0,
        amp = 0.08,
        freq = 1800,
        decay = 0.08,
        pan = 0,
        click = 0.4,
        metallic = 0.5,
        send = 0.1
        |

        var env;
        var clickEnv;
        var body;
        var transient;
        var metallicBody;
        var sig;

        env = EnvGen.kr(
            Env.perc(0.0005, decay, curve: -8),
            doneAction: 2
        );

        clickEnv = EnvGen.kr(
            Env.perc(0.0001, decay * 0.08, curve: -10)
        );

        transient = HPF.ar(
            WhiteNoise.ar,
            freq.clip(300, 12000)
        ) * clickEnv * click;

        body = SinOsc.ar(
            XLine.kr(freq * 1.4, freq * 0.7, decay.max(0.01)),
            0,
            env
        );

        metallicBody = Ringz.ar(
            Impulse.ar(0),
            [
                freq,
                freq * 1.414,
                freq * 1.731,
                freq * 2.117
            ],
            decay * [0.6, 0.8, 1.1, 1.4]
        ).sum * metallic;

        sig = transient + body + metallicBody;
        sig = sig.tanh;
        sig = Pan2.ar(sig, pan);
        sig = sig * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\dustTick, {
        |
        out = 0,
        amp = 0.04,
        freq = 5000,
        decay = 0.03,
        pan = 0,
        send = 0.05
        |

        var env;
        var sig;

        env = EnvGen.kr(
            Env.perc(0.0001, decay, curve: -12),
            doneAction: 2
        );

        sig = ClipNoise.ar;
        sig = BPF.ar(
            sig,
            freq * LFNoise1.kr(30).range(0.7, 1.3),
            Rand(0.05, 0.3)
        );

        sig = sig * env * amp;
        sig = Pan2.ar(sig, pan);

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\glitchBurst, {
        |
        out = 0,
        amp = 0.05,
        duration = 0.2,
        rate = 90,
        centreFreq = 3000,
        pan = 0,
        bits = 6,
        send = 0.15
        |

        var env;
        var trigger;
        var stepped;
        var noise;
        var sig;

        env = EnvGen.kr(
            Env.perc(0.001, duration, curve: -6),
            doneAction: 2
        );

        trigger = Impulse.ar(
            rate * LFNoise1.kr(20).range(0.5, 2.0)
        );

        noise = TRand.ar(-1, 1, trigger);

        stepped = noise.round(
            2.pow(bits.neg)
        );

        sig = stepped * Decay2.ar(
            trigger,
            0.0001,
            LFNoise1.kr(8).range(0.002, 0.03)
        );

        sig = BPF.ar(
            sig,
            centreFreq * LFNoise2.kr(15).exprange(0.25, 4),
            LFNoise1.kr(8).range(0.05, 0.5)
        );

        sig = sig + (
            Pulse.ar(
                TExpRand.ar(40, 900, trigger),
                TRand.ar(0.02, 0.5, trigger)
            )
            * Decay.ar(trigger, 0.004)
            * 0.2
        );

        sig = LeakDC.ar(sig);
        sig = (sig * 3).tanh;
        sig = Pan2.ar(sig, pan);
        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\digitalCrackle, {
        |
        out = 0,
        amp = 0.04,
        duration = 1,
        density = 35,
        pan = 0,
        send = 0.15
        |

        var env;
        var triggers;
        var values;
        var sig;

        env = EnvGen.kr(
            Env.linen(0.01, duration, 0.1, curve: -4),
            doneAction: 2
        );

        triggers = Dust2.ar(
            density * LFNoise1.kr(4).exprange(0.2, 3)
        );

        values = TRand.ar(-1, 1, triggers);

        sig = values * Decay2.ar(
            triggers,
            0.0001,
            TRand.ar(0.001, 0.04, triggers)
        );

        sig = sig + (
            Crackle.ar(
                LFNoise2.kr(3).range(1.7, 1.99)
            ) * 0.08
        );

        sig = RHPF.ar(
            sig,
            LFNoise2.kr(7).exprange(200, 11000),
            LFNoise1.kr(5).range(0.05, 0.4)
        );

        sig = Pan2.ar(sig, pan);
        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\subPulse, {
        |
        out = 0,
        freq = 45,
        amp = 0.08,
        decay = 1,
        pan = 0,
        send = 0.05
        |

        var env;
        var pitchEnv;
        var sig;

        env = EnvGen.kr(
            Env.perc(0.005, decay, curve: -6),
            doneAction: 2
        );

        pitchEnv = EnvGen.kr(
            Env(
                [freq * 1.8, freq, freq * 0.8],
                [0.02, decay],
                [-8, -4]
            )
        );

        sig = SinOsc.ar(pitchEnv);
        sig = sig + (LFTri.ar(pitchEnv * 0.5) * 0.15);
        sig = LPF.ar(sig, 250);
        sig = Pan2.ar(sig, pan);
        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\electricBed, {
        |
        out = 0,
        amp = 0.025,
        baseFreq = 50,
        send = 0.4
        |

        var hum;
        var buzz;
        var clicks;
        var filteredNoise;
        var movement;
        var sig;

        movement = LFNoise2.kr([
            0.03,
            0.037
        ]).range(0.7, 1.3);

        hum = SinOsc.ar(
            [
                baseFreq,
                baseFreq * 1.002
            ] * movement,
            0,
            0.3
        );

        buzz = Mix.fill(5, { |index|
            var harmonic = index + 2;

            Pulse.ar(
                baseFreq * harmonic
                * LFNoise2.kr(0.05 + (index * 0.01)).range(0.998, 1.002),
                LFNoise1.kr(0.1).range(0.02, 0.3),
                0.03 / harmonic
            );
        });

        clicks = Dust2.ar(
            LFNoise1.kr(0.2).exprange(0.2, 12)
        );

        clicks = clicks * Decay2.ar(
            clicks.abs,
            0.0001,
            0.01
        );

        filteredNoise = BPF.ar(
            PinkNoise.ar(0.15),
            LFNoise2.kr(0.05).exprange(80, 4500),
            LFNoise2.kr(0.07).range(0.03, 0.3)
        );

        sig = hum + buzz + clicks + filteredNoise;
        sig = LeakDC.ar(sig);
        sig = HPF.ar(sig, 25);
        sig = sig * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\feedbackShard, {
        |
        out = 0,
        freq = 800,
        amp = 0.025,
        duration = 2,
        pan = 0,
        send = 0.4
        |

        var env;
        var excitation;
        var sig;

        env = EnvGen.kr(
            Env(
                [0, 1, 0.4, 0],
                [0.01, duration * 0.25, duration * 0.75],
                [-5, 0, -6]
            ),
            doneAction: 2
        );

        excitation = Dust2.ar(
            LFNoise1.kr(4).exprange(10, 200)
        );

        sig = Ringz.ar(
            excitation,
            freq * [
                1,
                1.003,
                1.117,
                1.503,
                2.009
            ],
            [
                0.08,
                0.11,
                0.17,
                0.21,
                0.13
            ]
        ).sum;

        sig = sig + (
            CombC.ar(
                sig,
                0.2,
                LFNoise2.kr(2).exprange(0.001, 0.08),
                duration * 0.5
            ) * 0.3
        );

        sig = (sig * 2).tanh;
        sig = Pan2.ar(sig, pan);
        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\slowNoiseBand, {
        |
        out = 0,
        amp = 0.025,
        duration = 8,
        centre = 500,
        pan = 0,
        send = 0.7
        |

        var env;
        var source;
        var sig;

        env = EnvGen.kr(
            Env(
                [0, 1, 0.8, 0],
                [
                    duration * 0.25,
                    duration * 0.45,
                    duration * 0.3
                ],
                [-5, 0, -5]
            ),
            doneAction: 2
        );

        source = PinkNoise.ar;

        sig = BPF.ar(
            source,
            centre * LFNoise2.kr(0.1).exprange(0.5, 2),
            LFNoise2.kr(0.08).range(0.01, 0.08)
        );

        sig = sig + (
            Resonz.ar(
                BrownNoise.ar,
                centre * 0.5,
                0.02
            ) * 0.3
        );

        sig = Pan2.ar(sig, pan);
        sig = sig * env * amp;

        Out.ar(out, sig);
        Out.ar(~reverbBus, sig * send);
    }).add;


    SynthDef(\reverbReturn, {
        |
        in = 0,
        out = 0,
        amp = 0.7
        |

        var sig;
        var wet;

        sig = In.ar(in, 2);

        wet = JPverb.ar(
            sig,
            t60: 7,
            damp: 0.4,
            size: 2.5,
            earlyDiff: 0.8,
            modDepth: 0.15,
            modFreq: 0.3
        );

        wet = HPF.ar(wet, 90);
        wet = LPF.ar(wet, 9000);

        Out.ar(out, wet * amp);
    }).add;


    SynthDef(\masterProcessor, {
        |
        in = 0,
        out = 0,
        amp = 0.8
        |

        var sig;

        sig = In.ar(in, 2);

        sig = LeakDC.ar(sig);
        sig = HPF.ar(sig, 25);

        sig = Compander.ar(
            sig,
            sig,
            thresh: 0.35,
            slopeBelow: 1,
            slopeAbove: 0.4,
            clampTime: 0.01,
            relaxTime: 0.2
        );

        sig = Limiter.ar(sig, 0.9, 0.01);
        sig = sig * amp;

        Out.ar(out, sig);
    }).add;

    s.sync;


    // --------------------------------------------------------
    // MIXER AND CONTINUOUS TEXTURE
    // --------------------------------------------------------

    ~reverbSynth = Synth.tail(
        s,
        \reverbReturn,
        [
            \in, ~reverbBus,
            \out, ~mainBus,
            \amp, 0.65
        ]
    );

    ~masterSynth = Synth.tail(
        s,
        \masterProcessor,
        [
            \in, ~mainBus,
            \out, 0,
            \amp, 0.9
        ]
    );

    ~electricBed = Synth(
        \electricBed,
        [
            \out, ~mainBus,
            \amp, 0.018,
            \baseFreq, 49.7,
            \send, 0.45
        ]
    );

    ~allSynths.add(~reverbSynth);
    ~allSynths.add(~masterSynth);
    ~allSynths.add(~electricBed);


    // --------------------------------------------------------
    // HELPER FUNCTIONS
    // --------------------------------------------------------

    ~microFrequency = {
        var octave;
        var ratio;
        var deviation;

        octave = [-2, -1, 0, 0, 0, 1, 1, 2].choose;
        ratio = ~ratios.choose;

        // Tiny continuously variable intonation offset
        deviation = rrand(-0.018, 0.018);

        ~root
        * ratio
        * (2 ** octave)
        * (2 ** deviation);
    };


    ~registerFrequency = { |lowOctave = -1, highOctave = 3|
        var ratio;
        var octave;

        ratio = ~ratios.choose;
        octave = rrand(lowOctave, highOctave);

        ~root * ratio * (2 ** octave);
    };


    ~addRoutine = { |routine|
        ~allRoutines.add(routine);
        routine.play(AppClock);
    };


    // --------------------------------------------------------
    // MICROTONAL MOTES
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            inf.do({
                var waitTime;
                var numberOfNotes;

                waitTime = exprand(0.12, 2.8) / ~tempo;
                numberOfNotes = [1, 1, 1, 2, 2, 3].choose;

                numberOfNotes.do({
                    Synth(
                        \microTone,
                        [
                            \out, ~mainBus,
                            \freq, ~microFrequency.(),
                            \amp, exprand(0.012, 0.055),
                            \attack, exprand(0.002, 0.08),
                            \sustain, exprand(0.05, 0.8),
                            \release, exprand(0.3, 4),
                            \pan, rrand(-0.9, 0.9),
                            \brightness, rrand(1.0, 8.0),
                            \detune, exprand(0.0002, 0.008),
                            \send, rrand(0.15, 0.65)
                        ]
                    );

                    rrand(0.004, 0.09).wait;
                });

                waitTime.wait;
            });
        })
    );


    // --------------------------------------------------------
    // SLOW MICROTONAL CLUSTERS
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            4.wait;

            inf.do({
                Synth(
                    \microCluster,
                    [
                        \out, ~mainBus,
                        \freq, ~registerFrequency.(-2, 1),
                        \amp, exprand(0.012, 0.045),
                        \duration, exprand(3, 14),
                        \pan, rrand(-0.8, 0.8),
                        \spread, exprand(0.002, 0.04),
                        \send, rrand(0.4, 0.9)
                    ]
                );

                exprand(2.5, 11).wait;
            });
        })
    );


    // --------------------------------------------------------
    // MICRO-PERCUSSION
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            1.wait;

            inf.do({
                var burstLength;
                var baseWait;

                burstLength = [1, 1, 2, 3, 5, 8].choose;
                baseWait = [
                    0.03125,
                    0.046875,
                    0.0625,
                    0.09375,
                    0.125,
                    0.1875
                ].choose / ~tempo;

                burstLength.do({
                    if(0.82.coin, {
                        Synth(
                            \microPerc,
                            [
                                \out, ~mainBus,
                                \amp, exprand(0.012, 0.07),
                                \freq, exprand(300, 7500),
                                \decay, exprand(0.008, 0.18),
                                \pan, rrand(-1.0, 1.0),
                                \click, rrand(0.1, 0.9),
                                \metallic, rrand(0.05, 0.8),
                                \send, rrand(0.02, 0.3)
                            ]
                        );
                    });

                    (
                        baseWait
                        * [0.5, 1, 1, 1, 1.5, 2].choose
                        * rrand(0.85, 1.15)
                    ).wait;
                });

                exprand(0.15, 2.5).wait;
            });
        })
    );


    // --------------------------------------------------------
    // HIGH-FREQUENCY DUST AND TICKS
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            inf.do({
                if(0.75.coin, {
                    Synth(
                        \dustTick,
                        [
                            \out, ~mainBus,
                            \amp, exprand(0.005, 0.035),
                            \freq, exprand(1500, 14000),
                            \decay, exprand(0.002, 0.06),
                            \pan, rrand(-1.0, 1.0),
                            \send, rrand(0.01, 0.15)
                        ]
                    );
                });

                exprand(0.015, 0.45).wait;
            });
        })
    );


    // --------------------------------------------------------
    // IRREGULAR DIGITAL GLITCH BURSTS
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            3.wait;

            inf.do({
                var repetitions;

                repetitions = [1, 1, 1, 2, 3, 5].choose;

                repetitions.do({
                    Synth(
                        \glitchBurst,
                        [
                            \out, ~mainBus,
                            \amp, exprand(0.01, 0.06),
                            \duration, exprand(0.025, 0.45),
                            \rate, exprand(20, 900),
                            \centreFreq, exprand(150, 11000),
                            \pan, rrand(-1.0, 1.0),
                            \bits, rrand(2, 10),
                            \send, rrand(0.02, 0.35)
                        ]
                    );

                    exprand(0.01, 0.18).wait;
                });

                exprand(0.4, 5).wait;
            });
        })
    );


    // --------------------------------------------------------
    // CRACKLE CLOUDS
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            6.wait;

            inf.do({
                Synth(
                    \digitalCrackle,
                    [
                        \out, ~mainBus,
                        \amp, exprand(0.008, 0.04),
                        \duration, exprand(0.2, 3),
                        \density, exprand(4, 180),
                        \pan, rrand(-0.95, 0.95),
                        \send, rrand(0.05, 0.45)
                    ]
                );

                exprand(1, 8).wait;
            });
        })
    );


    // --------------------------------------------------------
    // SUB-PERCUSSION
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            8.wait;

            inf.do({
                if(0.72.coin, {
                    Synth(
                        \subPulse,
                        [
                            \out, ~mainBus,
                            \freq, ~root * [0.5, 0.75, 1, 1.125].choose,
                            \amp, exprand(0.025, 0.11),
                            \decay, exprand(0.2, 1.8),
                            \pan, rrand(-0.35, 0.35),
                            \send, rrand(0.01, 0.12)
                        ]
                    );
                });

                [
                    0.25,
                    0.375,
                    0.5,
                    0.75,
                    1,
                    1.5,
                    2,
                    3
                ].choose.wait;
            });
        })
    );


    // --------------------------------------------------------
    // RESONANT FEEDBACK SHARDS
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            10.wait;

            inf.do({
                if(0.65.coin, {
                    Synth(
                        \feedbackShard,
                        [
                            \out, ~mainBus,
                            \freq, ~registerFrequency.(0, 4),
                            \amp, exprand(0.006, 0.032),
                            \duration, exprand(0.4, 5),
                            \pan, rrand(-0.9, 0.9),
                            \send, rrand(0.3, 0.85)
                        ]
                    );
                });

                exprand(1.5, 10).wait;
            });
        })
    );


    // --------------------------------------------------------
    // SLOW SPECTRAL NOISE BANDS
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            2.wait;

            inf.do({
                Synth(
                    \slowNoiseBand,
                    [
                        \out, ~mainBus,
                        \amp, exprand(0.006, 0.025),
                        \duration, exprand(4, 18),
                        \centre, exprand(80, 6000),
                        \pan, rrand(-0.9, 0.9),
                        \send, rrand(0.5, 0.95)
                    ]
                );

                exprand(4, 14).wait;
            });
        })
    );


    // --------------------------------------------------------
    // LARGE-SCALE EVOLUTION
    // --------------------------------------------------------

    ~addRoutine.(
        Routine({
            inf.do({
                var newTempo;
                var newRoot;

                // Slowly alter event density.
                newTempo = exprand(0.65, 1.5);
                ~tempo = newTempo;

                // Occasionally move to another fundamental.
                if(0.4.coin, {
                    newRoot = [
                        36.71,  // D1
                        38.89,  // Eb1
                        41.20,  // E1
                        43.65,  // F1
                        46.25,  // Gb1
                        48.99,  // G1
                        51.91,  // Ab1
                        55.00   // A1
                    ].choose;

                    ~root = newRoot;
                });

                rrand(25.0, 55.0).wait;
            });
        })
    );


    // --------------------------------------------------------
    // STOP FUNCTION
    // --------------------------------------------------------

    ~stopGlitchSoundscape = {
        "Stopping glitch soundscape...".postln;

        ~allRoutines.do({ |routine|
            routine.stop;
        });

        ~allSynths.do({ |synth|
            synth.free;
        });

        ~mainBus.free;
        ~reverbBus.free;

        "Glitch soundscape stopped.".postln;
    };


    "Glitch soundscape started.".postln;
    "Stop with: ~stopGlitchSoundscape.();".postln;
});
)

// Increase global event density -- 1.4
~tempo = 1.4;

// Make it more sparse -- 0.65
~tempo = 0.65;

// Change the fundamental -- 36.71
~root = 36.71;

// Higher tonal centre -- 55
~root = 55;

// Reduce the electrical background -- \amp, 0.008)
~electricBed.set(\amp, 0.008);

// Increase the electrical background -- \amp, 0.03)
~electricBed.set(\amp, 0.03);

// Change the mains-hum frequency -- \baseFreq, 50
~electricBed.set(\baseFreq, 50);

// Stop the complete composition -- ()
~stopGlitchSoundscape.();