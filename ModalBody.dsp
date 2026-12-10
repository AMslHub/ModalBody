import("stdfaust.lib");
import("maths.lib");
declare name "Modal Body V2.9.1 - Extended Modal Bodies";
declare version "2.9.1";
declare description "37 modal bodies; 96 body modes; ten excitation types; six shared direct/sympathetic tonal resonators; three cavity modes; linear quadrature resonators";

// 01 Compile-time configuration: 1/2/3/4 = 24/48/72/96 body modes + 6 anchors + 3 cavity modes.
MAX_BANKS = 4;

// 02 Trigger
hit = button("01 Trigger/HIT");
autoOn = checkbox("01 Trigger/Auto Trigger");
autoFreq = hslider("01 Trigger/Frequency[unit:Hz]",2.0,0.1,25,0.01);
strength = hslider("01 Trigger/Strength",0.8,0,1,0.01);
humanStrength = hslider("01 Trigger/Human Strength[unit:%]",0,0,50,1);
manualTrig = hit : ba.impulsify;
autoTrig = os.lf_imptrain(autoFreq)*autoOn;
trig = min(1.0,manualTrig+autoTrig);
humanGain = 1.0+humanStrength/100.0*no.noises(3,0);
impulseExcitation = trig*strength*humanGain;

// 03 Body
freq = hslider("02 Body/Frequency[unit:Hz]",110,20,4000,0.01);
size = hslider("02 Body/Size",1.0,0.25,4,0.01);
requestedModes = hslider("02 Body/Modes",96,24,96,24);
modeCount = min(24*MAX_BANKS,int(requestedModes));
modalComplexity = hslider("02 Body/Modal Complexity",0.65,0,1,0.01);
f0 = freq/size;

// 04 Tuning
tuningMode = nentry("02b Tuning/Tuning Mode[style:menu{'Harmonic':0;'Chord':1}]",0,0,1,1);
chord = nentry("02b Tuning/Chord Type[style:menu{'unison':0;'octaves':1;'fifths':2;'major':3;'minor':4;'dim':5;'aug':6;'maj7':7;'maj9':8;'maj13':9;'maj7sharp11':10;'maj69':11;'min7':12;'min9':13;'min11':14;'min13':15;'minmaj9':16;'min69':17;'dom7':18;'dom9':19;'dom11':20;'dom13':21;'dom7flat9':22;'dom7sharp9':23;'altered':24;'sus2':25;'sus4':26;'sus9':27;'halfdim':28;'dim7':29;'quartal':30;'tritone':31;'minpent':32;'majpent':33;'wholetone':34;'cluster':35}]",12,0,35,1);
harmonicity = hslider("02b Tuning/Harmonicity",0,0,1,0.01);
chordDetune = hslider("02b Tuning/Chord Detune[unit:cent]",8,0,50,0.1);

// 05 Spectral voicing
spectralVoicing = nentry("02c Spectral Voicing/Voicing[style:menu{'Original':0;'Open':1;'Bass Split':2;'Upper Structure':3}]",0,0,3,1);
inversion = hslider("02c Spectral Voicing/Inversion",0,0,5,1);
chordSpread = hslider("02c Spectral Voicing/Chord Spread",0,0,3,1);

// 06 Performance Edition: harmonicity is a direct control, no internal envelope.
// Frequencies and damping depend only on controls and the sample rate.

// 07 Tonal core: inherited V2.3.1 harmonicity link for direct excitation
tonalCore = hslider("02e Tonal Core/Tonal Core",0.65,0,1,0.01);
coreDecay = hslider("02e Tonal Core/Core Decay",1.5,0.1,8,0.01);
coreBrightness = hslider("02e Tonal Core/Core Brightness",0.5,0,1,0.01);
// V2.9: share the existing six tonal resonators between direct excitation
// and sympathetic excitation. No extra resonator bank and no feedback path.
// Mix=0 preserves the original core, including its hidden state at H=0.
// Mix=1 allows sympathetic resonance even when Harmonicity=0.
sympatheticMix = hslider("02f Sympathetic Resonance/Sympathetic Mix",0,0,1,0.01);
sympatheticGain = hslider("02f Sympathetic Resonance/Coupling Gain",1,0,4,0.01);
coreDirectAmount = (1.0-sympatheticMix)*harmonicity;
coreSympatheticAmount = sympatheticMix;
coreMixSum = coreDirectAmount+coreSympatheticAmount;
coreDirectWeight = select2(int(sympatheticMix==0),coreDirectAmount/max(1.0e-12,coreMixSum),1.0);
coreSympatheticWeight = coreSympatheticAmount/max(1.0e-12,coreMixSum);
effectiveCore = tonalCore*coreMixSum;

// 08 Material controls
material = nentry("03 Material/Material[style:menu{'Wood':0;'Glass':1;'Metal':2;'Ceramic':3;'Stone':4;'Sheet Drum':5;'Oil Barrel':6;'Metal Tube':7;'Gong':8;'Steel Plate':9;'Bell':10;'Cymbal':11;'African Log Drum':12;'Djembe':13;'Taiko':14;'Singing Bowl':15;'Crystal Bowl':16;'Frame Drum':17;'Udu':18;'Bamboo Drum':19;'Tabla':20;'Steel Tongue Drum':21;'Hammered Strings':22;'Plucked Strings':23;'Prepared Piano':24;'Kalimba':25;'Vibraphone':26;'Marimba':27;'Tubular Bells':28;'Spring Resonator':29;'Waterphone':30;'Snare Drum':31;'Musical Saw':32;'Open Air Tube':33;'Closed Air Tube':34;'Bamboo Angklung':35;'Irregular Scrap Metal':36}]",2,0,36,1);
modalDecay = hslider("03 Material/Decay",1.0,0.1,4,0.01);
decayTracking = hslider("03 Material/Decay Tracking",0.5,0,1,0.01);
damping = hslider("03 Material/Damping",0.3,0,1,0.01);
brightness = hslider("03 Material/Brightness",0.5,0,1,0.01);

// 08a String controls (V2.7): only indices 22..24.
// B is the dimensionless inharmonicity coefficient; profile scales vary.
stringStiffness = hslider("03a Strings/String Stiffness",0.001,0,0.02,0.00001);
// 0 = velocity kick (hammer), 1 = displacement kick (pluck).
pluckStrikeMix = hslider("03a Strings/Pluck - Strike Mix",0.5,0,1,0.01);
isString = (material>=22)*(material<=24);
stringMix = isString*pluckStrikeMix;

// 08b Acoustic Cavity (V2.5)
// Amount = 0 reproduces the V2.4 signal path.
// Size is a relative volume, not a linear dimension. Opening geometry is fixed.
// Decay multiplies the profile-specific amplitude time constants (tau).
cavityAmount = hslider("03b Acoustic Cavity/Cavity Amount",0,0,1,0.01);
cavitySize = hslider("03b Acoustic Cavity/Cavity Size",1,0.25,4,0.01);
cavityDecay = hslider("03b Acoustic Cavity/Cavity Decay",1,0.1,4,0.01);

// 09 Excitation
strikePosition = hslider("04 Excitation/Strike Position",0.35,0,1,0.01);
strikeAmount = hslider("04 Excitation/Strike Amount",0,0,1,0.01);
strikeHardness = hslider("04 Excitation/Strike Hardness",1,0,1,0.01);
// V2.6: 0 = original spatial excitation; 1 = Bessel shape where mapped.
besselAmount = hslider("04 Excitation/Bessel Amount",1,0,1,0.01);
// V2.8: default 0 preserves the original V2.7 impulse and hardness.
excitationType = nentry("04a Advanced Excitation/Excitation Type[style:menu{'Legacy Impulse':0;'Metal Hammer':1;'Wood Mallet':2;'Felt Mallet':3;'Stochastic':4;'Advanced Stochastic':5;'Stochastic Brush':6;'Particle Impact':7;'Random Bounce':8;'Stochastic Friction':9}]",0,0,9,1);

// 09b Advanced Stochastic: shared controls for excitation types 5..9.
// Duration sets the noise cloud length; hardness sets the short onset pulse.
stochasticDuration = hslider("04b Advanced Stochastic/Duration[unit:ms]",25,2,150,0.1);
stochasticDensity = hslider("04b Advanced Stochastic/Density",0.45,0,1,0.01);
stochasticColor = hslider("04b Advanced Stochastic/Color",0.5,0,1,0.01);
stochasticSpread = hslider("04b Advanced Stochastic/Position Spread",0.15,0,1,0.01);
stochasticImpact = hslider("04b Advanced Stochastic/Impact Mix",0.2,0,1,0.01);

// 10 Nonlinear body controls
nonlinearity = hslider("05 Nonlinear/Nonlinearity",0,0,1,0.01);
bloomAmount = hslider("05 Nonlinear/Bloom Amount",0.7,0,1,0.01);
bloomTime = hslider("05 Nonlinear/Bloom Time[unit:ms]",120,5,600,1);
crash = hslider("05 Nonlinear/Crash",0.65,0,1,0.01);

// 11 Performance Edition: pitch glide and glide spread removed.

// 12 Stereo pickup
stereoSpread = hslider("07 Stereo/Stereo Spread",0.6,0,1,0.01);

// 13 Output and protection
volume = hslider("08 Output/Volume",0.7,0,1,0.01);
headroom = hslider("08 Output/Headroom[unit:dB]",6,0,24,0.1);
saturation = hslider("08 Output/Saturation",0,0,1,0.01);
limiterOn = nentry("09 Protection/Limiter Enable[style:menu{'Off':0;'On':1}]",1,0,1,1);
limiterThreshold = hslider("09 Protection/Limiter Threshold",0.85,0.3,0.95,0.01);
limiterRelease = hslider("09 Protection/Limiter Release[unit:ms]",150,10,1000,1);
softThreshold = hslider("09 Protection/Softclip Threshold",0.9,0.5,0.95,0.01);
softCeiling = 0.98;

// 14 Original 36 chord definitions (V2.3.1)
chordCount = (1,2,2,3,3,3,3,4,5,6,5,5,4,5,6,6,5,5,4,5,6,6,5,5,6,3,3,4,4,4,4,2,5,5,6,6) : ba.selectn(36,int(chord));
chord1 = 0.0;
chord2 = (0,12,7,4,3,3,4,4,4,4,4,4,3,3,3,3,3,3,4,4,4,4,4,4,4,2,5,5,3,3,5,6,3,2,2,1) : ba.selectn(36,int(chord));
chord3 = (0,0,0,7,7,6,8,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,6,7,7,7,6,6,10,0,5,4,4,2) : ba.selectn(36,int(chord));
chord4 = (0,0,0,0,0,0,0,11,11,11,11,9,10,10,10,10,11,9,10,10,10,10,10,10,10,0,0,14,10,9,15,0,7,7,6,3) : ba.selectn(36,int(chord));
chord5 = (0,0,0,0,0,0,0,0,14,14,18,14,0,14,14,14,14,14,0,14,14,14,13,15,13,0,0,0,0,0,0,0,10,9,8,4) : ba.selectn(36,int(chord));
chord6 = (0,0,0,0,0,0,0,0,0,21,0,0,0,0,17,21,0,0,0,0,17,21,0,0,15,0,0,0,0,0,0,0,0,0,10,5) : ba.selectn(36,int(chord));

// 15 Inversion and voicing
anchorSemi(k) = (chord1,chord2,chord3,chord4,chord5,chord6) : ba.selectn(6,int(min(5,max(0,k-1))));
invIndex = min(int(inversion),max(0,int(chordCount)-1));
topAnchor = anchorSemi(chordCount);
inversionSpan = 12.0*(1.0+floor(topAnchor/12.0));
anchorRank(k) = int(k-1-invIndex+chordCount)%int(chordCount);
invertedSemi(k) = anchorSemi(k)+inversionSpan*(k-1<invIndex);
voicingOctaves(rank) = (chordCount>1)*((spectralVoicing==1)*floor(rank/2.0)-(spectralVoicing==2)*(rank==0)+(spectralVoicing==3)*(rank>=ceil(chordCount/2.0)));
spreadOctaves(rank) = (chordCount>1)*(floor(chordSpread*rank/max(1.0,chordCount-1.0)+0.5)-floor(chordSpread/2.0));
voicedSemi(k) = invertedSemi(k)+12.0*(voicingOctaves(anchorRank(k))+spreadOctaves(anchorRank(k)));
bassAnchor = voicedSemi(invIndex+1);
voicingActive = ((invIndex>0)+(chordSpread>0)+(spectralVoicing>0))>0;

// 16 Nearest voiced chord tone
pitchClass(s) = s-12.0*floor(s/12.0);
nearestVoicedNote(p,k) = pc+12.0*oct with {
    pc = pitchClass(anchorSemi(k));
    lowerOctave = select2(int(voicingActive),0.0,ceil((voicedSemi(k)-pc)/12.0));
    oct = max(lowerOctave,floor((p-pc)/12.0+0.5));
};
chordCandidate(p,k) = select2(int(chordCount>=k),10000.0,nearestVoicedNote(p,k));
closerTone(p,a,b) = select2(int(abs(a-p)>abs(b-p)),a,b);
nearestChordSemi(p) = closerTone(p,closerTone(p,chordCandidate(p,1),chordCandidate(p,2)),closerTone(p,closerTone(p,chordCandidate(p,3),chordCandidate(p,4)),closerTone(p,chordCandidate(p,5),chordCandidate(p,6))));

// 17 Material lookup: original indices 0..29 retained; 30..36 added.
// Four bounded selectors: no extra resonators.
pickBody(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,t,u,v,w,x,y,z,aa,ab,ac,ad,ae,af,ag,ah,ai,aj,ak) =
    select2(int(material>=30),
        select2(int(material>=22),
            select2(int(material>=12),
                ((a,b,c,d,e,f,g,h,i,j,k,l):ba.selectn(12,int(min(11,material)))),
                ((m,n,o,p,q,r,s,t,u,v):ba.selectn(10,int(max(0,min(9,material-12)))))),
            ((w,x,y,z,aa,ab,ac,ad):ba.selectn(8,int(max(0,min(7,material-22)))))),
        ((ae,af,ag,ah,ai,aj,ak):ba.selectn(7,int(max(0,min(6,material-30)))))
    );

// 18-21 Mode tables
// New models are experimental, physically inspired presets, NOT measured spectra.
// Frame Drum frequency ratios use selected roots of the ideal circular membrane.
// https://www.acs.psu.edu/drussell/demos/membranecircle/circle.html
// Other instruments use stylized effective modes; no coupled membrane/air solver.
//  0 Wood
//  1 Glass
//  2 Metal
//  3 Ceramic
//  4 Stone
//  5 Sheet Drum
//  6 Oil Barrel
//  7 Metal Tube
//  8 Gong
//  9 Steel Plate
// 10 Bell
// 11 Cymbal
// 12 African Log Drum
// 13 Djembe
// 14 Taiko
// 15 Singing Bowl
// 16 Crystal Bowl
// 17 Frame Drum
// 18 Udu
// 19 Bamboo Drum
// 20 Tabla
// 21 Steel Tongue Drum
// 22 Hammered Strings
// 23 Plucked Strings
// 24 Prepared Piano
// 25 Kalimba
// 26 Vibraphone
// 27 Marimba
// 28 Tubular Bells
// 29 Spring Resonator
// 30 Waterphone
// 31 Snare Drum
// 32 Musical Saw
// 33 Open Air Tube
// 34 Closed Air Tube
// 35 Bamboo Angklung
// 36 Irregular Scrap Metal
// V2.9.1: waterphone, snare, saw, angklung and scrap are designed profiles,
// not measured spectra. Air-column ratios and pressure shapes are analytic.

// Primary frequency ratios
r1 = 1.0;
r2 = pickBody(
    2.76,2.32,1.48,1.62,2.76,1.27,1.18,2.756,1.36,1.39,1.51,1.52,
    1.37,1.59,1.11,2.71,2.74,1.59334,2.35,1.84,2.01,2.01,
    2,2,2,6.27,4,4,2.01,1.31,
    1.42,1.59334,1.94,2,3,2,1.071
);
r3 = pickBody(
    3.8,4.15,2.14,2.8,4.43,1.59,1.43,5.404,1.72,1.57,2,2.14,
    2.76,2.14,1.59,4.91,5.05,2.13555,3.61,2.76,2.99,2.98,
    3,3,3,17.55,10,10.1,2.76,1.86,
    1.91,2.13555,2.68,3,5,2.78,1.37
);
r4 = pickBody(
    5.4,5.72,2.97,3.55,5.83,1.83,1.86,8.933,2.13,2.18,2.4,2.92,
    3.25,2.3,1.83,7.76,8.03,2.29542,4.83,4.1,4.03,4.13,
    4,4,4,34.4,16.3,16.5,3.54,2.42,
    2.38,2.29542,3.77,4,7,3.98,1.82
);
r5 = pickBody(
    8.2,6.8,4.08,4.65,7.2,2.21,2.13,13.34,2.45,2.49,3,4.12,
    4.45,2.65,2.14,11.12,11.65,2.65307,5.71,5.4,5.05,5.56,
    5,5,5,56.9,23.1,24.3,4.76,3.28,
    2.95,2.65307,4.83,5,9,5.32,1.91
);
r6 = pickBody(
    9.6,8.35,5.43,5.7,8.35,2.74,2.71,18.64,2.91,2.83,3.76,5.73,
    5.4,2.92,2.3,15.03,15.95,2.9173,7.12,6.7,6.1,6.73,
    6,6,6,84.8,29.9,31.8,5.4,4.19,
    3.54,2.9173,6.25,6,11,6.72,2.47
);
r7 = pickBody(
    12.5,9.3,6.82,7.1,10.1,3.38,3.27,24.82,3.58,3.38,4.18,7.9,
    6.85,3.5,2.65,19.48,20.87,3.15546,8.9,8.93,7.3,8.25,
    7,7,7,118,39.4,42,6.71,5.65,
    4.32,3.15546,7.82,7,13,8.48,3.08
);
r8 = pickBody(
    14.1,11.2,8.21,8.6,12.4,3.91,3.86,31.89,4.21,3.72,5.13,10.8,
    8.93,4.06,2.92,24.47,26.4,3.50015,11.4,11.1,8.45,10.4,
    8,8,8,156,49.5,52.3,8.93,7.13,
    5.08,3.50015,9.45,8,15,10.31,3.21
);
r9 = pickBody(
    16.2,13.4,10.4,10.1,14.7,4.73,4.47,39.83,4.83,4.61,6.32,14.6,
    11.3,5.55,3.5,29.99,32.6,3.59848,14.8,13.34,10.2,12.8,
    9,9,9,199,60.8,64.1,11.1,9.23,
    6.17,7.3,11.8,9,17,13.2,4.52
);
r10 = pickBody(
    18.5,15.2,12.3,12.6,17.1,5.86,5.29,48.66,5.71,5.14,7.11,20.2,
    13.34,8.12,4.62,36.03,39.4,5.41212,18.1,16.9,13.1,15.3,
    10,10,10,247,73.4,77.2,13.34,12.0,
    7.63,10.1,14.7,10,19,16.3,5.86
);
r11 = pickBody(
    21.3,17.8,15.7,14.2,20.8,7.12,6.42,58.37,6.84,6.39,8.23,28.7,
    17.2,12.6,7.35,42.6,46.8,7.89252,22.4,20.4,17.4,18.9,
    11,11,11,300,87.1,91.4,18.64,16.1,
    9.28,14.8,18.3,11,21,20.2,8.16
);
r12 = pickBody(
    24.6,21.1,19.2,17.3,24.3,8.65,7.81,68.96,8.37,7.53,9.76,39.4,
    21.8,21.4,12.8,49.8,54.8,10.92254,27.1,25.2,22.8,23.1,
    12,12,12,358,102,107,24.82,21.5,
    12.1,21.2,22.9,12,23,24.8,11.37
);

// Primary amplitudes
a1 = 1.0;
a2 = pickBody(
    0.45,0.7,0.75,0.8,0.6,0.75,0.9,0.7,0.85,0.72,0.75,0.65,
    0.65,0.76,0.82,0.72,0.48,0.72,0.35,0.58,0.83,0.46,
    0.96,0.95,0.95,0.28,0.22,0.36,0.6,0.72,
    0.72,0.78,0.12,0.420448208,0.420448208,0.85,0.83
);
a3 = pickBody(
    0.35,0.4,0.6,0.4,0.35,0.65,0.75,0.45,0.78,0.58,0.85,0.75,
    0.42,0.58,0.62,0.52,0.25,0.57,0.25,0.46,0.65,0.25,
    0.91,0.89,0.68,0.11,0.11,0.19,0.44,0.83,
    0.83,0.62,0.08,0.253278562,0.253278562,0.23,0.59
);
a4 = pickBody(
    0.2,0.3,0.8,0.3,0.3,0.8,0.6,0.3,0.66,0.8,0.62,0.8,
    0.32,0.43,0.46,0.33,0.14,0.45,0.2,0.33,0.45,0.34,
    0.85,0.83,0.9,0.045,0.07,0.09,0.49,0.62,
    0.56,0.47,0.06,0.176776695,0.176776695,0.36,0.89
);
a5 = pickBody(
    0.16,0.25,0.42,0.18,0.25,0.5,0.8,0.2,0.55,0.68,0.42,0.75,
    0.27,0.42,0.43,0.24,0.085,0.4,0.15,0.24,0.32,0.21,
    0.82,0.77,0.48,0.02,0.045,0.045,0.35,0.75,
    0.67,0.42,0.045,0.133748061,0.133748061,0.19,0.73
);
a6 = pickBody(
    0.1,0.22,0.55,0.12,0.2,0.58,0.48,0.14,0.47,0.48,0.45,0.7,
    0.22,0.36,0.37,0.16,0.055,0.34,0.12,0.19,0.24,0.16,
    0.75,0.71,0.77,0.012,0.032,0.03,0.29,0.56,
    0.48,0.35,0.033,0.106490517,0.106490517,0.16,0.68
);
a7 = pickBody(
    0.07,0.13,0.3,0.08,0.12,0.4,0.55,0.1,0.42,0.55,0.3,0.65,
    0.16,0.32,0.31,0.1,0.035,0.29,0.095,0.14,0.19,0.11,
    0.7,0.65,0.61,0.008,0.02,0.021,0.21,0.63,
    0.41,0.3,0.026,0.087826879,0.087826879,0.12,0.52
);
a8 = pickBody(
    0.05,0.11,0.2,0.05,0.1,0.28,0.38,0.08,0.36,0.37,0.25,0.6,
    0.12,0.27,0.26,0.075,0.025,0.26,0.075,0.11,0.16,0.08,
    0.65,0.59,0.45,0.005,0.015,0.015,0.17,0.43,
    0.42,0.24,0.021,0.0743254447,0.0743254447,0.09,0.56
);
a9 = pickBody(
    0.04,0.09,0.17,0.04,0.08,0.23,0.3,0.06,0.31,0.32,0.18,0.55,
    0.08,0.25,0.21,0.052,0.018,0.22,0.055,0.075,0.12,0.058,
    0.6,0.53,0.65,0.004,0.011,0.009,0.13,0.48,
    0.29,0.68,0.017,0.0641500299,0.0641500299,0.065,0.43
);
a10 = pickBody(
    0.03,0.07,0.15,0.03,0.06,0.2,0.24,0.04,0.27,0.24,0.14,0.48,
    0.05,0.22,0.17,0.035,0.012,0.18,0.043,0.06,0.1,0.04,
    0.55,0.48,0.37,0.003,0.008,0.006,0.09,0.34,
    0.26,0.59,0.013,0.0562341325,0.0562341325,0.045,0.31
);
a11 = pickBody(
    0.02,0.05,0.12,0.02,0.04,0.15,0.16,0.03,0.2,0.2,0.1,0.4,
    0.035,0.18,0.13,0.022,0.008,0.13,0.031,0.04,0.075,0.028,
    0.5,0.43,0.45,0.002,0.005,0.004,0.055,0.23,
    0.18,0.5,0.01,0.0499182261,0.0499182261,0.033,0.25
);
a12 = pickBody(
    0.01,0.04,0.09,0.01,0.03,0.12,0.12,0.02,0.15,0.16,0.08,0.35,
    0.02,0.15,0.09,0.015,0.005,0.1,0.023,0.025,0.05,0.02,
    0.46,0.38,0.32,0.001,0.003,0.002,0.035,0.17,
    0.13,0.4,0.008,0.0447737472,0.0447737472,0.022,0.19
);

// Primary decay multipliers (350 ms reference time constant)
d1 = pickBody(
    1,1,1,1,1,0.6,1.2,2.6,4,1.3,3.5,0.95,
    0.48,0.4,1.05,6,8,0.32,0.62,0.25,0.67,2.5,
    2.8,2.1,1.45,1.8,6.0,0.95,4.2,1.3,
    4.2,0.28,7.8,1.15,1.45,0.6,1.45
);
d2 = pickBody(
    0.5,0.85,0.9,0.75,0.45,0.55,1,2,3.8,1.2,3,1.1,
    0.3,0.26,0.83,4.4,5.7,0.29,0.24,0.18,0.56,1.65,
    2.2,1.65,0.7,0.4,1.6,0.36,3.2,1.05,
    3.8,0.2,0.85,0.813172798,1.02530483,0.48,0.56
);
d3 = pickBody(
    0.35,0.65,0.85,0.5,0.22,0.42,0.75,1.6,3.3,1.1,2.6,1.3,
    0.25,0.23,0.62,3.2,3.8,0.25,0.15,0.14,0.42,1.2,
    1.7,1.3,0.35,0.19,0.65,0.19,2.45,0.82,
    4.7,0.16,0.58,0.66395281,0.83715789,0.22,1.2
);
d4 = pickBody(
    0.25,0.6,0.95,0.35,0.18,0.32,0.65,1.2,2.8,0.95,2.3,1.2,
    0.19,0.18,0.5,2.25,2.5,0.22,0.12,0.1,0.3,0.95,
    1.35,1.02,0.52,0.1,0.35,0.11,1.85,0.72,
    3.1,0.13,0.42,0.575,0.725,0.25,0.32
);
d5 = pickBody(
    0.16,0.5,0.6,0.2,0.12,0.28,0.55,0.85,2.3,0.8,1.8,1.05,
    0.14,0.15,0.38,1.6,1.6,0.19,0.09,0.085,0.22,0.67,
    1.1,0.82,0.24,0.055,0.22,0.075,1.4,0.52,
    3.5,0.11,0.3,0.514295635,0.648459713,0.16,1.72
);
d6 = pickBody(
    0.12,0.4,0.8,0.16,0.1,0.2,0.45,0.6,1.9,0.72,1.5,0.95,
    0.12,0.12,0.32,1.15,1,0.16,0.075,0.07,0.17,0.49,
    0.9,0.65,0.31,0.035,0.14,0.05,1.05,0.46,
    2.6,0.09,0.24,0.469485534,0.591960021,0.13,0.47
);
d7 = pickBody(
    0.07,0.3,0.5,0.12,0.08,0.15,0.33,0.42,1.6,0.6,1.2,0.8,
    0.09,0.1,0.26,0.85,0.7,0.14,0.06,0.055,0.13,0.35,
    0.72,0.52,0.17,0.025,0.1,0.035,0.78,0.39,
    2.4,0.08,0.19,0.434659144,0.548048486,0.1,0.89
);
d8 = pickBody(
    0.06,0.28,0.65,0.1,0.07,0.12,0.27,0.3,1.25,0.5,0.95,0.7,
    0.07,0.08,0.21,0.62,0.45,0.12,0.05,0.045,0.1,0.25,
    0.58,0.42,0.22,0.02,0.075,0.025,0.58,0.31,
    1.85,0.07,0.15,0.406586399,0.512652416,0.08,0.25
);
d9 = pickBody(
    0.05,0.24,0.4,0.08,0.06,0.1,0.22,0.22,1,0.42,0.72,0.6,
    0.055,0.065,0.17,0.45,0.32,0.1,0.04,0.033,0.075,0.17,
    0.47,0.34,0.12,0.016,0.05,0.019,0.42,0.26,
    1.6,0.07,0.12,0.383333333,0.483333333,0.065,0.72
);
d10 = pickBody(
    0.04,0.2,0.3,0.07,0.05,0.07,0.18,0.16,0.8,0.32,0.55,0.5,
    0.04,0.045,0.12,0.33,0.23,0.07,0.032,0.026,0.055,0.12,
    0.38,0.27,0.15,0.013,0.035,0.015,0.3,0.19,
    1.2,0.058,0.09,0.363661931,0.458530261,0.05,0.37
);
d11 = pickBody(
    0.03,0.15,0.25,0.05,0.04,0.05,0.12,0.12,0.65,0.25,0.4,0.4,
    0.032,0.028,0.075,0.24,0.16,0.042,0.024,0.021,0.037,0.085,
    0.31,0.22,0.09,0.01,0.025,0.012,0.21,0.14,
    0.9,0.043,0.07,0.346738046,0.43719145,0.04,0.48
);
d12 = pickBody(
    0.02,0.1,0.2,0.04,0.03,0.04,0.08,0.08,0.5,0.2,0.3,0.3,
    0.025,0.018,0.04,0.17,0.11,0.024,0.018,0.016,0.023,0.06,
    0.25,0.18,0.08,0.008,0.02,0.01,0.15,0.1,
    0.65,0.035,0.05,0.331976405,0.418578945,0.03,0.21
);

// Split/intermediate mode parameters
splitAmount = pickBody(
    0.012,0.02,0.035,0.028,0.045,0.065,0.045,0.008,0.018,0.05,0.006,0.045,
    0.012,0.018,0.022,0.004,0.0016,0.012,0.009,0.014,0.007,0.006,
    0.002,0.0008,0.012,0.002,0.0015,0.002,0.005,0.038,
    0.026,0.032,0.002,0,0,0.009,0.068
);
splitLevel = pickBody(
    0.18,0.26,0.3,0.23,0.14,0.45,0.4,0.18,0.45,0.48,0.35,0.65,
    0.12,0.16,0.24,0.48,0.24,0.12,0.12,0.14,0.15,0.25,
    0.2,0.12,0.35,0.12,0.09,0.1,0.32,0.55,
    0.48,0.22,0.08,0,0,0.24,0.64
);
splitLife = pickBody(
    0.35,0.95,0.95,0.65,0.28,0.5,0.75,0.95,1,0.9,1,0.85,
    0.38,0.4,0.7,1,0.95,0.4,0.35,0.38,0.5,0.85,
    0.9,0.85,0.65,0.65,0.9,0.55,0.95,0.75,
    0.92,0.66,0.7,1,1,0.64,0.77
);
interLevel = pickBody(
    0.3,0.22,0.25,0.3,0.38,0.65,0.55,0.15,0.35,0.55,0.16,0.75,
    0.16,0.24,0.24,0.045,0.025,0.2,0.11,0.15,0.12,0.12,
    0.05,0.035,0.16,0.06,0.035,0.045,0.12,0.55,
    0.35,0.42,0.035,0,0,0.19,0.71
);
interLife = pickBody(
    0.18,0.16,0.13,0.14,0.12,0.2,0.25,0.12,0.45,0.3,0.15,0.65,
    0.18,0.16,0.25,0.2,0.12,0.14,0.14,0.14,0.16,0.22,
    0.3,0.25,0.23,0.18,0.2,0.17,0.35,0.4,
    0.48,0.25,0.16,1,1,0.21,0.46
);

// 22 Split modes
r13 = r1*(1.0+1*splitAmount); a13 = a1*splitLevel*1; d13 = d1*splitLife;
r14 = r2*(1.0-0.75*splitAmount); a14 = a2*splitLevel*0.85; d14 = d2*splitLife;
r15 = r3*(1.0+0.6*splitAmount); a15 = a3*splitLevel*1; d15 = d3*splitLife;
r16 = r4*(1.0-1.15*splitAmount); a16 = a4*splitLevel*0.9; d16 = d4*splitLife;
r17 = r5*(1.0+0.85*splitAmount); a17 = a5*splitLevel*1; d17 = d5*splitLife;
r18 = r6*(1.0-0.55*splitAmount); a18 = a6*splitLevel*0.85; d18 = d6*splitLife;

// 23 Intermediate modes
r19 = sqrt(r2*r3); a19 = 0.5*(a2+a3)*interLevel; d19 = min(d2,d3)*interLife;
r20 = sqrt(r3*r4); a20 = 0.5*(a3+a4)*interLevel; d20 = min(d3,d4)*interLife;
r21 = sqrt(r4*r5); a21 = 0.5*(a4+a5)*interLevel; d21 = min(d4,d5)*interLife;
r22 = sqrt(r5*r6); a22 = 0.5*(a5+a6)*interLevel; d22 = min(d5,d6)*interLife;
r23 = sqrt(r6*r7); a23 = 0.5*(a6+a7)*interLevel; d23 = min(d6,d7)*interLife;
r24 = sqrt(r8*r9); a24 = 0.5*(a8+a9)*interLevel; d24 = min(d8,d9)*interLife;

// 24 Base mode lookup
baseRatio(k) = (r1,r2,r3,r4,r5,r6,r7,r8,r9,r10,r11,r12,r13,r14,r15,r16,r17,r18,r19,r20,r21,r22,r23,r24) : ba.selectn(24,int(k-1));
baseAmplitude(k) = (a1,a2,a3,a4,a5,a6,a7,a8,a9,a10,a11,a12,a13,a14,a15,a16,a17,a18,a19,a20,a21,a22,a23,a24) : ba.selectn(24,int(k-1));
baseDecay(k) = (d1,d2,d3,d4,d5,d6,d7,d8,d9,d10,d11,d12,d13,d14,d15,d16,d17,d18,d19,d20,d21,d22,d23,d24) : ba.selectn(24,int(k-1));

// 25 High-resolution modes (unchanged V2.3.1)
modeID(k,g) = k+24*g;
irregularity(k,g) = float((17*k+11*g)%29)/28.0;
densityRatio(k,g) = (g==0)+(g==1)*(1.0-0.5*splitAmount*(0.5+irregularity(k,g)))+(g==2)*(1.0+1.7*splitAmount*(0.5+irregularity(k,g)))+(g==3)*(1.07+0.13*irregularity(k,g));
densityAmplitude(g) = (1.0,0.32,0.24,0.18) : ba.selectn(4,int(g));
densityDecay(g) = (1.0,0.80,0.65,0.45) : ba.selectn(4,int(g));
generationEnabled(g) = modeCount>=24*(g+1);
complexityGain(k) = (k<=12)+(k>12)*modalComplexity;
// V2.7 string model: f_n/f_1 = n*sqrt((1+B*n*n)/(1+B)).
// Prepared Piano adds static partial perturbations, not contact dynamics.
stringB = stringStiffness*((material==22)+0.15*(material==23)+2.0*(material==24));
preparedCents(k) = (0,22,-36,48,-55,72,-18,95,-63,41,-85,66,
    -44,82,-93,57,-29,110,-74,36,-102,68,-51,88):ba.selectn(24,int(k-1));
stringRatio(k) = n*sqrt((1.0+stringB*n*n)/(1.0+stringB))
    *pow(2.0,(material==24)*preparedCents(k)/1200.0) with { n=float(k); };
stringAmp(k) = baseAmplitude(min(12,k))*pow(min(1.0,12.0/float(k)),0.5);
stringLife(k) = baseDecay(min(12,k))*pow(min(1.0,12.0/float(k)),1.2);
// V2.9.1: air modes are distinct orders across all banks, no detuned copies.
// Pressure modes: open/open n*f0, closed/open (2*n-1)*f0.
// Exact ratios apply at Harmonicity=0; other tuning settings retain creative retuning.
isAir = (material==33)+(material==34);
airOrder(k,g) = float(modeID(k,g));
airRatio(k,g) = airOrder(k,g)+(material==34)*(airOrder(k,g)-1.0);
airAmplitude(k,g) = pow(airOrder(k,g),-1.25);
airLife(k,g) = d1/sqrt(airOrder(k,g));
airComplexity(k,g) = (modeID(k,g)<=12)+(modeID(k,g)>12)*modalComplexity;
rawRatio(k,g) = select2(int(isAir),
    select2(int(isString),baseRatio(k),stringRatio(k))*densityRatio(k,g),
    airRatio(k,g));
modeDecay(k,g) = select2(int(isAir),
    select2(int(isString),baseDecay(k),stringLife(k)),airLife(k,g))*densityDecay(g);
modeAmplitude(k,g) = select2(int(isAir),
    select2(int(isString),baseAmplitude(k),stringAmp(k))*complexityGain(k),
    airAmplitude(k,g)*airComplexity(k,g))*densityAmplitude(g)*generationEnabled(g);

// 26 Tuning
detunePattern(k) = 2.0*float((37*int(k-1)+48)%97)/96.0-1.0;
characterDetune(k,g) = chordDetune*detunePattern(modeID(k,g))/100.0*(modeID(k,g)!=1);
harmonicTarget(r) = max(1.0,floor(r+0.5));
ratioToSemi(r) = 12.0*log(max(0.000001,r))/log(2.0);
chordShift(r,k,g) = target-p with {
    p = ratioToSemi(r);
    nearNote = nearestChordSemi(p);
    detunedNote = nearNote+characterDetune(k,g);
    target = select2(int(voicingActive),detunedNote,max(bassAnchor,detunedNote));
};
modeRatioAt(r,shift,h) = select2(int(tuningMode),r+h*(harmonicTarget(r)-r),r*pow(2.0,h*shift/12.0));

// 27 Shared interpolation helper (still used for Bessel excitation).
blend(a,b,w) = a+w*(b-a);

// 28 Spatial mode shapes: original 12 retained exactly.
pos = strikePosition;
posX(p) = 0.5+0.46*p;
barShape(k,p) = abs(sin(ma.PI*k*posX(p)));
tubeShape(k,p) = abs(cos(ma.PI*k*posX(p)));
plateShape(k,p) = abs(sin(ma.PI*mx*posX(p))*sin(ma.PI*my*0.37)) with {
    mx = 1+(int(k-1)%6); my = 1+int((k-1)/6);
};
angularOrder(k) = int(k-1)%4;
radialOrder(k) = int((k-1)/4);
angularShape(k,p) = (angularOrder(k)==0)+(angularOrder(k)==1)*p+(angularOrder(k)==2)*p*p+(angularOrder(k)==3)*p*p*p;
membraneShape(k,p) = angularShape(k,p)*abs(cos(ma.PI*(radialOrder(k)+0.5)*p));
gongShape(k,p) = angularShape(k,p)*abs(cos(ma.PI*(radialOrder(k)+1)*p));
shellShape(k,p) = abs(cos(ma.PI*mx*p)*sin(ma.PI*my*(0.2+0.65*p))) with {
    mx = 1+(int(k-1)%6); my = 1+int((k-1)/6);
};

// V2.4 new position profiles. Approximate, not full physical mode shapes.
// Split modes inherit parent geometry; intermediate modes use the lower parent.
localMode(k) = 1+int(k-1)%24;
parentMode(k) = (1,2,3,4,5,6,7,8,9,10,11,12,1,2,3,4,5,6,2,3,4,5,6,8) : ba.selectn(24,int(localMode(k)-1));
slitShape(k,p) = abs(sin(ma.PI*parentMode(k)*(0.1+0.8*p)));
// Smooth center-to-rim family, with suppressed lowest mode near rim.
// For selected circular modes, approximate J_m spatial dependence.
// Only Frame Drum uses the selected ideal membrane mode order exactly.
frameM(k) = (0,1,2,0,3,1,4,2,0,3,5,8):ba.selectn(12,parentMode(k)-1);
frameN(k) = (1,1,1,2,1,2,1,2,3,3,4,5):ba.selectn(12,parentMode(k)-1);
frameShape(k,p) = abs(cos(ma.PI*(float(frameN(k))-0.5)*p))*select2(int(frameM(k)==0),(p>0.0)*pow(max(1.0e-8,p),float(frameM(k))),1.0);
// Membrane model with explicit center/edge trend, vanishing at rim.
// Fixed angular direction, 1D radial strike control.
radialWindow(p) = sqrt(max(0.0,1.0-p*p));
drumShape(k,p) = radialWindow(p)*select2(int(parentMode(k)==1),min(1.0,2.2*p)*abs(cos(ma.PI*(0.35+0.17*parentMode(k))*p)),1.0-p*p);
// Taiko second mode is a stylized split low membrane resonance.
taikoShape(k,p) = select2(int(parentMode(k)==2),drumShape(k,p),radialWindow(p)*(1.0-p*p));
// Bowl and tongue excitation profiles: modal-node surrogates.
bowlShape(k,p) = abs(cos(ma.PI*(0.5+0.36*parentMode(k))*(1.0-p)));
uduShape(k,p) = select2(int(parentMode(k)==1),shellShape(parentMode(k),p),0.25+0.75*(1.0-p));
tablaShape(k,p) = radialWindow(p)*select2(int(parentMode(k)==1),0.25+0.75*abs(cos(ma.PI*parentMode(k)*p)),1.0-p*p);
tongueShape(k,p) = abs(sin(ma.PI*parentMode(k)*(0.15+0.7*p)));

// V2.7: fixed-ended string shapes retain sign (phase reversal).
// For strings, all 24 local modes are consecutive partials, not satellites.
stringShape(k,p) = sin(ma.PI*float(localMode(k))*p)*(p>0.0)*(p<1.0);
// Free-bar and cantilever position surrogates, NOT measured eigenfunctions.
tunedBarShape(k,p) = abs(cos(ma.PI*(n+1)*(p-0.5)+0.5*ma.PI*(int(n-1)%2))) with { n=parentMode(k); };
kalimbaShape(k,p) = pow(max(0.0,p),0.7)*abs(sin(ma.PI*(parentMode(k)-0.5)*p));
springShape(k,p) = abs(sin(ma.PI*(0.6+0.63*parentMode(k))*p));
// V2.9.1 new spatial profiles. Air shapes are signed pressure eigenfunctions
// for a localized pressure-like drive; p=0 is the closed end for Closed Air Tube.
// Other new shapes are efficient surrogates, not computed structural eigenmodes.
waterphoneShape(k,p) = 0.15+0.85*abs(sin(ma.PI*(0.5+0.37*parentMode(k))*(0.12+0.88*p)));
snareShape(k,p) = select2(int(parentMode(k)<=8),0.4+0.6*p,drumShape(k,p));
sawShape(k,p) = select2(int(parentMode(k)==1),plateShape(k,p),exp((0.0-((p-0.5)*(p-0.5)))/0.0484));
openAirShape(k,p) = sin(ma.PI*float(k)*p)*(p>0.0)*(p<1.0);
closedAirShape(k,p) = cos(ma.PI*(float(k)-0.5)*p)*(p<1.0);
angklungShape(k,p) = 0.18+0.82*slitShape(k,p);
scrapShape(k,p) = 0.12+0.88*abs(sin(ma.PI*(0.83*parentMode(k)+0.4)*p+0.71*parentMode(k)));
bodyShape(k,p) = pickBody(
    barShape(k,p),gongShape(k,p),plateShape(k,p),shellShape(k,p),plateShape(k,p),membraneShape(k,p),shellShape(k,p),tubeShape(k,p),gongShape(k,p),plateShape(k,p),gongShape(k,p),gongShape(k,p),
    slitShape(k,p),drumShape(k,p),taikoShape(k,p),bowlShape(k,p),bowlShape(k,p),frameShape(k,p),uduShape(k,p),slitShape(k,p),tablaShape(k,p),tongueShape(k,p),
    stringShape(k,p),stringShape(k,p),stringShape(k,p),kalimbaShape(k,p),tunedBarShape(k,p),tunedBarShape(k,p),tubeShape(parentMode(k),p),springShape(k,p),
    waterphoneShape(k,p),snareShape(k,p),sawShape(k,p),openAirShape(k,p),closedAirShape(k,p),angklungShape(k,p),scrapShape(k,p)
);
// 28b V2.6 Bessel Excitation: normalized signed radial eigenfunctions.
// Phi_mn(r/R,phi=0) = J_m(j_mn*r/R) / max_{0<=u<=1}|J_m(j_mn*u)|.
// Generated offline with scipy.special.jn_zeros, jnp_zeros and jv.
// 257 equally spaced samples per row, including exact center and rim.
// Row order (m,n), n = positive zero index:
// 0:(0,1), 1:(1,1), 2:(2,1), 3:(0,2), 4:(3,1), 5:(1,2),
// 6:(4,1), 7:(2,2), 8:(0,3), 9:(3,3), 10:(5,4), 11:(8,5), 12:(3,2).
// Frame Drum: all 12 primary modes match these roots.
// Djembe/Taiko: selected near-matching modes; -1 retains the legacy shape.
// Split/intermediate modes inherit the same parent mapping as V2.5.
// No new resonators; no Bessel evaluation at audio rate.
// No change to modal frequency, decay, pickups, cavity or tonal core.
BESSEL_POINTS = 257;
BESSEL_ROWS = 13;
besselWave = waveform {
    1.000000000, 0.999977939, 0.999911758, 0.999801460, 0.999647053, 0.999448548, 0.999205958, 0.998919298,
    0.998588588, 0.998213849, 0.997795106, 0.997332387, 0.996825723, 0.996275147, 0.995680696, 0.995042408,
    0.994360326, 0.993634496, 0.992864965, 0.992051784, 0.991195007, 0.990294691, 0.989350895, 0.988363681,
    0.987333116, 0.986259266, 0.985142204, 0.983982002, 0.982778738, 0.981532492, 0.980243345, 0.978911383,
    0.977536694, 0.976119368, 0.974659500, 0.973157186, 0.971612526, 0.970025620, 0.968396575, 0.966725498,
    0.965012498, 0.963257690, 0.961461190, 0.959623115, 0.957743587, 0.955822731, 0.953860673, 0.951857543,
    0.949813472, 0.947728597, 0.945603053, 0.943436983, 0.941230528, 0.938983834, 0.936697049, 0.934370325,
    0.932003814, 0.929597672, 0.927152059, 0.924667135, 0.922143064, 0.919580012, 0.916978149, 0.914337645,
    0.911658675, 0.908941414, 0.906186043, 0.903392742, 0.900561694, 0.897693088, 0.894787110, 0.891843952,
    0.888863809, 0.885846875, 0.882793349, 0.879703432, 0.876577326, 0.873415239, 0.870217376, 0.866983948,
    0.863715167, 0.860411249, 0.857072409, 0.853698867, 0.850290845, 0.846848565, 0.843372254, 0.839862140,
    0.836318452, 0.832741422, 0.829131286, 0.825488280, 0.821812642, 0.818104612, 0.814364435, 0.810592353,
    0.806788615, 0.802953468, 0.799087165, 0.795189956, 0.791262098, 0.787303846, 0.783315459, 0.779297199,
    0.775249326, 0.771172105, 0.767065802, 0.762930685, 0.758767024, 0.754575090, 0.750355155, 0.746107496,
    0.741832388, 0.737530111, 0.733200943, 0.728845166, 0.724463065, 0.720054923, 0.715621027, 0.711161665,
    0.706677128, 0.702167705, 0.697633691, 0.693075378, 0.688493062, 0.683887042, 0.679257614, 0.674605079,
    0.669929739, 0.665231896, 0.660511853, 0.655769917, 0.651006393, 0.646221591, 0.641415818, 0.636589385,
    0.631742604, 0.626875788, 0.621989250, 0.617083305, 0.612158270, 0.607214462, 0.602252199, 0.597271800,
    0.592273586, 0.587257878, 0.582224999, 0.577175272, 0.572109020, 0.567026570, 0.561928247, 0.556814378,
    0.551685291, 0.546541314, 0.541382776, 0.536210008, 0.531023341, 0.525823105, 0.520609634, 0.515383260,
    0.510144316, 0.504893136, 0.499630057, 0.494355411, 0.489069537, 0.483772769, 0.478465445, 0.473147902,
    0.467820478, 0.462483511, 0.457137340, 0.451782303, 0.446418740, 0.441046992, 0.435667396, 0.430280295,
    0.424886028, 0.419484936, 0.414077361, 0.408663642, 0.403244122, 0.397819142, 0.392389044, 0.386954168,
    0.381514857, 0.376071453, 0.370624296, 0.365173729, 0.359720094, 0.354263731, 0.348804983, 0.343344191,
    0.337881696, 0.332417839, 0.326952961, 0.321487403, 0.316021505, 0.310555607, 0.305090049, 0.299625172,
    0.294161314, 0.288698813, 0.283238009, 0.277779240, 0.272322844, 0.266869157, 0.261418516, 0.255971259,
    0.250527719, 0.245088234, 0.239653136, 0.234222761, 0.228797442, 0.223377511, 0.217963301, 0.212555143,
    0.207153368, 0.201758305, 0.196370285, 0.190989634, 0.185616682, 0.180251755, 0.174895178, 0.169547277,
    0.164208377, 0.158878799, 0.153558867, 0.148248902, 0.142949224, 0.137660153, 0.132382007, 0.127115103,
    0.121859757, 0.116616285, 0.111385000, 0.106166216, 0.100960243, 0.095767393, 0.090587974, 0.085422295,
    0.080270662, 0.075133381, 0.070010757, 0.064903091, 0.059810686, 0.054733842, 0.049672857, 0.044628029,
    0.039599654, 0.034588027, 0.029593440, 0.024616186, 0.019656554, 0.014714834, 0.009791311, 0.004886272,
    0.0, 0.0, 0.012861382, 0.025720604, 0.038575504, 0.051423922, 0.064263701, 0.077092684,
    0.089908714, 0.102709641, 0.115493314, 0.128257586, 0.141000316, 0.153719363, 0.166412595, 0.179077881,
    0.191713096, 0.204316123, 0.216884848, 0.229417166, 0.241910975, 0.254364185, 0.266774711, 0.279140475,
    0.291459409, 0.303729454, 0.315948558, 0.328114681, 0.340225792, 0.352279869, 0.364274903, 0.376208893,
    0.388079852, 0.399885804, 0.411624785, 0.423294843, 0.434894039, 0.446420448, 0.457872158, 0.469247270,
    0.480543902, 0.491760184, 0.502894261, 0.513944295, 0.524908462, 0.535784955, 0.546571984, 0.557267774,
    0.567870567, 0.578378624, 0.588790222, 0.599103657, 0.609317243, 0.619429311, 0.629438214, 0.639342321,
    0.649140023, 0.658829729, 0.668409868, 0.677878892, 0.687235270, 0.696477495, 0.705604078, 0.714613555,
    0.723504481, 0.732275434, 0.740925015, 0.749451846, 0.757854573, 0.766131864, 0.774282411, 0.782304930,
    0.790198158, 0.797960859, 0.805591821, 0.813089854, 0.820453794, 0.827682502, 0.834774865, 0.841729792,
    0.848546221, 0.855223113, 0.861759456, 0.868154264, 0.874406577, 0.880515460, 0.886480007, 0.892299336,
    0.897972594, 0.903498952, 0.908877613, 0.914107801, 0.919188773, 0.924119808, 0.928900219, 0.933529340,
    0.938006538, 0.942331205, 0.946502762, 0.950520658, 0.954384370, 0.958093404, 0.961647294, 0.965045601,
    0.968287917, 0.971373861, 0.974303081, 0.977075252, 0.979690082, 0.982147303, 0.984446679, 0.986588001,
    0.988571089, 0.990395794, 0.992061992, 0.993569592, 0.994918529, 0.996108767, 0.997140302, 0.998013154,
    0.998727376, 0.999283047, 0.999680277, 0.999919202, 0.999999990, 0.999922835, 0.999687960, 0.999295617,
    0.998746088, 0.998039680, 0.997176731, 0.996157605, 0.994982697, 0.993652428, 0.992167247, 0.990527632,
    0.988734087, 0.986787145, 0.984687366, 0.982435338, 0.980031674, 0.977477017, 0.974772036, 0.971917425,
    0.968913908, 0.965762233, 0.962463174, 0.959017533, 0.955426138, 0.951689841, 0.947809520, 0.943786081,
    0.939620453, 0.935313589, 0.930866470, 0.926280100, 0.921555506, 0.916693742, 0.911695885, 0.906563035,
    0.901296317, 0.895896878, 0.890365888, 0.884704542, 0.878914055, 0.872995667, 0.866950637, 0.860780248,
    0.854485805, 0.848068632, 0.841530078, 0.834871508, 0.828094311, 0.821199895, 0.814189687, 0.807065137,
    0.799827711, 0.792478894, 0.785020193, 0.777453130, 0.769779248, 0.762000105, 0.754117279, 0.746132364,
    0.738046971, 0.729862728, 0.721581279, 0.713204283, 0.704733417, 0.696170372, 0.687516852, 0.678774579,
    0.669945287, 0.661030725, 0.652032654, 0.642952849, 0.633793100, 0.624555207, 0.615240982, 0.605852251,
    0.596390848, 0.586858622, 0.577257429, 0.567589139, 0.557855629, 0.548058787, 0.538200510, 0.528282704,
    0.518307283, 0.508276169, 0.498191292, 0.488054591, 0.477868009, 0.467633497, 0.457353014, 0.447028521,
    0.436661987, 0.426255387, 0.415810697, 0.405329902, 0.394814987, 0.384267942, 0.373690761, 0.363085440,
    0.352453976, 0.341798370, 0.331120624, 0.320422741, 0.309706725, 0.298974580, 0.288228311, 0.277469921,
    0.266701414, 0.255924792, 0.245142055, 0.234355203, 0.223566232, 0.212777136, 0.201989906, 0.191206528,
    0.180428988, 0.169659264, 0.158899331, 0.148151160, 0.137416714, 0.126697954, 0.115996831, 0.105315294,
    0.094655280, 0.084018724, 0.073407550, 0.062823676, 0.052269010, 0.041745453, 0.031254896, 0.020799222,
    0.010380302, 0.0, 0.0, 0.000103400, 0.000413558, 0.000930349, 0.001653566, 0.002582917,
    0.003718028, 0.005058442, 0.006603621, 0.008352941, 0.010305699, 0.012461109, 0.014818302, 0.017376330,
    0.020134162, 0.023090688, 0.026244717, 0.029594978, 0.033140122, 0.036878720, 0.040809265, 0.044930173,
    0.049239782, 0.053736355, 0.058418079, 0.063283064, 0.068329348, 0.073554895, 0.078957594, 0.084535265,
    0.090285655, 0.096206441, 0.102295231, 0.108549563, 0.114966910, 0.121544675, 0.128280198, 0.135170752,
    0.142213548, 0.149405735, 0.156744398, 0.164226563, 0.171849197, 0.179609208, 0.187503447, 0.195528710,
    0.203681738, 0.211959218, 0.220357785, 0.228874024, 0.237504470, 0.246245609, 0.255093880, 0.264045679,
    0.273097354, 0.282245212, 0.291485520, 0.300814501, 0.310228344, 0.319723197, 0.329295174, 0.338940355,
    0.348654786, 0.358434483, 0.368275432, 0.378173590, 0.388124888, 0.398125230, 0.408170499, 0.418256554,
    0.428379235, 0.438534361, 0.448717735, 0.458925144, 0.469152361, 0.479395147, 0.489649249, 0.499910408,
    0.510174355, 0.520436817, 0.530693514, 0.540940165, 0.551172487, 0.561386196, 0.571577012, 0.581740658,
    0.591872861, 0.601969356, 0.612025886, 0.622038204, 0.632002074, 0.641913275, 0.651767598, 0.661560854,
    0.671288868, 0.680947487, 0.690532580, 0.700040037, 0.709465772, 0.718805726, 0.728055867, 0.737212192,
    0.746270727, 0.755227533, 0.764078701, 0.772820359, 0.781448671, 0.789959838, 0.798350102, 0.806615743,
    0.814753087, 0.822758499, 0.830628392, 0.838359225, 0.845947503, 0.853389781, 0.860682665, 0.867822811,
    0.874806928, 0.881631781, 0.888294187, 0.894791023, 0.901119222, 0.907275775, 0.913257734, 0.919062213,
    0.924686388, 0.930127496, 0.935382841, 0.940449793, 0.945325785, 0.950008320, 0.954494970, 0.958783374,
    0.962871243, 0.966756359, 0.970436575, 0.973909817, 0.977174087, 0.980227457, 0.983068077, 0.985694174,
    0.988104049, 0.990296080, 0.992268726, 0.994020520, 0.995550079, 0.996856096, 0.997937345, 0.998792680,
    0.999421038, 0.999821436, 0.999992972, 0.999934829, 0.999646270, 0.999126641, 0.998375373, 0.997391979,
    0.996176056, 0.994727284, 0.993045429, 0.991130338, 0.988981945, 0.986600267, 0.983985404, 0.981137544,
    0.978056954, 0.974743989, 0.971199087, 0.967422770, 0.963415642, 0.959178394, 0.954711797, 0.950016707,
    0.945094061, 0.939944881, 0.934570270, 0.928971411, 0.923149572, 0.917106097, 0.910842415, 0.904360033,
    0.897660537, 0.890745593, 0.883616945, 0.876276413, 0.868725895, 0.860967368, 0.853002881, 0.844834558,
    0.836464601, 0.827895281, 0.819128943, 0.810168006, 0.801014956, 0.791672352, 0.782142821, 0.772429058,
    0.762533826, 0.752459952, 0.742210330, 0.731787919, 0.721195739, 0.710436873, 0.699514464, 0.688431717,
    0.677191892, 0.665798310, 0.654254345, 0.642563430, 0.630729047, 0.618754734, 0.606644079, 0.594400721,
    0.582028345, 0.569530685, 0.556911523, 0.544174681, 0.531324028, 0.518363474, 0.505296968, 0.492128498,
    0.478862093, 0.465501813, 0.452051756, 0.438516053, 0.424898865, 0.411204384, 0.397436830, 0.383600452,
    0.369699522, 0.355738338, 0.341721219, 0.327652507, 0.313536561, 0.299377758, 0.285180493, 0.270949174,
    0.256688223, 0.242402072, 0.228095164, 0.213771950, 0.199436888, 0.185094439, 0.170749071, 0.156405249,
    0.142067443, 0.127740118, 0.113427737, 0.099134760, 0.084865638, 0.070624816, 0.056416728, 0.042245799,
    0.028116439, 0.014033046, 0.0, 1.000000000, 0.999883765, 0.999535099, 0.998954126, 0.998141046,
    0.997096144, 0.995819785, 0.994312412, 0.992574551, 0.990606809, 0.988409871, 0.985984502, 0.983331549,
    0.980451934, 0.977346662, 0.974016814, 0.970463548, 0.966688104, 0.962691794, 0.958476009, 0.954042216,
    0.949391958, 0.944526852, 0.939448588, 0.934158932, 0.928659721, 0.922952867, 0.917040349, 0.910924221,
    0.904606604, 0.898089689, 0.891375737, 0.884467073, 0.877366091, 0.870075249, 0.862597072, 0.854934145,
    0.847089118, 0.839064703, 0.830863670, 0.822488852, 0.813943138, 0.805229474, 0.796350863, 0.787310363,
    0.778111087, 0.768756197, 0.759248910, 0.749592493, 0.739790258, 0.729845569, 0.719761835, 0.709542509,
    0.699191088, 0.688711112, 0.678106162, 0.667379858, 0.656535859, 0.645577860, 0.634509592, 0.623334820,
    0.612057340, 0.600680982, 0.589209603, 0.577647089, 0.565997354, 0.554264335, 0.542451995, 0.530564316,
    0.518605304, 0.506578982, 0.494489391, 0.482340588, 0.470136646, 0.457881649, 0.445579694, 0.433234885,
    0.420851339, 0.408433175, 0.395984519, 0.383509503, 0.371012258, 0.358496915, 0.345967608, 0.333428464,
    0.320883608, 0.308337159, 0.295793229, 0.283255920, 0.270729326, 0.258217526, 0.245724589, 0.233254566,
    0.220811493, 0.208399389, 0.196022251, 0.183684057, 0.171388763, 0.159140300, 0.146942574, 0.134799464,
    0.122714821, 0.110692466, 0.098736190, 0.086849751, 0.075036873, 0.063301244, 0.051646518, 0.040076309,
    0.028594191, 0.017203701, 0.005908331, -0.005288468, -0.016383291, -0.027372778, -0.038253614, -0.049022534,
    -0.059676321, -0.070211808, -0.080625881, -0.090915477, -0.101077586, -0.111109254, -0.121007581, -0.130769726,
    -0.140392903, -0.149874387, -0.159211511, -0.168401668, -0.177442314, -0.186330965, -0.195065204, -0.203642673,
    -0.212061082, -0.220318205, -0.228411882, -0.236340021, -0.244100597, -0.251691653, -0.259111301, -0.266357722,
    -0.273429167, -0.280323958, -0.287040488, -0.293577222, -0.299932695, -0.306105517, -0.312094369, -0.317898005,
    -0.323515254, -0.328945017, -0.334186271, -0.339238066, -0.344099527, -0.348769852, -0.353248317, -0.357534271,
    -0.361627139, -0.365526419, -0.369231687, -0.372742592, -0.376058860, -0.379180291, -0.382106761, -0.384838218,
    -0.387374689, -0.389716273, -0.391863143, -0.393815548, -0.395573809, -0.397138322, -0.398509556, -0.399688053,
    -0.400674426, -0.401469362, -0.402073619, -0.402488026, -0.402713484, -0.402750962, -0.402601500, -0.402266208,
    -0.401746263, -0.401042911, -0.400157463, -0.399091299, -0.397845864, -0.396422668, -0.394823286, -0.393049354,
    -0.391102576, -0.388984711, -0.386697586, -0.384243082, -0.381623145, -0.378839775, -0.375895031, -0.372791029,
    -0.369529940, -0.366113990, -0.362545457, -0.358826673, -0.354960021, -0.350947933, -0.346792892, -0.342497429,
    -0.338064120, -0.333495587, -0.328794500, -0.323963568, -0.319005544, -0.313923223, -0.308719438, -0.303397061,
    -0.297959002, -0.292408206, -0.286747654, -0.280980358, -0.275109365, -0.269137751, -0.263068620, -0.256905108,
    -0.250650374, -0.244307605, -0.237880010, -0.231370823, -0.224783296, -0.218120704, -0.211386339, -0.204583510,
    -0.197715542, -0.190785776, -0.183797562, -0.176754266, -0.169659260, -0.162515928, -0.155327659, -0.148097850,
    -0.140829900, -0.133527213, -0.126193194, -0.118831247, -0.111444778, -0.104037186, -0.096611871, -0.089172224,
    -0.081721629, -0.074263466, -0.066801101, -0.059337892, -0.051877183, -0.044422305, -0.036976575, -0.029543293,
    -0.022125741, -0.014727183, -0.007350862, 0.0, 0.0, 0.000000742, 0.000005938, 0.000020038,
    0.000047485, 0.000092712, 0.000160139, 0.000254166, 0.000379176, 0.000539525, 0.000739542, 0.000983528,
    0.001275746, 0.001620424, 0.002021747, 0.002483858, 0.003010851, 0.003606771, 0.004275607, 0.005021294,
    0.005847704, 0.006758647, 0.007757867, 0.008849039, 0.010035765, 0.011321573, 0.012709913, 0.014204153,
    0.015807579, 0.017523391, 0.019354698, 0.021304520, 0.023375783, 0.025571315, 0.027893846, 0.030346007,
    0.032930322, 0.035649212, 0.038504990, 0.041499859, 0.044635910, 0.047915121, 0.051339354, 0.054910354,
    0.058629748, 0.062499040, 0.066519616, 0.070692734, 0.075019531, 0.079501016, 0.084138071, 0.088931449,
    0.093881774, 0.098989541, 0.104255112, 0.109678718, 0.115260456, 0.121000291, 0.126898053, 0.132953440,
    0.139166013, 0.145535200, 0.152060293, 0.158740449, 0.165574691, 0.172561907, 0.179700849, 0.186990137,
    0.194428254, 0.202013554, 0.209744253, 0.217618439, 0.225634067, 0.233788961, 0.242080816, 0.250507199,
    0.259065546, 0.267753172, 0.276567263, 0.285504884, 0.294562974, 0.303738356, 0.313027730, 0.322427681,
    0.331934677, 0.341545074, 0.351255114, 0.361060931, 0.370958551, 0.380943893, 0.391012774, 0.401160911,
    0.411383920, 0.421677324, 0.432036549, 0.442456932, 0.452933722, 0.463462082, 0.474037091, 0.484653750,
    0.495306981, 0.505991634, 0.516702487, 0.527434248, 0.538181565, 0.548939019, 0.559701136, 0.570462385,
    0.581217185, 0.591959905, 0.602684868, 0.613386359, 0.624058620, 0.634695862, 0.645292264, 0.655841976,
    0.666339125, 0.676777818, 0.687152145, 0.697456183, 0.707683999, 0.717829655, 0.727887210, 0.737850727,
    0.747714272, 0.757471921, 0.767117765, 0.776645908, 0.786050477, 0.795325623, 0.804465525, 0.813464392,
    0.822316472, 0.831016047, 0.839557447, 0.847935046, 0.856143267, 0.864176590, 0.872029550, 0.879696743,
    0.887172832, 0.894452546, 0.901530686, 0.908402128, 0.915061828, 0.921504822, 0.927726234, 0.933721273,
    0.939485244, 0.945013543, 0.950301668, 0.955345216, 0.960139891, 0.964681501, 0.968965968, 0.972989325,
    0.976747722, 0.980237430, 0.983454838, 0.986396461, 0.989058944, 0.991439056, 0.993533702, 0.995339920,
    0.996854884, 0.998075908, 0.999000446, 0.999626095, 0.999950597, 0.999971842, 0.999687867, 0.999096860,
    0.998197162, 0.996987267, 0.995465823, 0.993631636, 0.991483669, 0.989021045, 0.986243045, 0.983149113,
    0.979738855, 0.976012039, 0.971968596, 0.967608624, 0.962932382, 0.957940298, 0.952632964, 0.947011136,
    0.941075740, 0.934827864, 0.928268766, 0.921399868, 0.914222757, 0.906739186, 0.898951075, 0.890860505,
    0.882469724, 0.873781142, 0.864797330, 0.855521023, 0.845955115, 0.836102659, 0.825966867, 0.815551108,
    0.804858906, 0.793893939, 0.782660038, 0.771161184, 0.759401508, 0.747385287, 0.735116946, 0.722601050,
    0.709842306, 0.696845562, 0.683615800, 0.670158139, 0.656477828, 0.642580245, 0.628470898, 0.614155415,
    0.599639547, 0.584929166, 0.570030255, 0.554948914, 0.539691350, 0.524263877, 0.508672913, 0.492924975,
    0.477026678, 0.460984729, 0.444805926, 0.428497153, 0.412065377, 0.395517644, 0.378861077, 0.362102869,
    0.345250282, 0.328310642, 0.311291338, 0.294199812, 0.277043560, 0.259830129, 0.242567108, 0.225262128,
    0.207922856, 0.190556993, 0.173172268, 0.155776434, 0.138377264, 0.120982547, 0.103600086, 0.086237689,
    0.068903169, 0.051604338, 0.034349004, 0.017144963, 0.0, 0.0, 0.023546744, 0.047080226,
    0.070587192, 0.094054404, 0.117468651, 0.140816754, 0.164085574, 0.187262023, 0.210333071, 0.233285753,
    0.256107179, 0.278784541, 0.301305120, 0.323656296, 0.345825555, 0.367800496, 0.389568840, 0.411118438,
    0.432437276, 0.453513484, 0.474335345, 0.494891301, 0.515169959, 0.535160099, 0.554850681, 0.574230853,
    0.593289956, 0.612017530, 0.630403324, 0.648437298, 0.666109633, 0.683410732, 0.700331233, 0.716862007,
    0.732994172, 0.748719090, 0.764028377, 0.778913909, 0.793367822, 0.807382523, 0.820950689, 0.834065277,
    0.846719521, 0.858906944, 0.870621356, 0.881856860, 0.892607855, 0.902869039, 0.912635415, 0.921902289,
    0.930665275, 0.938920299, 0.946663600, 0.953891729, 0.960601559, 0.966790276, 0.972455390, 0.977594730,
    0.982206450, 0.986289023, 0.989841249, 0.992862252, 0.995351478, 0.997308701, 0.998734016, 0.999627843,
    0.999990926, 0.999824330, 0.999129442, 0.997907968, 0.996161934, 0.993893682, 0.991105870, 0.987801467,
    0.983983754, 0.979656321, 0.974823063, 0.969488176, 0.963656157, 0.957331801, 0.950520193, 0.943226708,
    0.935457009, 0.927217038, 0.918513014, 0.909351431, 0.899739050, 0.889682898, 0.879190257, 0.868268667,
    0.856925914, 0.845170029, 0.833009280, 0.820452169, 0.807507422, 0.794183987, 0.780491028, 0.766437914,
    0.752034220, 0.737289713, 0.722214351, 0.706818275, 0.691111800, 0.675105411, 0.658809754, 0.642235630,
    0.625393987, 0.608295914, 0.590952632, 0.573375489, 0.555575949, 0.537565587, 0.519356082, 0.500959205,
    0.482386819, 0.463650862, 0.444763346, 0.425736348, 0.406581997, 0.387312475, 0.367940000, 0.348476824,
    0.328935224, 0.309327492, 0.289665929, 0.269962836, 0.250230506, 0.230481218, 0.210727225, 0.190980751,
    0.171253981, 0.151559051, 0.131908044, 0.112312980, 0.092785809, 0.073338404, 0.053982551, 0.034729945,
    0.015592181, -0.003419254, -0.022292989, -0.041017772, -0.059582481, -0.077976131, -0.096187879, -0.114207029,
    -0.132023045, -0.149625550, -0.167004338, -0.184149379, -0.201050822, -0.217699004, -0.234084457, -0.250197911,
    -0.266030299, -0.281572768, -0.296816677, -0.311753606, -0.326375363, -0.340673985, -0.354641742, -0.368271147,
    -0.381554956, -0.394486173, -0.407058053, -0.419264109, -0.431098113, -0.442554100, -0.453626371, -0.464309497,
    -0.474598323, -0.484487966, -0.493973823, -0.503051571, -0.511717170, -0.519966862, -0.527797176, -0.535204930,
    -0.542187230, -0.548741472, -0.554865342, -0.560556822, -0.565814182, -0.570635988, -0.575021098, -0.578968663,
    -0.582478128, -0.585549230, -0.588181998, -0.590376752, -0.592134103, -0.593454952, -0.594340485, -0.594792177,
    -0.594811786, -0.594401353, -0.593563199, -0.592299924, -0.590614404, -0.588509786, -0.585989490, -0.583057200,
    -0.579716867, -0.575972700, -0.571829167, -0.567290990, -0.562363137, -0.557050825, -0.551359511, -0.545294889,
    -0.538862885, -0.532069655, -0.524921574, -0.517425240, -0.509587461, -0.501415254, -0.492915837, -0.484096628,
    -0.474965235, -0.465529450, -0.455797250, -0.445776781, -0.435476360, -0.424904465, -0.414069731, -0.402980941,
    -0.391647023, -0.380077040, -0.368280184, -0.356265775, -0.344043244, -0.331622136, -0.319012098, -0.306222873,
    -0.293264293, -0.280146274, -0.266878805, -0.253471945, -0.239935813, -0.226280583, -0.212516475, -0.198653751,
    -0.184702703, -0.170673649, -0.156576927, -0.142422883, -0.128221870, -0.113984237, -0.099720322, -0.085440445,
    -0.071154904, -0.056873962, -0.042607847, -0.028366739, -0.014160767, 0.0, 0.0, 0.000000005,
    0.000000080, 0.000000407, 0.000001287, 0.000003141, 0.000006509, 0.000012052, 0.000020547, 0.000032888,
    0.000050085, 0.000073261, 0.000103655, 0.000142614, 0.000191595, 0.000252164, 0.000325991, 0.000414849,
    0.000520614, 0.000645256, 0.000790845, 0.000959542, 0.001153598, 0.001375350, 0.001627221, 0.001911712,
    0.002231404, 0.002588948, 0.002987068, 0.003428554, 0.003916256, 0.004453084, 0.005042004, 0.005686030,
    0.006388223, 0.007151686, 0.007979560, 0.008875017, 0.009841260, 0.010881515, 0.011999028, 0.013197058,
    0.014478876, 0.015847756, 0.017306976, 0.018859805, 0.020509506, 0.022259327, 0.024112496, 0.026072217,
    0.028141667, 0.030323986, 0.032622277, 0.035039599, 0.037578963, 0.040243324, 0.043035580, 0.045958566,
    0.049015049, 0.052207721, 0.055539199, 0.059012016, 0.062628617, 0.066391359, 0.070302500, 0.074364197,
    0.078578506, 0.082947369, 0.087472618, 0.092155966, 0.096999007, 0.102003206, 0.107169902, 0.112500300,
    0.117995468, 0.123656335, 0.129483687, 0.135478163, 0.141640252, 0.147970292, 0.154468464, 0.161134793,
    0.167969142, 0.174971211, 0.182140535, 0.189476483, 0.196978254, 0.204644875, 0.212475201, 0.220467915,
    0.228621521, 0.236934350, 0.245404554, 0.254030106, 0.262808802, 0.271738258, 0.280815910, 0.290039016,
    0.299404653, 0.308909720, 0.318550936, 0.328324845, 0.338227810, 0.348256020, 0.358405488, 0.368672056,
    0.379051391, 0.389538990, 0.400130184, 0.410820136, 0.421603844, 0.432476147, 0.443431724, 0.454465096,
    0.465570635, 0.476742559, 0.487974942, 0.499261714, 0.510596665, 0.521973451, 0.533385594, 0.544826490,
    0.556289411, 0.567767511, 0.579253830, 0.590741296, 0.602222735, 0.613690873, 0.625138341, 0.636557680,
    0.647941347, 0.659281724, 0.670571115, 0.681801762, 0.692965842, 0.704055479, 0.715062748, 0.725979680,
    0.736798270, 0.747510481, 0.758108253, 0.768583509, 0.778928160, 0.789134112, 0.799193275, 0.809097566,
    0.818838918, 0.828409287, 0.837800656, 0.847005045, 0.856014519, 0.864821190, 0.873417226, 0.881794860,
    0.889946395, 0.897864209, 0.905540768, 0.912968624, 0.920140429, 0.927048940, 0.933687022, 0.940047661,
    0.946123964, 0.951909171, 0.957396658, 0.962579946, 0.967452704, 0.972008759, 0.976242100, 0.980146882,
    0.983717438, 0.986948280, 0.989834104, 0.992369801, 0.994550457, 0.996371361, 0.997828010, 0.998916113,
    0.999631597, 0.999970614, 0.999929539, 0.999504983, 0.998693791, 0.997493048, 0.995900084, 0.993912478,
    0.991528059, 0.988744912, 0.985561381, 0.981976071, 0.977987851, 0.973595859, 0.968799499, 0.963598452,
    0.957992669, 0.951982377, 0.945568083, 0.938750571, 0.931530905, 0.923910431, 0.915890776, 0.907473850,
    0.898661847, 0.889457241, 0.879862791, 0.869881538, 0.859516803, 0.848772191, 0.837651585, 0.826159147,
    0.814299316, 0.802076808, 0.789496610, 0.776563982, 0.763284453, 0.749663817, 0.735708133, 0.721423719,
    0.706817152, 0.691895260, 0.676665123, 0.661134065, 0.645309653, 0.629199692, 0.612812217, 0.596155493,
    0.579238008, 0.562068467, 0.544655788, 0.527009096, 0.509137716, 0.491051168, 0.472759163, 0.454271594,
    0.435598528, 0.416750204, 0.397737024, 0.378569544, 0.359258471, 0.339814651, 0.320249068, 0.300572828,
    0.280797160, 0.260933401, 0.240992995, 0.220987479, 0.200928477, 0.180827694, 0.160696904, 0.140547945,
    0.120392707, 0.100243129, 0.080111182, 0.060008870, 0.039948214, 0.019941246, 0.0, 0.0,
    0.000277747, 0.001110687, 0.002497920, 0.004437947, 0.006928670, 0.009967395, 0.013550837, 0.017675120,
    0.022335784, 0.027527785, 0.033245506, 0.039482757, 0.046232787, 0.053488285, 0.061241392, 0.069483706,
    0.078206292, 0.087399692, 0.097053932, 0.107158533, 0.117702523, 0.128674448, 0.140062381, 0.151853937,
    0.164036284, 0.176596157, 0.189519870, 0.202793332, 0.216402059, 0.230331190, 0.244565503, 0.259089427,
    0.273887062, 0.288942193, 0.304238306, 0.319758606, 0.335486032, 0.351403277, 0.367492805, 0.383736867,
    0.400117521, 0.416616647, 0.433215970, 0.449897076, 0.466641432, 0.483430400, 0.500245264, 0.517067242,
    0.533877509, 0.550657214, 0.567387503, 0.584049530, 0.600624487, 0.617093614, 0.633438222, 0.649639713,
    0.665679597, 0.681539511, 0.697201237, 0.712646724, 0.727858102, 0.742817704, 0.757508080, 0.771912018,
    0.786012562, 0.799793026, 0.813237013, 0.826328431, 0.839051513, 0.851390827, 0.863331296, 0.874858213,
    0.885957254, 0.896614496, 0.906816428, 0.916549966, 0.925802467, 0.934561744, 0.942816072, 0.950554208,
    0.957765397, 0.964439385, 0.970566430, 0.976137313, 0.981143345, 0.985576377, 0.989428811, 0.992693602,
    0.995364274, 0.997434920, 0.998900208, 0.999755394, 0.999996318, 0.999619416, 0.998621718, 0.997000856,
    0.994755064, 0.991883181, 0.988384652, 0.984259531, 0.979508479, 0.974132764, 0.968134260, 0.961515448,
    0.954279412, 0.946429834, 0.937970996, 0.928907772, 0.919245623, 0.908990598, 0.898149318, 0.886728983,
    0.874737351, 0.862182744, 0.849074029, 0.835420617, 0.821232450, 0.806519995, 0.791294229, 0.775566635,
    0.759349183, 0.742654326, 0.725494984, 0.707884531, 0.689836786, 0.671365994, 0.652486819, 0.633214322,
    0.613563954, 0.593551536, 0.573193244, 0.552505598, 0.531505440, 0.510209920, 0.488636481, 0.466802840,
    0.444726972, 0.422427091, 0.399921635, 0.377229245, 0.354368749, 0.331359143, 0.308219573, 0.284969316,
    0.261627761, 0.238214391, 0.214748765, 0.191250495, 0.167739231, 0.144234642, 0.120756395, 0.097324135,
    0.073957470, 0.050675948, 0.027499040, 0.004446121, -0.018463548, -0.041210841, -0.063776782, -0.086142568,
    -0.108289581, -0.130199412, -0.151853875, -0.173235025, -0.194325176, -0.215106918, -0.235563135, -0.255677016,
    -0.275432079, -0.294812180, -0.313801533, -0.332384722, -0.350546718, -0.368272890, -0.385549025, -0.402361334,
    -0.418696470, -0.434541541, -0.449884116, -0.464712247, -0.479014469, -0.492779820, -0.505997845, -0.518658608,
    -0.530752704, -0.542271261, -0.553205955, -0.563549014, -0.573293224, -0.582431939, -0.590959086, -0.598869166,
    -0.606157265, -0.612819055, -0.618850798, -0.624249349, -0.629012157, -0.633137272, -0.636623340, -0.639469607,
    -0.641675918, -0.643242718, -0.644171049, -0.644462551, -0.644119455, -0.643144585, -0.641541353, -0.639313754,
    -0.636466361, -0.633004323, -0.628933357, -0.624259739, -0.618990304, -0.613132434, -0.606694049, -0.599683601,
    -0.592110067, -0.583982934, -0.575312196, -0.566108335, -0.556382318, -0.546145584, -0.535410027, -0.524187991,
    -0.512492251, -0.500336005, -0.487732857, -0.474696805, -0.461242226, -0.447383862, -0.433136805, -0.418516479,
    -0.403538630, -0.388219304, -0.372574837, -0.356621832, -0.340377148, -0.323857880, -0.307081341, -0.290065049,
    -0.272826706, -0.255384180, -0.237755489, -0.219958784, -0.202012328, -0.183934479, -0.165743673, -0.147458405,
    -0.129097210, -0.110678647, -0.092221277, -0.073743649, -0.055264278, -0.036801629, -0.018374100, 0.0,
    1.000000000, 0.999714349, 0.998857641, 0.997430611, 0.995434480, 0.992870960, 0.989742245, 0.986051017,
    0.981800436, 0.976994142, 0.971636248, 0.965731339, 0.959284466, 0.952301143, 0.944787338, 0.936749472,
    0.928194409, 0.919129452, 0.909562335, 0.899501216, 0.888954668, 0.877931673, 0.866441613, 0.854494258,
    0.842099763, 0.829268650, 0.816011807, 0.802340470, 0.788266219, 0.773800959, 0.758956919, 0.743746630,
    0.728182921, 0.712278903, 0.696047958, 0.679503725, 0.662660089, 0.645531166, 0.628131293, 0.610475008,
    0.592577044, 0.574452312, 0.556115883, 0.537582982, 0.518868966, 0.499989316, 0.480959615, 0.461795542,
    0.442512851, 0.423127361, 0.403654935, 0.384111472, 0.364512889, 0.344875104, 0.325214029, 0.305545544,
    0.285885492, 0.266249660, 0.246653766, 0.227113442, 0.207644222, 0.188261529, 0.168980656, 0.149816758,
    0.130784833, 0.111899712, 0.093176045, 0.074628285, 0.056270678, 0.038117250, 0.020181792, 0.002477851,
    -0.014981287, -0.032182601, -0.049113356, -0.065761105, -0.082113707, -0.098159334, -0.113886482, -0.129283982,
    -0.144341009, -0.159047088, -0.173392109, -0.187366331, -0.200960392, -0.214165317, -0.226972522, -0.239373827,
    -0.251361457, -0.262928050, -0.274066664, -0.284770783, -0.295034316, -0.304851610, -0.314217447, -0.323127052,
    -0.331576093, -0.339560687, -0.347077397, -0.354123242, -0.360695691, -0.366792665, -0.372412543, -0.377554153,
    -0.382216782, -0.386400167, -0.390104495, -0.393330405, -0.396078984, -0.398351761, -0.400150710, -0.401478242,
    -0.402337202, -0.402730866, -0.402662935, -0.402137531, -0.401159188, -0.399732853, -0.397863873, -0.395557991,
    -0.392821338, -0.389660427, -0.386082146, -0.382093745, -0.377702833, -0.372917366, -0.367745640, -0.362196279,
    -0.356278226, -0.350000736, -0.343373360, -0.336405941, -0.329108596, -0.321491712, -0.313565929, -0.305342131,
    -0.296831435, -0.288045178, -0.278994903, -0.269692350, -0.260149441, -0.250378270, -0.240391088, -0.230200289,
    -0.219818400, -0.209258068, -0.198532043, -0.187653170, -0.176634370, -0.165488632, -0.154228996, -0.142868542,
    -0.131420375, -0.119897612, -0.108313370, -0.096680752, -0.085012832, -0.073322644, -0.061623168, -0.049927320,
    -0.038247933, -0.026597751, -0.014989410, -0.003435432, 0.008051793, 0.019460014, 0.030777135, 0.041991226,
    0.053090531, 0.064063485, 0.074898719, 0.085585076, 0.096111620, 0.106467642, 0.116642678, 0.126626513,
    0.136409191, 0.145981025, 0.155332609, 0.164454819, 0.173338831, 0.181976118, 0.190358467, 0.198477982,
    0.206327089, 0.213898548, 0.221185453, 0.228181241, 0.234879698, 0.241274963, 0.247361532, 0.253134261,
    0.258588375, 0.263719466, 0.268523497, 0.272996809, 0.277136116, 0.280938514, 0.284401477, 0.287522863,
    0.290300908, 0.292734233, 0.294821840, 0.296563112, 0.297957814, 0.299006087, 0.299708453, 0.300065807,
    0.300079415, 0.299750916, 0.299082314, 0.298075975, 0.296734624, 0.295061340, 0.293059553, 0.290733034,
    0.288085898, 0.285122588, 0.281847876, 0.278266856, 0.274384932, 0.270207818, 0.265741526, 0.260992359,
    0.255966905, 0.250672024, 0.245114847, 0.239302761, 0.233243401, 0.226944643, 0.220414594, 0.213661581,
    0.206694140, 0.199521011, 0.192151122, 0.184593581, 0.176857667, 0.168952817, 0.160888615, 0.152674783,
    0.144321169, 0.135837733, 0.127234542, 0.118521752, 0.109709602, 0.100808398, 0.091828504, 0.082780332,
    0.073674326, 0.064520955, 0.055330699, 0.046114037, 0.036881437, 0.027643346, 0.018410175, 0.009192290,
    0.0, 0.0, 0.000006301, 0.000050387, 0.000169918, 0.000402313, 0.000784626, 0.001353424,
    0.002144672, 0.003193613, 0.004534656, 0.006201260, 0.008225822, 0.010639578, 0.013472487, 0.016753141,
    0.020508660, 0.024764604, 0.029544882, 0.034871666, 0.040765317, 0.047244303, 0.054325135, 0.062022302,
    0.070348210, 0.079313131, 0.088925158, 0.099190159, 0.110111746, 0.121691246, 0.133927676, 0.146817733,
    0.160355775, 0.174533829, 0.189341585, 0.204766412, 0.220793371, 0.237405242, 0.254582548, 0.272303595,
    0.290544512, 0.309279301, 0.328479890, 0.348116191, 0.368156171, 0.388565920, 0.409309730, 0.430350176,
    0.451648205, 0.473163227, 0.494853213, 0.516674796, 0.538583377, 0.560533234, 0.582477637, 0.604368960,
    0.626158805, 0.647798121, 0.669237332, 0.690426460, 0.711315255, 0.731853325, 0.751990268, 0.771675802,
    0.790859899, 0.809492915, 0.827525725, 0.844909851, 0.861597598, 0.877542179, 0.892697842, 0.907020000,
    0.920465352, 0.932992004, 0.944559590, 0.955129380, 0.964664401, 0.973129536, 0.980491634, 0.986719604,
    0.991784514, 0.995659676, 0.998320735, 0.999745746, 0.999915246, 0.998812325, 0.996422685, 0.992734698,
    0.987739454, 0.981430801, 0.973805389, 0.964862690, 0.954605027, 0.943037589, 0.930168438, 0.916008513,
    0.900571622, 0.883874433, 0.865936453, 0.846780004, 0.826430184, 0.804914837, 0.782264495, 0.758512333,
    0.733694104, 0.707848074, 0.681014951, 0.653237800, 0.624561964, 0.595034970, 0.564706432, 0.533627951,
    0.501853005, 0.469436839, 0.436436348, 0.402909955, 0.368917487, 0.334520042, 0.299779865, 0.264760201,
    0.229525166, 0.194139601, 0.158668929, 0.123179011, 0.087735999, 0.052406185, 0.017255859, -0.017648848,
    -0.052242107, -0.086458544, -0.120233386, -0.153502610, -0.186203090, -0.218272736, -0.249650645, -0.280277232,
    -0.310094375, -0.339045542, -0.367075929, -0.394132582, -0.420164519, -0.445122856, -0.468960911, -0.491634323,
    -0.513101148, -0.533321964, -0.552259957, -0.569881015, -0.586153805, -0.601049849, -0.614543589, -0.626612453,
    -0.637236906, -0.646400499, -0.654089909, -0.660294974, -0.665008715, -0.668227357, -0.669950343, -0.670180330,
    -0.668923194, -0.666188013, -0.661987049, -0.656335725, -0.649252586, -0.640759265, -0.630880429, -0.619643727,
    -0.607079728, -0.593221851, -0.578106290, -0.561771930, -0.544260265, -0.525615294, -0.505883430, -0.485113387,
    -0.463356073, -0.440664472, -0.417093522, -0.392699990, -0.367542342, -0.341680608, -0.315176246, -0.288091999,
    -0.260491751, -0.232440382, -0.204003615, -0.175247872, -0.146240115, -0.117047693, -0.087738192, -0.058379275,
    -0.029038528, 0.000216695, 0.029319423, 0.058203227, 0.086802371, 0.115051956, 0.142888078, 0.170247966,
    0.197070130, 0.223294498, 0.248862553, 0.273717470, 0.297804238, 0.321069788, 0.343463113, 0.364935384,
    0.385440055, 0.404932970, 0.423372462, 0.440719444, 0.456937494, 0.471992939, 0.485854924, 0.498495478,
    0.509889578, 0.520015199, 0.528853358, 0.536388154, 0.542606798, 0.547499638, 0.551060174, 0.553285063,
    0.554174127, 0.553730341, 0.551959819, 0.548871797, 0.544478600, 0.538795606, 0.531841207, 0.523636753,
    0.514206498, 0.503577535, 0.491779724, 0.478845617, 0.464810373, 0.449711668, 0.433589600, 0.416486587,
    0.398447263, 0.379518362, 0.359748605, 0.339188579, 0.317890609, 0.295908630, 0.273298056, 0.250115642,
    0.226419344, 0.202268179, 0.177722081, 0.152841752, 0.127688520, 0.102324184, 0.076810869, 0.051210873,
    0.025586518, 0.0, 0.0, 0.000000002, 0.000000050, 0.000000378, 0.000001591, 0.000004846,
    0.000012027, 0.000025918, 0.000050357, 0.000090392, 0.000152413, 0.000244281, 0.000375435, 0.000556987,
    0.000801802, 0.001124549, 0.001541749, 0.002071792, 0.002734936, 0.003553286, 0.004550755, 0.005752997,
    0.007187327, 0.008882610, 0.010869142, 0.013178497, 0.015843365, 0.018897368, 0.022374854, 0.026310683,
    0.030739988, 0.035697927, 0.041219426, 0.047338900, 0.054089978, 0.061505208, 0.069615766, 0.078451157,
    0.088038914, 0.098404298, 0.109570003, 0.121555863, 0.134378564, 0.148051372, 0.162583863, 0.177981676,
    0.194246271, 0.211374711, 0.229359465, 0.248188224, 0.267843745, 0.288303721, 0.309540674, 0.331521872,
    0.354209284, 0.377559552, 0.401524008, 0.426048706, 0.451074499, 0.476537145, 0.502367437, 0.528491375,
    0.554830371, 0.581301474, 0.607817640, 0.634288023, 0.660618299, 0.686711021, 0.712465993, 0.737780679,
    0.762550626, 0.786669921, 0.810031652, 0.832528405, 0.854052757, 0.874497800, 0.893757662, 0.911728043,
    0.928306753, 0.943394254, 0.956894199, 0.968713968, 0.978765202, 0.986964319, 0.993233024, 0.997498803,
    0.999695395, 0.999763250, 0.997649950, 0.993310624, 0.986708309, 0.977814303, 0.966608468, 0.953079504,
    0.937225183, 0.919052545, 0.898578046, 0.875827678, 0.850837024, 0.823651284, 0.794325252, 0.762923238,
    0.729518953, 0.694195341, 0.657044370, 0.618166767, 0.577671716, 0.535676509, 0.492306151, 0.447692920,
    0.401975898, 0.355300448, 0.307817664, 0.259683784, 0.211059568, 0.162109652, 0.113001871, 0.063906560,
    0.014995834, -0.033557146, -0.081578928, -0.128896524, -0.175338178, -0.220734140, -0.264917426, -0.307724590,
    -0.348996473, -0.388578949, -0.426323652, -0.462088678, -0.495739275, -0.527148496, -0.556197823, -0.582777765,
    -0.606788407, -0.628139929, -0.646753076, -0.662559588, -0.675502576, -0.685536854, -0.692629212, -0.696758641,
    -0.697916500, -0.696106628, -0.691345395, -0.683661700, -0.673096902, -0.659704705, -0.643550972, -0.624713487,
    -0.603281662, -0.579356179, -0.553048591, -0.524480854, -0.493784819, -0.461101675, -0.426581336, -0.390381793,
    -0.352668422, -0.313613257, -0.273394220, -0.232194329, -0.190200878, -0.147604585, -0.104598733, -0.061378287,
    -0.018138999, 0.024923483, 0.067614523, 0.109741393, 0.151114163, 0.191546590, 0.230856977, 0.268869027,
    0.305412663, 0.340324826, 0.373450244, 0.404642156, 0.433763005, 0.460685088, 0.485291157, 0.507474972,
    0.527141804, 0.544208882, 0.558605784, 0.570274770, 0.579171051, 0.585263002, 0.588532307, 0.588974042,
    0.586596692, 0.581422107, 0.573485388, 0.562834715, 0.549531102, 0.533648104, 0.515271447, 0.494498612,
    0.471438353, 0.446210164, 0.418943691, 0.389778099, 0.358861386, 0.326349658, 0.292406365, 0.257201497,
    0.220910748, 0.183714660, 0.145797734, 0.107347524, 0.068553719, 0.029607213, -0.009300831, -0.047979918,
    -0.086241156, -0.123898176, -0.160768050, -0.196672182, -0.231437181, -0.264895710, -0.296887299, -0.327259128,
    -0.355866771, -0.382574894, -0.407257914, -0.429800603, -0.450098640, -0.468059115, -0.483600968, -0.496655372,
    -0.507166055, -0.515089557, -0.520395424, -0.523066337, -0.523098175, -0.520500011, -0.515294039, -0.507515446,
    -0.497212204, -0.484444809, -0.469285952, -0.451820135, -0.432143216, -0.410361913, -0.386593241, -0.360963906,
    -0.333609643, -0.304674519, -0.274310186, -0.242675103, -0.209933720, -0.176255633, -0.141814722, -0.106788254,
    -0.071355986, -0.035699243, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
    0.000000001, 0.000000006, 0.000000021, 0.000000060, 0.000000154, 0.000000356, 0.000000759, 0.000001512,
    0.000002848, 0.000005112, 0.000008802, 0.000014617, 0.000023510, 0.000036758, 0.000056035, 0.000083495,
    0.000121872, 0.000174579, 0.000245828, 0.000340746, 0.000465506, 0.000627461, 0.000835286, 0.001099115,
    0.001430684, 0.001843472, 0.002352832, 0.002976121, 0.003732817, 0.004644617, 0.005735533, 0.007031946,
    0.008562663, 0.010358924, 0.012454394, 0.014885122, 0.017689457, 0.020907935, 0.024583124, 0.028759423,
    0.033482829, 0.038800650, 0.044761180, 0.051413329, 0.058806207, 0.066988673, 0.076008836, 0.085913524,
    0.096747719, 0.108553956, 0.121371701, 0.135236709, 0.150180360, 0.166228990, 0.183403222, 0.201717293,
    0.221178400, 0.241786060, 0.263531504, 0.286397098, 0.310355812, 0.335370744, 0.361394698, 0.388369831,
    0.416227380, 0.444887467, 0.474258993, 0.504239634, 0.534715926, 0.565563471, 0.596647237, 0.627821980,
    0.658932781, 0.689815686, 0.720298476, 0.750201538, 0.779338853, 0.807519089, 0.834546790, 0.860223669,
    0.884349978, 0.906725967, 0.927153401, 0.945437140, 0.961386768, 0.974818244, 0.985555583, 0.993432537,
    0.998294261, 0.999998964, 0.998419506, 0.993444947, 0.984982017, 0.972956500, 0.957314511, 0.938023652,
    0.915074037, 0.888479166, 0.858276641, 0.824528705, 0.787322604, 0.746770749, 0.703010692, 0.656204877,
    0.606540202, 0.554227354, 0.499499938, 0.442613393, 0.383843701, 0.323485893, 0.261852358, 0.199270970,
    0.136083037, 0.072641088, 0.009306515, -0.053552913, -0.115565654, -0.176359084, -0.235562264, -0.292808749,
    -0.347739432, -0.400005389, -0.449270693, -0.495215195, -0.537537225, -0.575956202, -0.610215120, -0.640082892,
    -0.665356529, -0.685863130, -0.701461658, -0.712044497, -0.717538752, -0.717907297, -0.713149546, -0.703301931,
    -0.688438097, -0.668668783, -0.644141407, -0.615039339, -0.581580869, -0.544017876, -0.502634204, -0.457743745,
    -0.409688265, -0.358834957, -0.305573766, -0.250314489, -0.193483679, -0.135521373, -0.076877680, -0.018009241,
    0.040624397, 0.098564467, 0.155356697, 0.210555024, 0.263725266, 0.314448737, 0.362325750, 0.406978999,
    0.448056771, 0.485235972, 0.518224928, 0.546765942, 0.570637583, 0.589656673, 0.603679968, 0.612605508,
    0.616373612, 0.614967532, 0.608413726, 0.596781766, 0.580183881, 0.558774114, 0.532747125, 0.502336628,
    0.467813486, 0.429483470, 0.387684705, 0.342784825, 0.295177850, 0.245280830, 0.193530264, 0.140378340,
    0.086289022, 0.031734016, -0.022811336, -0.076872225, -0.129978533, -0.181668976, -0.231495171, -0.279025612,
    -0.323849489, -0.365580346, -0.403859528, -0.438359379, -0.468786178, -0.494882775, -0.516430901, -0.533253133,
    -0.545214494, -0.552223678, -0.554233872, -0.551243188, -0.543294677, -0.530475942, -0.512918348, -0.490795819,
    -0.464323265, -0.433754615, -0.399380501, -0.361525602, -0.320545672, -0.276824281, -0.230769299, -0.182809147,
    -0.133388868, -0.082966027, -0.032006508, 0.019019781, 0.069643237, 0.119398887, 0.167830684, 0.214495705,
    0.258968246, 0.300843744, 0.339742516, 0.375313255, 0.407236271, 0.435226436, 0.459035801, 0.478455874,
    0.493319521, 0.503502488, 0.508924508, 0.509550012, 0.505388406, 0.496493932, 0.482965106, 0.464943738,
    0.442613547, 0.416198376, 0.385960036, 0.352195786, 0.315235478, 0.275438405, 0.233189857, 0.188897443,
    0.142987199, 0.095899523, 0.048084978, 0.0, 0.0, 0.000002658, 0.000021260, 0.000071721,
    0.000169898, 0.000331561, 0.000572365, 0.000907821, 0.001353267, 0.001923842, 0.002634456, 0.003499763,
    0.004534135, 0.005751636, 0.007165994, 0.008790576, 0.010638363, 0.012721926, 0.015053404, 0.017644474,
    0.020506339, 0.023649697, 0.027084725, 0.030821057, 0.034867764, 0.039233341, 0.043925680, 0.048952063,
    0.054319138, 0.060032911, 0.066098728, 0.072521265, 0.079304514, 0.086451773, 0.093965637, 0.101847992,
    0.110100002, 0.118722105, 0.127714013, 0.137074700, 0.146802405, 0.156894626, 0.167348123, 0.178158918,
    0.189322296, 0.200832806, 0.212684269, 0.224869782, 0.237381722, 0.250211757, 0.263350851, 0.276789277,
    0.290516628, 0.304521826, 0.318793137, 0.333318186, 0.348083968, 0.363076870, 0.378282686, 0.393686633,
    0.409273370, 0.425027023, 0.440931201, 0.456969020, 0.473123123, 0.489375708, 0.505708548, 0.522103018,
    0.538540121, 0.555000512, 0.571464527, 0.587912211, 0.604323343, 0.620677469, 0.636953928, 0.653131880,
    0.669190340, 0.685108208, 0.700864294, 0.716437356, 0.731806125, 0.746949341, 0.761845781, 0.776474291,
    0.790813820, 0.804843446, 0.818542415, 0.831890163, 0.844866357, 0.857450916, 0.869624050, 0.881366286,
    0.892658499, 0.903481941, 0.913818272, 0.923649587, 0.932958446, 0.941727899, 0.949941517, 0.957583416,
    0.964638282, 0.971091399, 0.976928674, 0.982136654, 0.986702557, 0.990614290, 0.993860471, 0.996430448,
    0.998314320, 0.999502954, 0.999988003, 0.999761921, 0.998817982, 0.997150289, 0.994753789, 0.991624288,
    0.987758455, 0.983153840, 0.977808874, 0.971722883, 0.964896090, 0.957329621, 0.949025509, 0.939986695,
    0.930217032, 0.919721280, 0.908505109, 0.896575095, 0.883938715, 0.870604343, 0.856581243, 0.841879561,
    0.826510318, 0.810485398, 0.793817537, 0.776520311, 0.758608122, 0.740096183, 0.721000503, 0.701337867,
    0.681125823, 0.660382657, 0.639127376, 0.617379685, 0.595159967, 0.572489255, 0.549389214, 0.525882109,
    0.501990783, 0.477738629, 0.453149564, 0.428247995, 0.403058795, 0.377607272, 0.351919136, 0.326020470,
    0.299937694, 0.273697540, 0.247327013, 0.220853356, 0.194304025, 0.167706644, 0.141088979, 0.114478897,
    0.087904337, 0.061393270, 0.034973664, 0.008673451, -0.017479507, -0.043457461, -0.069232800, -0.094778096,
    -0.120066132, -0.145069940, -0.169762835, -0.194118451, -0.218110770, -0.241714163, -0.264903417, -0.287653769,
    -0.309940941, -0.331741168, -0.353031230, -0.373788485, -0.393990893, -0.413617051, -0.432646217, -0.451058337,
    -0.468834074, -0.485954833, -0.502402783, -0.518160882, -0.533212901, -0.547543445, -0.561137970, -0.573982809,
    -0.586065183, -0.597373223, -0.607895985, -0.617623463, -0.626546606, -0.634657325, -0.641948511, -0.648414039,
    -0.654048778, -0.658848600, -0.662810386, -0.665932026, -0.668212428, -0.669651519, -0.670250242, -0.670010560,
    -0.668935449, -0.667028899, -0.664295909, -0.660742477, -0.656375599, -0.651203253, -0.645234396, -0.638478949,
    -0.630947786, -0.622652717, -0.613606480, -0.603822717, -0.593315964, -0.582101625, -0.570195959, -0.557616056,
    -0.544379814, -0.530505921, -0.516013823, -0.500923708, -0.485256474, -0.469033704, -0.452277637, -0.435011143,
    -0.417257690, -0.399041313, -0.380386587, -0.361318593, -0.341862884, -0.322045455, -0.301892708, -0.281431418,
    -0.260688697, -0.239691963, -0.218468899, -0.197047423, -0.175455648, -0.153721845, -0.131874412, -0.109941829,
    -0.087952631, -0.065935361, -0.043918542, -0.021930634, 0.0
};

// Row maps for each of the 12 primary mode families.
// Frame Drum uses the first 12 LUT rows in their original order.
// Djembe: first eight frequency ratios correspond to ideal membrane modes.
// Taiko: first two low modes share the (0,1) shape as a stylized split;
// primary mode 4 and the high effective modes retain V2.5 shapes.
besselRow(k) = select2(int(material==31),
    select2(int(material==17),
        select2(int(material==13),
            select2(int(material==14),-1,taikoRow),
            djembeRow),
        pm-1),
    snareRow)
with {
    pm = parentMode(k);
    djembeRow = (0,1,2,3,4,5,7,12,-1,-1,-1,-1):ba.selectn(12,int(pm-1));
    taikoRow = (0,0,1,-1,2,3,4,5,7,-1,-1,-1):ba.selectn(12,int(pm-1));
    snareRow = (0,1,2,3,4,5,6,7,-1,-1,-1,-1):ba.selectn(12,int(pm-1));
};

// Read from the same constant table with two bounded indices.
// At the rim frac=1 and both indices stay inside the selected row.
besselRead(idx) = (besselWave,int(idx)):rdtable;
besselRadial(row,p) = a+frac*(b-a) with {
    rr = int(max(0,min(BESSEL_ROWS-1,row)));
    u = max(0.0,min(1.0,p))*float(BESSEL_POINTS-1);
    i = int(min(BESSEL_POINTS-2,floor(u)));
    frac = u-float(i);
    idx = rr*BESSEL_POINTS+i;
    a = besselRead(idx);
    b = besselRead(idx+1);
};

// Apply only to mapped membrane modes. The signed value retains the phase
// reversal at a nodal circle; individual maxima are normalized to one so
// the existing empirical amplitude weights remain the calibration basis.
// The azimuth is fixed at phi=0, as V2.5 has only a radial position control.
// Setting Bessel Amount=0 restores the V2.5 excitation exactly.
besselStrikeShape(k,p) = select2(int(row>=0),legacy,blend(legacy,besselRadial(row,p),besselAmount)) with {
    row = besselRow(k);
    legacy = bodyShape(k,p);
};

// Strike Amount retains its original dry-to-position-dependent meaning.
// Position jitter: interpolate three static spatial anchors using one shared
// random coordinate latched at HIT. No per-mode audio-rate sin/pow/table index.
// For modes 0..4, both interpolation weights are exactly zero.
// The two endpoints are limited to the legal physical interval [0,1].
positionLow = max(0.0,pos-0.5*stochasticSpread);
positionHigh = min(1.0,pos+0.5*stochasticSpread);
positionRandom = no.noises(8,6) : ba.sAndH(trig);
positionJitterOn = (activeExcitationType>=5);
positionLeftWeight = positionJitterOn*max(0.0,-positionRandom);
positionRightWeight = positionJitterOn*max(0.0,positionRandom);
positionBlend(lo,mid,hi) = mid+positionLeftWeight*(lo-mid)+positionRightWeight*(hi-mid);
strikeShape(k) = positionBlend(besselStrikeShape(k,positionLow),besselStrikeShape(k,pos),besselStrikeShape(k,positionHigh));
strikeGain(k) = 1.0-strikeAmount+strikeAmount*strikeShape(k);


// 29 Strike hardness and V2.8 advanced time-domain excitation
// All contact parameters and the strike amplitude are captured on HIT.
// The same trigger event starts the contact pulse and samples its parameters.
// There is no dry noise output: all force signals excite the resonators.
activeExcitationType = int(excitationType) : ba.sAndH(trig);
contactSoftness = (1.0-strikeHardness)*(1.0-strikeHardness);
// Nominal duration in milliseconds, hard -> soft:
// Metal 0.10..0.90; Wood 0.45..3.00; Felt 1.50..12.00;
// Stochastic 4.00..25.00. Values are sound-design parameters.
contactMinMs = (0.10,0.10,0.45,1.50,4.00,stochasticDuration,stochasticDuration,stochasticDuration,stochasticDuration,stochasticDuration) : ba.selectn(10,int(excitationType));
contactMaxMs = (0.10,0.90,3.00,12.00,25.00,stochasticDuration,stochasticDuration,stochasticDuration,stochasticDuration,stochasticDuration) : ba.selectn(10,int(excitationType));
contactDurationMs = contactMinMs+contactSoftness*(contactMaxMs-contactMinMs);
requestedContactSamples = max(3,int(contactDurationMs*ma.SR/1000.0+0.5));
contactSamples = max(3,int(requestedContactSamples : ba.sAndH(trig)));
contactAmplitude = (strength*humanGain) : ba.sAndH(trig);
// Integer countdown: reset to N on HIT, decrement to zero otherwise.
// A new hit restarts the contact pulse; existing body ringing is not reset.
contactStep(old,t) = select2(int(t>0),max(0,old-1),contactSamples);
contactRemaining = trig : (contactStep ~ _);
contactActive = contactRemaining>0;
contactIndex = max(0,min(contactSamples-1,contactSamples-contactRemaining));
// Midpoint-sampled raised cosine (Hann), exact discrete unit area for N>=3.
// sum(w[n])=1; sum(w[n]^2)=3/(2*N), n=0..N-1.
contactPhase = (float(contactIndex)+0.5)/float(contactSamples);
contactWindow = (1.0-cos(2.0*ma.PI*contactPhase))/float(contactSamples);
impactForce = contactActive*contactAmplitude*contactWindow;
// Zero-mean signed noise, windowed to model a brush/multiple micro-impacts.
// For unit uniform white noise in [-1,1], E[sum((sqrt(2*N)*w*noise)^2)]=1.
// 0.60 is an intentional conservative RMS-energy calibration, not a
// guarantee of equal perceived loudness or of equal impulse area.
contactNoise = no.noises(4,3);
stochasticForce = impactForce*0.60*sqrt(2.0*float(contactSamples))*contactNoise;
// V2.8.2: independent, shared stochastic contact generator.
// The original stochasticForce above is intentionally unchanged.
// Density is nonlinear so sparse events remain accessible on the slider.
// p >= 0.001 bounds energy compensation; p=1 is continuous white noise.
requestedProbability = 0.001+0.999*stochasticDensity*stochasticDensity*stochasticDensity;
activeProbability = requestedProbability : ba.sAndH(trig);
probabilityScale = (1.0/sqrt(requestedProbability)) : ba.sAndH(trig);
activeImpact = stochasticImpact : ba.sAndH(trig);
particleGate = (0.5+0.5*no.noises(8,4))<activeProbability;
particleNoise = no.noises(8,5);
// The type-5 drive is exactly the V2.8.2 signal.
originalParticleDrive = particleGate*particleNoise*probabilityScale*contactActive*(activeExcitationType==5);

// 29b V2.8.3 Extended Excitation: four new contact-force processes.
// All run outside the modal banks. The original modes and controls are retained.
// Particle and friction rates use physical units; controls are sampled at HIT.
// No dynamic sin/pow/table lookup is added inside the 96 modal loops.
cloudWindow = contactWindow*particleEnergyScale;

// 6: BRUSH. Two successive sweeps of a dense stream of bristle impulses.
// The two-lobe pressure pattern is a cheap triangular approximation.
// Density changes bristle contact probability, not the modal spectrum.
brushProbRequest = 0.12+0.88*stochasticDensity;
brushProbability = brushProbRequest : ba.sAndH(trig);
brushNorm = (1.0/sqrt(brushProbRequest)) : ba.sAndH(trig);
brushGate = (0.5+0.5*no.noises(8,4))<brushProbability;
brushPhase = 2.0*contactPhase-floor(2.0*contactPhase);
brushPressure = 0.35+0.65*(1.0-abs(2.0*brushPhase-1.0));
brushDrive = 1.35*cloudWindow*brushPressure*brushGate*particleNoise*brushNorm;

// 7: PARTICLE. A Bernoulli event process approximates random arrivals.
// 15..650 events/s, independent of sample rate; each event has positive
// random impulse area and a finite contact tail. The energy scale is a
// heuristic, not equal loudness: close impacts may add coherently.
particleRateRequest = 15.0+635.0*stochasticDensity*stochasticDensity;
particleEventProbability = min(1.0,particleRateRequest/ma.SR) : ba.sAndH(trig);
particleCountScale = (1.0/sqrt(max(1.0,particleRateRequest*float(requestedContactSamples)/ma.SR))) : ba.sAndH(trig);
particleSize = 0.5+0.5*no.noises(8,1);
particleEvent = (0.5+0.5*no.noises(8,0))<particleEventProbability;
particleKick = (activeExcitationType==7)*contactActive*particleEvent
    *(0.25+0.75*particleSize)*particleCountScale*0.75
    *contactWindow*float(contactSamples);

// 8: BOUNCE. A single initial impact followed by shrinking intervals
// and decreasing impact amplitudes. Rebounds are stopped at the end of
// Duration or below 0.02 nominal amplitude. Density controls acceleration
// and initial gap. The minimum gap prevents arbitrarily fast impacts.
// The feedback state is (countdown, gap, nominal rebound amplitude).
bounceFirstGap = max(1,int((0.12+0.22*(1.0-stochasticDensity))*float(requestedContactSamples)+0.5)) : ba.sAndH(trig);
bounceBeta = (0.60+0.34*stochasticDensity) : ba.sAndH(trig);
bounceMinGap = max(1,int(0.0018*ma.SR+0.5));
bounceRetention = 0.74;
bounceStep(oldWait,oldGap,oldAmp,t) = newWait,newGap,newAmp,fire with {
    reset = t>0;
    running = (activeExcitationType==8)*contactActive;
    due = (1-reset)*running*(oldWait<=1)*(oldAmp>=0.02);
    jitter = 1.0+0.12*no.noises(8,2);
    nextGap = max(bounceMinGap,int(float(oldGap)*min(0.98,bounceBeta*jitter)+0.5));
    startGap = max(bounceMinGap,int(bounceFirstGap));
    newWait = int(select2(int(reset),select2(int(due),max(0,oldWait-1),nextGap),startGap))*running;
    newGap = int(select2(int(reset),select2(int(due),oldGap,nextGap),startGap))*running;
    newAmp = select2(int(reset),select2(int(due),oldAmp,oldAmp*bounceRetention),bounceRetention)*running;
    // Initial impact is included even with Impact Mix = 0.
    fire = running*select2(int(reset),due*oldAmp*(1.0+0.12*no.noises(8,7)),1.0);
};
bounceKick = trig : (bounceStep ~ si.bus(3)) : (!,!,!,_) : *(0.85);

// Shared decaying-contact renderer for PARTICLE and BOUNCE.
// Each kick starts a causal, exponentially decaying force contribution.
// For fixed p, sum((1-p)*p^n)=1. Particle size also changes contact time.
// Overlapping contributions share a pole (no separate voices).
pulseShortRequest = exp(-1.0/(ma.SR*(0.00005+0.00016*contactSoftness)));
pulseLongRequest = exp(-1.0/(ma.SR*(0.00012+0.00035*contactSoftness)));
pulseShort = pulseShortRequest : ba.sAndH(trig);
pulseLong = pulseLongRequest : ba.sAndH(trig);
pulseKick = particleKick+bounceKick;
pulseSize = select2(int(activeExcitationType==7),0.45,particleSize) : ba.sAndH(pulseKick>0);
pulsePole = pulseShort+pulseSize*(pulseLong-pulseShort);
pulseStep(old,kick,t) = cleanScalar((1.0-pulsePole)*kick+pulsePole*old*(1.0-t));
impactTrain = (pulseKick,trig) : (pulseStep ~ _);

// 9: FRICTION. A stochastic stick-slip force surrogate, not a fully
// coupled friction oscillator. Tension grows at a fixed slip-rate scale,
// then collapses when a random threshold is exceeded. New threshold per
// slip; reset tension at each HIT. The centered ramp plus a small noise
// term represents fluctuations of tangential force, not static pressure.
frictionRateRequest = 25.0+475.0*stochasticDensity*stochasticDensity;
frictionIncrement = (frictionRateRequest/ma.SR) : ba.sAndH(trig);
frictionStep(oldTension,oldLimit,t) = newTension,newLimit,force with {
    reset = t>0;
    running = (activeExcitationType==9)*contactActive;
    limit = max(0.60,oldLimit);
    proposed = oldTension+frictionIncrement;
    slip = (proposed>=limit);
    freshLimit = 1.0+0.40*no.noises(8,3);
    change = min(1,reset+slip);
    newLimit = select2(int(change),limit,freshLimit);
    newTension = select2(int(reset),select2(int(slip),proposed,0.0),0.0)*running;
    force = running*(2.0*min(1.0,newTension/max(0.60,newLimit))-1.0);
};
frictionMotion = trig : (frictionStep ~ si.bus(2)) : (!,!,_);
frictionDrive = 0.55*cloudWindow*(0.75*frictionMotion+0.25*particleNoise);

// One shared color filter for all extended stochastic modes.
// The type-5 input remains unwindowed here, exactly as in V2.8.2.
// Types 6..9 already contain their temporal envelope before this filter.
particleDrive = originalParticleDrive+contactActive*(
    (activeExcitationType==6)*brushDrive
    +((activeExcitationType==7)+(activeExcitationType==8))*impactTrain
    +(activeExcitationType==9)*frictionDrive
);

// Color: mix the sparse white input with a fixed one-pole lowpass or
// its complementary highpass. Normalize the theoretical stationary variance
// of this mixture for unit-variance independent input. Coefficients depend
// on UI controls, then are captured at HIT; only one filter runs at audio rate.
colorPole = exp(-2.0*ma.PI*1500.0/ma.SR);
colorLowVar = (1.0-colorPole)/(1.0+colorPole);
colorCov = 1.0-colorPole;
colorHighVar = max(1.0e-8,1.0+colorLowVar-2.0*colorCov);
colorDark = max(0.0,1.0-2.0*stochasticColor);
colorBright = max(0.0,2.0*stochasticColor-1.0);
colorA = 1.0-colorDark-colorBright+colorBright/sqrt(colorHighVar);
colorB = colorDark/sqrt(colorLowVar)-colorBright/sqrt(colorHighVar);
colorNorm = sqrt(max(1.0e-8,colorA*colorA+colorB*colorB*colorLowVar+2.0*colorA*colorB*colorCov));
activeColorA = (colorA/colorNorm) : ba.sAndH(trig);
activeColorB = (colorB/colorNorm) : ba.sAndH(trig);
// Reset the short color filter on every hit, including retriggers.
colorStep(old,x,t) = cleanScalar((1.0-colorPole)*x+colorPole*old*(1.0-t));
particleLow = (particleDrive,trig) : (colorStep ~ _);
coloredParticles = activeColorA*particleDrive+activeColorB*particleLow;
// Same reference energy calibration as the original Stochastic at full density
// and neutral color. Sparse/windowed finite bursts have random realized energy.
particleEnergyScale = (0.60*sqrt(2.0*float(requestedContactSamples))) : ba.sAndH(trig);
particleForce = impactForce*particleEnergyScale*coloredParticles;

// Independent, short onset contact; hardness sets 0.10..0.90 ms.
// Same midpoint Hann formula as before; no extra resonator or state bank.
requestedOnsetSamples = max(3,int((0.10+0.80*contactSoftness)*ma.SR/1000.0+0.5));
onsetSamples = max(3,int(requestedOnsetSamples : ba.sAndH(trig)));
onsetPhase = (float(min(onsetSamples-1,contactIndex))+0.5)/float(onsetSamples);
onsetWindow = (1.0-cos(2.0*ma.PI*onsetPhase))/float(onsetSamples);
onsetForce = contactActive*(contactIndex<onsetSamples)*contactAmplitude*onsetWindow;
advancedStochasticForce = activeImpact*onsetForce+(1.0-activeImpact)*particleForce;
originalAdvancedForce = select2(int(activeExcitationType==4),impactForce,stochasticForce);
// A short final fade bounds truncation of the contact tails on modes 6..9.
// It does not modify the original advanced stochastic mode.
extendedEndFade = min(1.0,float(contactRemaining)/max(1.0,0.001*ma.SR));
extendedForce = activeImpact*onsetForce+(1.0-activeImpact)*contactAmplitude*contactActive*extendedEndFade*coloredParticles;
advancedForce = select2(int(activeExcitationType>=6),
    select2(int(activeExcitationType==5),originalAdvancedForce,advancedStochasticForce),
    extendedForce);
excitation = select2(int(activeExcitationType==0),advancedForce,impulseExcitation);
// Retain the instantaneous displacement kick for string plucks; the force
// envelope applies to the velocity kick and to the core/cavity resonators.
// For Legacy, pass the original signal path through exactly.
pluckInput(x) = select2(int(activeExcitationType==0),impulseExcitation,x);
// The legacy frequency-domain contact approximation is used ONLY with
// Legacy Impulse. The finite force waveform itself supplies the spectral
// rolloff of the new mallets, so do not apply the old lowpass twice.
contactTime = 0.003*(1.0-strikeHardness)*(1.0-strikeHardness);
hardGain(f) = select2(int(activeExcitationType==0),1.0,legacyGain) with {
    q = 2.0*ma.PI*f*contactTime;
    legacyGain = 1.0/sqrt(1.0+q*q);
};

// 30 Decay and frequency protection
coefficient(ms) = exp(-1000.0/(max(0.01,ms)*ma.SR));
trackFactor(f) = min(8.0,max(0.125,pow(110.0/max(1.0,f),decayTracking)));
modalLife(f,ratio,life) = max(3.0,350.0*modalDecay*life*trackFactor(f)/(1.0+0.12*damping*ratio));
safeFrequency(f) = min(0.45*ma.SR,max(20.0,f));
nyquistGain(f) = max(0.0,min(1.0,(0.45*ma.SR-f)/(0.05*ma.SR)));

// 31 Anti-denormal protection
denormalThreshold = 1.0e-15;
cleanScalar(x) = x*(abs(x)>=denormalThreshold);
cleanPair(x,y) = x*keepState,y*keepState with { magnitude = max(abs(x),abs(y)); keepState = magnitude>=denormalThreshold; };
addPair(u,v,x,y) = cleanPair(u+x,v+y);

// 32-33 Fast material resonator (V2.8.1)
// Two inputs: scaled velocity kick and displacement kick (pluck).
// With no internal pitch modulation, coefficients depend only on controls.
// The feedback rotation is linear; nonlinear Bloom/Crash excitation is retained.
// Joint anti-denormal state clamp remains in addPair.
modeFilter(f,radius) = (addPair~rotate):(!,_) with {
    theta = 2.0*ma.PI*f/ma.SR;
    rc = radius*cos(theta);
    rs = radius*sin(theta);
    rotate(x,y) = rc*x-rs*y,rs*x+rc*y;
};

// 34 Fixed tonal resonator
linearModeFilter(f,ms) = (_,0):(addPair~rotate):(!,_) with {
    radius=coefficient(ms); theta=2.0*ma.PI*f/ma.SR;
    rc=radius*cos(theta); rs=radius*sin(theta);
    rotate(x,y)=rc*x-rs*y,rs*x+rc*y;
};

// 35 Spectral coefficients
spectralLevel(k,g,ratio) = modeAmplitude(k,g)*spectralDamping*spectralTilt with {
    spectralDamping=1.0/(1.0+0.15*damping*ratio);
    spectralTilt=pow(ratio,2.0*(brightness-0.5));
};
modalRadius(k,g,ratio) = coefficient(modalLife(f0,ratio,modeDecay(k,g)));
couplingScale(r) = sqrt(max(0.0,1.0-r*r));

// 36 Material resonator: two excitation inputs, one output
// One static set of modal coefficients; no envelope endpoints or interpolation.
modal(k,g) = (si.bus(2) <: (
    ((*(directGain),*(secondaryGain)) : +),
    ((_,!) : pluckInput : *(pluckGain))
)) : modeFilter(modeFreq,radius) : *(level) with {
    originalRatio=rawRatio(k,g);
    shift=chordShift(originalRatio,k,g);
    ratio=modeRatioAt(originalRatio,shift,harmonicity);
    rawFreq=f0*ratio;
    modeFreq=safeFrequency(rawFreq);
    radius=modalRadius(k,g,ratio);
    // Hammer: fixed impulse -> displacement amplitude ~ 1/omega.
    // Pluck: triangular initial deflection -> coefficients ~ sin(n*pi*p)/n^2.
    // Preserve V2.8 strike and pluck scaling, including advanced excitation.
    spatialGain=strikeGain(modeID(k,g))*generationEnabled(g);
    strikeWeight=select2(int(isString),1.0,1.0/max(1.0,stringRatio(k)));
    directGain=spatialGain*hardGain(modeFreq)*strikeWeight*(1.0-stringMix);
    pluckGain=spatialGain*stringMix/(float(k)*float(k));
    secondaryGain=generationEnabled(g)*couplingScale(radius);
    level=spectralLevel(k,g,ratio)*nyquistGain(rawFreq);
};

// 37 Stereo pickup: each material mode is calculated once
pickupPattern(k) = 2.0*float((37*int(k-1)+48)%97)/96.0-1.0;
panPosition(k) = stereoSpread*pickupPattern(k);
pickupLeft(k) = sqrt(1.0-panPosition(k));
pickupRight(k) = sqrt(1.0+panPosition(k));
modeUnit(k,g) = modal(k,g) <: (_,*(pickupLeft(modeID(k,g))),*(pickupRight(modeID(k,g))));

// 38-39 Original three modal banks
lowIndex(i)=(1,2,3,4,13,14,15,16,19,20):ba.selectn(10,int(i));
midIndex(i)=(5,6,7,8,17,18,21,22,23):ba.selectn(9,int(i));
highIndex(i)=(9,10,11,12,24):ba.selectn(5,int(i));
lowBank=(si.bus(2)<:par(i,MAX_BANKS*10,modeUnit(lowIndex(i%10),int(i/10)))):>si.bus(3);
midBank=(si.bus(2)<:par(i,MAX_BANKS*9,modeUnit(midIndex(i%9),int(i/9)))):>si.bus(3);
highBank=(si.bus(2)<:par(i,MAX_BANKS*5,modeUnit(highIndex(i%5),int(i/5)))):>si.bus(3);

// 40-42 Nonlinear energy cascade and material routing
energyInstant(x) = bounded*bounded with { bounded=cleanScalar(min(1.0,0.5*abs(x))); };
smoothEnergy(ms) = *(1.0-p):((+:cleanScalar)~*(p)) with { p=coefficient(ms); };
bloomExcitation=energyInstant:smoothEnergy(bloomTime):*(1.8*nonlinearity*bloomAmount*no.noises(3,1));
// V2.9.1: Snare wire surrogate. Low/mid body energy drives noise into
// existing high modes. No extra modal filters and no collision feedback.
// This fixed snare component works even when Nonlinearity=0.
// The original Crash branch is unchanged for all other bodies.
crashDrive=(energyInstant,energyInstant):(*(0.25),*(0.75)):+;
legacyCrash=smoothEnergy(0.65*bloomTime):*(3.0*nonlinearity*bloomAmount*crash*no.noises(3,2));
snareDrive=smoothEnergy(12.0):sqrt:*(0.30*(material==31)*no.noises(3,2));
crashExcitation=crashDrive<:(legacyCrash,snareDrive):+;
stageLow=_<:(_,((_,0.0):lowBank));
stageMid=si.bus(4)<:(si.bus(4),((_,bloomExcitation,!,!):midBank));
stageHigh=si.bus(7)<:((!,!,_,_,!,_,_),((_,_,!,!,_,!,!):(_,crashExcitation):highBank:(!,_,_)));
body=(stageLow:stageMid:stageHigh):>si.bus(2);

// 43-49 Shared direct/sympathetic tonal core (V2.9)
coreCount=select2(int(tuningMode),1,chordCount);
coreEnabled(k)=k<=coreCount;
coreSemi(k)=select2(int(tuningMode),0.0,voicedSemi(k));
coreRatio(k)=pow(2.0,coreSemi(k)/12.0);
coreFrequency(k)=f0*coreRatio(k);
coreLife(k)=max(3.0,350.0*coreDecay*trackFactor(coreFrequency(k)));
coreSpectralTilt(k)=min(4.0,max(0.25,pow(max(0.125,coreRatio(k)),2.0*(coreBrightness-0.5))));
coreNormalizer=sqrt(max(1.0,float(coreCount)));
coreLevel(k)=1.5*coreEnabled(k)*coreSpectralTilt(k)*nyquistGain(coreFrequency(k))/coreNormalizer;
corePan(k)=0.35*stereoSpread*(coreCount>1)*max(-1.0,min(1.0,2.0*(k-1)/max(1.0,coreCount-1.0)-1.0));
coreLeft(k)=sqrt(1.0-corePan(k));
coreRight(k)=sqrt(1.0+corePan(k));
// The mechanical drive is approximated by a mono pickup of the primary body.
// A resonator with pole radius r has an approximate on-resonance gain
// of 1/(2*(1-r)); normalize its sustained coupling drive by 2*(1-r).
// This also prevents a longer Core Decay from arbitrarily increasing
// steady-state resonant gain. Direct legacy impulse scaling is unchanged.
// No Hardness filter is applied to the already resonant sympathetic drive.
coreUnit(k) = (
    (*(coreEnabled(k)*hardGain(safeFreq)*coreDirectWeight),
     *(coreEnabled(k)*coreSympatheticWeight*sympatheticGain*couplingNorm)) : +
    : linearModeFilter(safeFreq,coreLife(k)) : *(coreLevel(k))
) <: (*(coreLeft(k)),*(coreRight(k))) with {
    safeFreq = safeFrequency(coreFrequency(k));
    couplingNorm = 2.0*(1.0-coefficient(coreLife(k)));
};
// Two inputs: direct force, primary body mono pickup. Six resonators total.
coreBank=(si.bus(2)<:par(i,6,coreUnit(i+1))):>si.bus(2):(*(effectiveCore),*(effectiveCore));
// 49b Acoustic Cavity (V2.5)
// Parallel effective air modes, NOT a coupled membrane-fluid solver.
// All profiles are designed by ear/physical analogy, not measured data.
// First mode: Helmholtz-inspired scaling for vented cavities;
// other modes: phenomenological air-column/cavity resonances.
// Same relative-volume scaling for all three is a sound-design simplification.
// The existing Frequency/Size ratio f0 sets the nominal pitch reference.
// Chord tuning, harmonicity and tonal core do not enter this bank.
// No changes to the existing body profiles (including their low modes).
// Strongest air profiles: Udu, Djembe, Taiko, African Log Drum, Oil Barrel.
// Profile order: identical to material menu (indices 0..36).
// Air tubes use the main modal bank; cavity gains are zero to avoid duplicate modes.
// Zero gains for generic solid bodies; weak gains for open bowls and bell.

cavityRatio1 = pickBody(
    0.65,0.75,0.7,0.65,0.65,0.72,0.58,0.8,0.7,0.7,0.83,0.7,
    0.68,0.63,0.76,0.88,0.9,0.82,0.65,0.73,0.7,0.61,
    0.82,1,0.85,0.88,1,1,0.8,0.68,
    0.64,0.78,0.8,1,1,0.83,0.7
);
cavityRatio2 = pickBody(
    2.1,2.5,2.3,2.4,2.1,2.05,1.92,1.6,2.3,2.3,2.1,2.3,
    1.85,1.95,1.68,2.45,2.35,2.1,1.755,2.19,2.08,1.83,
    2.05,2.18,2.24,2.45,3,3,2.1,2.15,
    1.78,1.88,2.1,2,3,2.03,2.3
);
cavityRatio3 = pickBody(
    3.8,4.2,4.0,4.1,3.8,3.55,3.18,2.4,4.0,4.0,3.7,4.0,
    3.12,3.35,2.65,3.9,4.0,3.6,2.665,3.65,3.4,3.05,
    3.7,3.95,3.88,4.1,5,5,3.7,3.7,
    3.12,3.42,3.8,3,5,3.21,4
);

cavityGain1 = pickBody(
    0.0,0.0,0.0,0.0,0.0,0.32,0.67,0.3,0.0,0.0,0.08,0.0,
    0.82,1.0,0.95,0.06,0.04,0.15,1.3,0.55,0.35,0.35,
    0.1,0.22,0.15,0.32,0.58,0.65,0.08,0,
    0.38,0.65,0,0,0,0.38,0
);
cavityGain2 = pickBody(
    0.0,0.0,0.0,0.0,0.0,0.09,0.22,0.12,0.0,0.0,0.03,0.0,
    0.23,0.19,0.26,0.02,0.015,0.05,0.31,0.16,0.1,0.11,
    0.04,0.08,0.07,0.1,0.025,0.04,0.025,0,
    0.16,0.23,0,0,0,0.12,0
);
cavityGain3 = pickBody(
    0.0,0.0,0.0,0.0,0.0,0.04,0.1,0.05,0.0,0.0,0.01,0.0,
    0.09,0.07,0.11,0.01,0.005,0.02,0.15,0.07,0.04,0.05,
    0.015,0.025,0.035,0.04,0.01,0.015,0.01,0,
    0.07,0.12,0,0,0,0.05,0
);

cavityTau1 = pickBody(
    120.0,120.0,120.0,120.0,120.0,95.0,200.0,150.0,120.0,120.0,110.0,120.0,
    145.0,125.0,270.0,130.0,110.0,75.0,220.0,90.0,110.0,170.0,
    155,190,130,135,300,175,125,120,
    230,95,120,120,120,110,120
);
cavityTau2 = pickBody(
    55.0,55.0,55.0,55.0,55.0,45.0,95.0,80.0,55.0,55.0,60.0,55.0,
    65.0,55.0,120.0,60.0,50.0,35.0,80.0,40.0,45.0,80.0,
    75,85,65,65,85,60,55,55,
    110,48,55,55,55,55,55
);
cavityTau3 = pickBody(
    30.0,30.0,30.0,30.0,30.0,24.0,50.0,40.0,30.0,30.0,30.0,30.0,
    35.0,28.0,65.0,35.0,25.0,18.0,40.0,22.0,25.0,40.0,
    35,40,30,30,40,30,30,30,
    55,25,30,30,30,28,30
);

cavityEdgeSensitivity = pickBody(
    0.0,0.0,0.0,0.0,0.0,0.7,0.25,0.15,0.0,0.0,0.1,0.0,
    0.35,0.9,0.7,0.1,0.1,0.8,0.65,0.25,0.65,0.2,
    0.15,0.2,0.15,0.12,0,0,0.1,0,
    0.22,0.75,0,0,0,0.25,0
);

// At fixed opening area and effective neck length, f_H scales as 1/sqrt(V).
cavityScale = f0/sqrt(cavitySize);
cavityFrequency(ratio) = cavityScale*ratio;

// A strong edge strike excites the air bass less efficiently on membrane
// instruments. With Strike Amount = 0, this weighting is disabled.
cavityStrikeAt(p) = 1.0-strikeAmount*cavityEdgeSensitivity*p*p;
cavityStrike = positionBlend(cavityStrikeAt(positionLow),cavityStrikeAt(pos),cavityStrikeAt(positionHigh));

// Mute modes at or below 20 Hz and fade in from 20 to 25 Hz.
// Avoid audible tones piled up at the existing 20-Hz safety clamp.
// Also reuse the existing upper-frequency fade.
cavityBandGain(f) = max(0.0,min(1.0,(f-20.0)/5.0))*nyquistGain(f);

// Decay values are amplitude time constants, not T60.
cavityLife(tau) = max(3.0,tau*cavityDecay);

// One input -> one linear resonator -> two stereo pickup signals.
// The lowest air mode is centered; upper modes have slight stereo spread.
// Reuse existing linearModeFilter, hardGain and anti-denormal protection.
// Profile gain is applied after the resonator; cavityAmount is applied
// once after summing all three, allowing live A/B comparisons.
cavityUnit(ratio,level,tau,pan) =
    (*(cavityStrike*hardGain(safeFreq))
     : linearModeFilter(safeFreq,cavityLife(tau))
     : *(level*cavityBandGain(rawFreq)))
    <: (*(sqrt(1.0-pan*stereoSpread)),*(sqrt(1.0+pan*stereoSpread)))
with {
    rawFreq = cavityFrequency(ratio);
    safeFreq = safeFrequency(rawFreq);
};

cavityBank = (_ <: (
    cavityUnit(cavityRatio1,cavityGain1,cavityTau1,0.0),
    cavityUnit(cavityRatio2,cavityGain2,cavityTau2,-0.20),
    cavityUnit(cavityRatio3,cavityGain3,cavityTau3,0.20)
)) :> si.bus(2) : (*(cavityAmount),*(cavityAmount));

// Calculate the material body and cavity once. Send a pre-master mono
// pickup of the material body to the shared tonal core; no core or cavity
// feedback. Keep the original body/core/cavity stereo summation order.
routeCore(ex,bl,br,cl,cr) = (bl,br,((ex,0.5*(bl+br)):coreBank),cl,cr):>si.bus(2);
combinedBody=(_<:(_,body,cavityBank)):routeCore;

// 50-54 Headroom, optional saturation, linked limiter, safety clip
masterGain=0.48*volume*pow(10.0,-headroom/20.0);
saturate(x)=x/(1.0+saturation*abs(x));
targetReduction(pk)=1.0-min(1.0,limiterThreshold/max(1.0e-12,pk));
reductionStep(old,pk)=max(targetReduction(pk),cleanScalar(old*coefficient(limiterRelease)));
limiterReduction=reductionStep~_;
safetyClip(x)=select2(int(x>=0),-magnitude,magnitude) with {
    gap=softCeiling-softThreshold;
    ax=abs(x); excess=max(0.0,ax-softThreshold);
    magnitude=min(ax,softThreshold)+gap*excess/(gap+excess);
};
peakStep(old,pk)=max(pk,cleanScalar(old*coefficient(400.0)));
peakFollower=peakStep~_;
toDB(x)=20.0*log10(max(1.0e-6,x));

// 55 Stereo protection and meters
protectStereo(sigL,sigR)=attach(attach(attach(attach(attach(attach(outL,inputMeter),outputMeter),reductionMeter),harmonicityMeter),inversionMeter),coreMeter),outR with {
    inputPeak=max(abs(sigL),abs(sigR));
    reduction=inputPeak:limiterReduction;
    gain=1.0-limiterOn*reduction;
    outL=safetyClip(sigL*gain); outR=safetyClip(sigR*gain);
    outputPeak=max(abs(outL),abs(outR));
    inputMeter=inputPeak:peakFollower:toDB:hbargraph("10 Meters/Input Peak[dB]",-60,24);
    outputMeter=outputPeak:peakFollower:toDB:hbargraph("10 Meters/Output Peak[dB]",-60,0);
    reductionMeter=-toDB(gain):hbargraph("10 Meters/Gain Reduction[dB]",0,60);
    harmonicityMeter=harmonicity:hbargraph("10 Meters/Actual Harmonicity",0,1);
    inversionMeter=float(invIndex)*tuningMode:hbargraph("10 Meters/Effective Inversion",0,5);
    coreMeter=effectiveCore:hbargraph("10 Meters/Effective Tonal Core",0,1);
};

// V2.9.1 physical references (not sources of fitted profile coefficients):
// Waterphone: https://blog.oup.com/2017/08/10-facts-waterphone/
// Snare interactions: https://doi.org/10.1121/1.3651240
// Musical saw: https://doi.org/10.1073/pnas.2117241119
// Air columns: https://www.phys.unsw.edu.au/jw/flutes.v.clarinets.html
// Angklung: https://ich.unesco.org/en/RL/angklung-00393
// Angklung acoustics: https://doi.org/10.15376/biores.17.1.1670-1679
// 56 Final signal flow: 0 inputs, 2 outputs
process=excitation:combinedBody:(*(masterGain),*(masterGain)):(saturate,saturate):protectStereo;
