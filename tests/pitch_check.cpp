#include <algorithm>
#include <array>
#include <cmath>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
#include <faust/dsp/dsp.h>
#include <faust/gui/MapUI.h>
#include <faust/gui/meta.h>
#include "ModalBody.hpp"

static void set(MapUI& ui, const std::string& name, float value) {
    auto* zone = ui.getParamZone(name);
    if (!zone) throw std::runtime_error("Missing control: " + name);
    *zone = value;
}
static void copy(MapUI& from, MapUI& to) {
    for (auto& entry : from.getLabelMap())
        if (auto* zone = to.getParamZone(entry.first)) *zone = *entry.second;
}

// Measure an actual rendered sinusoidal resonator using its second-order
// recurrence. This avoids FFT bin quantization and includes oscillator errors.
static double measuredFrequency(const float* signal, int count, int rate) {
    double xx=0, xy=0, yy=0, zx=0, zy=0;
    for (int i=3; i<count; ++i) {
        double x=signal[i-1], y=signal[i-2], z=signal[i];
        xx+=x*x; xy+=x*y; yy+=y*y; zx+=z*x; zy+=z*y;
    }
    double determinant=xx*yy-xy*xy;
    if (!(determinant>0)) throw std::runtime_error("Unmeasurable resonator");
    double a=(zx*yy-zy*xy)/determinant;
    double b=(zy*xx-zx*xy)/determinant;
    if (!(b<0)) throw std::runtime_error("Invalid resonator recurrence");
    return std::acos(std::clamp(a/(2*std::sqrt(-b)),-1.0,1.0))*rate/(2*std::acos(-1.0));
}

static void checkSympathetic() {
    auto require = [](bool ok, const char* message) {
        if (!ok) throw std::runtime_error(message);
    };
    int cases = 0;
    for (int rate : {44100, 48000, 96000}) {
        CoreUnitDSP anchor;
        MapUI anchorUI;
        anchor.buildUserInterface(&anchorUI);
        anchor.init(rate);
        require(anchor.getNumInputs() == 2, "Core needs direct force and body pickup inputs");
        std::array<float,256> silent{}, drive{}, left{}, right{};
        for (int i=0; i<256; ++i) drive[i]=std::sin(2*std::acos(-1.0)*110*i/rate);
        auto coreEnergy = [&](float mix, float gain, bool pickup) {
            anchor.instanceClear();
            set(anchorUI,"02b Tuning/Harmonicity",0);
            set(anchorUI,"02f Sympathetic Resonance/Sympathetic Mix",mix);
            set(anchorUI,"02f Sympathetic Resonance/Coupling Gain",gain);
            float* inputs[] = {pickup ? silent.data() : drive.data(),
                               pickup ? drive.data() : silent.data()};
            float* outputs[] = {left.data(),right.data()};
            anchor.compute(256,inputs,outputs);
            double energy=0;
            for (float x:left) energy+=double(x)*x;
            require(std::isfinite(energy), "Non-finite sympathetic core");
            return energy;
        };
        require(coreEnergy(1,1,true)>1e-10, "Body pickup fails to excite core at H=0");
        require(coreEnergy(1,1,false)==0, "Direct force leaks into fully sympathetic core");
        require(coreEnergy(1,0,true)==0, "Coupling Gain 0 does not mute pickup input");
        require(coreEnergy(0,1,true)==0, "Body pickup leaks into legacy core");

        ModalBodyDSP instrument;
        MapUI ui;
        instrument.buildUserInterface(&ui);
        instrument.init(rate);
        auto render = [&](int frames, bool hit) {
            std::vector<float> recording;
            while (frames>0) {
                int n=hit ? 1 : std::min(frames,256);
                set(ui,"01 Trigger/HIT",hit ? 1 : 0);
                float* outputs[]={left.data(),right.data()};
                instrument.compute(n,nullptr,outputs);
                for (int i=0; i<n; ++i) {
                    require(std::isfinite(left[i]) && std::isfinite(right[i]),
                            "Non-finite sympathetic instrument output");
                    require(std::max(std::abs(left[i]),std::abs(right[i]))<=0.98001f,
                            "Sympathetic output exceeds protection ceiling");
                    recording.push_back(left[i]); recording.push_back(right[i]);
                }
                frames-=n; hit=false;
            }
            return recording;
        };
        auto strike = [&](int material, float mix, float gain, float core,
                          float position=0.35f, float cavity=0) {
            instrument.instanceResetUserInterface();
            instrument.instanceClear();
            set(ui,"02 Body/Modes",24*modalBodyBanks);
            set(ui,"02b Tuning/Harmonicity",0);
            set(ui,"03 Material/Material",material);
            set(ui,"02e Tonal Core/Tonal Core",core);
            set(ui,"02f Sympathetic Resonance/Sympathetic Mix",mix);
            set(ui,"02f Sympathetic Resonance/Coupling Gain",gain);
            set(ui,"04 Excitation/Strike Amount",1);
            set(ui,"04 Excitation/Strike Position",position);
            set(ui,"03b Acoustic Cavity/Cavity Amount",cavity);
            return render(rate/10,true);
        };
        for (int material=0; material<37; ++material) {
            auto dry=strike(material,1,1,0);
            auto wet=strike(material,1,1,1);
            double difference=0;
            for (size_t i=0; i<dry.size(); ++i) difference+=std::abs(dry[i]-wet[i]);
            require(difference>1e-7, "Sympathetic core missing from host output at H=0");
            require(dry==strike(material,1,0,1), "Zero coupling differs from muted core");
            ++cases;
        }
        auto legacy=strike(2,0,0,1);
        require(legacy==strike(2,0,4,1), "Coupling Gain changes legacy output");
        // A fixed string endpoint silences the material pickup, while the
        // independent cavity still receives direct excitation. It must not
        // enter the sympathetic core's input.
        auto endpoint=strike(22,1,4,1,0,0);
        require(std::all_of(endpoint.begin(),endpoint.end(),[](float x){return x==0;}),
                "Sympathetic core sounds without a material pickup signal");
        auto cavityOnly=strike(22,1,4,0,0,1);
        require(std::any_of(cavityOnly.begin(),cavityOnly.end(),[](float x){return x!=0;}),
                "Cavity isolation test has no cavity signal");
        require(cavityOnly==strike(22,1,4,1,0,1), "Cavity leaks into sympathetic pickup");
        // Maximum coupling and decay with sustained nonlinear body excitation.
        instrument.instanceResetUserInterface(); instrument.instanceClear();
        set(ui,"02f Sympathetic Resonance/Sympathetic Mix",1);
        set(ui,"02f Sympathetic Resonance/Coupling Gain",4);
        set(ui,"02e Tonal Core/Core Decay",8);
        set(ui,"02e Tonal Core/Tonal Core",1);
        set(ui,"01 Trigger/Auto Trigger",1);
        set(ui,"01 Trigger/Frequency",25);
        set(ui,"05 Nonlinear/Nonlinearity",1);
        set(ui,"05 Nonlinear/Bloom Amount",1);
        set(ui,"05 Nonlinear/Crash",1);
        render(rate,false);
    }
    std::cout<<"PASS: "<<cases<<" sympathetic material/sample-rate comparisons; "
             <<"H=0 coupling, separate core inputs, zero-gain bypass, silent-body and cavity isolation, maximum-coupling stress.\n";
}

int main() try {
    ModalBodyDSP instrument;
    CoreUnitDSP anchor;
    MapUI controls, anchorUI;
    instrument.buildUserInterface(&controls);
    anchor.buildUserInterface(&anchorUI);
    if (controls.getParamZone("02b Tuning/Pitch Lock"))
        throw std::runtime_error("Obsolete pitch compensation still exposed");
    for (const auto& entry : controls.getLabelMap())
        if (entry.first.find("Pitch Glide") != std::string::npos
            || entry.first.find("Harmonicity Envelope") != std::string::npos)
            throw std::runtime_error("Removed modulation control still exposed: " + entry.first);
    std::array<float,256> strike{}, silentPickup{}, left{}, right{}, referenceLeft{}, referenceRight{};
    strike[0]=1;
    float* inputs[]={strike.data(),silentPickup.data()};
    float* outputs[]={left.data(),right.data()};
    int cases=0, measured=0;
    double worst=0;
    for (int rate : {44100,48000,96000}) {
        instrument.init(rate); anchor.init(rate);
        set(controls,"02 Body/Frequency",220);
        set(controls,"02 Body/Size",1);
        for (int chord=-1; chord<36; ++chord) {
            set(controls,"02b Tuning/Tuning Mode",chord>=0);
            set(controls,"02b Tuning/Chord Type",std::max(0,chord));
            set(controls,"02c Spectral Voicing/Voicing",std::max(0,chord)%4);
            set(controls,"02c Spectral Voicing/Inversion",std::max(0,chord)%6);
            set(controls,"02c Spectral Voicing/Chord Spread",std::max(0,chord)%4);
            for (int k=1; k<=6; ++k) {
                double referenceFrequency=0;
                for (int step=0; step<5; ++step) {
                    set(controls,"02b Tuning/Harmonicity",step*0.25f);
                    copy(controls,anchorUI);
                    set(anchorUI,"Internal/Mode",k);
                    anchor.instanceClear();
                    anchor.compute(256,inputs,outputs);
                    if (step==0) {
                        referenceLeft=left; referenceRight=right;
                        double energy=0;
                        for (float sample:left) energy+=double(sample)*sample;
                        if (energy>1e-12) {
                            referenceFrequency=measuredFrequency(left.data(),256,rate);
                            if (chord<0 && std::abs(referenceFrequency-220)>0.02)
                                throw std::runtime_error("Incorrect harmonic core frequency");
                        }
                    } else {
                        if (left!=referenceLeft || right!=referenceRight)
                            throw std::runtime_error("Tonal core changes with harmonicity");
                        if (referenceFrequency>0) {
                            double frequency=measuredFrequency(left.data(),256,rate);
                            worst=std::max(worst,std::abs(1200*std::log2(frequency/referenceFrequency)));
                            ++measured;
                        }
                    }
                    ++cases;
                }
            }
        }
        CoreGainDSP gain;
        MapUI gainUI;
        gain.buildUserInterface(&gainUI);
        gain.init(rate);
        std::array<float,256> unity{};
        unity.fill(1);
        float* gainInput[]={unity.data(),unity.data()};
        for (float h : {0.0f,0.25f,0.5f,0.75f,1.0f}) {
            set(gainUI,"02b Tuning/Harmonicity",h);
            set(gainUI,"02e Tonal Core/Tonal Core",0.65f);
            gain.compute(256,gainInput,outputs);
            for (int i=0;i<256;++i)
                if (std::abs(left[i]-0.65f*h)>1e-6f || left[i]!=right[i])
                    throw std::runtime_error("Incorrect harmonicity-linked core gain");
        }
        set(gainUI,"02e Tonal Core/Tonal Core",0);
        gain.compute(256,gainInput,outputs);
        for (int i=0;i<256;++i)
            if (left[i]!=0 || right[i]!=0) throw std::runtime_error("Tonal Core 0 does not mute bank");
        set(gainUI,"02e Tonal Core/Tonal Core",1);
        // Static harmonicity changes apply at the next block boundary,
        // including downward steps, with no autonomous envelope evolution.
        for (float h : {1.0f,0.2f,0.8f,0.0f}) {
            set(gainUI,"02b Tuning/Harmonicity",h);
            gain.compute(256,gainInput,outputs);
            for (int i=0;i<256;++i)
                if (std::abs(left[i]-h)>1e-6f || left[i]!=right[i])
                    throw std::runtime_error("Core gain does not track static harmonicity");
        }
    }
    // Check the host routing as well as the isolated Faust modules. At H=0
    // the complete output must be identical with core amount 0 and 0.65.
    ModalBodyDSP muted;
    MapUI mutedUI;
    muted.buildUserInterface(&mutedUI);
    instrument.init(48000); muted.init(48000);
    set(mutedUI,"02e Tonal Core/Tonal Core",0);
    set(controls,"02b Tuning/Harmonicity",0);
    set(mutedUI,"02b Tuning/Harmonicity",0);
    set(controls,"01 Trigger/HIT",1); set(mutedUI,"01 Trigger/HIT",1);
    float* referenceOutput[]={referenceLeft.data(),referenceRight.data()};
    for (int block=0;block<10;++block) {
        instrument.compute(256,nullptr,outputs);
        muted.compute(256,nullptr,referenceOutput);
        if (left!=referenceLeft || right!=referenceRight)
            throw std::runtime_error("Host mixes audible core at zero harmonicity");
        set(controls,"01 Trigger/HIT",0); set(mutedUI,"01 Trigger/HIT",0);
    }
    // Switching H to 1 without another strike must reveal the still-ringing
    // core; zero harmonicity only mutes its output, not its internal state.
    set(controls,"02b Tuning/Harmonicity",1);
    set(mutedUI,"02b Tuning/Harmonicity",1);
    instrument.compute(256,nullptr,outputs);
    muted.compute(256,nullptr,referenceOutput);
    double difference=0;
    for (int i=0;i<256;++i) difference+=std::abs(left[i]-referenceLeft[i]);
    if (difference<1e-6) throw std::runtime_error("Host core state lost during silent harmonicity");

    checkSympathetic();
    std::cout<<"PASS: "<<cases<<" tonal-core renders, "<<measured
             <<" frequency comparisons; worst drift "<<worst<<" cents; "
             <<"bit-identical internal anchors; static linked gain, host mute and preserved ringing state.\n";
    return 0;
} catch (const std::exception& error) {
    std::cerr<<"FAIL: "<<error.what()<<'\n'; return 1;
}
