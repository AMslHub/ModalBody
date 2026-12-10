# Modal Body V2.9.1 für Strudel Warm

Der Prebake bindet die unveränderte `ModalBody.dsp` als dauerhaft laufende,
unabhängige Klangkörper ein. Alle 37 Materialprofile, zehn Anregungen, vier Banks mit
standardmäßig 96 Materialmoden, sechs Tonanker und drei Cavity-Moden bleiben
erhalten. Keine neue Instanz und kein Löschen der Filterzustände pro Anschlag.

## Benutzung

Die auslieferbaren Dateien liegen in `out/strudel-v2.9.1/`:

- `Modal-Body-Prebake-v2.9.1.txt`: gesamten Inhalt in Warm → Settings → Prebake
  einfügen, speichern und einmal neu laden.
  Beim Update den bisherigen Modal-Body-Prebake vollständig ersetzen.
- `Modal-Body-Testpattern-v2.9.1.txt`: im Pattern-Editor ausführen; weitere
  Beispiele sind auskommentiert.
- `Modal-Body-Multi-Testpattern-v2.9.1.txt`: ausführbares Beispiel mit zwei
  unabhängigen Körpern über `.mbinstance(0)` und `.mbinstance(1)`.
- `Modal-Body-Noten-Testpattern-v2.9.1.txt`: Melodie mit normalem `note()`,
  automatisch in die Grundfrequenz des Klangkörpers umgerechnet.
- `Modal-Body-Parameter-v2.9.1.txt`: sämtliche 53 Methoden, Faust-Defaults,
  Grenzen, Symbolnamen, Timing- und Bedienungsregeln.
- `modalbody-v2.9.1.wasm` und `modalbody-v2.9.1.json`: separat nutzbare
  Binärdatei und Beschreibung des gemeinsamen Hosts.
- `Modal-Body-Pruefbericht-v2.9.1.txt`: Messungen, Änderungen und Testgrenzen.

```js
await globalThis.loadMyModalBody()
s("modalbody*4")
  .mbparams({material:'steelplate', excitation:'particle', volume:0.4})
  .mbposition("0.2 0.7 0.4")
  .mbdecay("<0.5 1.8>")
```

Der Prebake enthält sämtliche Instrumentdateien. Er verwendet weder `fetch`
noch CDN-Imports und braucht keinen eigenen Server. Strudel Warm selbst muss
natürlich erreichbar sein. Wiederholte Pattern-Ausführung mit derselben
Initialisierungszeile benötigt keinen Reload. `.mbparams()` setzt feste Werte;
Mini-Notation wird über die einzelnen Methoden verwendet.

Auch beim Wechsel zu einem anderen Warm-Projekt und zurück bleibt die
Initialisierungszeile im Modal-Body-Projekt erforderlich. Sie stellt die
Sound-Anmeldung wieder her und verbindet die vorhandenen Körper mit dem aktuellen
Master-Ausgang. Ein Browser-Reload ist dafür nicht nötig; DSP-Speicher und
Resonatorzustände bleiben erhalten. Die Ausgangsverbindung wird zusätzlich vor
jedem Anschlag geprüft. Wiederholtes Laden erzeugt keine doppelten Verbindungen.

Notennamen funktionieren direkt, ohne `fmap`:

```js
await globalThis.loadMyModalBody()
$: note("c3 e3 g3 c4").s("modalbody").mbmaterial("marimba").mbvolume(0.2)
```

Auch MIDI-Notennummern und `n(...).scale(...)` werden über Strudels `getFreq()`
übernommen. Die Priorität ist `.mbfrequency()` vor Frequenz in `.mbparams()`
vor `.note()` vor Faust-Standardwert. Die Umrechnung erfolgt auf dem Hauptthread
vor dem Einreihen des Ereignisses; der AudioWorklet erhält fertige Hertzwerte.
Die Frequenzgrenzen und die monophone Arbeitsweise pro Körper gelten weiterhin.

Mehrere Körper vor dem Abspielen laden und pro Spur auswählen:

```js
await globalThis.loadMyModalBody({instances: 2})
stack(
  s("modalbody*4").mbinstance(0).mbmaterial('steelplate').mbvolume(0.15),
  s("modalbody*3").mbinstance(1).mbmaterial('wood').mbvolume(0.15)
)
```

Ohne Auswahl gilt Instanz 0. `.mbparams({instance:1})` ist ebenfalls möglich;
eine explizite `.mbinstance()` hat Vorrang und unterstützt Mini-Notation.
Die Anzahl darf 1..8 betragen, IDs 0..7. Ungeladene IDs erzeugen einen Fehler;
es gibt keine Instanzerzeugung im Trigger-Callback. Wiederholtes Laden erhält
bestehende Körper und ergänzt fehlende. Kleinere Anzahlen entfernen keine.

Jede Instanz besitzt getrennten Speicher (16 MiB WASM zuzüglich Browserverwaltung),
Parameter, Queue und Nachklang. Kompiliertes WASM und Worklet-Modul werden geteilt.
CPU-Bedarf steigt ungefähr mit der Anzahl, auch in Spielpausen. Zum Reduzieren
der geladenen Anzahl neu laden und weniger Körper initialisieren. Weitere Körper
bei gestopptem Pattern laden, da die erstmalige Initialisierung den Audio-Thread
belastet. Zwei Instanzen wurden im Browser geprüft, vier offline vermessen;
fünf bis acht sind nicht praktisch geprüft. Ausgänge werden ohne automatische
Pegelkorrektur addiert; deshalb `mbvolume` entsprechend reduzieren.

Einzelne mb-Methoden überschreiben die Gruppe. Jedes Ereignis erhält für seine
nicht gesetzten Parameter die Faust-Defaults; eine vorhandene Note liefert
die Frequenz, wenn sie nicht ausdrücklich gesetzt wurde. Einstellungen wirken auf den
ausgewählten Körper, einschließlich seines Nachklangs. Spuren mit derselben ID
teilen sich einen monophonen Körper. Die normale Strudel-Stop-Taste
und `modalBody.stop()` sind angebunden; sie blenden alle Ausgänge aus und stoppen
zukünftige Trigger, ohne den DSP-Zustand zu löschen.
`modalBody.getInstance(1).stop()/resume()` steuert einen einzelnen Ausgang.
`await modalBody.statusAll()` zeigt alle Körper; `status()` zeigt weiterhin ID 0.

**Integrationsgrenzen:** Strudels Effektketten pro Note (`gain`, `room`, `lpf`,
`pan`, `orbit`, ADSR usw.) und der Strudel-Audioexport werden nicht angewendet.
Jeder Ausgang ist einmal mit dem Master verbunden. Lautstärke,
Tonhöhe und Klang werden mit den mb-Methoden gesteuert. Die Parameterdatei
erläutert diese Regeln sowie zwei Samples Mindestabstand für kollidierende Hits.

## Änderungen gegenüber der Desktop-Anbindung

1. Der bestehende Modulbau aus `tools/build_dsp.py` wird wiederverwendet.
   `ModalBody.dsp` und die acht erzeugten DSP-Gleichungssätze bleiben unverändert.
2. Faust übersetzt die Module nach C mit `-ec`. Die unveränderten
   Koeffizienten-Ausdrücke werden aus der Audioschleife herausgenommen.
3. Der Generator leitet aus den C-Ausdrücken die Parameterabhängigkeiten ab.
   Er berechnet bei Änderungen nur die betroffenen Koeffizienten. Eine unbekannte
   Generatorstruktur führt zum Build-Abbruch. Ein vollständiger Kontrollpfad
   steht mit `MB_FULL_CONTROLS=1` für den Vergleich zur Verfügung.
4. `src/engine.c` reproduziert die Reihenfolge der Summierung und Verarbeitung
   aus `../src/ModalBody.hpp`, mit persistenten Instanzen und festen Puffern.
   Die Koeffizienten werden vor dem Anschluss des AudioWorklet vorbereitet.
5. WASI SDK/Clang erzeugt ein eigenständiges WASM-Modul ohne Imports und ohne
   WASI-Laufzeit im Browser: `-O3 -fwrapv -msimd128 -ffp-contract=off`, kein
   `fast-math`. `-fwrapv` erhält das Wrap-Verhalten der Faust-Zufallszahlen.
6. `renderer.mjs` teilt die tatsächlichen Ausgabeblöcke an Ereignisgrenzen,
   übernimmt sämtliche Parameter und erzeugt anschließend eine HIT-Flanke.
   Rechtzeitig empfangene Events sind auf das Sample ausgerichtet. Späte Events
   werden sofort gespielt und gezählt. Große Blöcke werden intern unterteilt.
7. `prebake.js` registriert Methoden einmal, den Sound bei jedem Laden, und hält einen Pool
   unabhängiger Instanzen pro aktivem AudioContext. `mbinstance` ergänzt die
   53 Klangregler um die Auswahl des Körpers. Gleichzeitige Ladeaufrufe teilen
   laufende Initialisierungen; jede Instanz hat eine Verbindung zum aktuellen Master.
   Nach Warms Master-Reset wird nur die Ausgangsroute erneuert. Dafür verwendet
   die Integration `getSuperdoughAudioController().output.destinationGain` zur
   Erkennung eines neuen Ausgangs und `connectToDestination()` zum Anschließen.
   Diese Warm-Schnittstellen müssen bei zukünftigen Änderungen erneut geprüft
   werden. Der Warm-Scheduler-
   Callback für Start/Stop wird ergänzt; sein ursprünglicher Callback bleibt
   erhalten. Wiederholtes Laden leert anstehende Ereignisse und öffnet die
   Ausgänge wieder, ohne die Filterzustände zurückzusetzen.
8. `pack_strudel.py` bettet WASM, Worklet und Schema in den kopierbaren Text ein
   und erzeugt Beispiele und Parameterdokumentation. Ein Integrationshash
   verhindert das unbemerkte Mischen verschiedener Builds in einer Sitzung.
9. `parameters.mjs` übernimmt Strudel-Noten automatisch als Frequenz, sofern
   keine der Modal-Body-Frequenzangaben gesetzt wurde. DSP und WASM bleiben
   bei dieser Erweiterung unverändert.

Die separate JSON-Datei ist das Schema dieses modularen Hosts, keine Factory-
JSON für `@grame/faustwasm`. Es wurde kein passender LPG-Drum-Prebake im
Arbeitsbereich gefunden; die Integration wurde gegen die tatsächliche Warm-API
geprüft. Der bekannte Kopieren–Speichern–Reload-Ablauf bleibt erhalten.

## Reproduzierbar bauen

Voraussetzungen: Faust 2.81.10, Python 3, Make, Faust-C-Header sowie WASI SDK 34.
Für Tests zusätzlich Node.js (geprüft: 24.23.0) und ein C++17-Compiler.

```sh
export WASI_SDK_PATH=/pfad/zu/wasi-sdk-34.0-x86_64-linux
make strudel
make strudel-test NODE=/pfad/zu/node
make strudel-benchmark NODE=/pfad/zu/node
```

Ohne `WASI_SDK_PATH` wird `build/strudel-tools/wasi-sdk-34.0-x86_64-linux`
verwendet. Toolchain-Download:
<https://github.com/WebAssembly/wasi-sdk/releases/tag/wasi-sdk-34>.
Das hier verwendete Linux-x86_64-Archiv hatte SHA256
`b761e3a0721dbae9c09a0059e5fdb2bf917d1b4a8a7b430fb3b5aafb0984b2c4`.
`make clean` entfernt wie bisher den gesamten `build/`-Ordner, also auch eine
dort abgelegte Toolchain. Die ausgelieferten Dateien liegen außerhalb davon.

`strudel-test` prüft die tatsächliche WASM-Datei gegen den vollständigen
Koeffizientenpfad und gegen die bestehende Desktop-C++-Implementierung. Die
Block- und Schedulingtests verwenden denselben Renderer wie der AudioWorklet.
`benchmark.mjs` misst nach Aufwärmen verschiedene Blockgrößen, Triggerfolgen
und die gemeinsame Rechenzeit von zwei bzw. vier Instanzen pro Audioblock.
CPU-intensive Prüfungen und Browser-Audiotests nacheinander ausführen.

`strudel/tests/browser.mjs` verwendet Playwright aus
`build/strudel-tools/node_modules/`. Geprüft wurde Playwright 1.65.2 mit Chromium
159. Der Test nutzt ein temporäres Browserprofil, speichert den Prebake in
Warm, lädt neu und prüft reale Pattern-Ausführung, AudioWorklet-Ausgabe und
Start/Stop, zwei unabhängige Körper, Routing, einzelne Stummschaltung und
wiederholtes Laden ohne doppelte Instanzen. Der Importpfad zu Warms Settings-Modul ist versionsabhängig und
betrifft ausschließlich den Test. Bei einem Warm-Update gegebenenfalls anpassen.

`strudel/tests/project-switch.mjs` prüft zusätzlich die tatsächlichen
Reset-Funktionen des Warm-Projektwechsels: Master-Neuaufbau, leere Sound-Liste,
anderes Projekt mit Sinus-Synth und Rückkehr. Drei Hin-/Rückwechsel, beide
Modal-Body-Instanzen, Audio am jeweils neuen Master, erhaltene DSP-Nodes und
fehlende doppelte Verbindungen bei sechs gleichzeitigen Ladeaufrufen werden
geprüft. Der Test ruft den Reset-Ablauf direkt auf; er automatisiert keine
Projektwahl per Mausklick im persönlichen Browserprofil.

```sh
PLAYWRIGHT_BROWSERS_PATH="$PWD/build/strudel-tools/browsers" \
  /pfad/zu/node strudel/tests/browser.mjs
# Mit derselben Browser-Umgebung anschließend:
/pfad/zu/node strudel/tests/project-switch.mjs
```

Auf dieser WSL-Installation liegen zusätzlich Chromium-Laufzeitbibliotheken
in `build/strudel-tools/libs/usr/lib/x86_64-linux-gnu`; diesen Ordner bei Bedarf
in `LD_LIBRARY_PATH` aufnehmen. Ergebnisse liegen in `build/strudel/`.

## Primäre API-Referenzen

- [Strudel: eigene Sounds](https://strudel.cc/technical-manual/sounds/)
- [Strudel Warm](https://warm.strudel.cc/)
- [AudioWorkletProcessor.process: Blocklänge und Lebensdauer](https://developer.mozilla.org/en-US/docs/Web/API/AudioWorkletProcessor/process)
- [Faust-Compileroptionen](https://faustdoc.grame.fr/manual/options/)

Getestete und noch nicht praktisch geprüfte Eigenschaften sowie konkrete
Leistungswerte stehen im mitgelieferten Prüfbericht. Offline-Messungen sind
kein Nachweis für garantiert aussetzerfreie Wiedergabe auf jedem Rechner.
