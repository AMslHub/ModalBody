#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdlib>
#include <iostream>
#include <map>
#include <memory>
#include <thread>
#include <vector>
#include <faust/dsp/dsp.h>
#include <faust/gui/APIUI.h>
#include <faust/gui/meta.h>
#include <faust/audio/portaudio-dsp.h>
#include "ModalBody.hpp"
#include <QtWidgets>

// Only the audio thread touches Faust's zones. Controls and meters cross the
// thread boundary through atomics; a hit always receives exactly one sample.
class Engine : public decorator_dsp {
public:
    APIUI ui;
    std::array<std::atomic<float>, 128> values{};
    std::atomic<bool> hit{false};
    std::atomic<unsigned long long> frames{0};
    std::atomic<float> peak{0};
    int hitIndex = -1;

    Engine() : decorator_dsp(new ModalBodyDSP) {
        fDSP->buildUserInterface(&ui);
        if (ui.getParamsCount() > int(values.size()))
            throw std::runtime_error("Too many DSP controls");
        for (int i = 0; i < ui.getParamsCount(); ++i) {
            values[i].store(ui.getParamInit(i));
            if (ui.getParamItemType(i) == APIUI::kButton) hitIndex = i;
        }
    }
    bool meter(int i) {
        auto type = ui.getParamItemType(i);
        return type == APIUI::kHBargraph || type == APIUI::kVBargraph;
    }
    void set(const std::string& label, float value) {
        for (int i = 0; i < ui.getParamsCount(); ++i)
            if (label == ui.getParamLabel(i)) values[i].store(value);
    }
    void compute(int count, float** inputs, float** outputs) override {
        for (int i = 0; i < ui.getParamsCount(); ++i)
            if (!meter(i)) *ui.getParamZone(i) = values[i].load();
        if (hit.exchange(false) && hitIndex >= 0 && count > 0) {
            *ui.getParamZone(hitIndex) = 1;
            fDSP->compute(1, inputs, outputs);
            *ui.getParamZone(hitIndex) = 0;
            float* tail[] = {outputs[0] + 1, outputs[1] + 1};
            if (count > 1) fDSP->compute(count - 1, inputs, tail);
        } else {
            fDSP->compute(count, inputs, outputs);
        }
        for (int i = 0; i < ui.getParamsCount(); ++i)
            if (meter(i)) values[i].store(*ui.getParamZone(i));
        float blockPeak = peak.load();
        for (int c = 0; c < 2; ++c)
            for (int n = 0; n < count; ++n)
                blockPeak = std::max(blockPeak, std::abs(outputs[c][n]));
        peak.store(blockPeak);
        frames.fetch_add(count);
    }
    void compute(double, int count, float** inputs, float** outputs) override {
        compute(count, inputs, outputs);
    }
};

class Audio : public portaudio {
    std::thread worker;
    std::atomic<bool> running{false};
    static constexpr int renderFrames = 1024;
    std::array<std::vector<float>, 2> buffers;
    std::vector<float> interleaved;
public:
    std::atomic<unsigned> underruns{0};
    std::atomic<PaError> writeError{paNoError};
    Audio(int rate, int buffer) : portaudio(rate, buffer) {}
    ~Audio() override {
        stop();
        if (fAudioStream) {
            pa_error(Pa_CloseStream(fAudioStream));
            fAudioStream = nullptr;
        }
    }
    // Keep DSP computation out of the host's callback/mainloop. A dedicated
    // worker renders small blocks and lets blocking writes maintain the queue.
    bool open(Engine& engine) {
        if (pa_error(Pa_Initialize())) return false;
        PaDeviceIndex device = Pa_GetDefaultOutputDevice();
        if (std::getenv("PULSE_SERVER")) {
            for (PaHostApiIndex i = 0; i < Pa_GetHostApiCount(); ++i) {
                const PaHostApiInfo* host = Pa_GetHostApiInfo(i);
                if (host && host->type == paALSA
                    && host->defaultOutputDevice != paNoDevice) {
                    device = host->defaultOutputDevice;
                    break;
                }
            }
        }
        const PaDeviceInfo* info = Pa_GetDeviceInfo(device);
        if (!info || info->maxOutputChannels < engine.getNumOutputs()) {
            std::cerr << "No stereo audio output available\n";
            return false;
        }
        fDevNumInChans = 0;
        fDevNumOutChans = engine.getNumOutputs();
        fOutputParameters = {};
        fOutputParameters.device = device;
        fOutputParameters.channelCount = fDevNumOutChans;
        // PulseAudio's blocking writer expects packed stereo samples.
        fOutputParameters.sampleFormat = paFloat32;
        fOutputParameters.suggestedLatency = std::max(
            info->defaultHighOutputLatency, 2.0 * fBufferSize / fSampleRate);
        const PaHostApiInfo* host = Pa_GetHostApiInfo(info->hostApi);
        std::cout << "Audio output: " << info->name << " ("
                  << (host ? host->name : "unknown") << ")\n";
        setDsp(&engine);
        for (auto& channel : buffers) channel.resize(renderFrames);
        interleaved.resize(2 * renderFrames);
        if (pa_error(Pa_OpenStream(&fAudioStream, nullptr, &fOutputParameters,
            fSampleRate, fBufferSize, paNoFlag, nullptr, nullptr))) return false;
        if (const auto* stream = Pa_GetStreamInfo(fAudioStream))
            std::cout << "Audio stream: " << fBufferSize << " frames, "
                      << renderFrames << " render frames, requested latency "
                      << 1000 * fOutputParameters.suggestedLatency
                      << " ms, reported output latency " << 1000 * stream->outputLatency << " ms\n";
        return true;
    }
    bool start() override {
        if (pa_error(Pa_StartStream(fAudioStream))) return false;
        running.store(true);
        worker = std::thread([this] {
            float* output[] = {buffers[0].data(), buffers[1].data()};
            while (running.load()) {
                processAudio(0, nullptr, output, renderFrames);
                for (int i = 0; i < renderFrames; ++i) {
                    interleaved[2 * i] = buffers[0][i];
                    interleaved[2 * i + 1] = buffers[1][i];
                }
                PaError error = Pa_WriteStream(fAudioStream, interleaved.data(), renderFrames);
                if (error == paOutputUnderflowed) {
                    underruns.fetch_add(1);
                } else if (error != paNoError) {
                    writeError.store(error);
                    running.store(false);
                }
            }
        });
        return true;
    }
    void stop() override {
        running.store(false);
        if (worker.joinable()) worker.join();
        if (fAudioStream && Pa_IsStreamActive(fAudioStream) == 1)
            pa_error(Pa_StopStream(fAudioStream));
    }
};

int main(int argc, char** argv) try {
    // WSLg's X11 forwarding can lose mouse input after graphics recovery.
    // Prefer its native Wayland connection, while honoring an explicit choice.
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")
        && !qEnvironmentVariableIsEmpty("WAYLAND_DISPLAY")
        && QFileInfo::exists("/mnt/wslg"))
        qputenv("QT_QPA_PLATFORM", "wayland;xcb");
    QApplication app(argc, argv);
    app.setApplicationName("Modal Body");
    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addOption({"buffer", "Audio buffer in frames", "frames", "1024"});
    parser.addOption({"sample-rate", "Audio sample rate", "Hz", "48000"});
    parser.addOption({"excitation-type", "Initial excitation type (0-9; extended stochastic modes: 5-9)", "type", "0"});
    parser.addOption({"sympathetic-mix", "Initial sympathetic resonance mix (0-1)", "mix", "0"});
    parser.addOption({"material", "Initial modal body (0-36); overrides the smoke-test preset", "index"});
    parser.addOption({"smoke-test", "Play a test preset, report audio statistics and exit"});
    parser.addOption({"test-seconds", "Smoke-test duration (3-300 seconds)", "seconds", "12"});
    parser.addOption({"stress-test", "Use dense triggers and maximum coupling/decay during --smoke-test"});
    parser.addOption({"screenshot", "Save a window screenshot", "file"});
    parser.process(app);
    bool bufferOK = false, rateOK = false, excitationOK = false, sympatheticOK = false;
    int buffer = parser.value("buffer").toInt(&bufferOK);
    int rate = parser.value("sample-rate").toInt(&rateOK);
    int excitation = parser.value("excitation-type").toInt(&excitationOK);
    float sympathetic = parser.value("sympathetic-mix").toFloat(&sympatheticOK);
    bool durationOK = false;
    int testSeconds = parser.value("test-seconds").toInt(&durationOK);
    if (!bufferOK || !rateOK || buffer < 64 || buffer > 16384 || rate < 22050 || rate > 192000)
        throw std::runtime_error("Invalid buffer or sample rate");
    if (!excitationOK || excitation < 0 || excitation > 9)
        throw std::runtime_error("Invalid excitation type (expected 0-9)");
    if (!sympatheticOK || !std::isfinite(sympathetic) || sympathetic < 0 || sympathetic > 1)
        throw std::runtime_error("Invalid sympathetic mix (expected 0-1)");
    if (!durationOK || testSeconds < 3 || testSeconds > 300)
        throw std::runtime_error("Invalid test duration (expected 3-300 seconds)");
    if (parser.isSet("stress-test") && !parser.isSet("smoke-test"))
        throw std::runtime_error("--stress-test requires --smoke-test");
    bool materialOK = false;
    int material = parser.value("material").toInt(&materialOK);
    if (parser.isSet("material") && (!materialOK || material < 0 || material > 36))
        throw std::runtime_error("Invalid material (expected 0-36)");

    Engine engine;
    engine.set("04a Advanced Excitation/Excitation Type", excitation);
    engine.set("02f Sympathetic Resonance/Sympathetic Mix", sympathetic);
    Audio audio(rate, buffer);
    if (!audio.open(engine) || !audio.start()) {
        const char* message = "Audio konnte nicht gestartet werden. Bitte Audioausgabe prüfen.";
        if (parser.isSet("smoke-test")) std::cerr << message << '\n';
        else QMessageBox::critical(nullptr, "Modal Body", message);
        return 1;
    }
    if (parser.isSet("smoke-test")) {
        engine.set("01 Trigger/Auto Trigger", 1);
        engine.set("02 Body/Modes", 24 * modalBodyBanks);
        engine.set("02b Tuning/Tuning Mode", 1);
        engine.set("02b Tuning/Harmonicity", 0.75f);
        engine.set("03 Material/Material", 23);
        engine.set("03b Acoustic Cavity/Cavity Amount", 0.8f);
        engine.set("04 Excitation/Strike Amount", 1);
        engine.set("04 Excitation/Bessel Amount", 1);
        if (excitation > 0) engine.set("03a Strings/Pluck - Strike Mix", 0);
        if (parser.isSet("stress-test")) {
            engine.set("01 Trigger/Frequency", 25);
            engine.set("01 Trigger/Strength", 1);
            engine.set("03 Material/Decay", 4);
            engine.set("02e Tonal Core/Core Decay", 8);
            engine.set("02f Sympathetic Resonance/Coupling Gain", 4);
            engine.set("03b Acoustic Cavity/Cavity Amount", 1);
            engine.set("03b Acoustic Cavity/Cavity Decay", 4);
            engine.set("04b Advanced Stochastic/Duration", 150);
            engine.set("04b Advanced Stochastic/Density", 1);
            engine.set("05 Nonlinear/Nonlinearity", 1);
            engine.set("05 Nonlinear/Bloom Amount", 1);
            engine.set("05 Nonlinear/Crash", 1);
        }
    }

    if (parser.isSet("material")) engine.set("03 Material/Material", material);

    QWidget window;
    window.setWindowTitle("Modal Body · V2.9.1 · Extended Modal Bodies");
    window.resize(980, 740);
    auto* layout = new QVBoxLayout(&window);
    auto* title = new QLabel("Modal Body");
    title->setStyleSheet("font-size: 28px; font-weight: bold;");
    layout->addWidget(title);
    layout->addWidget(new QLabel(QString("V2.9.1 · Extended Modal Bodies · 37 Klangkörper · 36 Akkorde · bis zu %1 Materialresonanzen + 6 Tonanker + 3 Luftresonanzen").arg(24 * modalBodyBanks)));
    auto* hit = new QPushButton("HIT — Klang anschlagen (Leertaste)");
    hit->setMinimumHeight(52);
    hit->setShortcut(QKeySequence(Qt::Key_Space));
    QObject::connect(hit, &QPushButton::clicked, [&] { engine.hit.store(true); });
    layout->addWidget(hit);
    auto* scroll = new QScrollArea;
    scroll->setWidgetResizable(true);
    auto* controls = new QWidget;
    auto* grid = new QGridLayout(controls);
    grid->setAlignment(Qt::AlignTop);
    scroll->setWidget(controls);
    layout->addWidget(scroll, 1);
    auto* status = new QLabel(QString("Audio aktiv · %1 Hz · %2 Samples Puffer").arg(rate).arg(buffer));
    layout->addWidget(status);
    std::map<QString, QFormLayout*> groups;
    std::vector<std::pair<int, QLabel*>> meters;
    for (int i = 0; i < engine.ui.getParamsCount(); ++i) {
        if (i == engine.hitIndex) continue;
        QString label = engine.ui.getParamLabel(i);
        QString group = label.section('/', 0, 0);
        QString name = label.section('/', 1);
        if (name.isEmpty()) { name = label; group = "Bedienung"; }
        if (!groups.count(group)) {
            auto* box = new QGroupBox(group);
            auto* form = new QFormLayout(box);
            form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
            int index = int(groups.size());
            grid->addWidget(box, index / 2, index % 2, Qt::AlignTop);
            groups[group] = form;
        }
        auto* form = groups[group];
        auto type = engine.ui.getParamItemType(i);
        if (engine.meter(i)) {
            auto* value = new QLabel;
            form->addRow(name, value);
            meters.emplace_back(i, value);
        } else if (type == APIUI::kCheckButton) {
            auto* check = new QCheckBox;
            check->setChecked(engine.values[i].load() != 0);
            QObject::connect(check, &QCheckBox::toggled, [&, i](bool value) { engine.values[i].store(value); });
            form->addRow(name, check);
        } else {
            QString style = QString::fromUtf8(engine.ui.getMetadata(i, "style"));
            QRegularExpression entry("'([^']+)'\\s*:\\s*(-?[0-9.]+)");
            auto matches = entry.globalMatch(style);
            if (style.startsWith("menu") && matches.hasNext()) {
                auto* combo = new QComboBox;
                while (matches.hasNext()) {
                    auto match = matches.next();
                    combo->addItem(match.captured(1), match.captured(2).toDouble());
                }
                combo->setCurrentIndex(combo->findData(double(engine.values[i].load())));
                QObject::connect(combo, qOverload<int>(&QComboBox::currentIndexChanged),
                    [&, i, combo](int index) { engine.values[i].store(combo->itemData(index).toFloat()); });
                form->addRow(name, combo);
            } else {
                auto* row = new QWidget;
                auto* rowLayout = new QHBoxLayout(row);
                rowLayout->setContentsMargins(0, 0, 0, 0);
                auto* slider = new QSlider(Qt::Horizontal);
                auto* spin = new QDoubleSpinBox;
                double lo = engine.ui.getParamMin(i), hi = engine.ui.getParamMax(i);
                double step = engine.ui.getParamStep(i);
                spin->setDecimals(std::clamp(int(std::ceil(-std::log10(step) - 1e-6)), 0, 6));
                spin->setRange(lo, hi);
                spin->setSingleStep(step);
                const char* unit = engine.ui.getMetadata(i, "unit");
                if (unit && *unit) spin->setSuffix(QString(" ") + unit);
                int steps = int(std::round((hi - lo) / step));
                slider->setRange(0, steps);
                spin->setValue(engine.values[i].load());
                slider->setValue(int(std::round((spin->value() - lo) / step)));
                QObject::connect(slider, &QSlider::valueChanged, spin,
                    [=](int value) { spin->setValue(lo + value * step); });
                QObject::connect(spin, qOverload<double>(&QDoubleSpinBox::valueChanged),
                    [&, i, slider, lo, step](double value) {
                        engine.values[i].store(float(value));
                        QSignalBlocker block(slider);
                        slider->setValue(int(std::round((value - lo) / step)));
                    });
                rowLayout->addWidget(slider, 1);
                rowLayout->addWidget(spin);
                form->addRow(name, row);
            }
        }
    }
    QTimer meterTimer;
    QObject::connect(&meterTimer, &QTimer::timeout, [&] {
        for (auto& meter : meters) {
            QString value = QString::number(engine.values[meter.first].load(), 'f', 2);
            const char* unit = engine.ui.getMetadata(meter.first, "unit");
            if (unit && *unit) value += QString(" ") + unit;
            meter.second->setText(value);
        }
        if (audio.writeError.load() != paNoError)
            status->setText(QString("Audiofehler: %1").arg(Pa_GetErrorText(audio.writeError.load())));
        else
            status->setText(QString("Audio aktiv · %1 Hz · %2 Samples Puffer · %3 Aussetzer")
                .arg(rate).arg(buffer).arg(audio.underruns.load()));
    });
    meterTimer.start(100);
    window.show();
    auto saveScreenshot = [&] {
        if (!window.grab().save(parser.value("screenshot")))
            std::cerr << "Screenshot could not be saved\n";
    };
    if (parser.isSet("screenshot") && !parser.isSet("smoke-test"))
        QTimer::singleShot(1500, saveScreenshot);
    if (parser.isSet("smoke-test")) {
        QTimer::singleShot(1000 * testSeconds, &app, &QApplication::quit);
    }
    int result = app.exec();
    audio.stop();
    if (parser.isSet("smoke-test")) {
        // PNG capture can stall WSLg's shared graphics/audio transport. Keep
        // that diagnostic work outside the interval whose audio we measure.
        if (parser.isSet("screenshot")) saveScreenshot();
        std::cout << "Audio: " << engine.frames.load() << " frames, peak "
                  << engine.peak.load() << ", underruns " << audio.underruns.load() << '\n';
        if (audio.writeError.load() != paNoError
            || engine.frames.load() < static_cast<unsigned long long>(rate) * (testSeconds - 2)
            || engine.peak.load() < 1e-6f || engine.peak.load() > 0.981f) return 1;
    }
    return result;
} catch (const std::exception& error) {
    std::cerr << error.what() << '\n';
    return 1;
}
