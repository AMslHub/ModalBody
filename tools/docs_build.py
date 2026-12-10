#!/usr/bin/env python3
"""Build the self-contained /docs GitHub Pages PWA from checked-in DSP metadata."""
import hashlib
import html
import json
from pathlib import Path
import re
import shutil
import struct
import zlib

from docs_content import EXAMPLES, INSTRUMENTS, PARAMETERS

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
DOC_VERSION = "1.0.0"
schema = json.loads((ROOT / "out/strudel-v2.9.1/modalbody-v2.9.1.json").read_text())
source = (ROOT / "ModalBody.dsp").read_text()
VERSION = re.search(r'declare version "([^"]+)"', source)[1]
assert VERSION == schema["version"]
assert hashlib.sha256(source.encode()).hexdigest() == schema["sourceSHA256"]
assert set(PARAMETERS) == {p["key"] for p in schema["parameters"]}
assert len(INSTRUMENTS) == 37 and len(schema["parameters"]) == 53
e = lambda x: html.escape(str(x), quote=True)


def block(code):
    return f'<div class="codebox"><button class="copy" type="button">Kopieren</button><pre><code>{e(code)}</code></pre></div>'


def search(tag, id, title, body, cls=""):
    return f'<{tag} id="{id}" class="{cls}" data-search data-title="{e(title)}">{body}</{tag}>'


def figure(photo):
    return (f'<figure class="photo"><img src="{e(photo["path"])}" width="700" height="480" loading="lazy" '
            f'alt="{e(photo["subject"])} – Referenzfotografie">'
            f'<figcaption>{e(photo["subject"])} · {e(photo["author"])} · '
            f'<a href="{e(photo["source"])}">Quelle</a> · '
            f'<a href="{e(photo["licenseURL"])}">{e(photo["license"])}</a>. '
            'Referenzfoto des realen Instruments.</figcaption></figure>')


PHYSICS = [
("modal", "Von der Schwingung zum Klang", '''<p>Modale Synthese zerlegt einen schwingenden Körper in Resonanzen. Jede Mode besitzt Frequenz, Dämpfung und Anregungsgewicht. Ihre Summe ergibt den Klang. Eine gebräuchliche kontinuierliche Beschreibung lautet:</p>
<div class="formula">q̈ₖ + 2σₖq̇ₖ + ωₖ²qₖ = bₖu(t)<br>y(t) = Σ aₖqₖ(t)</div>
<p>qₖ ist die modale Auslenkung, σₖ die Dämpfung, ωₖ die Eigenkreisfrequenz und bₖ die Ankopplung des Anschlags. Das ist eine Grundlagenbeschreibung; Modal Body verwendet dafür diskrete Resonatoren und gestaltete Koeffizienten. <a href="https://dsprelated.com/freebooks/pasp/State_Space_Modal_Synthesis.html">Julius O. Smith: State Space to Modal Synthesis</a>.</p>'''),
("quadratur", "Der Resonator in V2.9.1", '''<p>Ein Zustandspaar wird pro Sample gedreht und verkleinert. Die Implementierung entspricht einer komplexen Polrotation mit Anregung beider Zustände:</p>
<div class="formula">z[n+1] = r · exp(jθ) · z[n] + u[n]<br>θ = 2πf / fₛ ··· r = exp(−1 / (τfₛ))</div>
<p>Im Quelltext wird die Zeitkonstante in Millisekunden angegeben: r = exp(−1000 / (ms · fₛ)). Nach τ ist die freie Amplitude auf 1/e abgesunken; eine T₆₀-Zeit beträgt etwa 6,91τ. Die Filter sind linear. Bloom und Crash ergänzen nichtlineare Anregung zwischen Gruppen; sie machen die Rotation nicht zu einer zeitvariablen oder nichtlinearen Frequenzsimulation.</p>'''),
("frequenzen", "Material, Harmonik und Akkord", '''<p>Die Frequenzreferenz ist f₀ = Frequency / Size. Materialverhältnisse rₖ ergeben zunächst fₖ = f₀rₖ. Im Harmonic-Modus interpoliert die Software linear zu gerundeten ganzzahligen Verhältnissen:</p>
<div class="formula">r′ = r + H · (max(1, round(r)) − r)</div>
<p>Im Chord-Modus erfolgt die Bewegung dagegen in Halbtönen: r′ = r · 2^(H · Δs / 12). Akkordtyp, Voicing, Umkehrung, Spreizung und statische Verstimmung bestimmen das Ziel Δs. Die eigenständigen Tonanker behalten ihre Zielstimmung, während Materialresonanzen umgestimmt werden. Das Labor zeigt ausdrücklich den Harmonic-Modus.</p>'''),
("nachklang", "Warum hohe Moden schneller verklingen", '''<p>Das Materialprofil enthält relative modale Lebensdauern Lₖ. Decay, Decay Tracking und Damping verändern diese. Die tatsächliche Formel des Materialpfads lautet:</p>
<div class="formula">τₖ[ms] = max(3, 350 · Decay · Lₖ · T / (1 + 0,12 · Damping · rₖ))<br>T = clamp((110 / f₀)^Tracking, 0,125, 8)</div>
<p>Brightness verändert zusätzlich die spektrale Gewichtung mit rₖ^(2(Brightness − 0,5)). Darum sind Anschlaghelligkeit, Materialhelligkeit und Ausschwingzeit unterschiedliche Dinge. Die Regler sind musikalische Faktoren und keine vollständige Messung von Elastizität oder Materialverlusten.</p>'''),
("membran", "Membranen und Bessel-Funktionen", '''<p>Für eine ideale kreisförmige, am Rand fixierte Membran haben die radialen Moden die Form Jₘ(αₘₙr/R). αₘₙ sind Nullstellen der Bessel-Funktion. Die Frequenzverhältnisse sind im Allgemeinen nicht ganzzahlig; das unterscheidet ein Fell von der idealen Saite.</p>
<div class="formula">φₘₙ(r,ϑ) = Jₘ(αₘₙr/R) · cos(mϑ)<br>fₘₙ / f₀₁ = αₘₙ / α₀₁</div>
<p>Modal Body interpoliert vorberechnete, normierte radiale Tabellen für ausgewählte Moden von Djembe, Taiko, Frame Drum und Snare Drum. Vorzeichenwechsel über Knotenkreise bleiben erhalten. Strike Amount und Bessel Amount bestimmen die Mischung. Das Positionsdiagramm zeigt die ideale Grundmode J₀(2,4048r/R), nicht den vollständigen Synthesizer.</p>
<p><a href="https://www.acs.psu.edu/drussell/demos/membranecircle/circle.html">Daniel A. Russell, Penn State: Vibrational Modes of a Circular Membrane</a>. Die Diagramme dieser Dokumentation sind eigene Berechnungen; es werden keine Animationen dieser Quelle übernommen.</p>'''),
("saite", "Steife und präparierte Saiten", '''<p>Die ideale Saite hat ganzzahlige Teiltonverhältnisse. Steifigkeit verschiebt vor allem obere Teiltöne nach oben. Der DSP verwendet bei den IDs 22–24:</p>
<div class="formula">fₙ / f₁ = n · √((1 + Bn²) / (1 + B))</div>
<p>B wird profilabhängig skaliert: Hammered Strings 1×, Plucked Strings 0,15×, Prepared Piano 2× String Stiffness. Das präparierte Klavier erhält zusätzlich feste Teiltonverschiebungen in Cent. Hammeranregung ist ein Geschwindigkeitsimpuls; die Zupfkomponente ein Auslenkungsimpuls mit zusätzlicher 1/n²-Gewichtung. Das ist keine dynamische Simulation beweglicher Präparationsobjekte.</p>'''),
("luft", "Luftsäulen und Hohlräume", '''<p>Bei einem ideal offenen Rohr mit Länge L entstehen Druckmoden bei fₙ = nc/(2L), beim einseitig geschlossenen Rohr bei fₙ = (2n−1)c/(4L). Der DSP setzt diese Verhältnisse in der Hauptbank um; Endkorrekturen und Strömung werden nicht berechnet. Frequency bleibt eine frei wählbare Referenz statt einer Eingabe in Metern.</p>
<p>Ein belüfteter Hohlraum kann eine Helmholtz-Resonanz tragen. Bei fester Öffnung A und effektiver Halslänge Lₑ lautet die ideale Beziehung:</p>
<div class="formula">fH = c/(2π) · √(A / (V · Lₑ))</div>
<p>Die drei Cavity-Moden des Projekts verwenden die vereinfachte Volumenskalierung fCavity = f₀ · Profilverhältnis / √Cavity Size. Die weiteren Luftmoden sind phänomenologisch gestaltet. Es gibt keinen gekoppelten Membran-Luft-Löser. Beide Air-Tube-Profile haben in der Cavity-Bank Pegel null.</p>'''),
("signalweg", "Signalweg, Mitschwingen und Schutz", '''<div class="signal-flow"><span>Anschlag / Kontakt</span><span>Materialmoden · Bloom · Crash</span><span>Stereo-Pickup</span><span>+ Tonanker + Cavity</span><span>Pegel · Sättigung · Limiter · Safety-Clip</span></div>
<p>Ein Monoabgriff des Materialklangs vor Volume regt die vorhandenen sechs Tonanker sympathisch an. Es gibt keine Rückführung der Tonanker in den Materialkörper. Sei M der Sympathetic Mix und H die Harmonicity, dann ist die direkte Anregung proportional zu (1−M)H und die sympathische zu M. Die normalisierte Anregungsmischung und der effektive Bankpegel werden im DSP gemeinsam angepasst.</p>
<p>Alle Körper besitzen bis zu 96 Materialmoden, dazu sechs Tonanker und drei Cavity-Resonanzen. Nicht jedes Profil nutzt jeden Anteil hörbar. Frequenzen werden zwischen 20 Hz und 0,45fₛ begrenzt; eine zusätzliche obere Überblendung dämpft Moden nahe dieser Grenze. Der abschließende Safety-Clip nähert sich 0,98 an und bleibt auch bei abgeschaltetem Limiter aktiv.</p>'''),
]


def icon(size):
    # Original programmatic symbol: orange modal contours on midnight blue.
    rows = bytearray()
    for y in range(size):
        rows.append(0)
        for x in range(size):
            px, py = (x-size/2)/size, (y-size/2)/size
            radius = (px*px+py*py)**0.5
            line = any(abs(radius-r) < 0.012 for r in (.16,.25,.34))
            wave = abs(py - .085*__import__('math').sin(px*23)) < .018 and abs(px)<.36
            color = (251,135,81,255) if line or wave else (19,26,43,255)
            rows.extend(color)
    def chunk(t, data):
        return struct.pack('>I',len(data))+t+data+struct.pack('>I',zlib.crc32(t+data)&0xffffffff)
    data = b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b'')
    (DOCS / f'assets/icons/icon-{size}.png').write_bytes(data)


def main():
    photos = json.loads((DOCS / 'assets/photos/credits.json').read_text())
    photo_map = {p['key']:p for p in photos}
    material = next(p for p in schema['parameters'] if p['key']=='material')
    # Preserve the exact UI labels, not just lower-case Strudel aliases.
    menu = re.search(r'material = nentry\(".*?menu\{(.*?)\}',source)[1]
    names = {int(i):name for name,i in re.findall(r"'([^']+)':(\d+)",menu)}
    symbols = {i:next(k for k,v in material['symbols'].items() if v==i) for i in range(37)}
    ratios = [[1.0]*37]
    for k in range(2,9):
        values = [float(v) for v in re.search(rf'r{k} = pickBody\((.*?)\);',source,re.S)[1].replace('\n','').split(',') if v.strip()]
        assert len(values)==37
        ratios.append(values)
    atlas=[]; cards=[]; details=[]
    for id, category, character, physical, tip, photo_key in INSTRUMENTS:
        name=names[id]; slug=f'instrument-{id}'
        frequency = 220 if id in (22,23,24,25,26,27,28,33,34) else 110
        preset={'material':id,'frequency':frequency,'volume':0.45,'harmonicity':0,'excitation':0,'auto':0}
        # A common dry reference; advanced settings are explored separately.
        atlas.append({'id':id,'name':name,'symbol':symbols[id],'category':category,'character':character,
                      'ratios':[r[id] for r in ratios], 'preset':preset, 'audio':f'assets/audio/body-{id:02}.wav'})
        art=(f'<img src="{e(photo_map[photo_key]["path"])}" alt="{e(name)}" loading="lazy" width="400" height="240">'
             if photo_key else '<svg viewBox="0 0 300 160" aria-hidden="true"><ellipse cx="150" cy="80" rx="85" ry="46"/><ellipse cx="150" cy="80" rx="60" ry="33"/><ellipse cx="150" cy="80" rx="32" ry="18"/><path d="M30 80 Q60 30 90 80 T150 80 T210 80 T270 80"/></svg>')
        cards.append(f'<a class="instrument-card" href="#{slug}" data-category="{e(category)}" data-name="{e(name+" "+character)}"><div class="card-art hue-{id%4}">{art}</div><div class="card-body"><span class="eyebrow">{e(category)} · ID {id:02}</span><h3>{e(name)}</h3><p>{e(character)}</p><span class="text-link">Entdecken &amp; anhören</span></div></a>')
        exact='Die acht angezeigten Verhältnisse sind die primären r₁…r₈ aus dem DSP. Zusätzliche Moden, Steifigkeit, Stimmung und Pegelgewichtung sind hier nicht eingerechnet.'
        if id in (22,23,24): exact='Die Tabelle zeigt die Grundwerte r₁…r₈. Im hörbaren Saitenmodell kommen die dokumentierte Steifigkeit und bei Prepared Piano feste Cent-Verschiebungen hinzu.'
        if id in (33,34): exact='Bei Harmonicity 0 gelten die hier gezeigten idealen Luftsäulenverhältnisse; jede weitere Mode besitzt ihre eigene Ordnung.'
        code=f'''await globalThis.loadMyModalBody()
s("modalbody*2").mbmaterial('{symbols[id]}')
  .mbfrequency({frequency}).mbharmonicity(0).mbvolume(0.25)'''
        body=f'''<nav class="breadcrumbs" aria-label="Atlas-Navigation"><a href="#atlas">Alle Klangkörper</a><span>{e(category)}</span></nav>
<div class="section-heading"><div><span class="eyebrow">Klangkörper {id:02} / 36</span><h2>{e(name)}</h2><p class="lead">{e(character)}</p></div><span class="tag">{e(symbols[id])}</span></div>
<div class="detail-columns"><div><h3>Physikalische Idee</h3><p>{e(physical)}</p><h3>Im Instrument ausprobieren</h3><p>{e(tip)}</p><p class="notice">Gestaltetes modales Profil, sofern nicht ausdrücklich als ideale Formel beschrieben. Die Fotografie zeigt ein reales Referenzinstrument; der Klang ist synthetisiert.</p></div><div>{figure(photo_map[photo_key]) if photo_key else '<div class="model-art" aria-hidden="true">∿</div><p class="caption">Schematische Resonanzdarstellung; keine Fotografie oder gemessene Schwingungsform.</p>'}</div></div>
<div class="audio-panel"><div><span class="eyebrow">Original-DSP · Einzelanschlag</span><h3>Den Körper hören</h3><p>Frequency {frequency} Hz · Size 1 · 96 Moden · Harmonicity 0 · Legacy Impulse · Volume 0,45. Alle übrigen Werte: Faust-Standard.</p></div><audio controls preload="none" src="assets/audio/body-{id:02}.wav" aria-label="Klangbeispiel {e(name)}"></audio><p class="caption">3 Sekunden, PCM-WAV mono, 22.050 Hz. Unnormalisierte Mono-Summe des Stereoausgangs; die Hörprobe ist keine Aufnahme des abgebildeten Instruments.</p></div>
<h3>Primäre Frequenzverhältnisse</h3><div class="ratio-row">{''.join(f'<span><small>Mode {k+1}</small>{r[id]:g}×</span>' for k,r in enumerate(ratios))}</div><p class="caption">{e(exact)}</p><h3>Strudel-Rezept</h3>{block(code)}
<nav class="pager" aria-label="Benachbarte Klangkörper"><a href="#instrument-{(id-1)%37}">Vorheriger Körper</a><a href="#instrument-{(id+1)%37}">Nächster Körper</a></nav>'''
        details.append(search('article',slug,name,body,'instrument-detail'))
    (DOCS/'atlas.json').write_text(json.dumps(atlas,ensure_ascii=False,indent=2)+'\n')
    parameter_html=[]
    for p in schema['parameters']:
        title,description,note=PARAMETERS[p['key']]
        options=''
        if p['symbols']:
            options='<details class="options"><summary>Auswahlwerte und Symbolnamen</summary><dl class="symbol-list">'+''.join(f'<div><dt><code>{e(k)}</code></dt><dd>{v}</dd></div>' for k,v in p['symbols'].items())+'</dl></details>'
        content=f'''<div class="parameter-heading"><div><span class="eyebrow">{e(p['label'].split('/')[0])}</span><h3>{e(p['label'].split('/')[-1])} <small>{e(title)}</small></h3></div><code>.{e(p['method'])}()</code></div>
<p>{e(description)}</p><dl class="parameter-values"><div><dt>Bereich</dt><dd>{p['min']:g}–{p['max']:g} {e(p['unit'])}</dd></div><div><dt>Standard</dt><dd>{p['init']:g} {e(p['unit'])}</dd></div><div><dt>Schritt</dt><dd>{p['step']:g}</dd></div><div><dt>mbparams</dt><dd><code>{e(p['key'])}</code></dd></div></dl><p class="parameter-note">{e(note)}</p>{options}'''
        parameter_html.append(search('article','param-'+p['key'],p['label']+' '+title,content,'parameter-card'))
    physics_html=''.join(search('article','theory-'+id,title,f'<h3>{e(title)}</h3>{content}','prose-card') for id,title,content in PHYSICS)
    examples_html=''.join(search('article','example-'+str(i),title,f'<span class="eyebrow">Pattern {i+1:02}</span><h3>{e(title)}</h3><p>{e(desc)}</p>{block(code)}','prose-card') for i,(title,desc,code) in enumerate(EXAMPLES))
    credits_html=''.join(search('article','photo-'+p['key'],p['subject']+' Foto Lizenz',f'<h3>{e(p["subject"])}</h3>{figure(p)}<p><strong>Datei:</strong> {e(p["title"])}<br><strong>Urheber:</strong> {e(p["author"])}<br><strong>Lizenz:</strong> <a href="{e(p["licenseURL"])}">{e(p["license"])}</a><br><strong>Bearbeitung:</strong> {e(p["changes"])}<br><strong>Abgerufen:</strong> {p["retrieved"]} · <a href="{e(p["original"])}">Originaldatei</a></p>','credit-card') for p in photos)
    nav=[('start','Übersicht'),('atlas','Instrumentenatlas'),('parameter','Alle Parameter'),('physik','Physik & Mathematik'),('labor','Interaktives Labor'),('strudel','Strudel-Rezepte'),('installation','Offline & Installation'),('quellen','Quellen & Lizenzen')]
    header=lambda kicker,title,desc:f'<header class="section-heading"><div><span class="eyebrow">{kicker}</span><h2>{title}</h2><p class="lead">{desc}</p></div></header>'
    body=f'''<!doctype html>
<html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"><meta name="description" content="Modal Body: interaktiver Instrumentenatlas, vollständige Parameterreferenz und Physik der modalen Synthese. Offline-fähige Dokumentation für DSP V{VERSION}."><meta name="theme-color" content="#131a2b"><meta name="color-scheme" content="light dark"><meta name="apple-mobile-web-app-capable" content="yes"><meta name="apple-mobile-web-app-status-bar-style" content="default"><meta name="apple-mobile-web-app-title" content="Modal Body"><title>Modal Body — Ein Atlas schwingender Körper</title><link rel="manifest" href="manifest.webmanifest"><link rel="icon" href="assets/icons/icon-192.png"><link rel="apple-touch-icon" href="assets/icons/icon-180.png"><link rel="stylesheet" href="styles.css"><script src="app.js" defer></script></head>
<body><a class="skip-link" href="#content">Zum Inhalt</a>
<header class="topbar"><a class="brand" href="#start"><img src="assets/icons/icon-192.png" width="36" height="36" alt=""><span>MODAL<span class="brand-light">BODY</span></span></a><span class="edition">FIELD GUIDE <b>DSP {VERSION}</b></span><div class="top-actions"><button id="theme-toggle" aria-label="Farbschema wählen" title="Farbschema wählen">◐ <span id="theme-label">System</span></button><button id="menu-toggle" aria-label="Navigation öffnen" aria-controls="sidebar" aria-expanded="false">Menü</button></div></header>
<div class="layout"><aside id="sidebar"><div class="sidebar-label">DAS HANDBUCH</div><nav aria-label="Hauptnavigation">{''.join(f'<a href="#{id}" data-nav="{id}">{e(label)}</a>' for id,label in nav)}</nav><div class="sidebar-bottom"><span class="version-label">DSP {VERSION} · Doku {DOC_VERSION}</span><span id="offline-state" role="status">Offline-Status wird geprüft</span><button id="check-update">Nach Updates suchen</button><p>37 Klangkörper.<br>Unzählige Resonanzen.</p></div></aside>
<main id="content" tabindex="-1"><h1 class="sr-only">Modal Body — Handbuch und Instrumentenatlas</h1><div class="searchbar"><label for="search">Handbuch durchsuchen</label><div class="search-input"><span aria-hidden="true">⌕</span><input id="search" type="search" placeholder="Klangkörper, Parameter, Physik …" autocomplete="off" aria-controls="search-results"><kbd>/</kbd></div></div><div id="search-results" class="search-results" hidden role="region" aria-label="Suchergebnisse"><div id="search-count" role="status"></div><ol id="search-list"></ol></div>
<div id="update-banner" class="notice update" hidden role="status"><span>Eine neue Dokumentation ist bereit. Jetzt aktualisieren?</span><button id="apply-update">Aktualisieren</button><button id="dismiss-update">Später</button></div><p id="status-message" class="status-message" role="status" aria-live="polite"></p>
<section id="start" data-view>{header('MODALE SYNTHESE · DAS INTERAKTIVE HANDBUCH','Ein Atlas<br><em>schwingender Körper.</em>','Vom ersten Anschlag zur letzten Resonanz. Entdecke die Materialien, Instrumente und Ideen hinter Modal Body.')}<div class="hero"><div class="hero-copy"><p>Holz, Metall, Fell und Luft: Ein gemeinsames Instrument macht ihre Schwingungen spielbar. Höre hin, verändere ein Modell und finde deinen Klang.</p><div class="button-row"><a class="button primary" href="#atlas">Klangkörper entdecken</a><a class="button" href="#labor">Im Labor experimentieren</a></div><p class="caption">Ein statisches Handbuch. Auch ohne Internet nutzbar.</p></div><div class="hero-art"><span class="eyebrow">ANATOMIE EINER RESONANZ</span><svg viewBox="0 0 500 270" role="img" aria-label="Schematische Überlagerung schwingender Moden"><ellipse cx="250" cy="130" rx="192" ry="91"/><ellipse cx="250" cy="130" rx="150" ry="71"/><ellipse cx="250" cy="130" rx="108" ry="51"/><ellipse cx="250" cy="130" rx="65" ry="31"/><path d="M20 130 Q50 30 80 130 T140 130 T200 130 T260 130 T320 130 T380 130 T440 130 T500 130"/><path class="axis" d="M40 230H460M250 20V240"/></svg><span class="art-label">Anregung · Eigenmoden · Nachklang</span></div></div>
<div class="stats"><a href="#atlas"><strong>37</strong><span>charakteristische Klangkörper</span></a><a href="#parameter"><strong>53</strong><span>dokumentierte Parameter</span></a><a href="#physik"><strong>96 + 6 + 3</strong><span>Materialmoden + Tonanker + Luft</span></a></div>
<div class="section-title"><h3>Drei Wege in den Klang</h3><span class="eyebrow">LESEN · HÖREN · VERSTEHEN</span></div><div class="feature-grid"><a href="#instrument-13"><span class="feature-number">01</span><h3>Ein Fell, viele Stimmen.</h3><p>Höre die Djembe und entdecke, wie Anschlagposition und Luftresonanz zusammenwirken.</p><span class="text-link">Zur Djembe</span></a><a href="#labor"><span class="feature-number">02</span><h3>Was macht eine Mode?</h3><p>Verändere Harmonizität und Nachklang und beobachte Frequenzlinien und Ausschwingen.</p><span class="text-link">Das Labor öffnen</span></a><a href="#strudel"><span class="feature-number">03</span><h3>Aus Klang wird Pattern.</h3><p>Kopiere ein Rezept und spiele Modal Body mit Strudel Warm.</p><span class="text-link">Zu den Rezepten</span></a></div>
{search('article','quickstart','Schnellstart Desktop Strudel', '<div class="prose-card"><h3>In zwei Minuten starten</h3><p>Desktop: <code>./start.sh</code> öffnet die Qt-Oberfläche mit PortAudio. Wähle Material, löse HIT aus und ändere zunächst nur Decay, Brightness und Position. Für die Positionswirkung Strike Amount erhöhen.</p><p>Strudel: zuerst den mitgelieferten Prebake in Warm → Settings → Prebake speichern und neu laden; dann ein Rezept mit <code>await globalThis.loadMyModalBody()</code> ausführen. Die Rezepte benötigen diese Einrichtung.</p><p>Die Atlas-Hörproben stammen direkt aus DSP V'+VERSION+'. Die interaktiven Grundlagenmodelle sind eigene, vereinfachte Darstellungen.</p></div>')}
</section>
<section id="atlas" data-view><div data-atlas-overview>{header('MATERIALIEN & INSTRUMENTE','Der Instrumentenatlas.','37 gestaltete Resonanzprofile. Jeder Körper mit eigener Charakteristik, Hörprobe und Strudel-Rezept.')}<div class="filter-bar"><label for="atlas-filter">Familie</label><select id="atlas-filter"><option value="">Alle Klangkörper</option>{''.join(f'<option>{e(c)}</option>' for c in dict.fromkeys(i[1] for i in INSTRUMENTS))}</select><span id="atlas-count" role="status">37 Klangkörper</span></div><div class="atlas-grid">{''.join(cards)}</div></div>{''.join(details)}</section>
<section id="parameter" data-view>{header('REFERENZ · VOLLSTÄNDIG','Jeder Regler. Jede Wirkung.','Alle 53 Eingabeparameter mit Faust-Standard, Bereich, Schrittweite, Abhängigkeiten und Strudel-Methode.')}<p class="notice">Parameterwerte stammen aus der mitgelieferten DSP-Beschreibung. Einheitenlose Werte sind relative Faktoren. Die Strudel-Methode steht rechts am jeweiligen Eintrag; alle Symbol-Aliasse sind aufklappbar.</p><label for="parameter-filter">Parametergruppe</label> <select id="parameter-filter"><option value="">Alle Gruppen</option>{''.join(f'<option>{e(g)}</option>' for g in dict.fromkeys(p['label'].split('/')[0] for p in schema['parameters']))}</select><div class="parameter-list">{''.join(parameter_html)}</div>
{search('article','meters','Ausgangsmessanzeigen Meter Input Output Gain Reduction', '<h3>Messanzeigen sind keine Klangparameter</h3><p>Input Peak zeigt den Pegel vor dem Schutz, Output Peak den Ausgangspegel, Gain Reduction die Limiter-Absenkung. Actual Harmonicity, Effective Inversion und Effective Tonal Core zeigen wirksame interne Größen. Diese sechs Bargraphen sind schreibgeschützte DSP-Ausgaben und gehören nicht zu den 53 Eingabereglern.</p>','prose-card')}</section>
<section id="physik" data-view>{header('HINTER DEN KLÄNGEN','Die Physik der Resonanz.','Vom gedämpften Oszillator zu Membranen, Saiten und Luftsäulen. Mit klarer Trennung von idealer Physik und der konkreten Software.')}<nav class="topic-nav">{''.join(f'<a href="#theory-{id}">{e(title)}</a>' for id,title,_ in PHYSICS)}</nav>{physics_html}</section>
<section id="labor" data-view>{header('INTERAKTIVE DIAGRAMME','Klang sichtbar machen.','Bewege die Regler. Alle Diagramme werden lokal berechnet und funktionieren auch offline.')}<p class="notice">Lehrmodelle, keine Messung des DSP-Ausgangs. Die spektralen Linien verwenden die primären Materialverhältnisse; die Zeitkurve zeigt einen einzelnen gedämpften Oszillator.</p>
{search('article','lab-spectrum','Harmonizität Modenspektrum Diagramm', '<h3>Vom Material zur harmonischen Reihe</h3><div class="lab-controls"><label>Klangkörper <select id="lab-body">'+''.join(f'<option value="{i[0]}">{e(names[i[0]])}</option>' for i in INSTRUMENTS)+'</select></label><label>Harmonicity <output id="harmonicity-value">0</output><input id="lab-harmonicity" type="range" min="0" max="1" step="0.01" value="0"></label></div><svg id="spectrum" viewBox="0 0 760 270" role="img" aria-label="Frequenzlinien der acht primären Moden"></svg><p id="spectrum-description" class="caption" aria-live="polite"></p><details><summary>Diagrammwerte als Tabelle</summary><table id="spectrum-table"><caption>Frequenzverhältnisse</caption><thead><tr><th>Mode</th><th>Material</th><th>Umgestimmt</th></tr></thead><tbody></tbody></table></details>','lab-card')}
{search('article','lab-decay','Dämpfung Zeitkonstante Ausschwingen Diagramm', '<h3>Wie eine Resonanz verklingt</h3><div class="lab-controls"><label>Zeitkonstante τ <output id="decay-value">0,5 s</output><input id="lab-decay-control" type="range" min="0.1" max="2" step="0.05" value="0.5"></label><label>Darstellungsfrequenz <output id="frequency-value">8 Hz</output><input id="lab-frequency" type="range" min="2" max="20" step="1" value="8"></label></div><svg id="decay-chart" viewBox="0 0 760 260" role="img" aria-label="Gedämpfte Sinusschwingung und exponentielle Hüllkurve"></svg><p id="decay-description" class="caption" aria-live="polite"></p>','lab-card')}
{search('article','lab-membrane','Bessel Membran Anschlagposition Diagramm', '<h3>Wo trifft der Schlägel auf?</h3><div class="lab-controls"><label>Radiale Anschlagposition <output id="position-value">0,35</output><input id="lab-position" type="range" min="0" max="1" step="0.01" value="0.35"></label></div><svg id="membrane-chart" viewBox="0 0 760 260" role="img" aria-label="Radiales Bessel-Profil der idealen Membrangrundmode"></svg><p id="membrane-description" class="caption" aria-live="polite"></p>','lab-card')}</section>
<section id="strudel" data-view>{header('SPIELBARE IDEEN','Ein Körper. Ein Pattern.','Sechs kopierbare Rezepte für Strudel Warm. Mit normalen Noten, mehreren Körpern und erhaltenem Nachklang.')}
{search('article','strudel-setup','Strudel Einrichtung Prebake Download Warm', '<div class="notice"><strong>Vor dem ersten Pattern:</strong> <a href="downloads/Modal-Body-Prebake-v2.9.1.txt" download>Prebake herunterladen</a>, vollständig in <a href="https://warm.strudel.cc/">Strudel Warm</a> unter Settings → Prebake einfügen, speichern und neu laden. Bei Updates den bisherigen Prebake vollständig ersetzen. Die Beispiele führen keinen Code innerhalb dieses Handbuchs aus.</div>')}
{examples_html}
{search('article','strudel-rules','Strudel Parameterpriorität Instanzen Routing Timing Grenzen', '''<h3>Spielregeln der Integration</h3><ul><li>Einzelne <code>mb…()</code>-Methoden überschreiben <code>mbparams()</code>. Mini-Notation gehört in einzelne Methoden; Gruppenwerte als feste Zahlen oder einfache Strings setzen.</li><li>Frequenzpriorität: <code>mbfrequency()</code>, Gruppenfrequenz, <code>note()</code>/MIDI/Skala, Faust-Standard. Jeder Event erhält für nicht angegebene Regler wieder die Defaults.</li><li>Instanz 0 ist Standard. <code>mbinstance(1)</code> hat Vorrang vor der Gruppenauswahl; Instanzen müssen vorher geladen sein. Eine Instanz ist ein monophoner Körper mit erhaltenem Nachklang.</li><li>1–8 Instanzen ladbar, IDs 0–7. Zwei wurden im Browser geprüft, vier offline vermessen; fünf bis acht sind nicht praktisch geprüft. Pro Instanz 16 MiB WASM-Speicher plus Browserverwaltung und zusätzlicher Rechenaufwand.</li><li>Gleichzeitige Hits desselben Körpers werden mindestens zwei Samples auseinandergelegt. Spuren mit derselben ID teilen sich Parameter und Resonatorzustand.</li><li>Nach einem Warm-Projektwechsel <code>loadMyModalBody()</code> erneut ausführen. Es stellt Registrierung und Master-Verbindung wieder her, ohne bestehende Körper zu löschen.</li><li>Strudel-Effekte pro Note, <code>gain</code>, <code>room</code>, <code>pan</code>, Orbit und Audioexport greifen nicht in diese direkten Instanzausgänge ein. Klang und Pegel über die mb-Methoden steuern.</li><li>Mehrere Ausgänge werden addiert; Volume pro Körper reduzieren. Stop blendet Ausgänge aus und löscht zukünftige Events, erhält aber Resonatorzustände.</li></ul><p><a href="downloads/Modal-Body-Parameter-v2.9.1.txt" download>Vollständige Strudel-Parameterdatei</a></p>''','prose-card')}</section>
<section id="installation" data-view>{header('ÜBERALL LESEN','Das Handbuch bleibt dabei.','Browser öffnen, einmal vollständig laden, offline weiterlesen. Die Installation ist optional.')}
{search('article','install-iphone','iPhone iPad Safari Home Bildschirm PWA installieren', '''<h3>Auf dem iPhone oder iPad</h3><ol><li>Die veröffentlichte HTTPS-Adresse in Safari öffnen.</li><li>Warten, bis in der Navigation „Offline bereit“ erscheint. Fotos, Suchindex und alle 37 Hörproben werden mitgespeichert.</li><li>Das Teilen-Menü öffnen und „Zum Home-Bildschirm“ wählen. Falls angeboten, „Als Web-App öffnen“ aktivieren und hinzufügen.</li><li>Die App über das neue Symbol starten. Im Flugmodus sind alle lokalen Inhalte weiter verfügbar, solange der Browser die gespeicherten Daten behält.</li></ol><p>Ein echtes iPhone-Gerät wurde im Rahmen der automatisierten Prüfungen nicht verwendet. iOS kann bei Speicherdruck oder nach dem Löschen von Website-Daten Offline-Dateien entfernen; dann die App einmal online öffnen. <a href="https://webkit.org/blog/13966/webkit-features-in-safari-16-4/">WebKit: Verbesserungen für Web-Apps</a>.</p>''','prose-card')}
{search('article','install-desktop','Desktop Tablet Android Browser installieren', '''<h3>Desktop, Tablet und weitere Browser</h3><p>In kompatiblen Browsern über das Installationssymbol der Adressleiste oder das Browsermenü installieren. Ohne Installationsfunktion bleibt das gesamte Handbuch als normale Website nutzbar. Es benötigt weder Benutzerkonto noch eigenen Server. Klangbeispiele starten erst nach einer Bedienaktion.</p><p>Service Worker benötigen HTTPS oder für lokale Entwicklung localhost. Ein Doppelklick auf index.html zeigt die Dokumentation, aktiviert aber keinen Offline-Service-Worker. Externe Quellen und Strudel Warm benötigen weiterhin Internet.</p><button id="install-app" class="button" hidden>Web-App installieren</button>''','prose-card')}
{search('article','cache-updates','Offline Cache Aktualisierung Service Worker Version', '''<h3>Kontrollierte Aktualisierung</h3><p>Eine neue Fassung lädt zunächst vollständig in einen eigenen, versionsgebundenen Cache. Der bisherige Worker bleibt für geöffnete Seiten zuständig. Erst „Aktualisieren“ aktiviert die bereitstehende Version und lädt diese Seite neu. „Später“ lässt die aktuelle Sitzung unverändert.</p><p>Offene weitere Tabs werden über die Aktualisierung informiert und wechseln erst nach eigener Bestätigung. Ihre bisherige Fassung bleibt im zugehörigen Cache verfügbar. Das Handbuch prüft beim Öffnen, bei Rückkehr in den Tab und auf Wunsch über „Nach Updates suchen“ auf eine neue Version.</p><p>„Offline bereit“ bedeutet: Die vollständige lokale Ausgabe einschließlich Medien ist gespeichert. Quellen-Websites werden nicht zwischengespeichert. Browser dürfen Offline-Speicher aus eigenem Ermessen freigeben.</p>''','prose-card')}
{search('article','github-pages','GitHub Pages docs Bereitstellung Hosting', '''<h3>Bereitstellung auf GitHub Pages</h3><p>In den Repository-Einstellungen unter Pages → Deploy from a branch den Branch <code>main</code> und den Ordner <code>/docs</code> auswählen. Alle internen Pfade sind relativ; die PWA funktioniert dadurch auch unter einem Projektpfad wie <code>/ModalBody/</code>. Es ist kein serverseitiger Build nötig.</p><p>Die Repository-Sichtbarkeit bleibt unverändert. GitHub Pages für private Repositories setzt einen passenden GitHub-Tarif voraus; eine veröffentlichte Pages-Seite kann trotzdem öffentlich sein. <a href="https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site">GitHub: Veröffentlichungsquelle konfigurieren</a>.</p>''','prose-card')}</section>
<section id="quellen" data-view>{header('NACHVOLLZIEHBAR DOKUMENTIERT','Quellen & Bildnachweise.','Originalquelltext, eigene Berechnungen und Fotografien mit einzeln ausgewiesenen Nutzungsbedingungen.')}
{search('article','technical-sources','Technische Quellen Literatur Version DSP Lizenz', f'''<h3>Stand dieser Dokumentation</h3><p>DSP <strong>{VERSION}</strong> · Dokumentation <strong>{DOC_VERSION}</strong> · Stand 10. Dezember 2026.<br>Quelltext-SHA256: <code class="hash">{schema['sourceSHA256']}</code></p><p>Parametergrenzen und Standards werden beim Erzeugen aus der DSP-Metadatei eingelesen und gegen den Quelltext-Hash geprüft. Der lokale Ausgangsstand ist Commit <code>6411bc7</code>. Die Modellbeschreibungen beziehen sich auf diese Software, nicht auf garantierte akustische Eigenschaften eines realen Instruments.</p><ul><li><a href="https://github.com/AMslHub/ModalBody">Modal Body: Projektquelltext, README und Strudel-Dokumentation</a></li><li><a href="https://dsprelated.com/freebooks/pasp/State_Space_Modal_Synthesis.html">Julius O. Smith III: Physical Audio Signal Processing, State Space to Modal Synthesis</a></li><li><a href="https://www.acs.psu.edu/drussell/demos/membranecircle/circle.html">Daniel A. Russell: Vibrational Modes of a Circular Membrane</a></li><li><a href="https://developer.mozilla.org/en-US/docs/Web/API/Service_Worker_API/Using_Service_Workers">MDN: Service Worker, Installation und Aktualisierung</a></li><li><a href="https://webkit.org/blog/13966/webkit-features-in-safari-16-4/">WebKit: Web-App-Unterstützung auf iOS/iPadOS</a></li><li><a href="https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site">GitHub Pages: Hosting aus /docs</a></li></ul><p>Die 37 Hörproben wurden mit der unveränderten WASM-DSP-Fassung berechnet. Diagramme und App-Symbol sind eigene programmatische Darstellungen. Es werden keine Klangaufnahmen Dritter verwendet. Für Projektcode und eigene Inhalte wird hier keine neue Lizenz erteilt; Bildlizenzen gelten jeweils nur für die bezeichnete Datei.</p>''','prose-card')}
<h3>Fotografien</h3><p>Die Bilddateien liegen lokal bei. Urheber- und Lizenzangaben bleiben dadurch auch offline zugänglich. Die jeweilige Lizenz ist verlinkt; die Verwendung behauptet keine Unterstützung des Projekts durch die Fotografen.</p><div class="credits-grid">{credits_html}</div></section>
<footer><span>MODAL BODY · DSP {VERSION}</span><span>Doku {DOC_VERSION} · Gebaut für neugierige Ohren.</span><a href="#quellen">Quellen &amp; Lizenzen</a></footer></main></div><noscript><p class="notice">JavaScript ist deaktiviert. Alle Dokumentationsabschnitte und WAV-Hörproben sind lesbar; Suche, Diagrammregler und Offline-Installation benötigen JavaScript.</p></noscript></body></html>'''
    (DOCS/'index.html').write_text(body)
    for size in (180,192,512):icon(size)
    (DOCS/'.nojekyll').touch()
    downloads=DOCS/'downloads'; downloads.mkdir(exist_ok=True)
    for filename in ('Modal-Body-Prebake-v2.9.1.txt','Modal-Body-Parameter-v2.9.1.txt'):
        shutil.copyfile(ROOT/'out/strudel-v2.9.1'/filename,downloads/filename)
    # Classic script data keeps file:// reading usable without module fetches.
    (DOCS/'data.js').write_text('window.MODAL_BODY = '+json.dumps({'dspVersion':VERSION,'docVersion':DOC_VERSION,'atlas':atlas},ensure_ascii=False,separators=(',',':'))+';\n')
    (DOCS/'index.html').write_text(body.replace('<script src="app.js"','<script src="data.js" defer></script><script src="app.js"'))
    manifest={'id':'./','name':'Modal Body · Instrumentenatlas','short_name':'Modal Body','description':'Instrumentenatlas und vollständiges Handbuch für Modal Body '+VERSION,'lang':'de','start_url':'./','scope':'./','display':'standalone','background_color':'#131a2b','theme_color':'#131a2b','icons':[{'src':f'assets/icons/icon-{s}.png','sizes':f'{s}x{s}','type':'image/png','purpose':'any maskable'} for s in (192,512)]}
    (DOCS/'manifest.webmanifest').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
    # Revision covers ALL published assets and worker logic.
    files=sorted(p for p in DOCS.rglob('*') if p.is_file() and p.name not in ('sw.js','build-info.json','README.md'))
    digest=hashlib.sha256()
    for p in files:digest.update(p.relative_to(DOCS).as_posix().encode());digest.update(p.read_bytes())
    template=(ROOT/'tools/docs_sw.js').read_text()
    digest.update(template.encode())
    revision=f'{VERSION}-{DOC_VERSION}-{digest.hexdigest()[:12]}'
    index_path=DOCS/'index.html'
    index_path.write_text(index_path.read_text().replace('<head>','<head><meta name="modal-release" content="'+revision+'">'))
    assets=['./']+[p.relative_to(DOCS).as_posix() for p in files]
    hashes={p.relative_to(DOCS).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
    hashes['./']=hashes['index.html']
    (DOCS/'sw.js').write_text(template.replace('__REVISION__',revision).replace('__ASSETS__',json.dumps(assets,ensure_ascii=False)).replace('__HASHES__',json.dumps(hashes)))
    (DOCS/'build-info.json').write_text(json.dumps({'dspVersion':VERSION,'docVersion':DOC_VERSION,'revision':revision,'sourceSHA256':schema['sourceSHA256'],'files':len(files),'bytes':sum(p.stat().st_size for p in files)},indent=2)+'\n')
    print(f'Built docs: DSP {VERSION}; {len(INSTRUMENTS)} bodies, {len(PARAMETERS)} parameters, {len(files)} assets; revision {revision}')


if __name__=='__main__':main()
