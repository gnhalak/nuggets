
// This file contains all of the SynthDefs for the sound effects I used to sound re-design the short film "Nuggets". After coding all of the SynthDefs, I recorded them into audio files in SuperCollider and aligned them with the video using Logic Pro (timing the sounds to the video in SuperCollider would have been unncessarily tedious and difficult, since it has no built in video syncing tools). The code that I executed in order to record each sound and its variations is below each SynthDef.

// FOOTSTEPS
(
SynthDef(\step, { |out=0, amp=0.4, dur=0.15, cutoff=5000, verb=0.2|
    var env, noise, crunch, crackle, sig, thud, thudEnv;

    env = EnvGen.kr(Env.perc(0.001, dur, 1, -4), doneAction: 2);
    crunch = BPF.ar(WhiteNoise.ar, Rand(800, 1500), 0.2) * env;

	thudEnv = EnvGen.kr(Env.perc(0.001, dur * 0.6, 1, -2));
    thud = SinOsc.ar(Rand(50, 80), 0, thudEnv * 0.4);

	sig = crunch + thud;
	sig = LPF.ar(sig, cutoff);
	sig = (FreeVerb.ar(sig, mix: verb, room: 0.3, damp: 0.5)).dup;

    Out.ar(out, sig * amp);
}).add;
)

(
// 35 steps, time controls pace
~time = 0.645;

Routine({
	35.do {
		Synth(\step, [\dur, 0.2, \cutoff, 5000, \verb, 0.2]); // change cutoff/verb for darker footsteps
		~time.wait;
	}
}).play;
)

// NUGGET SHIMMER
(
~chimes = Buffer.read(s, "chimes.wav".resolveRelative);
~harp = Buffer.read(s, "harp.wav".resolveRelative);
~shimmerBus = Bus.audio(s, 2);

// shimmer reverb effect
SynthDef(\shimmer, { |inbus, amp=0.3, preDelay=0.25, shift=2|
    var input, delayed, pitchShifted, reverb, echoes, mix;

    input = In.ar(inbus, 2);
    delayed = DelayN.ar(input, preDelay + 0.1, preDelay); // initial predelay
    pitchShifted = PitchShift.ar(delayed, 0.2, shift, 0.02, 0.01); // pitch shift up an octave
    reverb = FreeVerb.ar(pitchShifted, mix: 0.9, room: 0.9, damp: 0.3);
    echoes = Mix.fill(4, { //generate 4 random echoes for atmosphere
        var delayTime = Rand(0.2, 0.8);
        var decayTime = Rand(2, 4);
        CombC.ar(reverb, 1.0, delayTime, decayTime)
    });

    mix = Mix.new([reverb, echoes]) * amp;
    mix = LPF.ar(mix, 2000);

	Out.ar(0, mix);
}).add;

// synth that plays audio from a buffer
SynthDef(\playBuf, { |buf, amp=0.5, rate=1, fadeTime=5, out=0, loop=1|
    var sig;
    sig = PlayBuf.ar(2, buf, rate * BufRateScale.kr(buf), loop: loop, doneAction: 2);
	sig = (sig * amp).dup;
    Out.ar(out, sig);
}).add;
)

// run sample through shimmer effect
(
Synth(\shimmer, [\inbus, ~shimmerBus, \amp, 0.5, \shift, 1]);
Synth(\playBuf, [\buf, ~chimes, \out, ~shimmerBus]);
)

// HEAD TURN
(
SynthDef(\headturn, { |freq, amp = 0.3, pan = 0, dur = 0.5, speed = 0.1, reverbMix = 0.2, roomSize = 0.5|
    var baseFreq, pitchEnv, freqEnv, osc, env, reverb, sig;

    pitchEnv = EnvGen.kr(Env([0.7, 1.0], [dur], \exp), doneAction: 0); //pitch envelope
    baseFreq = freq * pitchEnv;
    osc = SinOsc.ar([baseFreq, baseFreq * (1 + speed)], 0, 0.2); //two detuned oscilattors

	env = EnvGen.ar(Env.perc(dur * 0.2, dur * 0.8, 1, curve: -4), doneAction: 2);
    reverb = FreeVerb.ar(osc * env, mix: reverbMix, room: roomSize, damp: 0.4);
    sig = Pan2.ar(reverb, SinOsc.kr(0.2, 0, 1) * 0.5);  // panning

    Out.ar(0, sig * amp);
}).add;
)

//play head turn sound
Synth(\headturn, [\freq, 440, \amp, 0.5, \dur, 1, \speed, 0.1, \reverbMix, 0.3]);


// TING (nugget poked)
(
SynthDef(\ting, {|freq, amp = 0.2, dur = 3.0|
    var env, sig, sig2, delays, shimmer;

    env = EnvGen.ar(Env.perc(0.001, dur, curve: -6), doneAction: 2);
    sig = SinOsc.ar([freq, freq * 1.01]) * env; //slight stereo detuning
    sig = BPF.ar(sig, freq, 0.2);
    sig2 = SinOsc.ar(freq * 2, 0, 0.2) * env; //overtone an octave higher
    sig2 = BPF.ar(sig2, freq * 2, 0.2);
	// short delays
	delays = Mix.new([
        CombC.ar(sig + sig2, 0.3, 0.15, 2),
        CombC.ar(sig + sig2, 0.3, 0.22, 1.5),
        CombC.ar(sig + sig2, 0.3, 0.18, 1.2)
    ]);
    shimmer = AllpassC.ar(delays, 0.1, { Rand(0.01, 0.05) } ! 2, 1.5);
    sig = FreeVerb.ar(shimmer, mix: 0.6, room: 0.9, damp: 0.3);

    Out.ar(0, sig * amp);
}).add;
)

(
// notes recorded: 89 (F6), 87 (D#6), 82 (A#5), 75 (D#5), 73 (C#5)
~tingNote = 73;
Synth(\ting, [\amp, 0.05, \freq, ~tingNote.midicps]);
)

// BOUNCE
(
SynthDef(\bounce, {|freq = 200, amp = 0.4, dur = 0.5|
    var env, pitchEnv, osc, sig;

    env = EnvGen.ar(Env.perc(0.01, dur, curve: -4), doneAction: 2);
    pitchEnv = EnvGen.ar(Env.new(
        levels: [1, 0.6, 1],
        times: [dur * 0.2, dur * 0.6],
        curve: [-5, 5]
    ));
    osc = SinOsc.ar(freq * pitchEnv);
    osc = osc + (SinOsc.ar(freq * 2 * pitchEnv, 0, 0.2));
	sig = (BPF.ar(osc, freq * 1.2, 0.4)).dup;

    Out.ar(0, sig * env * amp);
}).add;
)

(
// frequencies: 53 (F3) for first one, 49 (C#3) for second one
~bounceNote = 53;
Synth(\bounce, [\freq, ~bounceNote.midicps, \dur, 1.3, \amp, 0.6]);
)

// UNDULATING
(
SynthDef(\undulate, {|freq = 200, amp = 0.4, dur = 2, lfoRate = 0.1|
    var env, lfo, osc, sig, pitchEnv;

	// more smooth/gradual pitch and amp envelope
    env = EnvGen.ar(Env.perc(0.1, dur, curve: -4), doneAction: 2);
    lfo = SinOsc.kr(lfoRate, 0, 0.3);
    pitchEnv = EnvGen.ar(Env.new(
        levels: [1, 0.7, 1],
        times: [dur * 0.3, dur * 0.7],
        curve: [-5, 5]
    ));
    osc = SinOsc.ar(freq * pitchEnv * (1 + lfo));
	sig = (BPF.ar(osc, freq * 1.2, 0.4)).dup;

    Out.ar(0, sig * env * amp);
}).add;
)

(
// frequencies: 53 (F3) for first one, 49 (C#3) for second one
~undulateNote = 53;
Synth(\undulate, [\freq, ~undulateNote.midicps, \dur, 1.5, \amp, 0.6, \lfoRate, 2]);
)

// SLURP + POP
(
SynthDef(\slurpSuck, {|amp = 0.5, dur = 1.0, slurpRate = 1.5|
    var slurpEnv, pitchEnv, noise, mod, filt1, filt2, slurp, popTrigger, popEnv, pop, sig, finalEnv;

	// rising amplitude envelope
    slurpEnv = EnvGen.ar(Env.new(
        levels: [0.0, 1.0, 0.0],
        times: [dur, 0.00001],
        curve: [6, -4]
    ));

    // rising pitch envelope
    pitchEnv = EnvGen.kr(Env.new(
        levels: [800, 3000],
        times: [dur + 0.1],
        curve: -6
    ));

    // pink noise slurp
    noise = PinkNoise.ar();
    mod = SinOsc.kr(slurpRate, 0, 150, pitchEnv);
    filt1 = BPF.ar(noise, mod, 0.15);
    filt2 = BPF.ar(noise, mod * 1.1, 0.1);
    slurp = (filt1 + filt2) * slurpEnv;

	// pop at the end (triggered right before slurp ends)
	popTrigger = DelayN.kr(Impulse.kr(0), 1, dur - 0.02);
    popEnv = EnvGen.ar(Env.perc(0.001, 0.3), gate: popTrigger);
    pop = SinOsc.ar(174, 0, popEnv * 0.4);
    pop = FreeVerb.ar(pop, mix: 0.6, room: 0.9, damp: 0.3);

    sig = (slurp + pop).dup;
    finalEnv = EnvGen.kr(Env([1, 0], [dur + 0.5]), doneAction: 2);
    Out.ar(0, sig * amp * finalEnv);
}).add;
)

// play slurp + pop sound
Synth(\slurpSuck, [\dur, 1.2]);

// MARIMBA
(
SynthDef(\marimba, { |freq = 440, amp = 0.3, modIndex = 2.5, modRatio = 1.5, decay = 2.0|
    var env, modulator, carrier, sig, stereo;

    env = EnvGen.kr(Env.perc(0.005, decay, 1, -4), doneAction: 2);

    modulator = SinOsc.ar(freq * modRatio, 0, freq * modIndex * env);
    carrier = SinOsc.ar(freq + modulator, 0, env);

    sig = LPF.ar(carrier, 800);
	sig = (FreeVerb.ar(sig, mix: 0.4, room: 0.8, damp: 0.4)).dup;

    Out.ar(0, sig * amp);
}).add;
)

// melody for first flight
(
~tempo = TempoClock.new(93/60);

Pbind(
    \instrument, \marimba,
    \dur, Pseq([1, 1, 1, 1, 1, 1, 1.25, 1, 1, 1, 1], 1),
    \freq, Pseq([
        58.midicps,   // Bb3
        61.midicps,   // C#4
        63.midicps,   // Eb4
        65.midicps,   // F4
        68.midicps,   // Ab4
        70.midicps,   // Bb4
        [73.midicps, 75.midicps],  // C#5 + Eb5
		63.midicps,   // Eb4
		[75.midicps, 77.midicps],  // C#5 + Eb5
		63.midicps,   // Eb4
		[75.midicps, 77.midicps, 80.midicps, 82.midicps ]  // C#5 + Eb5
    ], 1),
    \amp, 0.2
).play(~tempo);
)

// IMPACT (bird falling)
(
SynthDef(\birdImpact, {|out=0, amp=0.8, freq=40|
    var crackEnv, thumpEnv, glitchEnv, crunchEnv;
    var crack, thump, glitch, crunch, sig;

	// multiple sound layers for a rich, weighty impact
    crackEnv = EnvGen.kr(Env.perc(0.001, 0.08));
    crack = BPF.ar(WhiteNoise.ar, 4500, 0.2) * crackEnv;

    thumpEnv = EnvGen.kr(Env.perc(0.001, 0.4));
    thump = SinOsc.ar(freq, 0, 0.7) * thumpEnv;

    glitchEnv = EnvGen.kr(Env.perc(0.001, 0.1));
    glitch = Crackle.ar(1.95) * glitchEnv * 0.3;
    glitch = HPF.ar(glitch, 2000);

    crunchEnv = EnvGen.kr(Env.perc(0.001, 0.25));
    crunch = RLPF.ar(PinkNoise.ar, 600, 0.4) * crunchEnv * 0.5;

	// combine layers
    sig = crack + thump + glitch + crunch;
    sig = tanh(sig * 5); //distortion
	sig = (FreeVerb.ar(sig, mix: 0.1, room: 0.7, damp: 0.4)).dup;

    Out.ar(out, sig * amp);
}).add;
)

// play impact
Synth(\birdImpact, [\freq, 40])

// DISTORTED DESCENT
(
SynthDef(\binShiftFadeOut, { |out=0, buf, dur=10|
    var input, chain, shift, ampEnv;

    input = PlayBuf.ar(2, buf, BufRateScale.kr(buf), doneAction: 2).mean;

	shift = EnvGen.kr(
		Env.new(levels: [1.0, 0.25], times: [dur], curve: 6)  // starts slow, drops steeply
	);

    // using PV_BinShift to pitch-shift sample
    chain = FFT(LocalBuf(2048), input);
    chain = PV_BinShift(chain, shift);
	// while also fading out volume
    ampEnv = EnvGen.kr(Env.linen(0.1, dur - 0.2, 0.1), doneAction: 2);

    Out.ar(out, IFFT(chain).dup * 0.5 * ampEnv);
}).add;
)

// descending harp sample
Synth(\binShiftFadeOut, [\buf, ~harp, \dur, 5]);

// INJURY CRACKLE
(
SynthDef(\injuryCrackle, { |out=0, amp=0.3, intensity=1.0|
	var crackle, noise, hiss, grit, sig;

	crackle = Crackle.ar(1.8 + (0.2 * intensity)) * (0.2 + 0.2 * intensity);
	crackle = HPF.ar(crackle, 500);

	noise = WhiteNoise.ar * 0.2;
	hiss = BPF.ar(noise, 6000, 0.3);

	grit = Dust2.ar(80 * intensity) * Decay2.ar(Impulse.ar(100), 0.001, 0.03 + 0.05 * intensity);
	grit = BPF.ar(grit, 8000, 0.2) * 0.5;

	sig = crackle + hiss + grit;
	sig = tanh(sig * 2);
	sig = Pan2.ar(sig, LFNoise1.kr(0.2).range(-0.3, 0.3)); //dynamic panning

	Out.ar(out, sig * amp);
}).add;
)

// play injury crackle sound
Synth(\injuryCrackle);

// WHOOSH (for body shakes)
(
SynthDef(\whoosh, { |out=0, amp=0.5, range=800|
	var sig, env, noise;

	env = EnvGen.kr(Env.perc(0.01, 0.3, curve: -4), doneAction: 2);
	noise = WhiteNoise.ar * env;
	sig = BPF.ar(noise, XLine.kr(300, range, 0.3), 0.2);
	sig = Pan2.ar(whoosh, LFNoise1.kr(5).range(-0.6, 0.6)); // stereo sweep

	Out.ar(out, sig * amp);
}).add;
)

// play whoosh
Synth(\whoosh, [\range, 800]); // change range to slightly change shape of sound

// BIRD TREMBLE
(
SynthDef(\tremble, { |out=0, amp=0.6, dur=2|
	var freqBase, vibrato, tremble, flickerEnv, sig, ampEnv;

	freqBase = 1800;
	vibrato = SinOsc.kr(20).range(-200, 200);
	tremble = SinOsc.ar(freqBase + vibrato);

	flickerEnv = LFNoise2.kr(30).range(0.4, 1.0);
	ampEnv = EnvGen.kr(Env.linen(0.1, dur - 0.2, 0.1), doneAction: 2);

	sig = tanh(tremble * 4);
	sig = (LPF.ar(sig, 500)).dup;

	Out.ar(out, sig * amp * flickerEnv * ampEnv);
}).add;
)

// play tremble
Synth(\tremble);

// WARPED
(
SynthDef(\warped, { |out=0, buf, amp=0.4, rateFactor=1, cutoff=3000|
    var sig, env, rate, dist, crushed;

    rate = BufRateScale.kr(buf) * rateFactor;
    sig = PlayBuf.ar(2, buf, rate, loop: 0);

    dist = tanh(sig * 5);
    crushed = Decimator.ar(dist, LFNoise1.kr(1).range(4000, 12000), 12);
    sig = LPF.ar(crushed, cutoff).dup;

    env = EnvGen.kr(Env.perc(0.01, BufDur.kr(buf) / rate), doneAction: 2);

    Out.ar(out, sig * amp * env);
}).add;
)

// warped harp sample:
Synth(\warped, [\buf, ~harp]);

// BIN SHIFT with bus routing capability
(
SynthDef(\binShiftBusInput, { |in=0, out=0, dur=10|
    var input, chain, shift, ampEnv;

    input = In.ar(in, 1); // mono input from bus
    shift = EnvGen.kr(
		Env.new(levels: [1.0, 0.25], times: [dur], curve: 6)  // starts slow, drops steeply
	);
    chain = FFT(LocalBuf(2048), input);
    chain = PV_BinShift(chain, shift);
    ampEnv = EnvGen.kr(Env.linen(0.1, dur - 0.2, 0.1), doneAction: 2);

    Out.ar(out, IFFT(chain).dup * 0.5 * ampEnv);
}).add;
)

// harp with warp and pitch descent effects
(
~warpBus = Bus.audio(s, 1);
Synth(\binShiftBusInput, [\in, ~warpBus, \dur, 5]);
Synth(\warped, [\buf, ~harp, \out, ~warpBus, \rateFactor, 0.5]); // change rateFactor to 1 for normal speed
)

// muddier version
(
~warpBus = Bus.audio(s, 1);
Synth(\binShiftBusInput, [\in, ~warpBus, \dur, 10]);
Synth(\warped, [\buf, ~harp, \out, ~warpBus, \rateFactor, 0.5, \cutoff, 500]);
)


// BODY MOVEMENT
(
SynthDef(\bodyCreak, { |out=0, amp=0.6, dur=2|
    var trig, noise, shaped, dist, filtered, boosted, sig, env;

    trig = Impulse.ar(LFNoise1.kr(3).range(7, 10)); // random impulse triggers
    noise = PinkNoise.ar(1);
    shaped = Decay2.ar(trig, 0.005, 0.1) * noise; //shape each burst
    dist = tanh(shaped * 6);
	// filters + boosting
	filtered = BLowPass4.ar(dist, 3500, 1);
    filtered = HPF.ar(filtered, 150);
    boosted = BPeakEQ.ar(filtered, freq: 400, rq: 0.4, db: 5);
	sig = (FreeVerb.ar(boosted, mix: 0.3, room: 0.5, damp: 0.3)).dup;

	env = EnvGen.kr(
        Env([1, 1, 0], [dur - 0.1, 0.1], \lin),  // sustain full volume, fast release
        doneAction: 2
    );

    Out.ar(out, sig * amp * env);

}).add;
)

// play body creaking
Synth(\bodyCreak, [\dur, 5]);

// INHALE (slurp minus the pop)
(
SynthDef(\inhale, {|amp = 0.5, dur = 1.0, slurpRate = 1.5|
    var slurpEnv, pitchEnv, noise, mod, filt1, filt2, slurp, sig, finalEnv;

	// rising amplitude envelope
    slurpEnv = EnvGen.ar(Env.new(
        levels: [0.0, 1.0, 0.0],
        times: [dur, 0.00001],
        curve: [6, -4]
    ));

    // rising pitch envelope
    pitchEnv = EnvGen.kr(Env.new(
        levels: [800, 3000],
        times: [dur + 0.1],
        curve: -6
    ));

    // pink noise slurp
    noise = PinkNoise.ar();
    mod = SinOsc.kr(slurpRate, 0, 150, pitchEnv);
    filt1 = BPF.ar(noise, mod, 0.15);
    filt2 = BPF.ar(noise, mod * 1.1, 0.1);
    slurp = (filt1 + filt2) * slurpEnv;
    sig = slurp.dup;
    finalEnv = EnvGen.kr(Env([1, 0], [dur + 0.5]), doneAction: 2);
    Out.ar(0, sig * amp * finalEnv);
}).add;
)

// play inhale
Synth(\inhale);

// WIND NOISE
(
SynthDef(\windNoise, { |out=0, amp=0.3, filterFreq=500, distAmount=0.1, modFreq=0.3|
    var noise, sig, modulatedFilter, modDepth;

    noise = WhiteNoise.ar(1);
	modDepth = filterFreq / 5;
    modulatedFilter = filterFreq + (LFNoise1.kr(modFreq) * modDepth);
	sig = LPF.ar(noise, modulatedFilter).dup;

    Out.ar(out, sig * amp);
}).add;
)

// play wind
Synth(\windNoise, [\dur, 10, \amp, 0.4, \filterFreq, 500]);

// RUMBLE
(
SynthDef(\rumble, { |out=0, amp=0.3, freq=20, modFreq=0.1, modDepth=3|
    var sig, mod, rumble;
    mod = LFNoise1.kr(modFreq).linlin(-1, 1, -3, 3); // pitch wobble
    sig = SinOsc.ar(freq + mod);
	sig = (tanh(sig * 3)).dup; // slight saturation

    Out.ar(out, sig * amp);
}).add;
)

// play rumble
Synth(\rumble);