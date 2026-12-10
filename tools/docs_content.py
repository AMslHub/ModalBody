"""Editorial content for the German Modal Body documentation.

Numerical parameter metadata and primary ratios are read from the project,
not repeated here. All instrument profiles describe this synthesizer.
"""

PARAMETERS = {
"hit": ("Anschlag", "Erzeugt bei einer steigenden Flanke einen Anschlag. Ein neuer Anschlag regt den vorhandenen Körper an; sein Nachklang wird nicht gelöscht.", "In Strudel erzeugt jedes Ereignis standardmäßig einen Hit. mbhit(0) ändert nur Parameter."),
"auto": ("Automatik", "Aktiviert den internen periodischen Trigger.", "In Strudel meist ausgeschaltet lassen, damit ausschließlich das Pattern den Rhythmus bestimmt."),
"autofreq": ("Automatiktempo", "Anschläge pro Sekunde des internen Auto-Triggers; 2 Hz bedeutet zwei Anschläge pro Sekunde.", "Wirkt nur bei Auto Trigger = 1; dies ist keine Tonhöhe und kein BPM-Wert."),
"strength": ("Anschlagstärke", "Skaliert die Energie der Anregung vor dem Resonatorkörper.", "Verändert auch die Anregung von Bloom und Crash. Für reine Pegeländerungen Volume verwenden."),
"humanstrength": ("Dynamikvariation", "Moduliert die Anschlagstärke zufällig um den eingestellten Prozentanteil.", "0 liefert unveränderte Stärke; Zufall ist Teil der Anregung, kein gemessener menschlicher Spielstil."),
"frequency": ("Grundfrequenz", "Legt die Frequenzreferenz fest. Vor der Berechnung der Moden wird sie durch Size geteilt: f₀ = Frequency / Size.", "In Strudel wird eine normale note() übernommen, sofern keine explizite mbfrequency() oder Gruppenfrequenz gesetzt ist."),
"size": ("Körpergröße", "Relativer inverser Frequenzfaktor: doppelte Size halbiert die nominalen Modenfrequenzen.", "Kein Maß in Metern und keine vollständige geometrische Skalierung eines realen Instruments."),
"modes": ("Modenzahl", "Wählt 24, 48, 72 oder 96 Materialresonanzen. Die Grenze folgt MAX_BANKS in der gebauten DSP-Fassung.", "Sechs Tonanker und drei Cavity-Resonanzen sind zusätzlich vorhanden. Weniger aktive Moden bedeutet nicht zwingend proportional weniger Host-CPU."),
"complexity": ("Modale Komplexität", "Regelt den Pegel zusätzlicher, dichter verteilter Moden oberhalb der primären Struktur.", "Bei Luftsäulen werden Moden oberhalb der ersten zwölf gewichtet. Der Regler ist kein Zufalls-Seed."),
"tuning": ("Stimmungsmodus", "Harmonic zieht Materialverhältnisse in Richtung ganzzahliger Harmonischer; Chord zieht sie zu Akkordtönen.", "Die Stärke dieser Umstimmung wird mit Harmonicity geregelt."),
"chord": ("Akkord", "Wählt einen von 36 Akkordtypen für die Akkordstimmung und die Tonanker.", "Die vollständigen Symbolnamen stehen unten. Harmonic-Modus verwendet einen Tonanker, Chord bis zu sechs."),
"harmonicity": ("Harmonizität", "Überblendet von den Materialfrequenzen zur harmonischen beziehungsweise akkordischen Zielstimmung.", "0 bewahrt das Profil. Im Harmonic-Modus ist die Interpolation linear im Frequenzverhältnis; im Chord-Modus erfolgt sie in Halbtönen. Direkte Tonanker sind bei 0 stumm, sympathische können weiter hörbar sein."),
"detune": ("Akkordverstimmung", "Verteilt eine deterministische kleine Verstimmung auf Akkord-Zieltöne.", "Die Einheit ist Cent: 100 Cent entsprechen einem Halbton. Es handelt sich nicht um zeitliches Vibrato."),
"voicing": ("Akkordlage", "Original, Open, Bass Split und Upper Structure verteilen die Akkordanker auf unterschiedliche Oktaven.", "Wirkt zusammen mit Inversion und Chord Spread auf die Zielstruktur im Chord-Modus."),
"inversion": ("Umkehrung", "Hebt untere Akkordanker in höhere Lagen und verändert so die effektive Basslage.", "Die tatsächliche Umkehrung wird durch die Zahl der Töne im gewählten Akkord begrenzt."),
"chordspread": ("Akkordspreizung", "Verteilt Akkordanker über einen größeren Oktavraum.", "Ergänzt das Voicing. Ein hoher Wert kann eine sehr weite Tonhöhenverteilung erzeugen."),
"core": ("Tonankerpegel", "Mischt die zusätzliche Bank von bis zu sechs linearen Tonresonatoren zum Materialklang.", "Bei Sympathetic Mix = 0 ist der effektive Pegel Tonal Core × Harmonicity. 0 schaltet den Bankausgang stumm."),
"coredecay": ("Tonankernachklang", "Skaliert die Ausschwingzeiten der Tonanker unabhängig vom Materialkörper.", "Lange Werte können mehrere Anschläge miteinander verschmelzen lassen."),
"corebrightness": ("Tonankerfarbe", "Gewichtet die oberen Tonanker relativ zu den unteren.", "Beeinflusst die Klangbalance dieser Bank, nicht den Brightness-Regler der Materialmoden."),
"sympathetic": ("Mitschwinganteil", "Überblendet die Anregung der vorhandenen Tonanker von direktem Anschlag zum Materialabgriff.", "1 lässt die Anker ausschließlich durch den Materialklang mitschwingen, auch bei Harmonicity = 0. Es entsteht keine zusätzliche Resonatorbank."),
"coupling": ("Kopplungsstärke", "Verstärkt den Mono-Materialabgriff, der die sympathischen Tonanker anregt.", "Wirkt bei Sympathetic Mix > 0. Der Abgriff liegt vor Volume; Tonanker und Cavity werden nicht zurückgeführt."),
"material": ("Klangkörper", "Wählt eines der 37 Material- und Instrumentprofile. Frequenzverhältnisse, modale Pegel, Lebensdauern und räumliche Gewichtungen ändern sich gemeinsam.", "Alle IDs bleiben stabil von 0 bis 36. Der Atlas beschreibt das musikalische Verhalten jedes Profils."),
"decay": ("Materialnachklang", "Multipliziert die profilabhängigen Zeitkonstanten der Materialmoden.", "Der Wert ist ein Faktor, keine feste Nachhallzeit in Sekunden; Damping und Decay Tracking wirken zusätzlich."),
"decaytracking": ("Tonhöhenabhängiger Nachklang", "Passt modale Lebensdauern an die Frequenzreferenz an. Der Faktor folgt (110 / f₀)^Tracking und wird begrenzt.", "0 deaktiviert diese Anpassung; tiefe Körper klingen bei höheren Werten relativ länger."),
"damping": ("Dämpfung", "Verkürzt Lebensdauern und senkt besonders hohe Modenpegel.", "Ist ein Bestandteil der Resonatorgewichte und kein nachgeschalteter Tiefpass."),
"brightness": ("Helligkeit", "Kippt die spektrale Gewichtung mit ratio^(2 × (Brightness − 0,5)).",
               "0,5 ist die neutrale Zusatzgewichtung. Das zugrunde liegende Materialprofil bleibt bestehen."),
"stiffness": ("Saitensteifigkeit", "Erhöht bei Hammered Strings, Plucked Strings und Prepared Piano die Inharmonizität oberer Teiltöne.", "Wirkt nur auf IDs 22–24. Der effektive Koeffizient ist beim Zupfprofil 0,15-fach und beim präparierten Klavier zweifach skaliert."),
"pluck": ("Zupf-/Hammermischung", "Überblendet bei den drei Saitenprofilen zwischen Geschwindigkeitsimpuls (0) und Auslenkungsimpuls (1).",
          "Die Zupfkomponente hat eine Gewichtung proportional zu 1/n². Andere Klangkörper reagieren nicht auf diesen Regler."),
"cavity": ("Luftresonanzpegel", "Mischt drei separate, parallel angeregte Hohlraumresonanzen bei.", "Standard 0. Besonders deutlich bei Udu, Djembe, Taiko, African Log Drum und Oil Barrel; viele massive Körper sowie die beiden Air Tubes haben keinen Cavity-Anteil."),
"cavitysize": ("Hohlraumvolumen", "Skaliert als relatives Volumen die Luftfrequenzen mit 1/√V.", "Vierfaches Volumen halbiert die Cavity-Frequenzen. Die übrigen Körpermoden werden dadurch nicht verschoben."),
"cavitydecay": ("Hohlraumnachklang", "Multipliziert die profilabhängigen Zeitkonstanten der drei Luftmoden.", "Unabhängig vom Material-Decay und von Core Decay."),
"position": ("Anschlagposition", "Ändert die räumliche Gewichtung der Moden. Bei Membranen bedeutet 0 ungefähr Zentrum und 1 Rand; die Interpretation anderer Profile ist modellabhängig.", "Strike Amount erhöhen, damit die Position hörbar wird. Bei Luftsäulen wird die Druckanregung abgebildet; beim geschlossenen Rohr liegt das geschlossene Ende bei 0."),
"strikeamount": ("Positionswirkung", "Mischt zwischen neutraler Anregung (0) und dem profilabhängigen räumlichen Anschlagmuster (1).",
                 "Bei 0 haben Position und Bessel-Form keine räumliche Wirkung. Auch die randabhängige Cavity-Anregung wird damit geregelt."),
"hardness": ("Schlägelhärte", "Regelt die Kontaktzeit von Metal Hammer, Wood Mallet, Felt Mallet und Stochastic. Härter bedeutet kürzerer Kontakt.", "Nominale Spannen: Metall 0,10–0,90 ms, Holz 0,45–3 ms, Filz 1,5–12 ms, Stochastic 4–25 ms. Legacy Impulse verwendet seine bisherige spektrale Gewichtung. Bei Typen 5–9 bestimmt Hardness den Anfangsimpuls."),
"bessel": ("Bessel-Profil", "Mischt vorzeichenbehaftete radiale Bessel-Anregungsformen in ausgewählte Membranmoden.", "Wirkt bei Djembe, Taiko, Frame Drum und Snare Drum zusammen mit Strike Amount > 0. Es werden Tabellen interpoliert, keine zusätzlichen Resonatoren erzeugt."),
"excitation": ("Anregungstyp", "Wählt einen von zehn Kraft- beziehungsweise Impulsverläufen für den Anschlag.", "Legacy Impulse, Metal Hammer, Wood Mallet, Felt Mallet, Stochastic, Advanced Stochastic, Stochastic Brush, Particle Impact, Random Bounce und Stochastic Friction. Kontaktzeit, Stärke und Anregungstyp werden beim Anschlag übernommen."),
"duration": ("Kontaktwolkenlänge", "Bestimmt bei den Anregungstypen 5–9 die Dauer der erweiterten Kontaktwolke in Millisekunden.", "Die Typen 0–4 verwenden diesen Zusatzregler nicht. Er ist unabhängig vom Nachklang des Körpers."),
"density": ("Kontaktdichte", "Regelt bei Typen 5–9 die Dichte beziehungsweise zeitliche Organisation der Mikroanschläge.", "Particle Impact kann bei geringer Dichte und kurzer Dauer ohne Einzelkontakt bleiben. Impact Mix ergänzt einen sicheren Anfangsimpuls."),
"color": ("Kontaktfarbe", "Formt die spektrale Farbe der erweiterten stochastischen Anregung von dunkel über neutral zu hell.", "Wirkt auf die Anregung der Typen 5–9, während Brightness die Materialmoden gewichtet."),
"positionspread": ("Positionsstreuung", "Verteilt die räumliche Anregung der Typen 5–9 um die gewählte Strike Position.", "Strike Amount erhöhen, um die Streuung zu hören. Sie verändert die Anregungsgewichte, nicht die Geometrie des Körpers."),
"impact": ("Anfangsimpuls", "Mischt bei Typen 5–9 einen kurzen sicheren Anfangsimpuls zur längeren Kontaktwolke.", "Seine Dauer folgt Hardness. Ein hoher Wert macht den Einsatz markanter."),
"nonlinearity": ("Nichtlineare Anregung", "Aktiviert die zusätzlichen energieabhängigen Bloom- und Crash-Anregungen zwischen Modengruppen.", "Die Materialresonatoren selbst sind in V2.9.1 lineare Quadraturfilter. Es gibt keine interne Pitch-Glide- oder Harmonicity-Hüllkurve."),
"bloom": ("Bloom-Stärke", "Regelt die verzögerte Sekundäranregung der mittleren Gruppe aus dem Energieverlauf tiefer Moden.", "Benötigt Nonlinearity > 0. Kein nachgeschalteter Hall."),
"bloomtime": ("Bloom-Zeit", "Bestimmt die zeitliche Entwicklung der zusätzlichen Bloom-Anregung.", "Wirkt mit Bloom Amount und Nonlinearity zusammen; die Modenfrequenzen bleiben statisch."),
"crash": ("Crash-Stärke", "Regelt die zusätzliche Anregung hoher Moden aus tiefer und mittlerer Gruppenenergie.", "Benötigt Nonlinearity > 0; die gesonderte Snare-Drahtanregung ist auch bei 0 aktiv."),
"stereo": ("Stereobreite", "Verteilt vorhandene Materialmoden anhand eines festen Pickup-Musters auf links und rechts.", "0 liefert für diesen Abgriff gleiche Kanäle. Das Verfahren dupliziert keine Materialresonatoren."),
"volume": ("Ausgangspegel", "Skaliert den Ausgang vor Sättigung und Schutzstufen. Der Masterfaktor lautet 0,48 × Volume × 10^(−Headroom/20).", "Bei mehreren Strudel-Instanzen den Pegel pro Körper reduzieren, da deren Ausgänge addiert werden."),
"headroom": ("Pegelreserve", "Senkt den internen Masterpegel um den eingestellten dB-Wert.", "6 dB entsprechen ungefähr halber Amplitude. Höhere Werte schaffen Reserve für energiereiche Resonanzen."),
"saturation": ("Sättigung", "Verwendet die symmetrische Kennlinie x / (1 + Saturation × |x|).", "0 lässt diese Stufe linear. Sättigung erzeugt zusätzliche Obertöne und verändert Transienten."),
"limiter": ("Limiter", "Aktiviert die gemeinsame Pegelregelung beider Stereokanäle.", "Auch bei ausgeschaltetem Limiter bleibt der abschließende Safety-Softclip mit Obergrenze 0,98 aktiv."),
"limitthreshold": ("Limiterschwelle", "Setzt die lineare Amplitudenschwelle der Stereo-Pegelregelung.", "Dies ist kein dB-Wert. Bei 0,85 entspricht die Schwelle etwa −1,41 dBFS."),
"limitrelease": ("Limiter-Erholung", "Bestimmt die Zeitkonstante, mit der eine Pegelabsenkung wieder freigegeben wird.", "Lange Zeiten können nach einem lauten Anschlag auch folgenden Nachklang absenken."),
"softclip": ("Softclip-Knie", "Legt fest, ab welcher absoluten Amplitude der abschließende Safety-Clip weich komprimiert.", "Oberhalb des Knies nähert sich die Kennlinie stetig der festen Grenze 0,98; dieser Schutz bleibt unabhängig vom Limiter aktiv."),
}

# id, category, short character, physical analogy, exploration, optional photograph
INSTRUMENTS = [
(0,"Materialobjekte","Trockenes Holz, kurze Resonanzen","Ein angeschlagener Holzstab besitzt ungleich verteilte Biegemoden. Das Wood-Profil gewichtet einen kurzen, warmen Körperklang.","Damping senken und Strike Amount auf 1 setzen; dann die Position langsam verschieben.",None),
(1,"Materialobjekte","Gläsern und spröde","Ein Glaskörper kann scharf getrennte, relativ lange Teiltöne tragen. Das Profil ist eine gestaltete Resonanzstruktur und kein gemessenes Trinkglas.","Mit weicherem Anschlag beginnen; Brightness erhöht die gläserne Kontur.",None),
(2,"Materialobjekte","Metallischer Ausgangspunkt","Das generische Metallprofil verteilt Moden dichter und unharmonischer als eine ideale Saite.","Harmonicity von 0 nach 1 bewegen und den Übergang von Geräuschfarbe zu Ton hören.",None),
(3,"Materialobjekte","Heller keramischer Anschlag","Keramikgefäße verbinden einen markanten Anschlag mit körperabhängigen Resonanzen. Das Profil beschreibt effektive Körpermoden ohne Bruchmechanik.","Kurzes Decay und mittlere Brightness ergeben klare kleine Perkussion.",None),
(4,"Materialobjekte","Kompakt und steinig","Steinplatten und Lithophone schwingen in Biegemoden. Geometrie und Lagerung bestimmen die realen Frequenzen; hier wird ein festes stilisiertes Profil verwendet.","Mit Wood Mallet und geringer Sättigung die klare Anschlagkante erhalten.",None),
(5,"Membranen","Dünne Trommelfläche","Das Sheet-Drum-Profil gestaltet eine dünne schwingende Fläche mit zahlreichen nicht ganzzahligen Moden.","Strike Amount erhöhen und Zentrum mit Rand vergleichen.",None),
(6,"Hohlkörper","Blechfass mit Luftbass","Eine dünne Metallschale und ihr Innenvolumen können getrennte Resonanzbereiche bilden. Materialbank und optionale Cavity-Bank nähern diese Ebenen parallel an.","Cavity Amount auf 0,5 setzen und Cavity Size zwischen 0,5 und 2 vergleichen.",None),
(7,"Metallklänge","Biegender Metallstab im Rohrformat","Das Metal-Tube-Profil beschreibt den schwingenden festen Rohrkörper. Es ist von den beiden Luftsäulenprofilen zu unterscheiden.","Anschlagposition und Decay variieren; für reine Luftsäulen ID 33 oder 34 wählen.",None),
(8,"Metallklänge","Dicht, breit und aufblühend","Ein Gong trägt viele inharmonische Plattenmoden. Bloom und Crash können im Synthesizer eine verzögert anwachsende spektrale Dichte erzeugen.","Nonlinearity auf 0,5, Bloom auf 0,7 und weichen Felt Mallet ausprobieren.","gong"),
(9,"Metallklänge","Industrielle Stahlplatte","Plattenbiegung erzeugt ein dichtes, geometrieabhängiges Spektrum. Das Steel-Plate-Profil ist ein musikalisch gestaltetes Plattenmodell.","Particle Impact mit mittlerer Density und wechselnder Position verwenden.",None),
(10,"Metallklänge","Glockig und lang tragend","Glockenschalen besitzen charakteristische inharmonische Teiltöne. Das Profil hält einzelne Frequenzbereiche deutlich auseinander.","Harmonicity niedrig halten und bei Bedarf einen leisen Tonal Core beimischen.",None),
(11,"Metallklänge","Rauschige Metallkrone","Ein Becken hat eine sehr dichte Modenstruktur. Das Profil verbindet diese mit einer breiten oberen Spektralgewichtung.","Stochastic Brush, hohe Dichte und etwas Nonlinearity für schimmernde Texturen wählen.",None),
(12,"Hohlkörper","Holzkörper mit Hohlraum","Eine Schlitztrommel wird über schwingende Holzzungen und den Resonanzraum hörbar. Das Profil kombiniert Körperfarben mit optionalem Luftanteil.","Wood Mallet, Cavity Amount 0,4 und wechselnde Positionen vergleichen.",None),
(13,"Membranen","Handtrommel zwischen Bass und Randton","Die Djembe verbindet Fellschwingung und Luftresonanz. Die ersten ausgewählten Moden unterstützen Bessel-Anregung; die Luftbank ist eine separate Näherung.","Strike Amount 1, Bessel Amount 1 und Cavity Amount 0,4; Position 0,15 gegen 0,8 hören.","djembe"),
(14,"Membranen","Großer, tiefer Trommelkörper","Das Taiko-Profil setzt auf tiefe Fellmoden mit kräftigem Anschlag und ergänzbaren Luftresonanzen.","Frequency absenken, Cavity beimischen und Metal Hammer mit Felt Mallet vergleichen.",None),
(15,"Metallklänge","Metallische Klangschale","Die Biegemoden einer offenen Schale liegen nicht auf einer harmonischen Reihe. Das Profil bietet lange, deutlich getrennte Resonanzen.","Langes Decay und Stochastic Friction erzeugen anhaltende Anregung statt eines einzelnen harten Schlags.","bowl"),
(16,"Materialobjekte","Helle kristalline Schale","Das Crystal-Bowl-Profil gestaltet ein glasartiges Schalenresonanzbild. Es simuliert keine mikroskopische Kristallstruktur.","Filzanregung und wenig Damping für einen hellen, weichen Nachklang verwenden.",None),
(17,"Membranen","Ideale Kreisfell-Verhältnisse","Ausgewählte Frequenzverhältnisse folgen Nullstellen von Bessel-Funktionen einer idealen kreisförmigen Membran. Reale Rahmen, Fellverluste und Luftkopplung sind vereinfacht.","Bei Harmonicity 0 die Positionsabhängigkeit mit Strike Amount 1 untersuchen.",None),
(18,"Hohlkörper","Tonkrug mit Luftimpuls","Beim Udu ist die Luftbewegung im Gefäß musikalisch wesentlich. Hier ergänzt eine Helmholtz-inspirierte Cavity-Bank die gestalteten Körpermoden.","Cavity Amount deutlich erhöhen und Cavity Size verändern, während Size fest bleibt.",None),
(19,"Hohlkörper","Hölzern-hohler Bambuskörper","Ein Bambusrohr besitzt feste Wandmoden und einen Innenraum. Das Profil bildet eine wirksame Kombination ab, ohne einen gekoppelten Rohrlöser zu verwenden.","Wood Mallet und kurze Dauer ergeben klare rhythmische Impulse.",None),
(20,"Membranen","Gestimmte, komplexe Fellfarbe","Die reale Tabla erhält durch lokale Fellbelastung eine besondere Modenstruktur. Das Profil ist eine musikalische Näherung dieser Farbe, keine Simulation der Beschichtung.","Mit Position und Harmonicity experimentieren, ohne daraus exakte Tabla-Spieltechniken abzuleiten.",None),
(21,"Metallklänge","Tonale Metallzungen","Ausgeschnittene Zungen schaffen markante Einzelresonanzen. Das Profil verbindet diese mit einem körperhaften, leicht inharmonischen Nachklang.","Tonal Core und geringe Harmonizität vorsichtig ergänzen.",None),
(22,"Saiten","Angeschlagene steife Saite","Eine angeschlagene Saite erhält einen Geschwindigkeitsimpuls. Ihre oberen Frequenzen steigen bei zunehmender Steifigkeit über die harmonische Reihe hinaus.","Pluck - Strike Mix 0 wählen und Stiffness von 0 auf 0,005 erhöhen.",None),
(23,"Saiten","Gezupfte Saite mit Auslenkung","Ein Zupfen setzt eine anfängliche Auslenkung. Das Modell mischt diese Anregung mit einem Hammerimpuls und gewichtet die Zupfkomponente mit 1/n².","Pluck - Strike Mix 1 und Strike Amount 1; dann die Zupfposition bewegen.",None),
(24,"Saiten","Statisch präparierte Klaviersaite","Zusätzlich zur Saitensteifigkeit werden Teiltöne fest in Cent verschoben. Bewegliche Kontaktkörper und zeitabhängige Präparationsmechanik werden nicht simuliert.","Geringe Harmonicity bewahrt die Präparation; hohe Werte ziehen sie in eine Akkordstruktur.",None),
(25,"Stäbe","Kurzer Zungenton","Die Lamellen einer Kalimba schwingen als elastische Zungen. Das Profil hat stark auseinanderliegende obere Moden.","Mit normalem note() eine Melodie spielen; die Grundfrequenz wird automatisch übernommen.","kalimba"),
(26,"Stäbe","Metallstab mit weichem Anschlag","Ein Vibraphonstab ist gezielt gestimmt. Das Profil beschreibt seine Resonanzfarbe; motorische Tremoloklappen werden nicht modelliert.","Felt Mallet und langes Decay verwenden; Tremolo bei Bedarf im Pattern gestalten.",None),
(27,"Stäbe","Warmer gestimmter Holzstab","Ein ausgekehlter Marimbastab hat gezielt geformte Biegemoden. Das Profil besitzt eine markante Grundresonanz und weit entfernte obere Teiltöne.","Eine Oktave höher beginnen, Felt Mallet wählen und Brightness nach Gehör einstellen.","marimba"),
(28,"Metallklänge","Röhrenglocke mit Einzelteiltönen","Das Tubular-Bells-Profil beschreibt Biegemoden des angeschlagenen Metallrohrs; die wahrgenommene Glockentonhöhe muss nicht der tiefsten Mode entsprechen.","Höhere Frequenzreferenz und einen harten Schlägel für helle Akzente verwenden.",None),
(29,"Metallklänge","Unregelmäßiger Federnachklang","Eine reale Feder unterstützt mehrere Wellentypen. Hier wird ihr metallisch-dispergierter Charakter durch gestaltete modale Verhältnisse angenähert.","Random Bounce und wechselnde Positionen erzeugen mechanisch wirkende Gesten.",None),
(30,"Metallklänge","Schwebender Waterphone-Charakter","Das Profil gestaltet ein enges, unharmonisches Metallresonanzbild. Bewegtes Wasser und zeitabhängige Geometrie werden nicht physikalisch berechnet.","Stochastic Friction oder Brush verwenden und Cavity dezent beimischen.","waterphone"),
(31,"Membranen","Fellimpuls mit Drahtgeräusch","Die ersten acht ausgewählten Fellmoden unterstützen Bessel-Anregung. Energie tiefer und mittlerer Moden regt einen Rauschanteil in hohen Moden an, auch bei Nonlinearity 0.","Strike Amount 1; kurze Anschläge von Zentrum zu Rand vergleichen.","snare"),
(32,"Metallklänge","Schmaler singender Sägeton","Eine gebogene Säge kann schmale Biegeresonanzen tragen. Das Profil gestaltet deren Farbe mit statischen Frequenzen; eine sich biegende Säge wird nicht simuliert.","Friction und weichen Anfangsimpuls einsetzen; langsame Notenfolgen ausprobieren.",None),
(33,"Luftsäulen","Offenes Rohr: ganze Vielfache","Für ein ideal beidseitig offenes Rohr sind die Druckmoden ganzzahlige Vielfache. Das Modell verwendet unterschiedliche Modenordnungen über alle vier Bänke.","Harmonicity 0 und Strike Amount 1; beide offenen Druckknoten an den Enden vergleichen. Cavity ist stumm.",None),
(34,"Luftsäulen","Geschlossenes Rohr: ungerade Vielfache","Ein ideal einseitig geschlossenes Rohr trägt Druckmoden mit Verhältnissen 1, 3, 5, … . Das geschlossene Ende ist ein Druckbauch.","Harmonicity 0 und Position 0 verwenden; am offenen Ende bei 1 liegt ein Druckknoten. Cavity ist stumm.",None),
(35,"Hohlkörper","Bambusklang mit gekoppelter Farbe","Angklung-Instrumente verwenden bewegliche Bambusteile. Das Profil gestaltet ein entsprechendes modales Spektrum, ohne Anschlagkollisionen oder reale Aufhängungen zu berechnen.","Random Bounce oder Particle Impact bei niedriger Density ausprobieren.","angklung"),
(36,"Metallklänge","Dichtes unregelmäßiges Schrottmetall","Die absichtlich unregelmäßigen Verhältnisse erzeugen eine komplexe Metallfarbe. Das Profil stammt nicht aus der Messung eines bestimmten Fundstücks.","Particle Impact, breite Positionsstreuung und moderate Nichtlinearität kombinieren.",None),
]

EXAMPLES = [
("Erster Rhythmus", "Ein Körper, wechselnde Anschlagposition und Ausschwingzeit.", '''await globalThis.loadMyModalBody()
s("modalbody*4")
  .mbparams({material:'steelplate', excitation:'particle', volume:0.25})
  .mbposition("0.2 0.7 0.4")
  .mbdecay("<0.5 1.8>")'''),
("Noten statt Hertz", "Normale Notennamen werden vor dem Scheduling in Hertz umgerechnet.", '''await globalThis.loadMyModalBody()
$: note("c3 e3 g3 c4").s("modalbody")
  .mbmaterial('marimba').mbexcitation('felt').mbvolume(0.2)'''),
("Zwei unabhängige Körper", "Die beiden Instanzen besitzen getrennte Parameter und erhalten ihren Nachklang.", '''await globalThis.loadMyModalBody({instances:2})
stack(
  s("modalbody*4").mbinstance(0).mbmaterial('djembe')
    .mbcavity(0.4).mbvolume(0.15),
  note("c3 eb3 g3 bb3").s("modalbody").mbinstance(1)
    .mbmaterial('kalimba').mbvolume(0.15)
)'''),
("Mitschwingende Tonanker", "Harmonicity bleibt null; der Materialabgriff regt die Tonanker an.", '''await globalThis.loadMyModalBody()
s("modalbody*2").mbmaterial('gong')
  .mbtuning('chord').mbchord('min9').mbharmonicity(0)
  .mbsympathetic(1).mbcoupling(1).mbcore(0.5)
  .mbdecay(2).mbvolume(0.2)'''),
("Reibung und Kontaktwolken", "Die fünf zusätzlichen Kontaktregler wirken auf die Typen 5–9.", '''await globalThis.loadMyModalBody()
s("modalbody*2").mbmaterial('waterphone')
  .mbexcitation('friction').mbduration(120).mbdensity(0.6)
  .mbcolor(0.4).mbimpact(0.1).mbstrikeamount(1)
  .mbpositionspread(0.3).mbvolume(0.2)'''),
("Offene und geschlossene Luftsäule", "Zwei getrennte Körper mit derselben Frequenzreferenz.", '''await globalThis.loadMyModalBody({instances:2})
stack(
  s("modalbody*2").mbinstance(0).mbmaterial('openairtube')
    .mbfrequency(220).mbharmonicity(0).mbstrikeamount(1)
    .mbposition(0.5).mbvolume(0.15),
  s("~ modalbody ~ modalbody").mbinstance(1).mbmaterial('closedairtube')
    .mbfrequency(220).mbharmonicity(0).mbstrikeamount(1)
    .mbposition(0).mbvolume(0.15)
)'''),
]
