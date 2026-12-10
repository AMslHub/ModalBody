#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <map>
#include <memory>
#include <string>
#include <utility>
#include <vector>
#include <faust/dsp/dsp.h>
#include <faust/gui/UI.h>
#include <faust/gui/meta.h>
#include "TriggerDSP.hpp"
#include "BloomDSP.hpp"
#include "CrashDSP.hpp"
#include "OutputDSP.hpp"
#include "ModalUnitDSP.hpp"
#include "CoreUnitDSP.hpp"
#include "CoreGainDSP.hpp"
#include "CavityDSP.hpp"
#include "ModalBodyConfig.hpp"

// Match the Faust stageLow -> stageMid -> stageHigh routing with reusable
// resonators. Each unit owns its filter state and receives the same controls.
class ModalBodyDSP : public dsp {
    struct Control {
        std::string label;
        int type;
        float value, initial, minimum, maximum, step;
        std::vector<float*> zones;
        std::vector<std::pair<std::string, std::string>> metadata;
    };
    std::map<std::string, std::unique_ptr<Control>> controls;
    std::vector<std::pair<float*, float>> indices;
    struct Collector : UI {
        ModalBodyDSP& owner;
        int k = 1, g = 0;
        std::map<float*, std::vector<std::pair<std::string, std::string>>> metadata;
        explicit Collector(ModalBodyDSP& owner) : owner(owner) {}
        void openTabBox(const char*) override {}
        void openHorizontalBox(const char*) override {}
        void openVerticalBox(const char*) override {}
        void closeBox() override {}
        void declare(float* zone, const char* key, const char* value) override {
            metadata[zone].emplace_back(key, value);
        }
        void add(const char* label, float* zone, int type, float initial,
                 float minimum, float maximum, float step) {
            std::string name(label);
            if (name == "Internal/Mode" || name == "Internal/Generation") {
                owner.indices.emplace_back(zone, name == "Internal/Mode" ? k : g);
                return;
            }
            auto& control = owner.controls[name];
            if (!control) control = std::make_unique<Control>(Control{
                name, type, initial, initial, minimum, maximum, step, {}, metadata[zone]});
            control->zones.push_back(zone);
        }
        void addButton(const char* l, float* z) override { add(l,z,0,0,0,1,1); }
        void addCheckButton(const char* l, float* z) override { add(l,z,1,0,0,1,1); }
        void addVerticalSlider(const char* l,float* z,float i,float a,float b,float s) override { add(l,z,2,i,a,b,s); }
        void addHorizontalSlider(const char* l,float* z,float i,float a,float b,float s) override { add(l,z,3,i,a,b,s); }
        void addNumEntry(const char* l,float* z,float i,float a,float b,float s) override { add(l,z,4,i,a,b,s); }
        void addHorizontalBargraph(const char* l,float* z,float a,float b) override { add(l,z,5,a,a,b,0); }
        void addVerticalBargraph(const char* l,float* z,float a,float b) override { add(l,z,6,a,a,b,0); }
        void addSoundfile(const char*, const char*, Soundfile**) override {}
    };

    TriggerDSP trigger;
    BloomDSP bloom;
    CrashDSP crash;
    OutputDSP output;
    CoreGainDSP coreGain;
    CavityDSP cavity;
    std::array<std::unique_ptr<ModalUnitDSP>, 24 * modalBodyBanks> modes;
    std::array<CoreUnitDSP, 6> core;
    std::vector<dsp*> processors;
    int sampleRate = 48000;
    static constexpr int blockSize = 256;
    using Buffer = std::array<float, blockSize>;
    Buffer excitation{}, secondary{}, mono{}, left{}, right{}, bodyPickup{},
           lowMono{}, midMono{}, highMono{}, coreLeft{}, coreRight{}, mixedLeft{}, mixedRight{};

    void syncControls() {
        for (auto& entry : controls) {
            auto& c = *entry.second;
            if (c.type < 5) for (float* zone : c.zones) *zone = c.value;
        }
        for (auto& index : indices) *index.first = index.second;
    }
    void bank(int count, int first, int last, Buffer& energy) {
        energy.fill(0);
        float* inputs[] = {excitation.data(), secondary.data()};
        float* outputs[] = {mono.data(), left.data(), right.data()};
        for (int unit = first; unit < last; ++unit) {
            modes[unit]->compute(count, inputs, outputs);
            for (int n = 0; n < count; ++n) {
                energy[n] += mono[n];
                mixedLeft[n] += left[n];
                mixedRight[n] += right[n];
            }
        }
    }
public:
    ModalBodyDSP() {
        Collector collector(*this);
        processors = {&trigger, &bloom, &crash, &output, &coreGain, &cavity};
        for (auto* processor : processors) processor->buildUserInterface(&collector);
        constexpr int low[] = {1,2,3,4,13,14,15,16,19,20};
        constexpr int mid[] = {5,6,7,8,17,18,21,22,23};
        constexpr int high[] = {9,10,11,12,24};
        int index = 0;
        auto add = [&](const int* keys, int size) {
            for (int g = 0; g < modalBodyBanks; ++g) for (int j = 0; j < size; ++j) {
                auto& mode = modes[index++];
                mode = std::make_unique<ModalUnitDSP>();
                collector.k = keys[j]; collector.g = g;
                mode->buildUserInterface(&collector);
                processors.push_back(mode.get());
            }
        };
        add(low, 10); add(mid, 9); add(high, 5);
        for (int k = 0; k < 6; ++k) {
            collector.k = k + 1;
            core[k].buildUserInterface(&collector);
            processors.push_back(&core[k]);
        }
    }
    int getNumInputs() override { return 0; }
    int getNumOutputs() override { return 2; }
    int getSampleRate() override { return sampleRate; }
    ModalBodyDSP* clone() override { return new ModalBodyDSP; }
    void metadata(Meta* meta) override { output.metadata(meta); }
    void buildUserInterface(UI* ui) override {
        ui->openVerticalBox("Modal Body");
        for (auto& entry : controls) {
            auto& c = *entry.second;
            for (const auto& m : c.metadata) ui->declare(&c.value, m.first.c_str(), m.second.c_str());
            const char* l = c.label.c_str();
            switch (c.type) {
                case 0: ui->addButton(l, &c.value); break;
                case 1: ui->addCheckButton(l, &c.value); break;
                case 2: ui->addVerticalSlider(l,&c.value,c.initial,c.minimum,c.maximum,c.step); break;
                case 3: ui->addHorizontalSlider(l,&c.value,c.initial,c.minimum,c.maximum,c.step); break;
                case 4: ui->addNumEntry(l,&c.value,c.initial,c.minimum,c.maximum,c.step); break;
                case 5: ui->addHorizontalBargraph(l,&c.value,c.minimum,c.maximum); break;
                case 6: ui->addVerticalBargraph(l,&c.value,c.minimum,c.maximum); break;
            }
        }
        ui->closeBox();
    }
    void init(int rate) override {
        sampleRate = rate;
        for (auto* processor : processors) processor->init(rate);
        instanceResetUserInterface();
    }
    void instanceInit(int rate) override {
        sampleRate = rate;
        for (auto* processor : processors) processor->instanceInit(rate);
        instanceResetUserInterface();
    }
    void instanceConstants(int rate) override {
        sampleRate = rate;
        for (auto* processor : processors) processor->instanceConstants(rate);
    }
    void instanceResetUserInterface() override {
        for (auto* processor : processors) processor->instanceResetUserInterface();
        for (auto& entry : controls) entry.second->value = entry.second->initial;
        syncControls();
    }
    void instanceClear() override { for (auto* processor : processors) processor->instanceClear(); }
    void compute(int count, float**, float** outputs) override {
        syncControls();
        for (int offset = 0; offset < count; offset += blockSize) {
            int n = std::min(blockSize, count - offset);
            float* excitationOutput[] = {excitation.data()};
            trigger.compute(n, nullptr, excitationOutput);
            secondary.fill(0); mixedLeft.fill(0); mixedRight.fill(0);
            bank(n, 0, 10 * modalBodyBanks, lowMono);
            float* bloomInput[] = {lowMono.data()};
            float* secondaryOutput[] = {secondary.data()};
            bloom.compute(n, bloomInput, secondaryOutput);
            bank(n, 10 * modalBodyBanks, 19 * modalBodyBanks, midMono);
            float* crashInput[] = {lowMono.data(), midMono.data()};
            crash.compute(n, crashInput, secondaryOutput);
            bank(n, 19 * modalBodyBanks, 24 * modalBodyBanks, highMono);
            // Pre-master mono pickup of the material body, before adding
            // core or cavity output. Match routeCore in ModalBody.dsp.
            for (int frame = 0; frame < n; ++frame)
                bodyPickup[frame] = 0.5f * (mixedLeft[frame] + mixedRight[frame]);
            float* coreInput[] = {excitation.data(), bodyPickup.data()};
            float* coreOutput[] = {left.data(), right.data()};
            coreLeft.fill(0); coreRight.fill(0);
            for (auto& anchor : core) {
                anchor.compute(n, coreInput, coreOutput);
                for (int frame = 0; frame < n; ++frame) {
                    coreLeft[frame] += left[frame];
                    coreRight[frame] += right[frame];
                }
            }
            float* gainInput[] = {coreLeft.data(), coreRight.data()};
            coreGain.compute(n, gainInput, coreOutput);
            for (int frame = 0; frame < n; ++frame) {
                mixedLeft[frame] += left[frame];
                mixedRight[frame] += right[frame];
            }
            float* cavityInput[] = {excitation.data()};
            cavity.compute(n, cavityInput, coreOutput);
            for (int frame = 0; frame < n; ++frame) {
                mixedLeft[frame] += left[frame];
                mixedRight[frame] += right[frame];
            }
            float* finalInput[] = {mixedLeft.data(), mixedRight.data()};
            float* finalOutput[] = {outputs[0] + offset, outputs[1] + offset};
            output.compute(n, finalInput, finalOutput);
        }
        for (auto& entry : controls) {
            auto& c = *entry.second;
            if (c.type >= 5 && !c.zones.empty()) c.value = *c.zones.front();
        }
    }
};
