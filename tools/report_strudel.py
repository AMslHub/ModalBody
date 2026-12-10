#!/usr/bin/env python3
"""Package measured evidence with the actual playback files."""
import hashlib
import json
from datetime import datetime
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'out/strudel-v2.9.1'
BUILD = ROOT / 'build/strudel'
schema = json.loads((OUT / 'modalbody-v2.9.1.json').read_text())
validation = json.loads((BUILD / 'validation.json').read_text())
browser = json.loads((BUILD / 'browser-validation.json').read_text())
benchmark = json.loads((BUILD / 'benchmark.json').read_text())
project_switch = json.loads((BUILD / 'project-switch-validation.json').read_text())
assert project_switch['initialize']['integrationSHA256'] == schema['integrationSHA256']
assert project_switch['initialize']['sourceSHA256'] == schema['sourceSHA256']
assert len(project_switch['roundTrips']) == 3
assert not project_switch['errors']
browser_log = BUILD / 'browser-validation.log'
scheduler_skips = browser_log.read_text().count('skip query: too late') if browser_log.exists() else None
assert validation['sourceSHA256'] == browser['initialize']['sourceSHA256'] == schema['sourceSHA256']
assert validation['integrationSHA256'] == browser['initialize']['integrationSHA256'] == schema['integrationSHA256']
assert benchmark['integrationSHA256'] == schema['integrationSHA256']
assert hashlib.sha256((ROOT / 'ModalBody.dsp').read_bytes()).hexdigest() == schema['sourceSHA256']
stamp = datetime.now(ZoneInfo('Europe/Berlin')).strftime('%d.%m.%Y %H:%M %Z')
n = validation['nativeComparison']
b = browser['restarted']['status']
multi = browser['multi']['restarted']['statuses']
assert {c['name'] for c in browser['pitch']} == {'names', 'midi', 'scale', 'explicit', 'grouped', 'default'}
text = f'''Modal Body V2.9.1 — Prüfbericht
Stand: {stamp}

ERZEUGTE FASSUNG
37 Klangkörper, 10 Anregungsmechanismen, MAX_BANKS=4, standardmäßig 96
Materialmoden, 6 Tonanker, 3 Cavity-Moden, 53 steuerbare Faust-Parameter.
Zusätzlich mbinstance als Routing-Steuerung für unabhängige Körper.
Normale Strudel-Noten werden automatisch als Grundfrequenz übernommen.
Der originale DSP-Quelltext wurde nicht geändert.
SHA256 ModalBody.dsp: {schema['sourceSHA256']}
Integrationshash: {schema['integrationSHA256']}

OFFLINE-PRÜFUNGEN — BESTANDEN
- Alle 370 Material/Anregungs-Kombinationen, 36 Akkorde und 52 einzelne
  Reglerwechsel wurden mit kontinuierlichem DSP-Zustand gerendert.
- Keine NaN-/Infinity-Samples. Einmalige Initialisierung; weitere init-Aufrufe
  löschen oder initialisieren den Klangkörper nicht erneut.
- Selektive Koeffizienten-Aktualisierung und vollständige Faust-Aktualisierung
  erzeugen im gesamten Prüflauf bitidentische Audiodaten.
- Gegen die vorhandene native C++-Fassung: {n['samples']} Samples verglichen.
  Maximaler absoluter Fehler: {n['maxError']:.9g}.
  RMS-Fehler: {n['rmsError']:.9g}; relativer RMS-Fehler: {n['relativeRms']*100:.7f} %.
  Das liegt im Bereich kleiner Gleitkomma-Abweichungen zwischen den Laufzeiten.
- Identische Ausgaben für Blöcke mit 1, 32, 64, 128, 257 und 512 Samples
  sowie wechselnde Blocklängen. Ein Trigger an Sample 17 beginnt exakt dort.
- Gleichzeitige/benachbarte Hits werden mit zwei Samples Abstand ausgeführt.
  Parameter stehen vor der Flanke bereit; Defaults, Prioritäten, ungültige
  Werte, späte Events, Queue-Löschung und erhaltener Nachklang wurden geprüft.
- Zwei unabhängige WASM-Speicher: blockweise verschachtelte Verarbeitung
  liefert bitidentische Ausgabe gegenüber getrennten Einzelläufen, auch bei
  gleichzeitigen Hits und unterschiedlichen Parameteränderungen.
- Instanzauswahl: Standard 0, numerische Strings, Gruppenwert, Vorrang der
  Einzelmethode und Zurückweisung ungültiger IDs geprüft.
- Automatische Notenübernahme: Priorität ausdrücklicher Frequenzangaben,
  Default-Werte, Grenzwerte und Fehlerbehandlung geprüft. Die daraus erzeugten
  MIDI-Noten-Ereignisse liefern bitidentisches Audio wie explizite Frequenzen.

ECHTER BROWSER-AUDIOWORKLET — BESTANDEN
{browser['browser']} unter Ubuntu/WSL, https://warm.strudel.cc/.
Der Browserkontext wurde für diesen Test auf 48 kHz gesetzt. Die tatsächlich
gelieferten AudioWorklet-Blöcke hatten 128 Samples.
- Prebake in den echten Warm-Einstellungen gespeichert, Seite neu geladen,
  automatische Prebake-Ausführung erfolgreich. Keine Instrumentdatei wurde
  während des Abspielens von einem separaten Server geladen.
- Alle 53 Pattern-Methoden geprüft, mbparams und symbolische Namen verwendet.
- Mini-Notation für Position und Decay, mitgeliefertes Testpattern und schnelle
  Folge von 128 Hits/s im laufenden Pattern geprüft.
- Gleichzeitiges Laden, erneutes Einfügen des Prebake, laufender Pattern-Wechsel,
  Stop und erneuter Start: jeweils dieselbe AudioWorklet-/DSP-Instanz.
- Audioausgabe mit Web-Audio-Analyser gemessen; Stop war stumm, Neustart erzeugte
  wieder Audio. Chromium lief mit aktiviertem Audioausgang.
- Im Einzelinstanz-Teil {b['events']} Ereignisse, {b['late']} verspätete Ereignisse,
  {b['nonfinite']} ungültige Audiosamples, {b['initializations']} DSP-Initialisierung.
- Zwei Körper gleichzeitig im echten AudioWorklet: getrennte Klangparameter,
  Audiosignale an beiden Analysern und kein Anregen des unbespielten Körpers.
  Mini-Notation mbinstance("0 1"), Gruppenauswahl und Einzelmethoden-Vorrang
  sowie das mitgelieferte Zwei-Instanzen-Pattern wurden ausgeführt.
- Gemeinsames und einzelnes Stoppen, erneutes Laden mit zwei gleichzeitigen
  Aufrufen, kleinere Ladeanzahl und erneuter Start geprüft: dieselben zwei
  Nodes, dasselbe kompilierte WASM-Modul, je eine DSP-Initialisierung.
  Nach dem Neustart: Körper 0 = {multi['0']['events']} Ereignisse,
  Körper 1 = {multi['1']['events']} Ereignisse; verspätet je
  {multi['0']['late']}/{multi['1']['late']}, nicht endlich je
  {multi['0']['nonfinite']}/{multi['1']['nonfinite']}.
- Ungeladene und ungültige IDs sowie unzulässige Ladeanzahlen melden Fehler.
- Direkte Notennamen, MIDI-Nummern und n(...).scale(...) ohne fmap geprüft.
  Tatsächlich an den Worklet gesendete Frequenzen kontrolliert und Audioausgabe
  gemessen. mbfrequency bzw. Gruppenfrequenz überschreiben die Note; ohne Note
  und Frequenz gilt weiterhin der Faust-Standard. Keine Neuinitialisierung.
- Projektwechsel: tatsächliche Warm-Reset-Funktionen für Master und Sound-Liste
  ausgeführt, anderes Projekt mit Sinus-Synth abgespielt und zurückgewechselt.
  Drei Hin-/Rückwechsel bei 48 kHz, beide Modal-Body-Körper geprüft: Audio am
  jeweils NEUEN Master, wiederhergestellte Sound-Anmeldung, dieselben Nodes und
  je eine DSP-Initialisierung. Sechs gleichzeitige Ladeaufrufe erzeugten keine
  zusätzlichen Master-Verbindungen. Ein reiner Master-Reset während laufender
  Musik wurde bereits beim nächsten Trigger ohne neuen Ladeaufruf repariert.
  Separater Testlauf, direkter Reset-Aufruf statt automatisierter Projektwahl.
- Keine JavaScript-/Worklet-Fehlermeldungen im abschließenden Lauf.
- Strudel-Scheduler-Auslassungen im Konsolenprotokoll: {scheduler_skips if scheduler_skips is not None else 'nicht erfasst'}.
  Diese vor der Worklet-Queue ausgelassenen Abfragen sind nicht im late-Zähler
  enthalten. Die Prüfung garantiert keine verlustfreie Wiedergabe unter Last.

RECHENAUFWAND BEI 48 kHz
Rechner: {benchmark['cpu']}; WSL/Linux; {benchmark['node']}.
Offline-Wallclock-Messung, jeweils 2 Sekunden Aufwärmphase und danach
4 Sekunden Audio. Die Werte enthalten Betriebssystem-Unterbrechungen.
Sie sind keine Messung der gesamten Browserlast und kein Underrun-Zähler.

Fall | Block | Budget ms | Mittel ms | p99 ms | Maximum ms | Mittel/Budget | Überschreitungen
'''
for c in benchmark['cases']:
    text += (f"{c['name']} | {c['block']} | {c['deadlineMs']:.3f} | {c['meanMs']:.3f} | "
             f"{c['p99Ms']:.3f} | {c['maxMs']:.3f} | {c['averageBudgetPercent']:.1f}% | "
             f"{c['overDeadline']}/{c['blocks']}\n")
two = next(c for c in benchmark['cases'] if c['instances'] == 2)
four = next(c for c in benchmark['cases'] if c['instances'] == 4)
text += (f"\nZwei Körper: im Mittel {two['averageBudgetPercent']:.1f}% des Blockbudgets, "
         f"{two['overDeadline']}/{two['blocks']} Überschreitungen.\n"
         f"Vier Körper: im Mittel {four['averageBudgetPercent']:.1f}% des Blockbudgets, "
         f"{four['overDeadline']}/{four['blocks']} Überschreitungen.\n")
if four['averageBudgetPercent'] >= 100:
    text += 'Vier Körper überschreiten hier bereits im Mittel das Zeitbudget und sind auf diesem Messsystem nicht echtzeitfähig.\n'
text += '''
Einordnung: Für mehrere Körper zählt die Summe ihrer Rechenzeiten gegen EIN
Audioblock-Budget. Die Mehrinstanz-Fälle messen deshalb die gemeinsame Zeit,
nicht ein separates Budget pro Körper. Weitere Browser-Instrumente und Effekte
benötigen zusätzliche Reserve. Die genauen Überschreitungen stehen oben;
gemittelte Reserve garantiert keine harte Echtzeit unter jeder Systemlast.
Die Browser-Prüfung mit zwei Körpern bei 128 Samples bestand. 96 Moden bleiben
pro Körper standardmäßig aktiv. Jede geladene Instanz rechnet auch bei Stille
weiter und belegt 16 MiB WASM-Speicher zuzüglich Browser-/Host-Verwaltung.

VORGENOMMENE ÄNDERUNGEN
- Bestehenden modularen DSP-Signalfluss in einen persistenten C/WASM-Host
  übertragen; gleiche Reihenfolge der Summierung und Verarbeitung.
- Faust-C-Ausgabe mit externen Kontrollberechnungen und exakt abgeleiteten
  Abhängigkeiten: HIT berechnet keine unveränderten Resonatorfrequenzen neu.
- WebAssembly-SIMD, definierter Integer-Überlauf für Faust-Zufallszahlen,
  keine Fast-Math-Option und keine zusätzliche Änderung der Syntheseformeln.
- AudioWorklet mit variabler Blocklänge, Queue, Sample-Segmentierung und
  atomarer Parameterübernahme vor dem Trigger ergänzt.
- 53 Strudel-Methoden, mbparams, Namen/Aliasse, Default-Regeln, Initialisierungs-
  Cache und Start/Stop-Anbindung ergänzt. Ein Master-Anschluss pro Körper.
- Mehrinstanz-Erweiterung: vorgeladener Pool mit IDs 0..7, mbinstance und
  mbparams.instance, getrennte WASM-Speicher und AudioWorklet-Nodes. Kompiliertes
  Modul wird geteilt; keine Instanzerzeugung beim Trigger. Bestehende Einzel-
  instanz-Aufrufe bleiben kompatibel. Status zeigt aktuelle Parameter und ID.
  Globale Stop/Resume-Funktionen betreffen alle Körper; getInstance(id) erlaubt
  Einzelsteuerung. Kleinere Ladeanzahlen entfernen keine bestehenden Körper.
  Diese Erweiterung ändert weder Faust-DSP noch WASM-Synthesebinärdatei.
- Automatische note()-Anbindung: Strudels getFreq() rechnet Noten vor dem
  Einreihen des Ereignisses in Hertz um. Ausdrückliche Modal-Body-Frequenzen
  haben Vorrang. Kein zusätzlicher Code im Pattern und keine DSP-Änderung.
- Projektwechsel-Korrektur: erneute Sound-Anmeldung bei jedem Ladeaufruf und
  privater Ausgangsknoten pro Körper. Neuer Warm-Master wird beim Laden,
  Fortsetzen und vor einem Trigger erkannt; nur die Route wird neu verbunden.
  Keine DSP-Neuinitialisierung und keine Änderung von Faust oder WASM.
- Kopierbaren Prebake inklusive WASM/Schema/Worklet erzeugt. Eingebettete
  Zeichenketten verwenden einfache Anführungszeichen, damit Warm sie nicht
  als Mini-Notation interpretiert. Kein zusätzlicher Laufzeitserver.

GRENZEN UND NOCH NICHT PRAKTISCH GEPRÜFT
- Keine Prüfung im bestehenden persönlichen Browserprofil des Nutzers,
  in Windows-Chrome/Edge, Firefox, Safari oder auf Mobilgeräten.
- Zwei Instanzen im Browser geprüft, vier offline vermessen; fünf bis acht
  nicht praktisch geprüft. Erstmaliges Laden weiterer Instanzen während
  laufender Musik ist kein garantierter störungsfreier Vorgang. Vorladen bei
  gestopptem Pattern; spätere Wiederverwendung benötigt keine Initialisierung.
- Andere echte AudioWorklet-Quantengrößen als 128 wurden nicht vom Browser
  geliefert; kleine, große und wechselnde Blöcke sind offline geprüft.
- Keine stundenlange Session und keine subjektive Hörprüfung sämtlicher
  Material-/Anregungskombinationen. Keine physische Lautsprecher-Messung und
  kein Betriebssystem-Loopback-Nachweis für lückenlose Geräteausgabe.
- Master-Erkennung verwendet Warms getSuperdoughAudioController().output.
  destinationGain und connectToDestination(). Bei Änderungen dieser internen
  Warm-Schnittstelle muss die Integration erneut geprüft werden.
- Neuer/geschlossener AudioContext und Wiederanlauf nach einem Worklet-Absturz
  wurden nicht praktisch getestet. Reguläres wiederholtes Laden und Stop/Start
  mit gleichem AudioContext wurden geprüft.
- Samplegenauigkeit gilt für rechtzeitig eingegangene Ereignisse. Eine blockierte
  Haupt- oder Audio-Thread-Ausführung kann zu später Verarbeitung führen.
- Die monophone Integration verwendet keine Strudel-Effektketten pro Note.
  gain/room/lpf/pan/orbit/ADSR und Strudels Audioexport sind nicht implementiert.
  Alle Faust-Klangregler bleiben über mb... verfügbar. Gruppenwerte als feste
  Zahlen oder einfach zitierte Namen angeben; Mini-Notation über Einzelmethoden.

NACHBAU UND ROHDATEN
Siehe strudel/README.md im Projekt. Die Datei modalbody-validation.json enthält
die vollständigen Prüfergebnisse und Messwerte. SHA256SUMS identifiziert die
ausgelieferten Dateien. Die DSP-Quelle blieb unverändert.
'''
(OUT / 'Modal-Body-Pruefbericht-v2.9.1.txt').write_text(text)
(OUT / 'modalbody-validation.json').write_text(json.dumps({
    'created': stamp, 'offline': validation, 'browser': browser, 'benchmark': benchmark,
    'browserSchedulerSkippedQueries': scheduler_skips, 'projectSwitch': project_switch,
}, indent=2) + '\n')
files = sorted(p for p in OUT.iterdir() if p.is_file() and p.name != 'SHA256SUMS')
(OUT / 'SHA256SUMS').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.name+'\n' for p in files))
archive = ROOT / 'out/Modal-Body-Strudel-v2.9.1.zip'
with ZipFile(archive, 'w', ZIP_DEFLATED) as z:
    for p in sorted(OUT.iterdir()):
        if p.is_file(): z.write(p, 'Modal-Body-Strudel-v2.9.1/' + p.name)
print('Created', archive)
