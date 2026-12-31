#0 Git verwenden — erledigt (1.11.0)

#1 erledigt (1.12.0) — Wo sind mehr: auch für Reihe und Wolke. Fehler: - Wie viele (Wolke) Sybole in letzter Reihe werden abgeschnitten, obwohl auf dem Bildschirm noch viel Platz ist. -WIe viele punkte auf Würfel: Zahl nicht unter dem Würfel anzeigen. -Wo sind mehr Bienchen (2x), Bienchen zusammen rechnen (2x), Würfel zusammen rechnen: Hier Zahl anzeigen. Zahlen machen da Sinn, wo man sie mit den Mengen verknüpfen soll, aber nicht da, wo gezählt werden soll.

#2 erledigt (1.13.0) — Ergänzungen zum Thema Uhrzeit: Füge noch bei den Uhreiten etwas hinzu für 24h; Mit Tastaturerweiterung: halb, viertel vor, viertel nach, 10 nach, zwanzig nach, 5 vor halb, 5 nach, usw.
Ergänzungen zim Thema Geld: Wie stelle ich eine vorgebene Summe aus Geldscheinen/Münzen zusammen? Etwas kostet betrag X, ich gebe einen (glatten Betrag Y), wie viel bekomme ich zurück?

#3 erledigt (2.0.0) — Zeitbeschränkungen: Am Stück mit Mindestpause, zusätzlich pro Tag, pro Profil im Elternbereich einstellbar und ein und ausschaltbar

#4 erledigt (1.14.0) — Zeiten pro Lektion (> Erste Schritte): Zeiten je Uebung fuer 1 bis 3 Blitze

#5 erledigt (2.0.0) — Sterne erst ab min. 10

---
Aus einer Durchsicht am 6.9.2026 (Stand 2.1.3). Alles im Code nachgeprüft,
nach Dringlichkeit sortiert.

## Fehler

#6 erledigt (2.1.4) — Die Empfehlungskachel umgeht die Zeitsperre. Sie tippt direkt in
PracticeScreen, wie es "Nochmal" bis 2.1.3 tat — in der Pause lässt sich
darüber weiter üben. Alle drei Türen (Startdialog, Nochmal, Empfehlung) müssen
dieselbe Prüfung machen; am besten eine gemeinsame Stelle statt drei Kopien.
Nebenbei startet die Kachel mit `?? fallbackTaskCount`, also mit 10 Aufgaben,
solange die gespeicherte Länge noch lädt — genau das Erfinden eines Vorgabe-
wertes, das CLAUDE.md verbietet.

#7 erledigt (2.1.4) — Solange die Einstellungen laden, ist der Start erlaubt.
practiceAllowanceForProvider gibt bei `preferences == null` "unlimited"
zurück, und die Bildschirme setzen `?? PracticeAllowance.unlimited` obendrauf.
Der Kommentar an der Stelle sagt das Gegenteil. Ein Kind, das in der Pause
schnell tippt, kommt im ersten Frame durch. Richtig wäre: solange unbekannt,
ist der Start deaktiviert — dieselbe Regel wie bei der Aufgabenzahl.

#8 erledigt (2.1.4) — Der Pausenhinweis rechnet die Restzeit mit DateTime.now(), die Entscheidung
darüber mit clockProvider. Zwei Uhren für dieselbe Aussage; in der App
identisch, aber die Zeitgrenze ist genau der Ort, an dem das auseinanderlaufen
darf.

## Bedienbarkeit

#9 erledigt (2.1.6) — Fünf Aufgaben sind wählbar, bringen aber weder Sterne noch Blitze noch
einen Bestenlisteneintrag — und nichts sagt es. Die Zehnergrenze steht nur in
der Bestenliste und in der Übersicht über alle Kinder, nicht im Startdialog
und nicht im Ergebnis. Ein Kind wählt die erste Kachel, rechnet fünf Aufgaben
fehlerfrei und bekommt drei leere Sterne ohne Erklärung.

#10 erledigt (2.1.6) — Keine Vorwarnung vor der Zeitgrenze. Nirgends steht, wie viel Übungszeit
heute noch bleibt; die Sperre kommt unangekündigt nach einem Durchgang. Ein
"noch 5 Minuten" vor dem Start des letzten Durchgangs wäre freundlicher — und
ein Kind könnte sich die Runde einteilen.

#11 erledigt (2.1.6) — Der Münzhaufen lässt sich nur Stück für Stück abräumen. Wer sich bei
"Betrag zusammenlegen" vertut, tippt sechsmal die Rücktaste. Ein langer Druck
oder eine eigene Taste zum Leeren würde reichen.

## Fehlt

#12 erledigt (2.1.5) — Kein Ton. Der ursprüngliche Plan sah Ton und Haptik vor, es gibt nur
Haptik. Ein kurzer Klang bei richtig/falsch hilft Kindern, die das Tablet
flach auf dem Tisch haben und die Vibration kaum spüren.

#13 erledigt (2.1.5) — Die Wiedervorlage schwerer Aufgaben greift bei den Vorrats-Lektionen
nicht: _generateFixedSumTasks und _generateClockPhraseTasks ignorieren den
review-Parameter. Bei "Uhrzeit sagen" kommen in zehn Aufgaben zehn der elf
Formen dran — ausgerechnet die schwerste kann die fehlende sein. Ein Vorrat
könnte die Wiedervorlage-Formen an den Anfang des Blocks ziehen, statt sie zu
verwerfen.

#14 erledigt (2.4.6) — Klickgeräusch ist nur einmal hörbar.

#15 erledigt (2.4.6) — Abbruch einer Übung hat über einen kurz sichtbaren Pausenscreen geführt.

#16 erledigt (2.4.7) — Um zu verhindern, dass man bei leichten Übungen nur auf Geschwindigkeit geht, ein konfigurierbateres Maximum Sterne pro Übung pro Tag einführen, einstellbar im Elternbereich die die Zeiten auch

#17 erledigt (2.5.0) — Im Elternbereich, Übungsverlauf: Knopf zum Aufräumen unvollständiger Übungsläufe, nur für ausgewählte Version. Das und auch das normale Löschen einer Übung darf die Bestenliste und STerne/Blitze beeinflussen, aber nicht die verbrauchte Zeit. Version 2.5.0

#18 erledigt (2.6.0) — Grüner Knopf für Pineingabe unnötig: Entwerder Eingabe abwarten oder nicht mehr anzeigen.

#19 erledigt (2.6.0) — Neuer default für Gesamtzeit zum Üben: 60 min statt 120 min

#20 erledigt (2.6.0) — Profil temporär im Elternbereich sperrbar machen

#21 erledigt (2.6.2) — Klick unter Linux: kam einmal, das zweite Mal leiser,
dann gar nicht mehr. Ursache war nicht die App, sondern die Länge des Tons:
zwischen zwei Klicks wird der Abspielstrang angehalten, was den
PulseAudio-Strom korkt, und die echte Soundkarte braucht danach einige
Millisekunden. Der 35-ms-Klick fiel komplett in dieses Anlaufen. Mit
demselben Integrationstest gemessen, nur das Ausgabegerät gewechselt: am
Null-Sink 33 von 33 Klicks, an der echten Karte 1 von 33 — deshalb sah jede
frühere Messung gesund aus. Mit 45 ms Stille vorn und längerem Ausklang
kommen an der echten Karte 33 von 33 an.

Auf dem Weg dorthin nebenbei gefunden und behoben (2.6.1): feste
Abspieler-IDs plus ein nicht abgewartetes dispose ließen warmUp bei jedem
zweiten Durchgang hängen. Ein echter Fehler, aber nicht dieser.

#22 erledigt (2.6.3) — click Geräusch ist jetzt unter Android spürbar später, als Hauptplattform nicht ideal

#23 erledigt (2.7.0) — Neue Übung: Punkt vor Strich Rechnung: a */ b +- c
(Division ohne Rest, alles im Bereich unter 100). Eine Lektion in „Mal und
Geteilt", beide Reihenfolgen (Punktrechnung vorn und hinten) gleich häufig.
Ein Task trägt jetzt drei Operanden und zwei Rechenarten (Schema v12), damit
Wiedervorlage und „schwere Aufgaben" den vollständigen Term speichern statt
ihn falsch aufzuschreiben.

#24 erledigt (2.8.0, Frist vereinfacht in 2.8.1) — Aufgaben: Ein Elternteil
weist einem Kind eine Lektion zu, mit Rhythmus (täglich oder wöchentlich, die
Woche endet Sonntagabend), wie vielen Durchgängen zu wie vielen Rechnungen,
und mit Mindeststernen und -blitzen. Der Tagesdeckel aus #16 wird dabei ausgesetzt,
aber nur für die zugewiesene Lektion und nur, bis der laufende Zeitraum sein
Ziel erreicht hat — sonst könnten drei missglückte Versuche die Wertung für
den Tag aufbrauchen, bevor die Aufgabe je erfüllt wurde. Für das Kind erscheint
eine offene Aufgabe als Karteikarte in einer eigenen Gruppe „Deine Aufgaben"
ganz oben im Katalog, nach Frist sortiert; eine erfüllte Karte bleibt bis zum
Ende des Zeitraums stehen, gedämpft und mit grünem Haken, aber weiter
antippbar. Eine Aufgabe wird nie geändert, nur beendet und neu angelegt, damit
„geschafft an 12 von 15 Tagen" eine stabile Messlatte behält; der
Elternbereich zeigt genau diese Statistik samt einem Punktestreifen der
letzten vierzehn Zeiträume.

Nachtrag 2.8.1: Die Uhrzeit als Frist ist wieder weg (Schema v14). Ein Kind
schaut nicht auf die Uhr, und „noch bis 18:00" war Druck ohne Zweck; gemeint
ist ohnehin „heute" oder „diese Woche". Nebenbei fiel damit eine
Ungereimtheit weg: mit einer Uhrzeit galt ein Tag, dessen Frist um 18 Uhr
verstrichen war, um 20 Uhr noch als laufend. Jetzt ist die Frist das Ende des
Zeitraums, und beides ist dieselbe Frage.

#25 erledigt (2.8.2) — Ein Profil sperrte sich über Tage selbst: die
Übungszeit von gestern zählte gegen das heutige Tageslimit. Die Tagesgrenze
wurde in jeder Regel einzeln aus `clockProvider` gebildet, also genau einmal
beim Bau des Providers, und auf einem Tablet wird die App nicht neu
gestartet. Verborgen hat es sich dadurch, dass der einzige Weckruf an
`breakUntil` hing und damit nur lief, während ohnehin gesperrt war — der Tag
sprang genau dann um, wenn es am wenigsten nötig war. Jetzt kommt die Grenze
aus `dayStartProvider` und wird beim Zurückkehren in den Vordergrund neu
gestellt.

#26 erledigt (2.8.3) — Neue Gruppen werden pro Profil nur noch dann
automatisch sichtbar, wenn sie an eine schon aktive Gruppe grenzen. Dafür
merkt sich `users.known_groups` (Schema v15), gegen welchen Katalog die
Sichtbarkeit entschieden wurde — ohne das lässt sich „vom Elternteil
angelassen" nicht von „gab es damals noch nicht" unterscheiden. Gemessen wird
nur gegen bekannte Gruppen, damit bei zwei gleichzeitig ergänzten nicht die
eine die andere mitzieht. Bestehende Profile sehen nach dem Update
unverändert dasselbe.

#27 erledigt (2.9.0) — Die Profilverwaltung war unübersichtlich geworden: neun
Abschnitte in einem Dialog-Scroll mit „Speichern" darunter, und vier
beschriftete Knöpfe in jeder Zeile. Jetzt öffnet ein Tipp auf die Zeile einen
eigenen Bildschirm mit App-Bar — Kreuz links, „Speichern" mit Haken rechts,
beides immer sichtbar. Die Zurück-Geste fragt, wenn etwas ungespeichert ist,
und schweigt sonst. Die Sperre steht als eigener Block ganz oben, gesperrte
Profile erscheinen in der Liste gedämpft und mit Schloss. Üben und Zeit
stehen im Querformat nebeneinander, darunter fällt es auf eine Spalte zurück.
Umbenennen, Zurücksetzen und Löschen sind aus der Zeile in den Block
„Aufräumen" am Fuß des Bildschirms gewandert.

#28 erledigt (2.9.1) — In den Ersten Schritten gab es immer drei Sterne,
unabhängig von den Fehlern. Damit sagten die Sterne dort nichts, und ein
einziger Durchgang je Lektion räumte die Gruppe aus dem Katalog, weil
„Fertige Lektionen ausblenden" in der ersten Stufe nur nach Sternen fragt.
Jetzt gilt überall dieselbe Regel: die Fehlerquote entscheidet. Ausgenommen
bleibt allein die Mindestlänge — fünf Bilder zu zählen ist dort ein richtiger
Durchgang. Bereits verdiente Sterne bleiben stehen, sie werden nur nach oben
geschrieben; wer einen sauberen Stand will, gibt sie im Elternbereich zurück.

#29 erledigt (2.9.2) — Die Zeit auf den Lektionskacheln wurde auf schmaleren
Geräten abgeschnitten: bei vier fest eingestellten Spalten blieben ihr auf
960 dp noch 19 dp. Die Fußzeile trägt sechs Symbole zu 24 dp, und nur die
Zeit gibt nach. `tileColumns` wählt die Spaltenzahl jetzt nach der Breite.
Aufgefallen war es nie, weil die Layouttests mit devicePixelRatio 1 auf
1280x800 laufen, also im großzügigen Fall — und weil abgeschnittener Text
kein Layoutfehler ist.

#30 erledigt (2.9.3) — Nachtrag zu #29: die Kopfzeile des Übungsbildschirms
läuft mit ihren Beschriftungen unter rund 900 dp über. Unter 950 dp geben
„Statistik" und „Wechseln" deshalb ihr Wort auf und bleiben als Symbol mit
Tooltip. Dabei stellte sich heraus, dass die erste Messung falsch war: die
quadratische Testschrift macht jedes Wort doppelt so breit, weshalb die
Kopfzeile im Test schon bei 960 dp überlief, auf einem Gerät aber erst unter
900. Auf keinem Tablet trat das je auf.

#31 erledigt (2.9.4) — Der Tagesdeckel für gewertete Durchgänge gilt in den
Ersten Schritten nicht mehr. Dort gibt es nichts zu erschleichen: keine Uhr,
keine Bestenliste, keine Blitze. Bewirkt hat er nur, dass ein vierter Anlauf
keine Sterne mehr brachte — bei den Jüngsten, für die ein vierter Anlauf
genau das ist, wofür die Gruppe da ist. Der Hinweis „zählt heute nicht mehr"
erscheint dort ebenfalls nicht mehr.

#32 erledigt (2.10.0) — Der Übungsverlauf im Elternbereich lässt sich jetzt
zusätzlich nach Zeit eingrenzen: Alle, Heute, 7 Tage, 30 Tage, in einer
eigenen Chip-Reihe unter der nach Kind. Gezählt werden ganze Kalendertage,
gerechnet über DateTime, damit die Zeitumstellung keinen Tag verschiebt. Der
Aufräumknopf für abgebrochene Durchgänge folgt beiden Filtern und entfernt
genau die Zeilen, die auf dem Bildschirm stehen; die Rückfrage nennt Kind und
Zeitraum.

#33 erledigt (2.10.1) — Gruppentitel wurden neben dem Lektionstitel
kleingeschrieben, also „uhrzeit und geld" statt „Uhrzeit und Geld". Im
Deutschen ist ein Gruppentitel ein Name; die Kleinschreibung stand an drei
Stellen (Übungsverlauf, Aufgabenliste, Statistiktabelle) und ist überall weg.
Beim Durchsehen der übrigen Texte im Aufgabenbereich: „Mindestens Sterne"
und „Mindestens Blitze" heißen jetzt „Mindeststerne" und „Mindestblitze", der
Platzhalter der Lektionsauswahl „Bitte auswählen" statt „auswählen".

#34 erledigt (2.10.2) — Am Ende eines Durchgangs war nicht zu erkennen, was
die Aufgabe überhaupt verlangt hatte. Der Ergebnisbildschirm zeigt jetzt die
geforderten Sterne und Blitze in denselben Symbolen wie die verdienten, dazu
den Stand („zählt für deine Aufgabe: 1 von 3") oder den grünen Haken, wenn
sie erfüllt ist.

#35 erledigt (2.10.3) — Eine laufende Aufgabe lässt sich im Elternbereich
ändern: Rhythmus, Durchgänge, Rechnungen, Mindeststerne und Mindestblitze.
Kind und Lektion bleiben fest, die machen eine andere Aufgabe daraus. Der
Erledigt-Status zieht automatisch nach, weil an einer Aufgabe nichts
eingefroren ist — eine höher gehängte Latte nimmt den grünen Haken von heute
also wieder weg, eine tiefer gehängte gibt ihn zurück.

#36 erledigt (2.11.0) — Eine Aufgabe kann mehrere Übungen umfassen, gewählt
über eine Mehrfachauswahl. Erledigt ist sie, wenn jede davon erfüllt ist;
gemessen wird jede für sich. Beim Ändern sind schon geschaffte Übungen
gedämpft und abgehakt, aber weiter abwählbar, und mindestens eine muss stehen
bleiben. Für das Kind ändert sich nichts: jede Übung ist ihre eigene
Karteikarte wie bisher. Schema v16 benennt die Spalte auf eine Liste um, eine
einzelne ID ist bereits eine gültige einelementige Liste.

#37 erledigt (2.12.0) — Aus einer Durchsicht des ganzen Projekts:

* Der Elternbereich zeigt, wann zuletzt gesichert wurde, und mahnt nach vier
  Wochen. Vorher erinnerte nichts daran, obwohl alles auf einem Tablet liegt.
* Gelöschte Durchgänge lassen sich direkt danach zurückholen. Sie werden
  ohnehin nur markiert, es fehlte allein der Weg zurück.
* Der Startdialog nennt jetzt auch die geforderten Sterne und Blitze, nicht
  erst der Ergebnisbildschirm. Die Marke auf der Profilkachel zählt nur noch
  offene Aufgaben und sagt „alles geschafft", wenn nichts mehr aussteht.
* Rohe Ausnahmetexte stehen nicht mehr auf Kinderbildschirmen; im
  Elternbereich bleibt die technische Zeile, dort kann jemand etwas damit
  anfangen. Nach einem Duell meldet sich die App wieder ab.

Nachgemessen und in Ordnung: bis 130 % System-Schriftgröße bricht kein
Bildschirm, und Duell-Durchgänge werden je Kind gespeichert und zählen auf
die Übungszeit.

#38 erledigt (2.12.1) — Die drei offen gebliebenen Punkte aus der Durchsicht:

* Gelöschte Durchgänge lassen sich über den Chip „Gelöschte" im
  Übungsverlauf auch später zurückholen, nicht nur in den acht Sekunden, die
  die Meldung steht.
* Die Elternliste sagt je Lektion, wie viele abgeschlossene Zeiträume sie
  gehalten hat. Der Punktestreifen sagte nur, dass einer gerissen wurde.
* Die Zahl am Aufräumknopf kommt aus einer eigenen Abfrage statt aus der
  angezeigten Liste, die bei 200 Zeilen endet. Ist die Liste abgeschnitten,
  steht das jetzt dabei.

#39 erledigt (2.12.2) — Die beiden Prüflücken geschlossen: die Layouttests
laufen zusätzlich auf 960x600 (was ein 10-Zoll-Tablet mit 1920x1200 meldet)
und mit einer echten Schrift statt der quadratischen Testschrift. Beides
förderte sofort etwas zutage — die Lektionstabelle der Statistik lief bei
960 dp über, und der Startdialog passte mit aufgeklappter Erklärung nicht
mehr auf einen 600 dp hohen Schirm. Beides behoben, nicht weggeprüft.

#40 erledigt (2.13.0) — Aufgaben lassen sich planen statt nur wiederholen.
Aus „täglich/wöchentlich" werden zwei Felder: was ein Zeitraum ist (Tag oder
Woche) und ob er wiederkommt. Eine einmalige Aufgabe trägt ein Datum, und
mehrere nebeneinander sind ein Plan — heute das, morgen jenes, diese Woche
das, nächste Woche jenes. Dazu die Option „Nachziehen": eine nicht erledigte
einmalige Aufgabe bleibt stehen, bis sie gemacht ist, der Tag selbst gilt
aber weiter als verpasst. Nachziehen gibt es nur für einmalige; bei
wiederkehrenden wäre es eine Schuld ohne Boden. Für das Kind ändert sich
nichts an der Darstellung.

#41 erledigt (2.13.1) — Zwei lose Enden aus 2.13.0: die Aufgabenliste im
Elternbereich ist nach dem Tag sortiert, zu dem eine Aufgabe gehört, nicht
nach dem Zeitpunkt der Eingabe — sonst liest sich ein Plan nicht als Plan.
Und eine vergangene einmalige Aufgabe sagt nur dann „noch offen", wenn sie
wirklich nachgezogen wird; sonst steht dort der Tag, an dem sie war.

#42 erledigt (2.13.2) — Eine einmalige Aufgabe bekam im Elternbereich die
Wiederholungsstatistik der wiederkehrenden: „Geschafft an 0 von 1 Tagen" und
ein einzelner Punkt. Sie hat einen Zeitraum, also gibt es ein Urteil statt
einer Zählung: geschafft, verpasst, verpasst und später nachgeholt, oder
steht noch aus. Dabei fiel auf, dass ein bewusst rückdatierter Tag durch die
Regel fiel, die eine wiederkehrende Aufgabe vor Tagen schützt, die es vor ihr
gab — für eine einmalige gilt sie nicht, ihr Tag ist gewählt.

#43 erledigt (2.13.3) — Alles vorbereitet, was F-Droid aus dem Repository
liest: Titel, Kurz- und Langbeschreibung auf Deutsch und Englisch, ein
Änderungshinweis, ein 512er-Icon und zehn Screenshots, alle unter
`fastlane/metadata/android/`. Die Bilder entstehen aus der App selbst
(`tool/screenshots_test.dart`), nicht aus einem Emulator, und mit der echten
Roboto — mit DejaVu brach die Statistiktabelle „Zehnerübergang" mitten im
Wort um, ein Fehler, den es auf dem Gerät nicht gibt. Die Übungshistorie in
den Bildern kommt aus dem echten Aufgabengenerator und ist über drei Wochen
verteilt: mit einem gemeinsamen Satz Zahlen stand in jeder Tabellenzeile
dasselbe, und mit einheitlichem Zeitstempel zeichnete die Lernkurve ein Kind,
das langsamer wird. Dazu die Versionen von 1.11.0 an nachträglich getaggt —
eine Build-Recipe zeigt auf einen Tag, nicht auf einen Branch.

#44 erledigt (2.13.3) — Ein Test lief eine Woche lang richtig und sonntags
falsch: „die Tageskarte steht vor der Wochenkarte" gilt nur, solange die
Woche später endet als der Tag. Am Sonntag laufen beide im selben Moment ab,
und dann entscheidet das Alter — was der Test daneben ohnehin prüft. Der Test
stellt die Uhr jetzt selbst auf einen Mittwoch, statt sich auf den Kalender
zu verlassen.

#45 erledigt (2.13.4) — Zwei Vorbedingungen für F-Droid eingelöst. Der
versionCode steht jetzt in `pubspec.yaml` (`2.13.4+21304`) statt nur in den
Build-Skripten: F-Droid liest ihn von dort und erkennt daran, dass ein neuer
Tag eine neuere Version ist. Damit findet `UpdateCheckMode: Tags` jede
weitere Veröffentlichung von selbst, und der Eintrag in der Recipe entsteht
ohne Zutun. Weil die beiden Zahlen jetzt auseinanderlaufen können, rechnet
`test/pubspec_version_test.dart` die Regel nach.

Dazu die SDK-Grenze von `^3.14.0-95.2.beta` auf `^3.13.0` gesenkt und damit
auf den stabilen Kanal umgestellt. Die Beta-Grenze stammte nicht aus Bedarf,
sondern daher, dass `flutter create` mit einem Beta-SDK lief; die höchste
Forderung unter den Abhängigkeiten war `^3.12.0`. Ein Beta-Tag in der
F-Droid-Recipe wäre schwer zu begründen gewesen.

Beim Gegenprüfen am fertigen APK fiel auf, dass „keine einzige
Android-Berechtigung" nicht stimmte: AndroidX legt eine eigene an,
`DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` mit `protectionLevel="signature"`.
Sie erlaubt nichts — sie hält einen intern angemeldeten Empfänger von anderen
Apps fern —, aber F-Droid zeigt die Liste an, und dort hätte ein Eintrag
gestanden, den die Beschreibung bestreitet. Datenschutzerklärung, README und
beide Store-Texte sagen es jetzt genau.

#46 erledigt (2.13.5) — Die Einreichung bei F-Droid durch deren eigene CI
gezogen. Drei Beanstandungen, alle behoben: `AutoUpdateMode: Version v%v` ist
ungültig (erlaubt sind nur `None` und `Version`, der Tag-Präfix gehört nicht
dorthin), `AutoName` muss in der Recipe stehen, sonst trägt `checkupdates` ihn
nach und schlägt deswegen fehl — und das fertige APK enthielt einen
Extra-Block, den das Android-Gradle-Plugin anlegt und mit einem
Google-Play-Schlüssel verschlüsselt. Was darin steht, kann von außen niemand
nachprüfen, also weist F-Droid das APK ab. `dependenciesInfo` in
`android/app/build.gradle.kts` schaltet ihn ab; gegengeprüft am gebauten APK,
im Signing Block stehen jetzt nur noch die v2-Signatur und Füllbytes.

Der Bauer von F-Droid hat die App dabei selbst gebaut und signiert. Damit ist
auch die offene Frage beantwortet, ob der Rückfall auf den Debug-Schlüssel
stört, wenn keine `key.properties` da ist: er stört nicht, `apksigner`
ersetzt die Signatur.

#47 erledigt (2.13.6) — Zwei Wünsche des F-Droid-Paketierers am Merge
Request: `commit:` in der Recipe ist ein vollständiger Commit-Hash statt
eines Tags, und die Flutter-Version steht im Projekt statt in der Recipe.
Dafür gibt es jetzt `.flutter-version`; die Recipe liest die Datei aus und
checkt genau diesen Tag aus. Die Build-Skripte warnen, wenn das installierte
Flutter nicht dazu passt.

#48 erledigt (2.13.7) — Zwei Aufräumarbeiten aus den Infos der F-Droid-CI.
Das APK lässt sich jetzt nach Prozessorart aufteilen, mit den Codes, die
F-Droid dafür erwartet: `versionCode * 10` plus 1, 2 oder 3. Flutters eigenes
Schema (`abi * 1000` davor) ist abgeschaltet, damit es nur eines gibt. Am
gebauten APK geprüft: 213061, 213062 und 213063 bei 18 bis 22 MB statt 60 MB
für alle zusammen, und das APK für alle behält 21306. Die Recipe zieht erst
nach der Aufnahme nach.

Dazu `cupertino_icons` entfernt: aus der Vorlage von `flutter create`, nirgends
benutzt, 0,2 MB Schrift im APK.

#49 erledigt (2.13.8) — Eigener Release-Schlüssel und Vorbereitung für
Reproducible Builds, auf Wunsch des F-Droid-Paketierers. `build_android.sh
--github` baut zusätzlich drei APKs nach Prozessorart, genau wie die Recipe
sie baut, prüft, dass keines debug-signiert ist, und veröffentlicht alle vier
als GitHub-Release. Vor dem ersten Build prüft es Schlüssel, Flutter-Version,
sauberen Arbeitsbaum und dass HEAD genau auf dem gepushten Tag steht — ein
APK aus einem anderen Stand könnte F-Droid nie nachbauen. Hochgeladen wird
ohne Überschreiben, weil F-Droid die Signatur aus genau diesen Dateien
übernimmt.

#50 erledigt (2.13.9) — Der erste Reproducible Build bei F-Droid scheiterte an
einer einzigen Datei: `libdartjni.so` aus `package:jni`, beim Build aus C
kompiliert. Der NDK schreibt eine Build-ID hinein, die über die Debug-Infos
mit absoluten Pfaden gerechnet wird, und F-Droids NDK liegt woanders als der
eigene. Die ID ist jetzt für alle nativen Plugin-Builds abgeschaltet.
Dart-Code, Flutter-Engine und SQLite stimmten schon beim ersten Anlauf Byte
für Byte.

#51 offen — Auf einem Fire HD stürzt das Einspielen einer Sicherung ab, wenn
die Datei in der Dateiauswahl direkt aus der Nextcloud-App kommt. Nach
Kopieren nach „Downloads" klappt es. An den Daten liegt es nicht: dieselbe
Sicherung (aus 2.9.x, Schema 15) spielt sich im Test fehlerfrei ein, auch
über vorhandene Daten, und alle Hauptbildschirme bauen danach auf. Verdacht:
Fire OS beendet die App, solange die Nextcloud-Auswahl vorne ist, oder die
Übergabe der Datei blockiert. Zum Beheben braucht es den Absturzbericht per
`adb logcat`. Wichtig, weil die App selbst empfiehlt, Sicherungen in eine Cloud
zu legen.

#52 erledigt (2.14.0) — Zwei neue Lektionen zum Stellenwert, eine je
Zahlenraum: „Einer und Zehner" bis 100 und „Einer, Zehner, Hunderter" bis
1000. Beide bilden aus genannten Anzahlen je Stelle die Zahl bilden. Die Anzahlen gehen
bewusst über neun hinaus, hohe Stellen und große Anzahlen werden seltener
gezogen. Die Antwort bleibt unter 10000 und darf als einzige im Katalog vier
Ziffern haben. Die Teile stehen untereinander, weil sie in einer Zeile über den
Rand liefen.

#53 erledigt (2.14.0) — Neue Gruppe „Mit Tausendern" zwischen „Bis 1000" und
dem Einmaleins, mit fünf Lektionen: glatte Tausender, glatte Hunderter, ein
Platzhalter dazwischen, die Stellen bis zum Tausender und Plus und Minus ohne
Übergang. „Glatt" ist dabei eine Eigenschaft der Zahlen (`roundTo`) und keine
eigene Aufgabenform. Die Stellenwertlektion in „Bis 1000" hört dafür bei den
Hundertern auf; sie hatte vorher Antworten bis 9999 in einer Gruppe, die
anders heißt.

#54 erledigt (2.14.1) — Beim Anlegen einer Aufgabe stehen nur noch Übungen aus
Bereichen zur Wahl, die das Kind auch sieht; eine Aufgabe aus einem
abgeschalteten Bereich wäre unerfüllbar gewesen. Was schon in der Aufgabe
steht, bleibt in der Liste, sonst ließe es sich nicht mehr herausnehmen. Die
Regel steht als reine Funktion in der Fachlogik und ist dort geprüft.

#55 erledigt (2.14.2) — Eine Pause, die ablief, während das Tablet schlief,
blieb nach dem Aufwachen stehen: um 13 Uhr hieß es noch „Weiter geht es um
11:15 - gleich". Der Pausenwecker ist ein Dart-Timer auf der monotonen Uhr,
die im Standby stillsteht, und das Zurückkehren in den Vordergrund fragte nur
den Tagesbeginn neu, der am selben Tag unverändert blieb. `refreshDay` fragt
jetzt auch die Erlaubnis selbst neu; ein Test stellt den Sprung der Wanduhr
ohne Timer nach.

#56 erledigt (2.15.0) — „Rückgängig" nach dem Löschen oder Aufräumen im
Übungsverlauf verschwand nie mehr: nicht nach den acht Sekunden, nicht beim
Verlassen des Elternbereichs. Seit Flutter 3.29 bleibt eine SnackBar mit
Aktion stehen, bis jemand tippt, und sie hing am Messenger der ganzen App.
Jetzt `persist: false`, ein eigener Messenger für den Elternbereich, und der
Verlaufsreiter nimmt sie beim Wechseln mit. Drei Tests, je Weg einer.

#57 erledigt (2.15.0) — Erledigte Aufgaben lassen sich auf dem
Kinderbildschirm ausblenden, im selben Menü wie fertige Lektionen oder im
Profil. Standard aus, denn der Haken ist die Belohnung. Sind alle Karten
ausgeblendet, steht dort „Alles erledigt!" statt eines leeren Rasters; ist gar
keine Aufgabe mehr zu zeigen, verschwindet auch die Überschrift. Schema v18.

#58 erledigt (2.15.0) — Im Elternbereich blendet „Erledigte ausblenden"
beendete und abgelaufene Aufgaben aus, mit der Zahl der ausgeblendeten
daneben. „Erneut stellen" legt aus einer erledigten Aufgabe eine neue an,
vorbelegt und ab heute; die alte bleibt mit ihrer Statistik stehen.

#59 erledigt (2.15.0) — Der Erklärtext zu „Fertige Lektionen ausblenden" in
den Profil-Einstellungen behauptete noch, die Ersten Schritte blieben immer
stehen. Das gilt seit 2.9.1 nur für die strengere Stufe.

#60 erledigt (2.15.1) — Der Elternbereich schließt sich selbst: nach drei
Minuten ohne Berührung und sobald die App in den Hintergrund geht. Zurück geht
es zum Profilbildschirm, auch aus Unterseiten und Dialogen heraus;
ungespeicherte Änderungen fallen dabei weg. Sichern und Einspielen verlassen
die App mit Absicht und halten ihn so lange offen.

#61 erledigt (2.15.1) — „PIN ändern" löschte die alte PIN, bevor die neue
feststand. Wer abbrach, stand ohne PIN da, und der Elternbereich öffnete sich
danach ohne Abfrage. Die alte gilt jetzt, bis die neue bestätigt ist.

#62 erledigt (nach 2.15.1, ohne eigene Version) — F-Droid zeigte bei keiner
Version „Was ist neu": die Änderungshinweise hießen nach dem versionCode aus
`pubspec.yaml`, veröffentlicht werden aber die Codes je Prozessorart (mal zehn
plus 1/2/3). Gefunden hat es ein Tester im Merge Request. Ab jetzt drei
Dateien je Version und Sprache, geprüft von `flutter test` vor dem Taggen und
von `build_android.sh --github` noch einmal. Wirkt ab der nächsten Version.

---
Paket 2.17.0.

#63 erledigt (2.17.0) — Ergebnisbildschirm lief bei 960×600 mit Fehlversuchen
und Serie um 35 px über. Gesamtzeit und die Zeile mit Lektions- und
Gesamtsternen sind entfallen, die Serie steht in der Kopfzeile.

#64 erledigt (2.17.0) — Die Wiedervorlage vergaß nie: ein einziger Fehler hielt
eine Rechnung für immer im Vorrat. Jetzt zählen je Rechnung die letzten drei
Versuche.

#65 erledigt (2.17.0) — Die Empfehlung „wackelig" richtete sich nach der
Fehlerquote seit Anbeginn. Jetzt nach den letzten drei Durchgängen.

#66 erledigt (2.17.0) — Die Beschreibung von „Plus und Minus ohne Übergang bis
10000" nannte Beispiele, die so nie gestellt werden. Neue Beispiele in allen
Sprachen.

#67 erledigt (2.17.0) — Blitz-Zielzeiten: zweistelliges Mal und Geteilt
10,5 s, 24-Stunden-Uhr 10 s. Nur angehoben, nie gesenkt.

#68 erledigt (2.17.0) — Die Store-Bilder waren leere oder Fehlerseiten: dem
Screenshot-Werkzeug fehlten die Lokalisierungen.

#69 erledigt (2.17.0) — Hilfe nach Fehlern: Tipp nach dem zweiten, Lösung zum
Eintippen nach dem dritten Fehlversuch.

#70 erledigt (2.17.0) — Der Ergebnisbildschirm zeigt die kniffligen Aufgaben
mit Lösung.

#71 erledigt (2.17.0) — „Diese Aufgaben dauern am längsten" in der Statistik
zeigte seit 2.16.0 (Texte aus der Fachlogik gelöst)
`Task(TaskForm.result, 81, 18, …)` statt der Rechnung. Aufgefallen beim Erneuern der Store-Bilder.

---
Paket 2.18.0.

#72 erledigt (2.18.0) — Ein neues Profil sah alle zehn Bereiche, und ein
Zweitklässler bekam zuerst Bienchenzählen empfohlen. Beim Anlegen fragt der
Editor jetzt nach der Klasse; bestehende Profile bleiben, wie sie sind.

#73 erledigt (2.18.0) — Der Katalog war eine lange Liste ohne Sprungmöglichkeit.
Ab drei Bereichen steht darüber eine Sprungleiste.

#74 erledigt (2.18.0) — Ergebnisbildschirm: die Serie schwebte mitten in der
Kopfzeile. Sie steht jetzt rechts am Rand.

---
Paket 2.19.0.

#75 erledigt (2.19.0) — Neuer Bereich „Runden und Überschlagen" mit sieben
Lektionen: auf Zehner und Hunderter runden, Plus und Minus überschlagen.

#76 erledigt (2.19.0) — „Mit Tausendern" bekam Plus und Minus mit Übergang bis
10000.

#77 erledigt (2.19.0) — Quadratzahlen bis 20 · 20 bei „Mal und Geteilt".

#78 erledigt (2.19.0) — Zeitspannen bei „Uhrzeit und Geld": Minuten dazwischen,
Dauer, Ende.

#79 erledigt (2.19.0) — Neuer Bereich „Längen und Gewichte" mit sechs Lektionen
zum Umrechnen.

#80 erledigt (2.19.0) — Die Migration auf v15 trug den jeweils aktuellen Katalog
als „bekannt" ein; neue Bereiche wären bei Updates von alten Versionen für jedes
Kind an gewesen. Die Liste ist jetzt die von damals, auch beim Einspielen alter
Sicherungen.

---
Paket 2.20.0.

#81 erledigt (2.20.0) — Neuer Bereich „Schriftlich rechnen" mit elf Lektionen:
Plus und Minus untereinander, Eingabe von rechts nach links, antippbare
Merkzahlen, Tipp Spalte für Spalte.

#82 erledigt (2.23.0) — Wer seit 2.18.0 das Profil nicht gespeichert hat und bis
1000 übt, bekommt jetzt auch „Schriftlich rechnen": die Nachbarregel misst gegen
den nächsten **bekannten** Bereich auf jeder Seite und überspringt neue.

---
Paket 2.21.0.

#83 erledigt (2.21.0) — Münzen und Scheine sind gezeichnet: im Münz-Tastenfeld,
im gelegten Haufen, beim Zählen, beim Rückgeld und auf den Kacheln.

#84 erledigt (2.21.0) — Auf Englisch rechnet die App mit Dollar und US-Stücken,
in allen anderen Sprachen mit Euro.

#85 erledigt (2.21.0) — Eigener Bereich „Geld“; „Uhrzeit und Geld“ heißt
„Uhrzeit und Zeitspannen“. Wer den alten Bereich anhatte, bekommt den neuen.

#86 erledigt (2.21.0) — Neun neue Geldlektionen: Zählen (drei), ganze Euro,
Umwandeln, Ergänzen, Überschlagen, Einkaufen auf dem Basar (zwei).

---
Paket 2.22.0.

#87 erledigt (2.22.0) — Der Startbildschirm zeigt die Bereiche als Karten mit
Beispiel und Sternenstand; ein Tipp öffnet die Lektionen eines Bereichs.

#88 erledigt (2.22.0) — „Zuletzt geübt“: eine Reihe mit den jüngsten Lektionen
unter der Empfehlung.

#89 erledigt (2.22.0) — Einmaleins vorwärts und rückwärts in einem Bereich, die
beiden Lektionen einer Reihe nebeneinander.

#90 erledigt (2.22.0) — Die Sprungleiste ist mit dem langen Katalog weggefallen.

#91 erledigt (2.22.0) — Die Kopfzeile lief bei 960 dp über, sobald Sterne und
Blitze zweistellig waren und eine breite Schrift lief; sie schrumpft jetzt.

---
Paket 2.23.0.

#92 erledigt (2.23.0) — Neuer Bereich „Schriftlich mal und geteilt" mit zwölf
Lektionen: Mal (auf Deutsch in einer Zeile, sonst untereinander), Geteilt Ziffer
für Ziffer, auch mit Rest.

#93 erledigt (2.23.0) — Merkzahlen und Zwischenreste: kleines Feld antippen,
dann die Ziffer; nie bewertet. Tipps Spalte für Spalte bzw. Schritt für Schritt.

#94 erledigt (2.23.0) — Der Bereich erscheint bei allen, die „Schriftlich
rechnen" haben; neue Profile bekommen ihn ab Klasse 4.

---
Paket 2.24.0.

#95 erledigt (2.24.0) — Drei Lektionen zum Umrechnen von Zeiteinheiten in
„Uhrzeit und Zeitspannen“: Stunden und Minuten, Minuten und Sekunden, beides
gemischt; in beide Richtungen, mit der Falle 1 h 5 min = 65 min.
