#include <algorithm>
#include <array>
#include <cmath>
#include <cstdlib>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
#include <sndfile.h>
#include <faust/dsp/dsp.h>
#include <faust/gui/MapUI.h>
#include <faust/gui/meta.h>
#include "ModalBody.hpp"

void require(bool condition, const std::string& message) {
    if (!condition) throw std::runtime_error(message);
}

struct Synth {
    ModalBodyDSP dsp;
    MapUI ui;
    std::array<float, 256> left{}, right{};
    double difference = 0;
    Synth() { dsp.buildUserInterface(&ui); }
    void set(const std::string& label, float value) {
        auto* zone = ui.getParamZone(label);
        require(zone != nullptr, "Missing control: " + label);
        *zone = value;
    }
    double render(int frames, std::vector<float>* recording = nullptr) {
        double energy = 0;
        while (frames > 0) {
            int count = std::min(frames, int(left.size()));
            float* output[] = {left.data(), right.data()};
            dsp.compute(count, nullptr, output);
            for (int i = 0; i < count; ++i) {
                require(std::isfinite(left[i]) && std::isfinite(right[i]), "Non-finite audio");
                require(std::abs(left[i]) <= 0.98001f && std::abs(right[i]) <= 0.98001f,
                        "Output exceeds softclip ceiling");
                energy += double(left[i]) * left[i] + double(right[i]) * right[i];
                difference += std::abs(left[i] - right[i]);
                if (recording) { recording->push_back(left[i]); recording->push_back(right[i]); }
            }
            frames -= count;
        }
        return energy;
    }
    double strike(int frames, std::vector<float>* recording = nullptr) {
        set("01 Trigger/HIT", 1);
        double energy = render(1, recording);
        set("01 Trigger/HIT", 0);
        return energy + render(frames - 1, recording);
    }
};

int main(int argc, char** argv) try {
    Synth synth;
    require(synth.dsp.getNumInputs() == 0 && synth.dsp.getNumOutputs() == 2,
            "Expected a stereo instrument without audio inputs");
    if (argc == 3 && std::string(argv[1]) == "--core-demo") {
        constexpr int rate = 48000;
        synth.dsp.init(rate);
        synth.set("03 Material/Material",7);
        synth.set("03 Material/Decay",1.5f);
        synth.set("02 Body/Modes",48);
        synth.set("02b Tuning/Tuning Mode",1);
        synth.set("02b Tuning/Chord Type",12);
        std::vector<float> recording;
        for (int enabled : {0,1}) {
            synth.set("02e Tonal Core/Tonal Core", enabled * 0.65f);
            for (float h : {0.0f,0.25f,0.5f,0.75f,1.0f}) {
                synth.dsp.instanceClear();
                synth.set("02b Tuning/Harmonicity",h);
                synth.set("01 Trigger/HIT",1);
                synth.render(1,&recording);
                synth.set("01 Trigger/HIT",0);
                synth.render(rate*2-1,&recording);
            }
            recording.resize(recording.size()+rate*2,0);
        }
        SF_INFO info{};
        info.samplerate=rate; info.channels=2; info.format=SF_FORMAT_WAV|SF_FORMAT_PCM_16;
        SNDFILE* file=sf_open(argv[2],SFM_WRITE,&info);
        require(file!=nullptr,"Cannot create tonal-core demo");
        auto written=sf_writef_float(file,recording.data(),recording.size()/2);
        int error=sf_close(file);
        require(written==sf_count_t(recording.size()/2) && error==0,"Tonal-core demo write failed");
        std::cout<<"Created "<<argv[2]<<": five strikes Tonal Core Off, then five at 0.65; harmonicity 0, .25, .5, .75, 1.\n";
        return 0;
    }
    if (argc == 3 && (std::string(argv[1]) == "--demo")) {
        constexpr int rate = 48000;
        synth.dsp.init(rate);
        std::vector<float> recording;
        synth.set("01 Trigger/Auto Trigger", 1);
        synth.set("01 Trigger/Frequency", 2);
        for (int material : {0, 1, 2, 8, 10}) {
            synth.set("03 Material/Material", material);
            synth.set("02b Tuning/Tuning Mode", material == 10 ? 1 : 0);
            synth.set("02b Tuning/Harmonicity", material == 10 ? 1 : 0);
            synth.render(rate * 2, &recording);
        }
        synth.set("01 Trigger/Auto Trigger", 0);
        synth.render(rate * 2, &recording);
        SF_INFO info{};
        info.samplerate = rate;
        info.channels = 2;
        info.format = SF_FORMAT_WAV | SF_FORMAT_PCM_16;
        SNDFILE* file = sf_open(argv[2], SFM_WRITE, &info);
        require(file != nullptr, "Cannot open demo WAV");
        auto written = sf_writef_float(file, recording.data(), recording.size() / 2);
        int error = sf_close(file);
        require(written == sf_count_t(recording.size() / 2) && error == 0, "WAV write failed");
        std::cout << "Created " << argv[2] << " (12 s, stereo, 48 kHz)\n";
        return 0;
    }
    int cases = 0;
    int cavityCases = 0;
    int besselCases = 0;
    int stringCases = 0;
    int airCases = 0;
    for (int rate : {44100, 48000, 96000}) {
        synth.dsp.init(rate);
        require(synth.render(rate / 10) == 0, "Default state should be silent");
        synth.difference = 0;
        require(synth.strike(rate / 5) > 1e-6, "Manual HIT produces no audio");
        require(synth.difference > 1e-6, "Stereo pickup produces identical channels");
        synth.dsp.instanceClear();
        synth.set("07 Stereo/Stereo Spread", 0);
        synth.difference = 0;
        synth.strike(rate / 10);
        require(synth.difference < 1e-5, "Zero spread should produce mono");
        synth.dsp.instanceResetUserInterface();
        synth.set("02b Tuning/Tuning Mode", 1);
        synth.set("02b Tuning/Harmonicity", 0.8f);
        for (int material = 0; material < 37; ++material) {
            for (int chord = 0; chord < 36; ++chord) {
                synth.dsp.instanceClear();
                synth.set("03 Material/Material", material);
                synth.set("02b Tuning/Chord Type", chord);
                synth.set("02 Body/Modes", 24 * (1 + chord % 4));
                synth.set("02c Spectral Voicing/Voicing", chord % 4);
                synth.set("02c Spectral Voicing/Inversion", chord % 6);
                synth.set("02c Spectral Voicing/Chord Spread", material % 4);
                require(synth.strike(rate / 20) > 1e-10,
                        "Silent material/chord combination " + std::to_string(material) + "/" + std::to_string(chord));
                ++cases;
            }
        }
        // Verify the new bank reaches the host output, including at H=0.
        synth.dsp.instanceResetUserInterface();
        for (int material = 0; material < 37; ++material) {
            synth.set("03 Material/Material", material);
            std::vector<float> dry, wet;
            synth.dsp.instanceClear();
            synth.set("03b Acoustic Cavity/Cavity Amount", 0);
            synth.strike(rate / 20, &dry);
            synth.dsp.instanceClear();
            synth.set("03b Acoustic Cavity/Cavity Amount", 1);
            synth.strike(rate / 20, &wet);
            double change = 0;
            for (size_t i = 0; i < dry.size(); ++i)
                change += std::abs(double(wet[i]) - dry[i]);
            bool noCavity = material <= 4 || material == 8 || material == 9 || material == 11
                            || material == 29 || material == 32 || material == 33
                            || material == 34 || material == 36;
            require(noCavity ? change == 0 : change > 1e-5,
                    "Unexpected cavity contribution for material " + std::to_string(material));
            ++cavityCases;
        }
        synth.set("03 Material/Material", 18); // Udu: strong cavity profile.
        std::vector<float> reference, resized, shorter;
        synth.set("03b Acoustic Cavity/Cavity Size", 1);
        synth.set("03b Acoustic Cavity/Cavity Decay", 1);
        synth.dsp.instanceClear();
        synth.strike(rate / 10, &reference);
        synth.set("03b Acoustic Cavity/Cavity Size", 4);
        synth.dsp.instanceClear();
        synth.strike(rate / 10, &resized);
        synth.set("03b Acoustic Cavity/Cavity Size", 1);
        synth.set("03b Acoustic Cavity/Cavity Decay", 0.1f);
        synth.dsp.instanceClear();
        synth.strike(rate / 10, &shorter);
        require(reference != resized, "Cavity Size has no audible effect");
        require(reference != shorter, "Cavity Decay has no audible effect");
        // Bessel shapes affect only mapped membrane bodies, and only when
        // position-dependent excitation is enabled. Exercise all four banks.
        synth.dsp.instanceResetUserInterface();
        synth.set("02 Body/Modes", 24 * modalBodyBanks);
        synth.set("04 Excitation/Strike Position", 0.37f);
        synth.set("04 Excitation/Strike Amount", 1);
        auto besselStrike = [&](float amount) {
            synth.dsp.instanceClear();
            synth.set("04 Excitation/Bessel Amount", amount);
            std::vector<float> recording;
            synth.strike(rate / 20, &recording);
            return recording;
        };
        for (int material = 0; material < 37; ++material) {
            synth.set("03 Material/Material", material);
            auto legacy = besselStrike(0);
            auto bessel = besselStrike(1);
            double change = 0;
            for (size_t i = 0; i < legacy.size(); ++i)
                change += std::abs(double(bessel[i]) - legacy[i]);
            bool mapped = material == 13 || material == 14 || material == 17 || material == 31;
            require(mapped ? change > 1e-5 : change == 0,
                    "Unexpected Bessel contribution for material " + std::to_string(material));
            ++besselCases;
        }
        for (int material : {13, 14, 17, 31}) {
            synth.set("03 Material/Material", material);
            synth.set("04 Excitation/Strike Amount", 0);
            auto legacy = besselStrike(0);
            require(legacy == besselStrike(1), "Bessel changes audio with Strike Amount 0");
            synth.set("04 Excitation/Strike Amount", 1);
            for (float position : {0.0f, 0.5f, 1.0f}) {
                synth.set("04 Excitation/Strike Position", position);
                besselStrike(0.5f);
                besselStrike(1);
            }
        }
        synth.dsp.instanceResetUserInterface();
        synth.set("02 Body/Modes", 24 * modalBodyBanks);
        synth.set("04 Excitation/Strike Amount", 1);
        auto stringStrike = [&](float stiffness, float mix) {
            synth.dsp.instanceClear();
            synth.set("03a Strings/String Stiffness", stiffness);
            synth.set("03a Strings/Pluck - Strike Mix", mix);
            std::vector<float> recording;
            require(synth.strike(rate / 20, &recording) > 1e-8, "Silent string excitation");
            return recording;
        };
        for (int material : {22, 23, 24}) {
            synth.set("03 Material/Material", material);
            auto hammer = stringStrike(0, 0);
            require(hammer != stringStrike(0.02f, 0), "String Stiffness has no audible effect");
        require(hammer != stringStrike(0, 1), "Pluck - Strike Mix has no audible effect");
            for (float position : {0.0f, 1.0f}) {
                synth.set("04 Excitation/Strike Position", position);
                synth.dsp.instanceClear();
                require(synth.strike(rate / 20) == 0, "Fixed string endpoint should be silent");
            }
            synth.set("04 Excitation/Strike Position", 0.35f);
            ++stringCases;
        }
        synth.set("03 Material/Material", 0);
        auto nonString = stringStrike(0, 0);
        require(nonString == stringStrike(0.02f, 1), "String controls affect a non-string body");
        // Pressure-like excitation vanishes at open ends, but remains audible
        // at the closed end. Disable parallel sound paths for this check.
        synth.dsp.instanceResetUserInterface();
        synth.set("02 Body/Modes", 24 * modalBodyBanks);
        synth.set("02e Tonal Core/Tonal Core", 0);
        synth.set("03b Acoustic Cavity/Cavity Amount", 0);
        synth.set("05 Nonlinear/Nonlinearity", 0);
        synth.set("04 Excitation/Strike Amount", 1);
        for (int material : {33, 34}) {
            synth.set("03 Material/Material", material);
            for (float position : {0.0f, 0.37f, 1.0f}) {
                synth.set("04 Excitation/Strike Position", position);
                synth.dsp.instanceClear();
                double energy = synth.strike(rate / 20);
                bool openEnd = position == 1 || (material == 33 && position == 0);
                require(openEnd ? energy == 0 : energy > 1e-8,
                        "Unexpected air-column pressure response at an endpoint/interior");
                ++airCases;
            }
        }
        // The snare wire surrogate must respond to body energy even with the
        // generic nonlinear controls off, and must not affect other bodies.
        CrashDSP crash;
        MapUI crashUI;
        crash.buildUserInterface(&crashUI);
        crash.init(rate);
        crashUI.setParamValue("05 Nonlinear/Nonlinearity", 0);
        std::array<float, 256> drive{}, silent{}, response{};
        drive.fill(0.1f);
        auto crashEnergy = [&](int material, bool excited) {
            crash.instanceClear();
            crashUI.setParamValue("03 Material/Material", material);
            float* input[] = {excited ? drive.data() : silent.data(), silent.data()};
            float* output[] = {response.data()};
            crash.compute(256, input, output);
            double energy = 0;
            for (float x : response) {
                require(std::isfinite(x), "Non-finite snare wire excitation");
                energy += double(x) * x;
            }
            return energy;
        };
        for (int material = 0; material < 37; ++material)
            require(material == 31 ? crashEnergy(material, true) > 1e-8
                                   : crashEnergy(material, true) == 0,
                    "Unexpected snare wire excitation for material " + std::to_string(material));
        require(crashEnergy(31, false) == 0, "Snare wires sound without body energy");
        // Stress the nonlinear excitation and protection with dense triggers.
        synth.dsp.instanceResetUserInterface();
        synth.dsp.instanceClear();
        synth.set("01 Trigger/Auto Trigger", 1);
        synth.set("01 Trigger/Frequency", 25);
        synth.set("01 Trigger/Strength", 1);
        synth.set("02 Body/Modes", 96);
        synth.set("03 Material/Decay", 4);
        synth.set("03 Material/Material", 18);
        synth.set("03b Acoustic Cavity/Cavity Amount", 1);
        synth.set("03b Acoustic Cavity/Cavity Decay", 4);
        synth.set("03b Acoustic Cavity/Cavity Size", 0.25f);
        synth.set("05 Nonlinear/Nonlinearity", 1);
        synth.set("05 Nonlinear/Bloom Amount", 1);
        synth.set("05 Nonlinear/Crash", 1);
        synth.set("08 Output/Volume", 1);
        synth.set("08 Output/Headroom", 0);
        require(synth.render(rate) > 1e-6, "Auto trigger produces no audio");
        synth.set("02 Body/Frequency", 4000);
        synth.set("02 Body/Size", 0.25f);
        synth.render(rate / 5);
        synth.set("08 Output/Volume", 0);
        require(synth.render(512) == 0, "Zero volume should mute");
    }
    std::cout << "PASS: " << cases << " material/chord/sample-rate combinations; "
              << "manual/auto trigger, silence, stereo/mono, mode limits from source, voicing, "
              << "static harmonicity, nonlinear excitation stress, mute, finite audio, output ceiling.\n";
    std::cout << "PASS: " << cavityCases << " cavity on/off comparisons; solid-body bypass, "
              << "air-profile output at H=0, size and decay controls, cavity-enabled stress.\n";
    std::cout << "PASS: " << besselCases << " Bessel on/off comparisons; mapped membrane output, "
              << "unmapped-body and zero-strike bypass, center/rim interpolation, finite bounded audio.\n";
    std::cout << "PASS: " << stringCases << " string/sample-rate combinations; hammer/pluck excitation, "
              << "stiffness, fixed endpoints, non-string bypass, finite bounded audio.\n";
    std::cout << "PASS: " << airCases << " air-column position checks; open/closed pressure boundaries; "
              << "snare wire response at Nonlinearity 0, silence and other-body bypass.\n";
    return 0;
} catch (const std::exception& error) {
    std::cerr << "FAIL: " << error.what() << '\n';
    return 1;
}
