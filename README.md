# Modal Body

Lauffähiger Desktop-Synthesizer auf Basis von `ModalBody.dsp`, mit Qt-Bedienoberfläche und PortAudio-Stereoausgabe. Für Ubuntu/WSL mit WSLg.

## V2.9.1: Extended Modal Bodies

Die Fassung bietet **37 Klangkörper**. Neu sind **Waterphone (30)**, **Snare Drum (31)**, **Musical Saw (32)**, **Open Air Tube (33)**, **Closed Air Tube (34)**, **Bamboo Angklung (35)** und **Irregular Scrap Metal (36)**. Die bisherigen Materialnummern bleiben erhalten; die Anzahl der Resonatoren bleibt bei maximal 96 Materialmoden, sechs Tonankern und drei zusätzlichen Luftresonanzen.

Die beiden Air-Tube-Modelle verwenden die Hauptbank für unterschiedliche Luftsäulenmoden: ganzzahlige Frequenzverhältnisse beim offenen Rohr und ungerade Verhältnisse beim einseitig geschlossenen Rohr. Dafür **Harmonicity 0** wählen. Mit **Strike Amount 1** wirkt die Anschlagposition als Druckanregung; offene Enden bleiben stumm, beim Closed Air Tube liegt das geschlossene Ende bei Position 0. Die zusätzliche Cavity-Bank ist für beide Rohrmodelle stumm, damit keine doppelten Luftmoden entstehen.

Bei Snare Drum regt die Energie der tiefen und mittleren Moden einen Rauschanteil in den vorhandenen hohen Moden an, auch bei **Nonlinearity 0**. Die ersten acht Membranmoden unterstützen Bessel-Anregung. Waterphone, Snare, Musical Saw, Angklung und Scrap Metal verwenden gestaltete Näherungsprofile statt gemessener Spektren.

Mit `./start.sh --material 31` startet beispielsweise die Snare Drum. Dieselbe Option steht beim Audiotest zur Verfügung: `python3 tests/runtime_audio.py --material 31`.

### Sympathetic Resonance

Unter **02f Sympathetic Resonance** überblendet **Sympathetic Mix** zwischen direkter Anregung der sechs Tonanker und ihrem Mitschwingen durch den Materialklang. Bei 0 (Standard) gilt das bisherige Verhalten; bei 1 werden sie ausschließlich vom Klangkörper angeregt und sind auch bei **Harmonicity 0** hörbar. **Coupling Gain** regelt die Stärke dieser Kopplung (0–4, Standard 1). **Tonal Core** bestimmt weiterhin den Ausgangspegel, **Core Decay** die Ausschwingzeit. Zum Ausprobieren `./start.sh --sympathetic-mix 1` starten.

Die Kopplung verwendet einen Monoabgriff des Materialklangs vor dem Ausgangsregler. Die sechs vorhandenen Tonresonatoren werden wiederverwendet; ihr Ausgang und die drei Luftresonanzen werden dem Kopplungssignal nicht zugemischt. Die Desktop-Anbindung führt dafür den Materialabgriff als zweiten Eingang zu jedem Tonresonator.

Die Materialresonatoren verwenden lineare Quadraturfilter mit Koeffizienten, die von den Reglern und der Samplerate abhängen. Pitch Glide, Glide Spread und die Harmonicity-Hüllkurve entfallen. **Harmonicity** bleibt direkt regelbar; Bloom und Crash erzeugen weiterhin nichtlineare Anregung. Änderungen an den Reglern werden an Audioblockgrenzen übernommen.

Unter **04a Advanced Excitation** stehen Legacy Impulse (Standard), Metal Hammer, Wood Mallet, Felt Mallet, Stochastic, **Advanced Stochastic**, **Stochastic Brush**, **Particle Impact**, **Random Bounce** und **Stochastic Friction** zur Auswahl. **Strike Hardness** bestimmt bei Metal Hammer, Wood Mallet, Felt Mallet und Stochastic die Kontaktdauer. Anregungsart, Dauer und Stärke werden beim Anschlag übernommen. Die Zupfanregung der Saiten bleibt ein unmittelbarer Auslenkungsimpuls.

Die fünf erweiterten Anregungsarten (Typen 5–9) teilen sich unter **04b Advanced Stochastic** fünf Regler: **Duration** bestimmt die Kontaktdauer (2–150 ms), **Density** die Dichte der zufälligen Mikroanschläge, **Color** die Klangfarbe von dunkel über neutral bis hell und **Impact Mix** den Anteil eines kurzen Anfangsimpulses. Dessen Dauer folgt Strike Hardness. **Position Spread** variiert die räumliche Anregung pro Anschlag um Strike Position; dafür Strike Amount erhöhen. Die ursprünglichen fünf Anregungsarten (Typen 0–4) verwenden diese Zusatzregler nicht.

Die vier zusätzlichen Anregungen bieten folgende Charaktere:

- **Stochastic Brush (6):** dichte Borstenimpulse mit zwei Druckverläufen pro Anschlag.
- **Particle Impact (7):** zufällige Einzelkontakte mit variierender Stärke und kurzer Abklingphase. Bei geringer Dichte und kurzer Dauer können Kontakte ausbleiben; Impact Mix ergänzt einen sicheren Anfangsimpuls.
- **Random Bounce (8):** ein erster Aufprall mit zunehmend kürzeren Abständen und schwächeren Rücksprüngen.
- **Stochastic Friction (9):** stochastische Haft-Gleit-Anregung mit Rauschanteil.

### String & Tuned Percussion

Zu den Saiten- und Stabmodellen gehören Hammered Strings, Plucked Strings, Prepared Piano, Kalimba, Vibraphone, Marimba, Tubular Bells und Spring Resonator. Unter **03a Strings** regelt **String Stiffness** die Steifigkeit der drei Saitenmodelle; **Pluck - Strike Mix** überblendet von Hammeranregung (0) zu Zupfanregung (1). Für die Wirkung der Anschlagposition **Strike Amount** erhöhen. Die übrigen Körper reagieren nicht auf diese beiden Saitenregler.

### Bessel Excitation

Unter **04 Excitation** mischt **Bessel Amount** (Standard 1) für ausgewählte Membranmoden normierte Bessel-Anregungsprofile bei. Sie wirken bei Djembe, Taiko, Frame Drum und Snare Drum, wenn **Strike Amount** größer als 0 ist; **Strike Position** bestimmt die radiale Anschlagposition. Zum Ausprobieren Strike Amount auf 1 setzen und Strike Position verändern. Bessel Amount 0 stellt die bisherige räumliche Anregung wieder her. Die Profile bewahren das Vorzeichen beim Überqueren von Knotenkreisen und verwenden vorberechnete Tabellen; es kommen keine Resonatoren hinzu.

### Acoustic Cavity

Die Fassung ergänzt drei unabhängige Luftresonanzen parallel zu Materialresonanzen und Tonankern. Unter **03b Acoustic Cavity** regelt **Cavity Amount** ihren Pegel (Standard 0, zum Hören erhöhen), **Cavity Size** das relative Hohlraumvolumen und **Cavity Decay** die Ausschwingzeit. Die Frequenzen folgen Frequency/Size und Cavity Size, unabhängig von Akkorden und Harmonicity. Besonders ausgeprägt sind die Luftprofile bei Udu, Djembe, Taiko, African Log Drum und Oil Barrel; massive Körper haben keinen Luftanteil. Die Profile sind physikalisch inspirierte Näherungen.

### World Percussion

Die in V2.4 ergänzten Klangkörper sind African Log Drum, Djembe, Taiko, Singing Bowl, Crystal Bowl, Frame Drum, Udu, Bamboo Drum, Tabla und Steel Tongue Drum. Die neuen Profile sind experimentell und physikalisch inspiriert; sie beruhen nicht auf gemessenen Spektren. Die Tonanker aus V2.3.1 bleiben erhalten.

### Linked Tonal Core

Die Materialresonanzen werden um sechs lineare Tonanker ergänzt, die direkte und sympathische Anregung gemeinsam verarbeiten. Ihre Frequenzen hängen von Frequency/Size, Tuning Mode, Akkord und Voicing ab. Die Ankerfrequenzen bleiben unabhängig von Harmonicity; die Materialresonanzen folgen der eingestellten Harmonizität. Bei **Sympathetic Mix 0** folgt die Lautstärke der gesamten Tonankerbank `Tonal Core × Harmonicity`. In dieser Einstellung sind die Tonanker bei Harmonicity 0 stumm, ihre internen Zustände schwingen weiter. Der gesamte Höreindruck kann sich deshalb beim Morphing verändern.

Unter **02e Tonal Core** regelt **Tonal Core** die Lautstärke der Tonanker (Standard 0,65), **Core Decay** ihr Ausschwingen und **Core Brightness** ihre Klangbalance. Bei **Tonal Core = 0** ist diese zusätzliche Bank stumm. Im Harmonic-Modus ist ein Tonanker aktiv, im Chord-Modus bis zu sechs.

Die Anzahl der gebauten Bänke steht in `ModalBody.dsp` unter `MAX_BANKS`: 1/2/3/4 entspricht maximal 24/48/72/96 Materialresonanzen, jeweils plus sechs Tonanker und drei Luftresonanzen. Der Modes-Regler wählt die gewünschte Anzahl bis zur Grenze der gebauten Fassung. V2.9.1 startet mit 96 Moden bei vier gebauten Bänken. Der modulare Build liest MAX_BANKS aus der Quelle. Der Audio-Smoke-Test aktiviert alle verfügbaren Bänke, Cavity Amount 0,8 sowie Strike Amount und Bessel Amount 1 bei Plucked Strings.

`make core-demo` erzeugt `build/ModalBody-TonalCore-AB.wav`: zuerst fünf Anschläge mit Tonal Core 0, dann fünf mit 0,65. In jeder Gruppe steigt Harmonicity von 0 über 0,25 / 0,5 / 0,75 auf 1. Die zweite Gruppe beginnt nach elf Sekunden.

Die vorherigen Versuche sind durch die Git-Tags `modalbody-v2.2` und `modalbody-v2.3-pitch-lock` gesichert.

## Starten

Im Projektordner:

```bash
./start.sh
```

Alternativ: `make run`. Die fertige Anwendung liegt unter `build/ModalBody`. Mit `./start.sh --excitation-type 5` ist Advanced Stochastic bereits beim Öffnen ausgewählt. Die Werte 6, 7, 8 und 9 wählen entsprechend Brush, Particle Impact, Random Bounce und Friction. Der Starter baut sie bei Bedarf neu und verwendet den Anwendungsstandard von **1024 Samples**. `make run` und der Audiotest verwenden denselben Standard. Mit `./start.sh --buffer 2048` lässt sich mehr Pufferreserve einstellen, mit `--buffer 256` eine kleinere Einstellung ausprobieren.

Unter WSLg bevorzugt die Oberfläche natives Wayland, damit Mausbedienung und Fensterbewegung nach einer Grafik-Wiederherstellung funktionieren. Eine ausdrücklich gesetzte Variable `QT_QPA_PLATFORM` hat Vorrang; X11 bleibt als Rückfall verfügbar.

Für Audio verwendet die Anwendung unter WSLg den ALSA-Ausgabepfad von PortAudio zur PulseAudio-Ausgabe, wenn `PULSE_SERVER` gesetzt und dieses Backend verfügbar ist. Geöffnet wird nur die Stereoausgabe; als Latenz werden mindestens zwei Pufferblöcke beziehungsweise die größere Standardlatenz des Geräts angefordert. Ein eigener Audio-Thread berechnet jeweils 1024 Samples und schreibt sie gepuffert über die blockierende PortAudio-Schnittstelle; die DSP-Berechnung läuft außerhalb des Audiotreiber-Callbacks. Der native PulseAudio-Treiber und der bisherige Callback-Pfad hatten hier stille Lücken erzeugt, ohne Aussetzer zu melden. Das gewählte Gerät und Backend erscheinen im Terminal als `Audio output:`. `Audio stream:` zeigt die konfigurierte Puffergröße, die angeforderte Latenz und die von PortAudio gemeldete Ausgabelatenz. Einzelne ALSA- und JACK-Meldungen bei der Geräteerkennung verhindern den Audio-Betrieb nicht.

Bei der lokalen Pufferprüfung am 09.12.2026 (V2.9, Intel i7-8650U, WSLg/ALSA, 48 kHz) meldete PortAudio folgende Ausgabelatenzen:

| Puffer | Gemeldete Ausgabelatenz |
| --- | ---: |
| 8192 Samples | 341,3 ms |
| 4096 Samples | 170,7 ms |
| 2048 Samples | 85,3 ms |
| 1024 Samples | 42,7 ms |
| 512 Samples | 42,7 ms |
| 256 Samples | 32,0 ms |

Die Werte stammen aus `Pa_GetStreamInfo`; sie sind Latenzschätzungen des Audiotreibers. Eine Messung der gesamten Verzögerung vom Tastendruck bis zum Lautsprecher ist das nicht. Die 12-Sekunden-Loopbacktests bestanden mit 4096, 2048, 1024 und 256 Samples bei 96 Moden, Stochastic Friction und Sympathetic Mix 1 jeweils ohne gemeldete Aussetzer oder stille Lücken ab 20 ms. Auch der anschließende 30-Sekunden-Belastungstest mit 1024 Samples, 25 Anschlägen pro Sekunde, maximaler Kopplungsverstärkung und langen Ausschwingzeiten bestand mit 0 gemeldeten Aussetzern; die längste Nullstelle im Loopback betrug ein Sample (0,02 ms). 1024 Samples ist der gewählte Kompromiss aus kürzerer Verzögerung und Pufferreserve. Der DSP-Thread berechnet unabhängig davon weiterhin Blöcke von 1024 Samples.

Der WSLg-Test von V2.9.1 am selben Tag verwendete Snare Drum, 96 Moden, Stochastic Friction, Sympathetic Mix 1 und das Belastungspreset. Im ersten 12-Sekunden-Lauf mit 1024 Samples trat eine 63,6-ms-Lücke samt ALSA-Underrun auf, obwohl der PortAudio-Zähler 0 meldete. Der Vergleich mit 2048 Samples bestand über zwölf Sekunden ohne stille Lücke; die anschließende Wiederholung mit 1024 Samples bestand über 30 Sekunden ohne Underruns und mit höchstens einem Nullsample (0,02 ms). Die Ursache des ersten Aussetzers ist damit nicht eindeutig bestimmt. Der Standard bleibt 1024 Samples; bei wiederkehrenden Aussetzern bietet `--buffer 2048` mehr Reserve.

**HIT** oder die **Leertaste** schlägt den Klang an. **Auto Trigger** erzeugt wiederholte Anschläge. Unter **Material** stehen 37 Klangkörper zur Auswahl. Für Akkorde **Tuning Mode → Chord** wählen und **Harmonicity** erhöhen. Die übrigen Gruppen sind durch Scrollen erreichbar. Beim nächsten Start gelten wieder die Standardwerte des DSP.

## Bauen und prüfen

Benötigt werden Faust, ein C++17-Compiler, Make, pkg-config sowie die Entwicklungsbibliotheken für Qt5 Widgets, PortAudio und libsndfile. Unter Ubuntu heißen die Pakete `faust build-essential pkg-config qtbase5-dev qtwayland5 portaudio19-dev libsndfile1-dev`. `qtwayland5` stellt die native Wayland-Fensteranbindung bereit.

Der lokale Build verwendet `-O3 -march=native`, um die DSP-Berechnung für die CPU dieses Rechners zu optimieren. Für einen Build ohne CPU-spezifische Optimierung lassen sich die Flags mit `make CXXFLAGS='-O3 -std=c++17'` überschreiben; dafür vorhandene Programme vorher mit `make clean` entfernen.

```bash
make             # Desktop-Anwendung und DSP-Prüfprogramm bauen
make test        # Klangerzeugung und Ausgangsschutz prüfen
make demo        # build/ModalBody-demo.wav: 12 Sekunden Stereo-Hörbeispiel
make core-demo   # A/B-Hörbeispiel mit und ohne Tonanker
```

Der Test prüft 3996 Material-/Akkord-/Samplerate-Kombinationen (44,1, 48 und 96 kHz), manuelle und automatische Trigger, Stereo/Mono, die Modenbegrenzung der Quelle, Voicing, statische Harmonicity, nichtlineare Anregung, Stummschaltung sowie endliche und begrenzte Ausgangssamples.

Zusätzlich prüfen 111 Vergleiche mit und ohne Luftresonanzen den hörbaren Luftanteil der Hohlkörper und die unveränderte Ausgabe von Körpern ohne Luftprofil. Cavity Size und Cavity Decay werden auf ihre Wirkung geprüft; der Belastungstest aktiviert auch die Luftresonanzen.

Weitere 111 Bessel-Vergleiche prüfen die Wirkung bei den vier Membrankörpern sowie die unveränderte Ausgabe der übrigen Körper. Zusätzlich werden Strike Amount 0, Zwischenwerte von Bessel Amount und Anschlagpositionen in der Mitte, auf halbem Radius und am Rand geprüft. Die drei Saitenmodelle werden bei allen drei Sampleraten auf Steifigkeit, Hammer-/Zupfanregung und stumme feste Endpunkte geprüft; ein weiterer Vergleich prüft den Bypass der Saitenregler bei Wood.

18 Positionsprüfungen testen die Druckanregung im Inneren sowie an offenen und geschlossenen Enden der Luftsäulen. Die Snare-Anregung wird bei Nonlinearity 0 auf Energieübertragung, Stille ohne Körperenergie und Bypass bei allen anderen Materialien geprüft.

Der modulare Build führt aufwendige Koeffizientenfunktionen über explizite Signalverbindungen aus, um wiederholte symbolische Expansionen im Faust-Compiler zu begrenzen. Er meldet die Übersetzungsdauer jedes Moduls und benennt ein überschrittenes Zeitlimit (45 Sekunden für Faust, 55 Sekunden für den gestarteten Prozess).

Zusätzlich rendert `build/pitch-check` einzelne Tonanker bei allen 36 Akkorden und drei Sampleraten. Es prüft identische interne Ankersamples bei wechselnder Harmonizität, misst die Ankerfrequenzen und prüft die direkte Lautstärkekopplung sowie die Stummschaltung der Tonanker bei erhaltenem Ausschwingen. Entfernte Modulationsregler dürfen nicht mehr in der Oberfläche erscheinen. Weitere 111 Material-/Samplerate-Vergleiche prüfen die sympathische Resonanz bei Harmonicity 0, den Bypass bei Coupling Gain 0, die Trennung von direkter Anregung und Materialabgriff sowie die Isolation der Luftresonanzen. Zusätzlich wird maximale Kopplung mit langer Ausschwingzeit und nichtlinearer Anregung geprüft.

Ein kurzer Test mit geöffnetem Fenster und echter Audioausgabe:

```bash
./build/ModalBody --buffer 1024 --smoke-test
```

Er beendet sich standardmäßig nach zwölf Sekunden und meldet verarbeitete Samples, Spitzenpegel und Audioaussetzer. `--test-seconds 30` verlängert den Test; `--stress-test` aktiviert 25 Anschläge pro Sekunde, maximale Kopplungsverstärkung, lange Ausschwingzeiten und nichtlineare Anregung. Die Standard-Samplerate beträgt 48 kHz; sie lässt sich mit `--sample-rate 44100` ändern. `--help` zeigt weitere Optionen.

Unter WSLg prüft `python3 tests/runtime_audio.py` zusätzlich die tatsächliche PulseAudio-Ausgabe über `RDPSink.monitor` und speichert einen Screenshot unter `build/ModalBody.png`. Die Bildaufnahme erfolgt nach dem Stoppen des Audiostreams, damit sie die gemessene Ausgabe nicht unterbricht. Der Test weist gemeldete Aussetzer und stille Lücken ab 20 ms innerhalb des wiederholt angeschlagenen Testklangs zurück. Mit `python3 tests/runtime_audio.py --excitation-type 5` wird Advanced Stochastic geprüft; mit den Werten 6–9 lassen sich die vier zusätzlichen Anregungen prüfen. Dabei ist der unmittelbare Saiten-Zupfimpuls ausgeschaltet. Mit `--sympathetic-mix 1` wird der Test mit vollständig sympathischer Tonanker-Anregung ausgeführt. Dafür muss `parec` aus dem Paket `pulseaudio-utils` verfügbar sein.

## Dateien

- `ModalBody.dsp`: V2.9.1-Klangquelle mit 37 Körperprofilen, linearen Materialresonatoren, Saitenmodellen, Bessel- und Advanced Excitation; bis zu 96 Materialresonanzen plus sechs Tonanker und drei Luftresonanzen.
- `src/main.cpp`: scrollbare Oberfläche, Regler, Auswahlmenüs, Pegelanzeigen und Audioanbindung. Bedieneingaben werden an Audioblockgrenzen übernommen; HIT erhält einen einzelnen Triggerimpuls.
- `src/ModalBody.hpp`: verbindet die durch MAX_BANKS bestimmte Anzahl Materialresonatoren, sechs Tonanker und drei Luftresonanzen mit Anregung, Bloom, Crash und Ausgangsschutz in der Reihenfolge des ursprünglichen Signalflusses.
- `tools/build_dsp.py`: erzeugt acht kleine Faust-Module aus derselben DSP-Quelle, einschließlich der Tonanker, ihrer Lautstärkekopplung und der Luftresonanzbank.
- `tests/dsp_check.cpp`: Audiotests und WAV-Erzeugung.
- `tests/pitch_check.cpp`: Prüfung der festen Tonanker, ihrer direkten Anregung und der sympathischen Kopplung.
- `build/`: generierte Dateien und ausführbare Programme; nicht für die Versionsverwaltung vorgesehen.

Die modulare Ausführung erhält den Signalfluss der Quelle: Low-Bank → Bloom → Mid-Bank → Crash → High-Bank; ein Monoabgriff dieses Materialklangs und die direkte Anregung speisen die gemeinsamen Tonanker. Parallel werden die Luftresonanzen aus der direkten Anregung berechnet. Materialklang, Tonanker und Luftresonanzen werden vor dem gemeinsamen Ausgangsschutz summiert. Die DSP-Datei selbst wird beim Build nicht verändert. Durch die Summierungsreihenfolge können sich Gleitkomma-Rundungen gegenüber einer monolithisch kompilierten Fassung unterscheiden.

## Strudel Warm Prebake

Die V2.9.1-Integration mit WebAssembly und AudioWorklet liegt in
[`out/strudel-v2.9.1/`](out/strudel-v2.9.1/). Den vollständigen Prebake-Text in
Warm unter Settings → Prebake einfügen, speichern und einmal neu laden.
Danach das mitgelieferte Testpattern ausführen. Weitere Pattern-Änderungen
brauchen keinen Browser-Reload und erhalten denselben schwingenden Körper.
Auch beim Zurückwechseln aus einem anderen Warm-Projekt stellt die Zeile
`await globalThis.loadMyModalBody()` Sound-Anmeldung und Master-Verbindung
wieder her, ohne den DSP neu zu initialisieren.
Für mehrere unabhängige Körper `await globalThis.loadMyModalBody({instances: 2})`
verwenden und Spuren mit `.mbinstance(0)` / `.mbinstance(1)` zuordnen.
Ein ausführbares Beispiel liegt in `Modal-Body-Multi-Testpattern-v2.9.1.txt`.
Normale `note(...)`-Angaben werden automatisch in die Grundfrequenz umgerechnet;
`mbfrequency(...)` hat Vorrang. Beispiel: `Modal-Body-Noten-Testpattern-v2.9.1.txt`.

[`strudel/README.md`](strudel/README.md) beschreibt Bedienung, Parameterregeln,
Integrationsgrenzen und den Nachbau mit `make strudel`. Prüfbericht und Messdaten
sind im Ausgabeordner enthalten; alle Ausgabedateien zusätzlich in
[`out/Modal-Body-Strudel-v2.9.1.zip`](out/Modal-Body-Strudel-v2.9.1.zip).

## Unter Windows finden

Im Explorer:

```text
\\wsl.localhost\Ubuntu\home\andreas_meisel\projects\ModalBody
```

Die Anwendung ist eine Linux-Anwendung und läuft über WSLg. Aus PowerShell lässt sie sich so starten:

```powershell
wsl -d Ubuntu -- bash /home/andreas_meisel/projects/ModalBody/start.sh
```
