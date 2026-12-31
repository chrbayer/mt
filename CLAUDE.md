# Projektkonventionen

Zuerst `MEMORY.md` lesen (nur lokal vorhanden) und dort weiterpflegen; Skripte
und Testbilder nach `.agent/`.

## Sprache

Oberfläche und Dokumentation auf Deutsch, Code-Bezeichner und Kommentare auf
Englisch.

**Commit- und Tag-Nachrichten auf Englisch**, seit 2.16.0. Seit die App fünf
Sprachen spricht, lesen auch Übersetzer und Melder ohne Deutsch die Historie
mit; ältere Commits bleiben, wie sie sind.

Die Texte der Oberfläche stehen in `lib/l10n/app_de.arb` (Vorlage für
`flutter gen-l10n`, Konfiguration in `l10n.yaml`, erzeugter Code ebenfalls in
`lib/l10n/`) und werden im Widget über `context.l10n` geholt. **Neue Texte
dort anlegen, keine Strings in Widgets** — Mehrzahl über ICU `plural`,
Platzhalter mit Typangabe. Wo außerhalb eines Widgets Text gebraucht wird
(Dialog-Helfer, Zustandsobjekte), kommt er an der Aufrufstelle aus dem
Kontext und wird hineingereicht. Tests übergeben ihren `MaterialApp` die
Konstanten aus `test/support/l10n.dart`; `screens_layout_locales_test` läuft
für jede Locale außer de (ein neuer Text, der in einer Sprache überläuft, wird
in dieser Sprache gekürzt, das Layout bleibt).

**Die Domäne liefert Daten, keine Sätze.** `lib/domain/` kennt Lektionen
nur an ihrer ID, Aufgaben nur an Zahlen und Symbolen (`+ − · :`, Emoji),
Tageszeiten als `DayPart`, Fristen als `Deadline`. Was daraus gesprochener
Text wird, steht in `lib/l10n/`:

* `lesson_texts.dart` — `lessonTitle`/`lessonDescription`/`groupTitle`.
  **Eine** `switch` über `lesson.id`; die Reihen des Einmaleins sind je eine
  parametrisierte Nachricht (`lessonTimesTableTitle(n)`). Eine neue Lektion
  braucht ihre ARB-Einträge und einen Fall dort — `test/l10n/lesson_texts_test.dart`
  läuft über den ganzen Katalog und alle Sprachen und schlägt fehl, statt dass
  ein Kind die ID liest.
* `task_texts.dart` — Frage, Feldbeschriftungen, Stellenwert-Teile,
  Tageszeit, gesprochene Uhrzeit, und `taskPrefix`/`renderTask` für die
  Formen, in denen Wörter oder ein Preis stecken (Geld, Stellenwerte).
  `Task.prefix` bleibt für das, was nur Zahlen und Symbole sind — das
  **Malzeichen** darin tauscht `taskPrefix` gegen `taskTimesSign`: `·` in de
  und es, `×` in en, fr und it (Hinweis aus #2). Die Lektionsbeschreibungen
  tragen dasselbe Zeichen; angezeigt wird deshalb nie `Task.prefix` direkt.
* `formatters.dart` — Zeit („12,5 s“), Dauer, Geld, Datum, Restzeit, Frist,
  jeweils mit `AppLocalizations` als erstem Argument. Dezimaltrenner und Euro-
  Zeichen kommen von der Sprache; **keine** Literale wie `' s'` oder `'€'` in
  Widgets oder Domäne. `DateFormat` braucht geladene Symbole: in der App lädt
  sie das Material-Delegate, ein reiner Unit-Test ruft `initDateSymbols()`.
* `choice_texts.dart` — Namen für `LessonFilter` und `HistoryRange`.

Jede Nachricht mit Platzhaltern bekommt eine `@schlüssel.description` (englisch,
kurz): das ist, was ein Übersetzer sieht. `test/l10n/arb_test.dart` hält es fest.
Sätze werden nicht aus eingesetzten Wörtern gebaut (`… {period}` mit „Tagen“
oder „Wochen“ geht nicht in jeder Sprache) — dafür ICU `select`/`plural` oder
getrennte Nachrichten.

**Uhrzeit sagen** ist sprachabhängiger Inhalt, nicht bloß Text. Der
gespeicherte und erwartete Wert der Sprechweise ist der **Index** (0..10 für
:05..:55), in jeder Sprache gleich. Die Wörter stehen in der ARB
(`clockPhrase05` … `clockPhrase55`, dazu `clockSpokenTime` für die
Reihenfolge von Wort und Stunde); den Aufbau darum herum beschreibt
`domain/clock_speech.dart`: `ClockSpeech.nextHourFromIndex` (ab welcher
Sprechweise die kommende Stunde genannt wird — Deutsch ab „5 vor halb“) und
`hourFirst` (ob die Stunde vorn steht, Französisch „3 h et quart“). Die
zweite Antwort, die Stunde, kommt aus `Task.expectedSecondIn(speech)`; der
`PracticeController` bekommt die `ClockSpeech` hereingereicht (Vorgabe
`ClockSpeech.de`), der Übungsbildschirm bestimmt sie aus der aktiven Locale.
`hourFirst` dreht die Reihenfolge der beiden Felder im Controller und im
`TaskDisplay` um — innerhalb einer Sprache immer gleich.

**Sprachen: Deutsch, Englisch, Französisch, Spanisch, Italienisch.**
`app_de.arb` ist die Vorlage, jede andere Datei hat genau dieselben Schlüssel
(`test/l10n/arb_completeness_test.dart` prüft Schlüssel und Platzhalter je
Sprachdatei — gen-l10n selbst warnt nur, und ein Kind läse dann deutschen Text
in der fremden App). **Neue Texte immer in `app_de.arb` anlegen und in allen
anderen Dateien nachziehen.** Gewählt wird die Sprache des Geräts
(`resolveAppLocale` in `app.dart`): de, fr, es, it je auf sich selbst (in jeder
Region, fr-CA → fr), **alles andere Englisch** — wer keine dieser Sprachen
liest, kommt mit Englisch am ehesten zurecht. `supportedLocales` kommt aus
`AppLocalizations.supportedLocales`: gen-l10n nimmt jede ARB im Ordner auf,
eine weitere Sprache braucht also nur die Datei, ihre `ClockSpeech` und einen
Fall in `forLanguage`. Eine Sprachwahl in der App gibt es nicht. Fr/es/it sind
neue Übersetzungen ohne Muttersprachler im Projekt; README und Store sagen das
und bitten um Verbesserungen (Werkzeug: `tool/translation_review.py`).

Fachbegriffe im Englischen, einheitlich: Durchgang = *round*, Rechnung/Aufgabe
im Sinn von Rechenaufgabe = *problem*, Aufgabe im Sinn von Zuweisung =
*assignment*, Blitz = *bolt*, Elternbereich = *parent area*, Zehnerübergang bis
20 = *crossing ten*, darüber *regrouping*, Platzhalter = *missing number*,
Verliebte Zahlen = *number bonds to 10*, n-er-Reihe = *n times table*. US-
Schreibweise (*color*, *practice*). Zeitangaben: `formatClockPattern` und
`formatLogTimePattern` sind Muster in der ARB (de 24 Stunden, en 12 Stunden mit
AM/PM); Geld im Englischen „$2.50“ und „50¢“ (siehe „Währung nach Sprache“).

**Uhrzeit sagen auf Englisch** zählt erst ab „twenty-five to“ (Index 6, :35) zur
kommenden Stunde: 2:30 ist „half past 2“, 2:35 „twenty-five to 3“ — Deutsch
kippt schon bei :25 („5 vor halb 3“), Englisch nennt :25 noch „twenty-five
past 2“. `ClockSpeech.en` hat deshalb `nextHourFromIndex: 6`, `hourFirst: false`.
Die `ClockSpeech` wird aus der **aufgelösten** Locale
(`Localizations.localeOf`) bestimmt, nie aus der Gerätesprache: die Antwort
muss zu den Wörtern passen, die auf dem Bildschirm stehen. Unbekannter Code →
Englisch, wie bei den Texten.

**Uhrzeit sagen in fr/es/it** stellt die **Stunde voran** (`hourFirst: true`)
und nennt wie Englisch ab :35 die nächste Stunde (`nextHourFromIndex: 6`):
3:45 ist „4 h moins le quart“ / „4 menos cuarto“ / „4 meno un quarto“.
`clockSpokenTime` heißt dort `{hour} {phrase}`, der Stundenkasten steht vorn,
dann kommt die gewählte Wendung — der Eingabeweg ist erst die Stunde auf der
Ziffern-, dann die Wendung auf der Wahltastatur, und die Erklärung der Lektion
nennt ihn in dieser Reihenfolge. **Das Wort am Stundenkasten darf die Antwort
nicht verraten**: kein Artikel und kein Numerus, die von der Stunde abhängen
(nicht „la una/las tres“, „l’una/le tre“, „heure/heures“), deshalb fr „h et
quart“ nach dem Kasten, es „y cuarto“, it „e un quarto“. Ein Test mit der
echten fr-Fassung (`clock_phrase_french_test.dart`) fährt den Weg über den
Übungsbildschirm.

Fachbegriffe im Französischen: Durchgang = *série*, Rechenaufgabe = *calcul*,
Aufgabe (Zuweisung) = *mission*, Blitz = *éclair*, Elternbereich = *espace
parents*, Bestenliste = *classement*, Bereich = *domaine*, Zehnerübergang =
*passer la dizaine* (darüber *retenue*), Verliebte Zahlen = *compléments à 10*,
Einmaleins = *table de n*. Geld „2,50 €“ und „50 c“, Uhr 24 Stunden.

## Schichten

`lib/domain/` darf **keinen** Flutter-Import enthalten. Dort liegt die
Fachlogik (Lektionen, Aufgabengenerator, Wertung), und genau deshalb ist sie
vollständig unit-testbar. Neue Rechenregeln gehören dorthin, nicht in Widgets.
Texte gehören **nicht** dorthin: die Domäne liefert Daten (IDs, Zahlen, Enums),
die Oberfläche macht in `lib/l10n/` Sprache daraus (siehe „Sprache“).

Aggregation passiert in SQL (`lib/data/repositories/stats_repository.dart`),
nicht in Dart. Der Wertungsausdruck steht dort einmal als `_score` und bezieht
`wrongAttemptPenaltyMs` aus `domain/scoring.dart` — beim Ändern der Wertung nur
diese eine Konstante anfassen.

## Lektionen

Gruppen und Aufgabenformen, die 2.19.0 dazukamen, stehen weiter unten
(„Runden und Überschlagen", „Zeitspannen", „Längen und Gewichte").

Gespeicherte Durchgänge überleben den Katalog. Wo eine **gespeicherte** ID
angezeigt wird — Übungsverlauf, Bestenlisten-Übersicht — gehört
`lessonByIdOrNull` hin, nicht `lessonById`: eine Sicherung aus einer neueren
Version oder eine entfallene Lektion würde den Elternbereich sonst mitreißen.
Deshalb behielt `calc_to_six` beim Aufspalten in Plus/Minus/gemischt auch
seine ID.

Eine **neue Gruppe in der Mitte des Enums einzufügen ist sicher**:
gespeichert werden Namen, keine Indizes. Die Reihenfolge im Enum ist zugleich
die Reihenfolge im Katalog — **und die Reihenfolge der Schwierigkeit**, woran
die Sichtbarkeit einer neu ergänzten Gruppe hängt; siehe „Sichtbare
Bereiche".

`div_plain` hat beim Umzug in die neue Gruppe **seine ID behalten** und nur
Titel und Beschreibung (in der ARB, nicht im Katalog) gewechselt — Gruppe und Titel sind frei, die ID nicht.

`_sampleQuotient` teilt durch `lesson.timesTable`, wenn eine gesetzt ist, und
zieht sonst einen freien Divisor. Damit ist eine Rückwärts-Reihe dieselbe
Lektion wie die Vorwärts-Reihe, nur von der anderen Seite.

`LessonGroup` heißt nicht mehr `NumberRange`: die ersten vier Werte sind
Zahlenräume, die letzten beiden gruppieren nach Rechenart. Das Einmaleins wird
Reihe für Reihe gelernt, nicht nach Größe der Zahlen.

Lektionen sind Code-Konstanten in `domain/lesson.dart` mit stabiler String-ID.
Die ID landet in der Datenbank, der Rest nicht. **IDs nie umbenennen** — sonst
verlieren bestehende Bestenlisten ihren Bezug. Titel und Erklärtexte dürfen
sich dagegen jederzeit ändern; sie stehen nicht im Katalog, sondern in
`app_<sprache>.arb` und werden in `lesson_texts.dart` der ID zugeordnet.

Ab 20 bieten alle Zahlenräume dieselben sieben Lektionen; sie entstehen in
`_group()`, damit die Gruppen nicht auseinanderlaufen. **Bis 10 nicht**: dort
kann keine Aufgabe die Zehn überschreiten, eine Aufteilung in „mit" und „ohne
Zehnerübergang" wäre eine Unterscheidung ohne Unterschied. Diese Gruppe steht
deshalb einzeln in `_upTo10Lessons`.

Ein neuer Zahlenraum braucht einen Wert in `NumberRange`, einen Fall in
`rangeTitle()`, zwei Fälle im `switch` in `task_generator.dart` und entweder
einen `_group()`-Aufruf oder eine eigene Liste.

Additionen werden bewusst in beiden Reihenfolgen gezeigt. Die Zahlenbereiche
ziehen den ersten Operanden aus dem weiten Ende und den zweiten aus dem Rest —
ohne den Tausch am Ende von `_sample()` stünde in rund drei Vierteln der
Aufgaben die größere Zahl vorn. Deshalb ignoriert `Task.key` bei
`TaskForm.result` die Reihenfolge: `13 + 68` und `68 + 13` sind dieselbe
Tatsache und sollen nicht kurz hintereinander kommen.

Glatte Zehner und der Operand 1 sind erlaubt, aber durch `_maxEasyShare` auf
ein Fünftel des Durchgangs gedeckelt. Ohne den Deckel wird „Plus ohne
Zehnerübergang bis 20" zur Plus-eins-Übung, weil der Ziehungsbereich für den
zweiten Operanden dort sehr klein ist. Im Zahlenraum bis 10 gilt der Deckel
nicht: dort sind 1 und 10 zwei von elf Zahlen, keine Abkürzungen.

Multiplikation und Division laufen an der Zahlenraum-Logik vorbei:
`_sample()` verzweigt nach Operation, `_sampleProduct` und `_sampleQuotient`
kennen keine `CarryMode`. Divisionen werden **rückwärts** aus dem kleinen
Einmaleins gebaut (Divisor mal Quotient plus Rest), damit sie nie außerhalb
davon landen. Lektionen mit `TaskForm.remainder` haben immer einen Rest ≥ 1 —
das ist es ja, wonach sie benannt sind.

Das Kontingent für leichte Operanden gilt in beiden neuen Gruppen nicht: in
der 10er-Reihe enthält jede einzelne Aufgabe eine Zehn.

Der Generator garantiert **keine** globale Eindeutigkeit: bis 20 gibt es
schlicht keine 50 verschiedenen Aufgaben mit Zehnerübergang. Garantiert ist,
dass sich eine Rechnung innerhalb von acht Aufgaben nicht wiederholt.

`TaskForm.clockPhrase` läuft ebenfalls als **Vorrat** statt als Stichprobe:
`_generateClockPhraseTasks` arbeitet die elf Sprechweisen in gemischten
Blöcken ab. Frei gezogen fehlten in zehn Aufgaben im Schnitt vier der elf,
während eine bis zu sechsmal drankam — und die elf Formen sind der ganze
Inhalt der Lektion. Die **Stunde** bleibt zufällig; sie wird nur neu gezogen,
wenn dieselbe Uhrzeit sonst innerhalb des Abstandsfensters wiederkäme.

Beide Vorrats-Lektionen nehmen die **Wiedervorlage** trotzdem an, nur anders:
`_hardestFirst` zieht die schweren Formen an den Anfang des ersten Durchlaufs,
statt sie wie die Stichprobe einzustreuen. Über einen vollen Durchlauf ändert
das nichts — es entscheidet nur, was ein Durchgang zu sehen bekommt, der
kürzer ist als der Vorrat. Ohne das konnte in zehn von elf Sprechweisen
ausgerechnet die schwerste die fehlende sein.

**Die Wiedervorlage vergisst.** `hardTasksInLesson` beurteilt jede Rechnung
nur nach ihren letzten `reviewRecentAttempts` (3) Versuchen (`ROW_NUMBER` je
Rechnung, neueste zuerst). Über alles gemittelt hielt **ein** Fehler eine
Rechnung für immer im Vorrat, und das Kind bekam Monate später noch, was es
längst konnte. Drei saubere, nicht langsame Durchgänge holen sie heraus; der
Vergleich mit dem 1,4-fachen Lektionsschnitt bleibt. Das Statistikfeld der
schwersten Aufgaben (`hardestTasks`) zählt bewusst weiter alles.

Aus demselben Grund richtet sich die **Empfehlung** „wackelig" nach
`LessonStat.recentErrorRate` — den letzten `recentRunsForErrorRate` (3)
abgeschlossenen Läufen der Lektion — und nicht nach der Fehlerquote seit
Anbeginn. Die Statistiktabelle zeigt weiterhin die gesamte.

Lektionen mit `fixedSum` (verliebte Zahlen) laufen an dieser Stichprobenlogik
vorbei: ihr Vorrat sind elf feste Paare, deshalb erzeugt
`_generateFixedSumTasks` gemischte Durchläufe des kompletten Vorrats. Jedes
Paar kommt gleich oft dran, in jeder Runde neu gemischt, nie zweimal
hintereinander.

`TaskForm.partner` wird bewusst nicht als Gleichung dargestellt: Erstklässler
lesen noch keine Gleichungen. Deshalb Frage plus Herz statt `3 + ? = 10`.

## Zeitmessung

Immer über `Stopwatch` (monoton), nie über `DateTime.now()`-Differenzen. Die
Uhr läuft über Fehlversuche hinweg weiter und wird angehalten, sobald die App
in den Hintergrund geht — sonst verfälschen Unterbrechungen die Statistik.
`PracticeController` nimmt eine `Stopwatch` als Parameter entgegen, damit Tests
die Zeit selbst vorspulen können.

## Oberfläche

Die Zifferntastatur akzeptiert eine einzelne **0** als Antwort — es gibt
Aufgaben mit Ergebnis 0 (`8 − 8`, später auch `3 · 0`). Eine folgende Ziffer
ersetzt die 0, statt `07` daraus zu machen. **Ausnahme Uhr**
(`Task.keepsLeadingZero`): dort bleiben `00` und `05` stehen, denn so steht es
auf jeder Digitaluhr; mehr als zwei Ziffern nimmt eine Uhrzeit nicht an. Eine
unmögliche Stunde wie 27 wird nicht gesperrt, sondern als falsch gewertet.
Entsprechend schließt der Generator
Ergebnisse von 0 nicht aus, wohl aber knappe Beinahe-Treffer wie `74 − 73`.

Querformat, sehr große Typografie, keine Ablenkung. Während der Übung wird
**nie** die Systemtastatur benutzt — Eingabe ausschließlich über `BigKeypad`
(Tasten mindestens 96 dp). Einzige Ausnahme: die Namenseingabe im
Profil-Editor.

## Eine Zeit, überall dieselbe

`scoreMsPerTask` — Zeit plus 3 Sekunden je Fehlversuch, geteilt durch die
Aufgabenzahl — ist **die** Zeitangabe der App: Ergebnisbildschirm, Lernkurve,
Lektionstabelle, Übungsverlauf, Bestenlisten. Es gibt bewusst **keine**
strafenfreie Variante mehr. Es gab eine, und das Ergebnis war, dass
Ergebnisbildschirm und Bestenliste unterschiedliche Zahlen für denselben
Durchgang zeigten; kein Erklärsatz hat das geheilt.

Roh gespeichert bleiben `total_ms` und `wrong_attempts` getrennt — daraus lässt
sich die gewertete Zeit jederzeit bilden, umgekehrt nicht. Wer eine reine
Rechenzeit braucht, rechnet sie aus diesen beiden aus.

Die einzige Ausnahme ist „geübte Zeit" in der Übersicht über alle Kinder: das
ist eine **Dauer**, keine Wertung. Wer Fehler macht, hat nicht länger geübt.

## Bestenlisten

Die Übersicht über alle Bestenlisten holt `watchAllLeaderboards()` in **einer**
Abfrage, nicht in einer je Lektion — es sind über vierzig. Sie nutzt dieselbe
`MIN()`-Eigenschaft von SQLite wie die Einzelliste (die übrigen Spalten stammen
aus der Bestzeile) und ermittelt „zuletzt geübt" über eine korrelierte
Unterabfrage, weil das etwas anderes ist als der Zeitpunkt der Bestleistung.

## Fertige Lektionen ausblenden

`LessonFilter` ist eine Eigenschaft des **Profils**, kein Anzeigezustand: der
Katalog soll morgen so aussehen wie heute. Gespeichert wird der **Name**, nicht
der Index — dieselbe Vorsicht wie bei `hidden_groups`, und Unbekanntes zählt
als `all`. Ein Downgrade darf keine Lektionen aus Gründen verstecken, die
niemand sehen kann.

Die zweite Stufe ist **strenger, nicht lockerer**: sie verlangt Sterne *und*
Blitze und blendet damit **weniger** aus. Richtig ist nicht dasselbe wie
fertig, und wer schneller werden will, braucht die fehlerfreien, aber langsamen
Lektionen weiter in der Liste.

Die **Ersten Schritte sind nicht ausgenommen** — sie waren es, mit dem
Argument, dass ihre Sterne fürs Beenden kommen und ein Durchgang je Lektion
die Gruppe leert. Das galt, solange Ausblenden eine Einbahnstraße war; seit
ein Elternteil die Sterne zurückgeben kann (2.3.0), ist es bloß Aufräumen.
Und seit 2.9.1 kommen die Sterne auch dort für Sorgfalt, ein schludriger
Durchgang leert die Gruppe also gar nicht mehr.

Die **strengere** Stufe lässt sie trotzdem stehen, und zwar ohne Sonderfall:
wo nichts gemessen wird, gibt es keine Blitze zu holen, also wird
`bolts >= maxBolts` dort nie wahr.

Der Filter gilt auch für die **Empfehlung**: eine Lektion vorzuschlagen, die
eine Zeile weiter unten ausgeblendet ist, wäre ein Widerspruch. Ist am Ende
nichts übrig, steht dort, wie man den Katalog zurückholt — ein leerer
Bildschirm wäre ein Fehler und kein Erfolg.

## Sichtbare Bereiche

`users.hidden_groups` speichert die **abgeschalteten** Gruppen als
kommagetrennte Enum-Namen, nicht die freigeschalteten — eine später ergänzte
Gruppe soll nicht stillschweigend unsichtbar sein, bloß weil niemand sie
einschalten konnte. Unbekannte Namen werden beim Lesen übergangen, damit ein
Downgrade die Einstellung nicht zerstört.

Daneben steht `users.known_groups`: die Gruppen, **gegen die** diese
Einstellung entschieden wurde. Ohne sie deckt „nicht abgeschaltet" zwei
verschiedene Dinge ab — eine Gruppe, die ein Elternteil angelassen hat, und
eine, die es beim Entscheiden noch gar nicht gab.

Die Regel steht in `domain/group_visibility.dart` und lautet: eine **bekannte**
Gruppe ist an, solange sie nicht abgeschaltet wurde; eine **neue** nur, wenn
sie an eine Gruppe **grenzt**, die das Kind schon hat. Das Enum läuft von den
ersten Schritten bis über das Einmaleins hinaus, Nachbarn sind also auch
Nachbarn in der Schwierigkeit. Wer in „Bis 20" arbeitet, soll „Bis 100"
bekommen, sobald es dazukommt — und eben nicht das Einmaleins rückwärts, nur
weil der Katalog irgendwo weit oben gewachsen ist.

Gemessen wird **nur gegen bekannte** Gruppen, und zwar gegen die **nächste
bekannte auf jeder Seite**; andere neue werden übersprungen. Eine neue Gruppe
sagt über dieses Kind nichts, weder dafür noch dagegen. Zählte sie als
Nachbar, der „aus" ist, bekam ein Kind, das bis 1000 übt, „Schriftlich rechnen"
nicht, nur weil gleichzeitig „Runden" danebengerückt war (bis 2.23.0). Weiter
als bis zur nächsten bekannten reicht die Regel nicht, so dass keine Kette
irgendwo landet, wo niemand hinwollte.

Manche Gruppen **folgen** einer anderen (`follows`): eine unbekannte ist genau
dann an, wenn ihre Herkunft es ist, und ist auch diese unbekannt, entscheidet
die Nachbarregel über die Herkunft. Eine folgende Gruppe ist **kein eigener
Schritt**: für das Grenzen steht sie an der Stelle ihrer Herkunft. Zwei folgen:
„Geld" (abgespalten aus „Uhrzeit und Zeitspannen", siehe „Bereich „Geld“") und
„Schriftlich mal und geteilt" (folgt „Schriftlich rechnen", steht im Katalog
aber hinter dem Einmaleins, dessen Nachbarn nichts darüber sagen, ob ein Kind
schriftlich rechnet).

`known_groups` wird bei jedem Speichern auf den **ganzen** Katalog gesetzt: wer
gerade entschieden hat, hatte die vollständige Liste vor sich. Ein leeres Feld
heißt „alles bekannt" — das ist es, was ein vor dieser Regel geschriebenes
Profil sagt, und die einzig sichere Lesart: „nichts bekannt" hieße bei einer
alten Sicherung, dem Kind den ganzen Katalog wegzunehmen.

Die Migration auf v15 trägt bei allen vorhandenen Profilen die **zehn Gruppen
von damals** ein (`groupNamesBeforeRounding`, wörtlich und nie erweitert), nicht
den jeweils aktuellen Katalog. Mit dem aktuellen gälten später ergänzte Gruppen
als entschieden und wären bei jedem eingeschaltet, der von einer alten Version
kommt. Dieselbe Liste setzt das Einspielen einer Sicherung ein, die noch kein
`knownGroups` kennt. So gilt 2.19.0 für „Runden und Überschlagen" und „Längen
und Gewichte" die Nachbarregel.

## Welche Klasse?

Ein neues Profil sah alle zehn Bereiche, und einem Zweitklässler wurde als
erstes Bienchenzählen empfohlen. Der Editor fragt deshalb beim **Anlegen** —
und nur dort — in einem dritten Schritt nach der Klasse
(`domain/school_level.dart`). Beim Bearbeiten kommt der Schritt nicht:
bestehende Profile hat jemand eingestellt, und ein neues Bild darf daran
nichts verschieben.

Die Klasse wird **nicht gespeichert**, nur was daraus folgt
(`users.hidden_groups`). Eine gespeicherte Klasse wäre nach jedem Sommer
falsch und widerspräche den Bereichen, sobald ein Elternteil diese anpasst.
`knownGroups` bleibt der ganze Katalog — entschieden wurde im Angesicht aller.

Vorausgewählt ist **nichts**, und „Speichern" wartet auf die Wahl: eine
Vorgabe würde ungelesen gespeichert. Die Liste der eingeschalteten Bereiche
steht in einem `IndexedStack`, damit ihr Platz schon vor der Wahl so hoch ist
wie die längste Fassung und der Dialog nicht unter dem Finger springt.

„Schriftlich mal und geteilt" gibt es erst ab der 4. Klasse.

Ab der 2. Klasse behält jede Stufe den Zahlenraum des Vorjahres: ein
Schuljahr beginnt mit Wiederholen.

**Woher die Zuordnung kommt:** geprüft an den Stoffverteilungsplänen des
Verlags zu „Denken und Rechnen" (Westermann, Ausgabe 2024, Klassen 1–3).
Klasse 1 reicht bis 20 mit Zehnerübergang, Geld nur bis 20 € und erst am Ende
nur volle Stunden — deshalb dort weder „Uhrzeit und Zeitspannen“ noch „Geld“,
deren Lektionen weiter gehen. Klasse 2 wiederholt bis 20, dann bis 100, alle Reihen,
Dividieren, Geld, Uhrzeiten. Klasse 3 wiederholt Einmaleins und Division (auch
mit Rest), dann bis 1000, Geld mit Komma, Zeitspannen. Für Klasse 4 wurde
**kein Plan gefunden, der sicher aus dieser Reihe stammt**: 1000/10000 ist das
Nächste, was der Katalog hat, das Schuljahr geht bis zur Million. Es ist ein
grober Anhalt, keine Regel. Das Lehrwerk wird in Oberfläche, README und
Store-Texten nicht genannt.

## Bereiche, Startbildschirm, Bereichsbildschirm

Mit 122 Lektionen war der Startbildschirm eine einzige lange Rolle, und die
Sprungleiste darüber (2.18.0) nur ein Pflaster: was ein Kind sucht, lag
irgendwo darin. Seit 2.22.0 zeigt der Start nur die **Bereiche**, die Lektionen
liegen einen Tipp dahinter; die Sprungleiste ist weg.

Ein **Bereich** (`domain/catalogue_area.dart`) ist reine Darstellung: eine oder
mehrere `LessonGroup` hinter einer Karte. Gespeichert, freigeschaltet und
gezählt wird weiter die Gruppe — die Schalter im Profil bleiben einer je
Gruppe. Nur „Einmaleins" und „Einmaleins rückwärts" teilen sich einen Bereich,
wenn **beide** an sind (Titel und Farbe der Vorwärtsgruppe); ist eine aus,
steht die andere mit eigenem Titel allein.

Von oben nach unten: „Deine Aufgaben", Pausenhinweis, Empfehlung, „Zuletzt
geübt", die Bereichskarten (`Key('catalogue')` auf der Rolle).

* **Zuletzt geübt** (`recentLessons`): nach `LessonStat.lastPlayed`, eine Zeile
  mit so vielen kleinen Karten wie `tileColumns`, nur aus sichtbaren Gruppen
  und nur, was der Filter stehen lässt. Ohne die Empfehlung und ohne das, was
  oben als Karte liegt — auch eine als erledigt ausgeblendete. Gemessen wird
  dafür `stillShown`, nicht „offene Aufgabe": eine einmalige von letzter Woche
  bleibt offen in der Datenbank und nähme ihre Lektion sonst für immer aus der
  Zeile. Ohne Geübtes weder Überschrift noch Lücke. Auf der Karte
  steht klein der Bereich: „Minus mit Platzhalter" gibt es viermal. Die Karten sind bewusst
  flach: auf 960×600 muss die erste Bereichskarte noch zu sehen sein, ein Test
  verlangt 60 dp.
* **Bereichskarten** (`AreaCard`): feste Höhe statt Seitenverhältnis, Titel,
  ein Beispiel (je Gruppe fest in `areaExampleIds`) und „12 von 33" mit Balken,
  ab vollem Stand mit Haken — antippbar bleibt sie. Gezählt wird über **alle**
  Lektionen des Bereichs (`catalogue_progress.dart`, dieselben Funktionen wie
  die Kopfzeile), nie über das, was der Filter stehen lässt. Hat der Filter
  alle weggenommen, fehlt die Karte; fehlen alle Karten, steht `NothingLeft`.
  Für die Semantik ist die Karte **ein** Knopf.

Der **Bereichsbildschirm** (`area_screen.dart`) bekommt nur die Gruppe und
beobachtet Kind, Filter und Ergebnisse selbst — ein beendeter Durchgang und ein
geänderter Filter wirken sofort. Er lauscht auch selbst auf `usersProvider`:
Riverpod hält die Abos eines verdeckten Bildschirms an, der Start darunter
bekäme die Filteränderung also erst beim Zurückgehen. Das Filtermenü ist
dasselbe Widget wie auf dem Start (`CatalogueFilterMenu`), der
Aufgaben-Schalter nur dort.

Im gemeinsamen Einmaleins stehen die beiden Lektionen einer Reihe
**nebeneinander**, vorwärts links, rückwärts rechts (`tablePairs`, gepaart über
`timesTable`, nicht über die Position), zuletzt die beiden gemischten. Ab vier
Spalten zwei Paare je Zeile. Nimmt der Filter eine Hälfte, bleibt ihr Platz
**leer** — Mal links, Geteilt rechts ist die Aussage der Anordnung; ein Paar,
das ganz fehlt, verschwindet. Die Kacheln sind dort flacher als üblich, damit
mehrere Reihen auf den Schirm passen.

In Tests führt der Weg zu einer Lektion über `openArea` aus
`test/support/open_area.dart`; die Rolle des Bereichs heißt `Key('area')`.

Die Kopfzeile des Starts liegt in einem `FittedBox(scaleDown)`: mit dreistelligem
Sternstand und einem Namen war sie auf 960 dp nicht mehr sicher breit genug.

## Datenbank

Zeitstempel sind Epoch-Millisekunden in `IntColumn`, damit das rohe SQL in den
Repositories eindeutig bleibt. Nach Änderungen am Schema
`dart run build_runner build` ausführen, `schemaVersion` erhöhen und
`onUpgrade` ergänzen — **und einen Migrationstest schreiben**. Es gibt einen
in `test/data/repositories_test.dart`, der eine Datenbank ins alte Schema
zurückbaut, sie erneut öffnet und prüft, dass Profile und Durchgänge die
Migration überleben. Auf den Tablets liegen echte Ergebnisse.

## Wie viele Kacheln nebeneinander

`tileColumns` in `lesson_tile.dart` entscheidet es nach der Breite: vier ab
1160 dp, drei ab 880, sonst zwei. Die Lektionskacheln eines Bereichs, „Deine
Aufgaben", „Zuletzt geübt" und die Bereichskarten benutzen dieselbe Funktion,
damit die Raster nicht auseinanderlaufen.

Die Zahl kommt nicht aus dem Gefühl, sondern aus der Fußzeile. Eine geübte
Kachel trägt dort sechs Symbole — drei Sterne und drei Blitze zu je 24 dp —
und daneben muss die Zeit passen. Von allem in dieser Zeile steckt nur die
Zeit in einem `Expanded`, sie ist also das Einzige, was nachgibt. Unter rund
260 dp Kachelbreite gibt sie bis auf nichts nach: bei vier Spalten auf 960 dp
blieben „125,0 s" ganze 19 dp und „noch nicht geübt" 95 von 144.

**Warum das lange niemandem auffiel** — und was daraus für die Tests folgt,
steht jetzt unter „Zwei Fallen in den Layouttests". Ein **abgeschnittener
Text ist kein Layoutfehler**: `TextOverflow.ellipsis` tut genau, was dort
steht, der Test sieht keinen Überlauf und meldet nichts. Deshalb prüft der
Test die Breite, die die Zeit tatsächlich bekommt, und nicht nur, ob etwas
überläuft.

Die **Kopfzeile** hat dasselbe Problem an einer anderen Schwelle: mit den
Beschriftungen „Statistik" und „Wechseln" läuft sie unter rund 900 dp über.
Unter `_compactBarWidth` (950) geben die beiden Knöpfe deshalb ihre
Beschriftung auf und bleiben als Symbol mit Tooltip stehen — nicht der Knopf
gibt nach, sondern sein Wort, denn erreichbar müssen beide bleiben. Damit
passt die Zeile bis etwa 700 dp.

Zur Schwelle selbst siehe „Zwei Fallen in den Layouttests" — sie war beim
ersten Anlauf falsch gemessen.

## Zwei Fallen in den Layouttests

Beide haben je einen echten Fehler verdeckt und je einen falschen erfunden,
und beide sind inzwischen zu.

**Die Größen.** `screens_layout_test` lief nur auf 1280x800 und 1600x1000,
und immer mit `devicePixelRatio = 1.0` — die großzügigen Fälle. Ein
10-Zoll-Tablet mit 1920x1200 meldet bei Dichte 2 aber **960 dp**, und das ist
ein gewöhnliches Gerät. Deshalb steht in `tabletSizes` jetzt zusätzlich
`dicht` (960x600). Beim Einschalten fielen sofort zwei Bildschirme auf: die
Lektionstabelle der Statistik lief um 18 px über (fünf feste Spalten zu 92 dp
passen dort nicht mehr — sie geben jetzt gemeinsam nach, statt dass eine
Spalte wegfällt), und der Startdialog brauchte mit aufgeklappter Erklärung
635 dp auf einem 600 dp hohen Gerät (er gibt auf kurzen Schirmen seine
Abstände auf, wie es der Profil-Editor bei offener Tastatur tut).

**Die Schrift.** Flutters Testschrift ist quadratisch: jedes Zeichen ist so
breit wie sein Schriftgrad, eine echte Schrift etwa halb so breit. Jede
Messung „passt das noch?" ist damit um rund den Faktor zwei daneben, und zwar
in Richtung erfundener Probleme — die Kopfzeile schien schon bei 960 dp
überzulaufen, tat es auf einem Gerät aber erst unter 900. `loadRealFont` in
`test/support/real_font.dart` leiht sich eine echte Schrift von der Maschine;
`screens_layout_test` und `picture_group_test` benutzen dieselbe.

Findet sich keine, bleibt die quadratische, und die Tests hüten dann weiter
vor Überlauf — nur ihren Breitenmessungen ist nicht mehr zu trauen. Deshalb
gibt `loadRealFont` zurück, ob es geklappt hat, und der eine Test, der eine
Breite wirklich misst, sagt es ausdrücklich, statt auf einen Zufall
durchzulaufen.

## Farben der Gruppen

`AppColors.groupTints` liefert je Gruppe einen Pastellton für den
Kachelhintergrund, `groupEdges` denselben Ton eine Spur dunkler für den Rand —
ein Pastell ohne Kante liest sich als Fleck, nicht als Karte. Beide sind über
`LessonGroup.index` indiziert und laufen um, damit eine später ergänzte Gruppe
eine Farbe bekommt statt den Katalog abstürzen zu lassen.

Nicht nach Gefühl gewählt: `test/features/group_tints_test.dart` rechnet die
WCAG-Kontraste aus und verlangt 4,5:1 für die kleine graue Zeile, 7:1 für den
Titel und 3:1 für das große blaue Beispiel. Genau daran ist die erste Auswahl
gescheitert — sie landete bei 4,0:1.

Deshalb wurde `textMuted` von `0xFF6B7280` auf `0xFF5E6572` nachgedunkelt: auf
Weiß hatte es nur 4,8:1, und jeder Farbton kostet etwa 0,4. Der Test hält auch
fest, dass es auf den ungetönten Flächen nicht schlechter geworden ist.

## Icon

Alle Android-Icons werden aus `assets/icon/*.svg` erzeugt, nicht von Hand
bearbeitet. Nach einer Änderung an der SVG neu rendern (`rsvg-convert`):

* `mipmap-<dichte>/ic_launcher.png` — 48/72/96/144/192 px aus `icon.svg`
* `mipmap-<dichte>/ic_launcher_foreground.png` und `_monochrome.png` —
  108/162/216/324/432 px aus `icon_foreground.svg` bzw. `icon_monochrome.svg`
* `drawable-<dichte>/launch_image.png` — 128/192/256/384/512 px aus `icon.svg`

Der Vordergrund ist bewusst auf 0.7 skaliert: Android zeigt nur die mittleren
66 % der Adaptive-Icon-Fläche, der Rest wird von der Maske beschnitten.

## Zwei Eingabefelder

`TaskForm.remainder` ist die einzige Form mit zwei Antworten. Der
`PracticeController` führt dafür `activeField`; der grüne Haken schiebt vom
Ergebnis zum Rest weiter, **ohne** das Ergebnis schon zu bewerten — sonst
verriete die Rückmeldung die halbe Aufgabe. Rückschritt aus dem leeren
Rest-Feld führt zurück ins Ergebnisfeld. Gewertet wird erst beides zusammen.

**Bei der Uhrzeit sind die Felder antippbar** (`canSelectField`, für `clock`
und `clockPhrase`; angeregt in #2). Stunde und Minuten sind zwei getrennte
Ablesungen, die Reihenfolge ist dort kein Teil der Aufgabe. Daraus folgt:

* Die Rücktaste **bleibt in ihrem Feld**. Der Sprung zurück war nur nötig,
  solange es keinen anderen Weg zur vertippten Stunde gab; wer die Minuten
  leeren wollte, landete mit einem Druck zu viel in der Stunde.
* Der grüne Haken geht ins **noch leere** Feld und wertet erst, wenn beide
  gefüllt sind. Wer mit den Minuten anfängt, darf nicht an einer leeren Stunde
  scheitern.
* Die erste Ziffer nach dem Antippen **ersetzt** den Inhalt
  (`_replaceOnType`): man tippt ein gefülltes Feld an, weil es falsch ist.

Geld und Rest folgen weiter nur dem Haken und der Rücktaste.

## Systemtastatur

Der Profil-Editor ist die einzige Stelle mit Systemtastatur, und die App ist
aufs Querformat festgenagelt — auf einem Handy bleiben damit unter 200 dp.
Deshalb fragt er in zwei Schritten: erst nur der Name, danach Bild und Farbe
ohne offene Tastatur. Unter 280 dp Resthöhe entfällt zusätzlich die
Überschrift, sonst wird sie halb abgeschnitten.

Der Test in `test/features/profile_editor_test.dart` simuliert die Tastatur
über `tester.view.viewInsets` und prüft, dass der Schritt **nicht scrollen
muss** — scrollen hieße, dass etwas verdeckt ist. Wer dort etwas ergänzt, muss
diesen Test bestehen.

## Angehaltene Uhr ist kein Pausenbildschirm

`_confirmAbort` hält die Uhr an, während das Kind überlegt — richtig, denn
diese Sekunden sind keine Rechenzeit. Der **Pausenbildschirm** darf dabei
trotzdem nicht erscheinen: er trägt den „Weiter"-Knopf, und hinter einem
modalen Dialog ist der ohnehin nicht erreichbar. Er stand dort hinter dem
Dialog und blitzte nach „Beenden" noch einmal formatfüllend auf, bevor der
Bildschirm wechselte.

`_askingToAbort` und `_leaving` halten ihn heraus. Für die Unterbrechung von
außen (`didChangeAppLifecycleState`) bleibt er unverändert — dort ist er der
ganze Zweck.

## Navigation aus einem Bottom Sheet

Den `NavigatorState` **vor** dem `pop()` in eine lokale Variable holen. Nach
dem Schließen ist der Kontext des Sheets ungültig, und ein zweites
`Navigator.of(context)` läuft ins Leere, ohne zu meckern — genau so waren „Los
geht's" und „Bestenliste" einmal komplett tot.

## Wo eine Einstellung hingehört

Zwei Orte, und die Grenze verläuft nach **Zuständigkeit**, nicht nach
Bequemlichkeit: Was für die ganze App gilt — Uhr, Vibration, Vorgabe für alle —
steht im Elternbereich hinter der PIN. Was nur das eigene Üben betrifft, steht
in `SettingsScreen`, und der ist ausschließlich aus dem Lektionsbildschirm
eines angemeldeten Kindes erreichbar.

Genau deshalb muss dort **nicht mehr dabeistehen, für wen es gilt**: wer den
Bildschirm sieht, ist angemeldet, und es ist seiner. Ein „Für Mia" daneben war
die Folge davon, dass auf demselben Bildschirm auch die Vorgabe für alle stand.

Auf dem Profilbildschirm gibt es kein Zahnrad mehr. Ohne angemeldetes Kind gibt
es keine eigenen Einstellungen, und die für alle liegen zwei Knöpfe weiter im
Elternbereich.

`TaskCountExplanation` kennt beide Ebenen: „sonst diese hier" muss auf den
richtigen Regler zeigen, und welcher das ist, hängt vom Bildschirm ab.

## Profilverwaltung: ein Kind, ein Ort

Alles zu einem Kind liegt hinter **einem** Tipp auf seine Zeile:
`ProfileSettingsScreen`. Die Zeile selbst trägt keine Knöpfe mehr. Vorher
waren es vier beschriftete, und im Code stand bereits, dass sie auf einem
10-Zoll-Tablet sechs Pixel vom Überlaufen entfernt sind — ein fünfter wäre
nicht mehr hineingegangen. „Löschen" lag dabei einen Fehlgriff neben
„Einstellungen".

Ein **Bildschirm, kein Dialog**, und das ist der Kern. Der Dialog hatte neun
Abschnitte in einem Scroll und „Speichern" darunter; sichtbar waren etwa
drei. Der übliche Weg hinaus war deshalb die Zurück-Geste — und die warf
alles weg, ohne ein Wort. Eine App-Bar hält Kreuz und Speichern-Knopf im
Blick, egal wie weit man gescrollt hat.

`PopScope` fängt die Zurück-Geste ab, und zwar **nur wenn sich etwas geändert
hat**. Ein Dialog nach jedem Blick in die Einstellungen bringt einem bei, ihn
ungelesen wegzutippen — womit man wieder da wäre, wo man angefangen hat.

Der Haken trägt **zusätzlich die Beschriftung „Speichern"**. Ein nackter
Haken in der Ecke ist eine Konvention, und wer gerade eine Zeitgrenze
verstellt hat, soll sie nicht kennen müssen.

Die **Sperre steht ganz oben**, als eigener Block mit eigenem Rahmen. Sie ist
das Einzige, wonach man in Eile greift; vorher lag sie zwischen Tagesgrenze
und Sternen mitten im Scroll. In der Liste sind gesperrte Profile **gedämpft**
und tragen ein Schloss — dieselbe Sprache wie die Profilkachel des Kindes:
gedämpft heißt Pause, grau hieße weg. Die Reihenfolge der Liste bleibt dabei
unverändert; nach oben sortiert würden sich die Zeilen unter dem Finger neu
ordnen, sobald man eine Sperre umlegt.

Ab `_twoColumnWidth` (900) stehen **zwei Spalten**: „Üben" links, „Zeit und
Wertung" rechts. Im Querformat ist die Breite da und die Höhe knapp, also
halbiert das die Scrollstrecke. Darunter fällt es auf eine Spalte zurück, und
ein eigener Layouttest fährt genau diesen Zweig — sonst würde er nie gebaut.

Der Block **„Aufräumen"** steht bewusst ganz unten und sagt dazu, dass seine
Knöpfe sofort wirken und nicht auf „Speichern" warten. Umbenennen, Sterne
zurückgeben, Ergebnisse löschen, Profil löschen: das sind Taten, keine
Einstellungen, und sie gehören weit weg von den Schaltern darüber.

`confirmDestructive` in `features/admin/confirm_dialog.dart` stellt jede
dieser Fragen. Der Elternbereich fragt sie ein halbes Dutzend Mal, und sie
sollen alle gleich aussehen und gleich klingen.

## Elternbereich

Die PIN (`SettingsRepository.setAdminPin` / `checkAdminPin`) schützt vor einem
neugierigen Geschwisterkind, nicht vor einem Angreifer mit dem Gerät in der
Hand. Trotzdem wird sie gesalzen gehasht abgelegt — ein Blick in die Datenbank
soll sie nicht verraten. Beim Ändern (`changeAdminPin` in `pin_gate.dart`)
bleibt die alte PIN gültig, bis die neue bestätigt ist: `setAdminPin`
überschreibt sie erst, nachdem die neue zweimal übereinstimmend eingegeben
wurde. Nach der alten wird dabei nicht gefragt — sinnlos, der Weg dorthin
führte gerade durch sie hindurch —, aber sie vorher zu löschen hieße, ein
abgebrochenes „PIN ändern" ließe das Profil ganz ohne PIN zurück, und der
nächste Weg hinein richtete stillschweigend eine neue ein.

Die PIN-Tastatur hat **keine grüne Taste**. Eine PIN ist genau
`adminPinLength` Ziffern lang, und die letzte schickt sie ab — die grüne
Taste wäre also nur in dem Moment drückbar, in dem die Eingabe noch
unvollständig ist und sie nichts tut. Eine Taste, die manchmal nichts tut,
bringt dem Kind das Falsche über die grüne Taste im Übungsbildschirm bei.
`BigKeypad.showSubmit` lässt sie weg; ihr Platz im Raster bleibt frei, damit
die Ziffern darüber nicht verrutschen.

`requireAdminPin(context)` ist die einzige Schranke. Wer sie umgeht, umgeht den
Schutz — neue geschützte Aktionen also immer dahinter aufhängen.

## Der Elternbereich schließt sich selbst

Bisher blieb er offen, bis jemand ihn verließ — ein liegengelassenes Tablet
stand dem Kind damit komplett offen, PIN hin oder her. `AdminSession` in
`features/admin/admin_session.dart` beendet ihn deshalb von selbst, auf zwei
Wegen: nach `adminIdleTimeout` (3 Minuten) ohne Berührung, oder sobald die App
in den Hintergrund geht (`paused`/`hidden`). `inactive` allein reicht
ausdrücklich nicht — das feuert schon bei einer heruntergezogenen
Benachrichtigungsleiste, und der Elternbereich dafür zu schließen wäre lästiger
als das, wovor er schützt.

Geschlossen heißt **verlassen, nicht überlagert**: `_expire` springt mit
`popUntil` zurück auf die Route, von der aus geöffnet wurde, statt einen
Sperrbildschirm über alles zu legen. `popUntil` geht dabei an `PopScope`
vorbei — Absicht, nicht Lücke: eine Rückfrage „Änderungen verwerfen?" in den
Profil-Einstellungen wäre für jemanden, der nicht mehr da ist, genau die
offene Tür, die hier geschlossen wird. Ungespeichertes fällt also wortlos weg.

Berührungen kommen über eine **globale** Zeigerroute
(`GestureBinding.instance.pointerRouter.addGlobalRoute`), nicht über einen
Listener im Elternbereich selbst: der müsste alles umschließen, was je über
dem Elternbereich liegen kann — Profil-Einstellungen, Aufgaben-Editor,
Bestätigungsdialoge —, und wüsste es doch nie vollständig. Eine globale Route
sieht sie alle, unabhängig davon, was gerade obenauf liegt, und braucht dafür
nichts in `app.dart` verankert.

Eine Ausnahme stößt der Elternbereich selbst an: Sichern und Einspielen
schicken die App absichtlich in den Hintergrund (Android-Freigabeblatt bzw.
Dateiauswahl), und das darf ihn nicht mitten im Sichern schließen.
`AdminSession.holdOpen` in `backup_actions.dart` umschließt genau die beiden
Aufrufe, die die App verlassen — nicht die ganzen Methoden —, und hält beide
Signale für die Dauer an. Ein Zähler statt eines Bools, falls sich zwei
Aktionen einmal überlappen sollten.

Und deshalb ersetzt „PIN ändern" die alte PIN erst, wenn die neue steht (siehe
oben): schließt sich der Elternbereich künftig selbst mitten im
Ändern-Dialog, darf danach nicht plötzlich gar keine PIN mehr gelten.

## Profil vorübergehend sperren

`users.locked` ist eine **Pause, keine Löschung**: Runden, Sterne, Blitze und
Bestzeiten bleiben unangetastet und sind nach dem Freigeben unverändert da.
Ein Elternteil, das das Tablet für eine Weile stilllegen will, soll nicht
zwischen Ermahnen und dem Zerstören eines Jahres Bestzeiten wählen müssen.

Die Schranke sitzt an **einer** Stelle: `_open` im Profilbildschirm. Jeder Weg
in eine Übung beginnt mit einem Tipp auf eine Profilkachel, also reicht diese
eine — dieselbe Überlegung wie bei `PracticeScreen._prepare()`. Die zweite
Tür ist das **Duell**, das Profile ohne Anmeldung auswählt; dort ist ein
gesperrtes Profil nicht wählbar, sonst wäre das Duell der Weg um die Sperre
herum (genau wie bei der Zeitgrenze).

Eine gesperrte Kachel **antwortet trotzdem**: Stille läse sich als kaputte
App. Der Dialog sagt ausdrücklich, dass nichts verloren ist. Die Kachel
behält ihre Farbe, nur gedämpft — sie ist weiterhin Mias Kachel, und sie ins
Graue zu ziehen hieße „weg" statt „später". Das Paletten-Symbol weicht dem
Schloss: Bild und Farbe für eine Kachel zu wählen, die sich nicht öffnen
lässt, wäre eine Tür ins Nichts.

## Aufgabenzahl: drei Ebenen

`resolveTaskCount` in `domain/task_count.dart` legt die Rangfolge fest: Lektion
vor Profil vor global. Gespeichert wird in drei Töpfen — `lesson_preferences`
(Kind × Lektion), `users.default_task_count` (Kind) und `app_settings`
(global).

Der Startdialog schreibt **nur** die Lektionsebene. Vorher schrieb er den
globalen Standard, womit ein Kind, das für eine Lektion einmal 50 wählte,
allen anderen die Vorauswahl verstellte.

`resolvedTaskCountProvider` liefert `AsyncLoading`, bis alle Ebenen geantwortet
haben — siehe unten, warum hier nichts erfunden wird.

## Einstellungen laden

`preferencesProvider` wird in `app.dart` von der Wurzel aus gehalten, damit er
nie kalt ist, wenn ein Bildschirm ihn braucht. Trotzdem gilt: **niemals einen
Standardwert erfinden**, solange der echte noch lädt. Genau das ließ die
ausgewählte Aufgabenzahl sichtbar von 10 auf den gespeicherten Wert springen.
Wo eine Auswahl davon abhängt, ist der Wert `null`-fähig und es ist eben kurz
nichts ausgewählt.

## Reihe oder Wolke

`PictureArrangement` ist eine Eigenschaft der **Lektion**, nicht der Aufgabe:
dieselbe Aufgabe „vier Bienen" ist in der Reihe und in der Wolke dieselbe
Rechnung, nur anders schwer. Deshalb wird sie vom Übungsbildschirm an
`TaskDisplay` durchgereicht und nicht in `Task` gespeichert — der
Wiedervorlage-Vorrat soll beide als eine Aufgabe behandeln.

Die Streuung kommt aus einem gesetzten Zufallsgenerator und hält damit über
Neuaufbauten still. Bilder, die beim Zählen umherspringen, wären unbenutzbar;
ein Test hält das fest.

## Zahl neben der Menge

`LessonSpec.showCounts` entscheidet, ob unter einem Häufchen (und unter einem
Würfel) die Zahl steht. Die Regel ist inhaltlich, nicht kosmetisch: **eine
Zahl gehört dorthin, wo sie mit der Menge verknüpft werden soll, und nicht
dorthin, wo gezählt werden soll.** Beim Vergleichen und beim Zusammenrechnen
hilft sie, beim Zählen verrät sie die Lösung. Ein Test im Katalog hält die
Zuordnung je Lektion fest.

Wo zwei Mengen nebeneinander stehen, baut `CountedPair` sie als **Tabelle**
auf, nicht als zwei aneinandergeklebte Spalten. Eine Wolke aus vier Bienen ist
höher als eine aus zweien, und unter jedes Häufchen gehängt landeten die
Zahlen auf verschiedenen Höhen und lasen sich nicht mehr als Zahlenpaar. Das
Raster erzwingt, was die Spalten allein nicht halten konnten.

Das Trennzeichen **wiederholt sich unter den Zahlen**, aber nur, wo es etwas
bedeutet: das Plus zwischen zwei Bienenhäufchen gehört auch zwischen ihre
Zahlen, denn „2 + 4" ist genau der Schritt, auf den die Bilder vorbereiten.
Bei „Wo sind mehr?" bleibt die Stelle leer — dort ein Plus zu schreiben würde
eine Rechnung beibringen, nach der niemand gefragt hat.

`countSeparator` wird **ohne Stil** übergeben: `CountedPair` zeichnet ihn in
demselben Grad, Gewicht und Farbton wie die Zahlen, zwischen denen er steht.
Solange jeder Aufrufer seine eigene Größe mitgab, stand im Übungsbildschirm
ein Plus mit 52 neben Ziffern mit 68 und auf der Kachel eins, das größer war
als sie — beides las sich als Versehen, und es gibt keinen Grund, warum die
drei Zeichen je verschieden groß sein sollten.

Der Trenner beim Vergleichen wächst über `stretchSeparator` (eine Zelle mit
`TableCellVerticalAlignment.fill`) auf die Höhe der Häufchen mit. Zwischen
zwei hohen Wolken trennt ein Strichstummel nichts.

Auf der Kachel zeichnen Würfel und Zahlen in `AppColors.primary`. Jede andere
Kachel spricht in Blau; in Schwarz lasen sich die Ersten Schritte als etwas
ganz anderes. Die Emoji lassen sich nicht umfärben, ihre Zahlen und die
Würfel schon.

Bei der Wolke werden die Zellen aus einem Glyphen-`extent` bemessen, nicht aus
der Schriftgröße: ein Zeichen ist höher als sein Schriftgrad, und der `Stack`
schnitt die letzte Reihe sonst ab, obwohl daneben noch Platz war. Der
Regressionstest dazu lädt eine echte Schrift — mit der quadratischen Testschrift
tritt der Überstand gar nicht auf und der Test wäre wertlos.

## Eine Aufgabe muss sich selbst zeigen

`Task.prefix` ist der Text **links vom Kasten**, und wer eine neue
`TaskForm` hinzufügt, muss dort entscheiden: Bild oder Text. `sequence` lag
in der Sammelzeile „diese zeichnen ihr eigenes Bild, da ist nichts zu
schreiben" — und zeichnet keines. Ergebnis: „Welche Zahl kommt danach?", ein
leerer Kasten und keine Zahlen zum Weiterzählen. Die Aufgabe war nicht
lösbar, und die Kachel zeigte sie richtig an, weil die über `render()` läuft.

`test/features/task_display_shows_the_task_test.dart` prüft das jetzt für
**jede** Lektion des Katalogs: entweder wird ein Bild gezeichnet, oder
irgendwo auf dem Bildschirm steht eine Ziffer — in der Frage oder neben dem
Kasten. Eine Frage ganz ohne Zahlen lässt nichts zu beantworten übrig.

Der Abstand zum Kasten ist bei `sequence` größer als sonst: dort ist der
Kasten die **nächste Zahl der Reihe** und steht deshalb so weit weg wie die
Zahlen voneinander. Mit dem üblichen Abstand klebte er an der letzten.

## Antworten, die keine Zahlen sind

Zwei Lektionen werden nicht auf der Zifferntastatur beantwortet, und beide
lösen das über **dieselbe** Mechanik: `ChoiceKeypad` hat das Raster von
`BigKeypad` (drei Spalten, vier Zeilen, grüne Taste unten rechts) und die
gemeinsame Taste `KeypadKey`. Der Controller bleibt bei zwei Ganzzahlfeldern —
das Wort ist der **Index** der Sprechweise (`clockPhraseLabels`), der Münzhaufen die **Summe** in
Cent. So gilt der ganze Rest der Maschinerie unverändert: Wertung, Zeitmalus,
Bestenliste, Wiedervorlage.

`pressPhrase` ersetzt, statt anzuhängen: eine Sprechweise ist eine Auswahl,
keine Eingabe. `pressPiece` legt dagegen auf, und die Rücktaste nimmt **ein
Stück** weg statt einer Ziffer — eine Ziffer von der Summe abzuknapsen ergäbe
einen Betrag, den niemand hingelegt hat.

Bei „Uhrzeit sagen" wechselt die Tastatur mitten in der Aufgabe: Wörter fürs
erste Feld, Ziffern fürs zweite. Das entscheidet `_keypadFor` im
Übungsbildschirm anhand von Form **und** aktivem Feld.

Die volle Stunde fehlt unter den Sprechweisen mit Absicht: „3 Uhr" stellt die
Stunde voran, jede andere Lesart stellt sie hinten an, und ein Feld, das je
nach Antwort den Platz mit seinem Nachbarn tauscht, wäre ein Rätsel für sich.
Volle Stunden üben die drei Lektionen, die nach Ziffern fragen.

## 24-Stunden-Uhr

`LessonSpec.clock24` ändert dreierlei an derselben `TaskForm.clock`: die
Stunden laufen 6..23, unter dem Zifferblatt steht die Tageszeit, und die Frage
sagt ausdrücklich „mit 24 Stunden". Ohne all das wäre die Aufgabe nicht
lösbar — die Zeiger sehen um 10 und um 22 Uhr gleich aus.

## Rückmeldung auf drei Kanälen

Farbe, Vibration und Ton sagen dasselbe. Wer auf die Tastatur schaut statt
aufs Antwortfeld, sieht die Farbe nicht; ein flach auf dem Tisch liegendes
Tablet schluckt die Vibration. Deshalb der Ton, und deshalb ist er
standardmäßig an.

Die WAV-Dateien erzeugt `tool/make_sounds.py`. Wer sie ändern will, ändert die
Noten dort und lässt das Skript neu laufen — nicht die Dateien bearbeiten.

Die Töne gehören der **ganzen App**, nicht dem Übungsbildschirm:
`feedbackSoundsProvider` hält genau eine `FeedbackSounds`. Vorher baute jeder
Durchgang drei Audio-Pipelines auf und wieder ab — für Töne von 35 bis 300 ms.

Und die Abspieler bekommen **keine festen IDs** mehr. Sie hießen
`mt-correct`, `mt-wrong` und `mt-key`, was sich in einem Protokoll gut liest
und den Ton gekostet hat: der Bildschirm warf seine `FeedbackSounds` beim
Verlassen weg, ohne das `dispose` abzuwarten, und der nächste Durchgang
meldete Abspieler unter IDs an, die gerade abgebaut wurden. Die Antwort auf
die zweite Anmeldung kam nie, `warmUp` kehrte nie zurück, `_ready` blieb
false — und alles danach war still. Unter Linux headless gemessen und
deterministisch: Durchgang 1 spielt, 2 hängt, 3 spielt, 4 hängt. Ohne feste
IDs vergibt das Paket eine uuid, und sechs Durchgänge hintereinander spielen
5 von 5.

**Warum es auf Android nie auffiel:** dort räumt das Plugin eine doppelt
vergebene ID anders ab. Die Fehlerform „geht einmal, dann nie wieder" war auf
beiden Plattformen dieselbe Ursache — sie hat sich nur auf einer gezeigt.

## Warum der Klick auf dem Desktop 45 ms Stille vorn hat

`tool/make_sounds.py` schreibt **zwei** Klickdateien mit demselben Körper:
`key.wav` ohne Vorlauf und `key_desktop.wav` mit 45 ms Stille davor.
`FeedbackSounds._keyAsset` wählt nach `defaultTargetPlatform`.

Der Vorlauf ist kein Schönheitsfehler, sondern die Behebung eines echten
Fehlers — und er gehört **der Plattform, nicht dem Ton**. Auf Android ist er
nur Verzögerung, und die ist dort unter dem Finger zu spüren; Android ist die
Hauptplattform.

Zwischen zwei Klicks hält `_play` den Abspielstrang an (`stop()` → PAUSED),
und das **korkt den PulseAudio-Strom**. Beim nächsten Klick braucht eine
echte Soundkarte einige Millisekunden, bis sie wieder Töne ausgibt. Der alte
Klick war 35 ms lang und fiel vollständig in dieses Anlaufen.

Gemessen, mit demselben Integrationstest und derselben Aufnahme, nur mit
gewechseltem Ausgabegerät:

| Ziel | Klicks hörbar |
|---|---|
| Null-Sink (`module-null-sink`) | 33 von 33 |
| echte Soundkarte | **1 von 33** |

Deshalb sahen alle früheren Messungen gesund aus: ein Null-Sink läuft nicht
an. Mit 45 ms Stille vorn, längerem Ausklang und knapp der halben Lautstärke
der Antworttöne kommen an der echten Karte **33 von 33** an.

Auf Android bleibt der Klick ohne Vorlauf. Dort gibt es das Problem nicht,
und die 45 ms waren dort sofort als Trägheit zu hören — was der Grund ist,
warum die beiden Dateien getrennt sind, statt einen Kompromiss zu suchen.

Wer den Klang ändert, muss ihn an einer **echten** Karte gegenmessen. Ein
kürzerer oder leiserer Klick fällt sofort wieder in dieselbe Lücke.

## Wie man das debuggt

Der Desktop-Build lässt sich **headless** fahren, ohne ein Fenster auf den
Bildschirm zu bringen:

```bash
flutter build linux --debug -t lib/audio_probe.dart   # eigener Einstiegspunkt
wlheadless-run -c weston -- ./build/linux/x64/debug/bundle/mathe_trainer
```

Braucht `weston` und `xwayland-run`. Ein eigener Einstiegspunkt statt der
App ist der Trick: er braucht keine Eingaben, fährt die fragliche Abfolge
selbst und schreibt das Ergebnis nach stdout. Für `log()` bitte `print` —
`stdout.writeln` mit `flush()` wirft beim nächsten Schreiben „StreamSink is
bound to a stream".

Für den **Ton** reicht das aber nicht: was das Plugin meldet und was aus dem
Lautsprecher kommt, sind zwei verschiedene Dinge. `onPlayerComplete` zählte
zehn von zehn, während nichts zu hören war. Also den Schall selbst aufnehmen
und vermessen — und dabei an der **echten** Karte, nicht an einem Null-Sink:

```bash
DEF=$(pactl get-default-sink)
parec -d "$DEF.monitor" --format=s16le --rate=48000 --channels=1 \
      --file-format=raw > audio.raw &
wlheadless-run -c weston -- \
  flutter test integration_test/sound_on_keypad_test.dart -d linux
```

`integration_test/sound_on_keypad_test.dart` tippt dafür echte Ziffern auf
den echten Übungsbildschirm. Es läuft **nicht** bei `flutter test` mit — es
braucht ein Gerät und ein Aufnahmegerät daneben — und ist als Reproduktion
aufgehoben, nicht als Regressionstest.

`FeedbackSounds` schaltet bei jedem Abspieler den **`positionUpdater` ab**.
Jeder `AudioPlayer` fragt sonst über einen `FramePositionUpdater` die
Abspielposition **einmal pro Bild** ab, solange ein Ton läuft, und einmal
zusätzlich bei jedem `stop()`. Hier zeichnet niemand einen Fortschrittsbalken
— die Töne sind 35 bis 300 ms lang —, also ist das reiner Verkehr auf dem
Kanal.

Unter Linux ist es mehr als Verschwendung: jede Abfrage ist eine
GStreamer-Positionsabfrage auf demselben Thread, der die Zustandswechsel der
Wiedergabe ausführt, und der Updater startet seine Frame-Callback-Kette bei
jedem `resume()` neu, ohne die vorige zuverlässig zu beenden. Nach ein paar
Dutzend Tastendrücken fragen mehrere Ketten parallel, und das `resume()`, das
den nächsten Klick starten soll, steht hinter ihnen in der Schlange. Von
außen sieht das so aus, als verschwände der Ton.

`FeedbackSounds` merkt sich seinen letzten Fehler (`lastError`), statt ihn nur
zu loggen: auf einem Tablet gibt es keine Konsole, und „der Ton geht nicht"
lässt sich ohne den Fehlertext nicht bearbeiten. Der Knopf **Ton testen** im
Elternbereich spielt den Klick **zehnmal** und zählt über
`onPlayerComplete`, wie viele davon wirklich gelaufen sind — ein
Abschlussereignis kommt nur für einen Ton, der tatsächlich lief. „8 von 10"
sagt etwas, „der Ton geht nicht" nicht. Genau diese Fehlerform ist zweimal
aufgetreten: die ersten Töne kommen, die späteren nicht mehr.

`FeedbackSounds` hält alle Abspieler vorgeladen: einen erst beim ersten
Fehler zu erzeugen verzögert genau den Ton, der sofort kommen soll. Jeder
Fehler beim Laden oder Abspielen wird geschluckt und nur geloggt — auf einem
Gerät ohne funktionierendes Audio darf der Durchgang nicht mitfallen.

## Der Klick unter der Taste

Dazu kommt ein dritter Ton, aber kein Urteil: 35 ms, ohne erkennbare Tonhöhe
und mit 41 % der Lautstärke der Rückmeldung. Er kommt bis zu fünfzigmal je
Aufgabe und darf deshalb nichts behaupten — er bestätigt nur, dass die Taste
angekommen ist. Der grüne Haken bekommt ihn **nicht**: dort sagen schon zwei
Töne etwas viel Wichtigeres.

Er klingt nur, wenn die Eingabe **angenommen** wurde. Deshalb geben
`pressDigit`, `pressPhrase`, `pressPiece`, `clearPieces` und `backspace` ein
`bool` zurück, und `PracticeScreen._key` hängt den Ton daran. Ob eine vierte
Ziffer, eine Rücktaste im leeren Feld oder ein Tipp während des grünen
Aufblitzens etwas bewirkt hat, weiß nur der Controller — und ein Klick, der
trotzdem käme, meldete dem Kind ein Ankommen, das nicht stattgefunden hat.

Die **Vibration** folgt dieser Regel nicht: sie sitzt im Tastatur-Widget und
kommt bei jedem Druck. Das ist so geblieben, weil ein Finger auf einer Taste
etwas anderes ist als eine Zahl im Feld.

`FeedbackSounds._play` spult mit `stop()` zurück, **nicht** mit `seek()`.
`seek` wartet auf das Plattform-Ereignis `onSeekComplete` — mit 30 Sekunden
Zeitlimit. Androids MediaPlayer meldet einen Sprung, der nirgendwohin geht,
nicht zuverlässig, und nach dem Ende eines Tons hat das Plugin ihn bereits
auf null zurückgespult: jede Wiederholung war genau so ein Sprung. Das
`await` kam nie zurück, das `resume()` darunter lief nie, und **jeder Ton war
genau einmal je Durchgang hörbar**. `stop()` spult ohne Ereignis zurück, und
mit `ReleaseMode.stop` bleibt die Quelle geladen.

## Hilfe nach Fehlern

Ein Kind, das eine Aufgabe nicht kann, saß vorher vor einem roten Kasten, so
oft es wollte. Jetzt erscheint nach dem **zweiten** Fehlversuch an derselben
Aufgabe ein Tipp und nach dem **dritten** die Lösung, die es selbst eintippt
(`tipAfterWrongAttempts`, `solutionAfterWrongAttempts`, `HelpLevel` im
`PracticeController`). Wertung, Sterne, Zeitstrafe und Gespeichertes ändern
sich **nicht**: die Fehlversuche zählen wie immer, und die Hilfe kostet nichts
zusätzlich — sonst wäre es eine Strafe, sich helfen zu lassen.

`domain/task_hint.dart` liefert den Tipp als **Daten**: entweder eine Kette
kleiner Rechnungen (`StepHint`) oder, wo nur Worte helfen, eine Art
(`AdviceHint`). `l10n/hint_texts.dart` macht Text daraus, mit dem Malzeichen
der Sprache. Die eine Regel: **kein Tipp enthält das Ergebnis** als fertigen
Wert; den letzten Schritt rechnet das Kind. Deshalb bleibt bei `40 − 4 · 5`
auch die Punktrechnung offen (sie ergibt zufällig 20, wie die ganze Aufgabe),
und `8 + 2` bekommt keinen Zerlegungsschritt, dessen 10 schon die Antwort
wäre. `test/domain/task_hint_test.dart` rechnet jeden Tipp über den ganzen
Katalog und alle kleinen Zahlen nach: wahr, führt zum Ergebnis, nennt es
nicht. Eine neue `TaskForm` braucht dort einen Fall (`hintFor`) und einen in
`taskSolution`.

In `HintStep` steht `null` für „nicht gesagt": beim Ergebnis rechnet das Kind,
bei einem Operanden ist es der Wert des vorigen Schritts, im ersten Schritt die
Unbekannte („? · 8 = 56").

`taskSolution` ist **nicht** `renderTask`: für Uhr, Bilder, Geld-Legen und
Rückgeld gibt `renderTask` die *Frage* aus, nicht die Antwort.

Die Karte (`widgets/help_card.dart`) sitzt **unter der Aufgabe in derselben
Hälfte**. Die Aufgabe wird kleiner, die Tastatur bewegt sich nicht — ein Test
misst beides über jede Lektion, jede Größe und jede Sprache. Ohne Rot und ohne
Vorwurf; das Rote sagt schon der Kasten. Im Duell gilt sie genauso, weil es
derselbe Bildschirm ist.

## Ergebnisbildschirm: was dort steht

Die **Gesamtzeit** und die kleine Zeile mit Bestwerten der Lektion und dem
Sternenstand sind seit 2.17.0 weg: bei 960×600, Fehlversuchen und Serie lief
die Spalte um 35 px über, und beides sagte nichts, was die Zeit pro Aufgabe
und der Katalog nicht sagen. Die Strafzeile nennt deshalb die Zeit pro
Aufgabe.

Dazu steht dort **„Das war knifflig"**: jede Aufgabe mit mindestens einem
Fehlversuch, einmal je `Task.key`, mit Lösung (`taskWithSolution`, das auch
Bilderformen verständlich macht). **Eine** waagerecht rollende Zeile, damit
beliebig viele passen, ohne dass die Spalte wächst.

Die **Serie** steht in der Kopfzeile neben dem Namen. Sie hatte eine eigene
Zeile, und von allem, was hier konkurriert, ist sie das, was am wenigsten
verlangt: die kniffligen Aufgaben gehen vor. Unter `_compactHeight` (700)
werden Abstände und Schrift knapper, und der Vergleich mit dem letzten Mal
schrumpft statt überzulaufen. `help_layout_test.dart` fährt alles gleichzeitig
— Fehler, Strafe, nächster Blitz, Aufgabenhinweis, Pause, Vergleich, Serie,
knifflige Aufgaben — in jeder Größe und Sprache.

## Nicht gewertete Lektionen

`LessonSpec.scored == false` heißt: keine sichtbare Uhr, kein Eintrag in
einer Bestenliste, keine Blitze — und eine **kürzere Mindestlänge**, weil
fünf Aufgaben dort ein richtiger Durchgang sind. `unscoredLessonIds` reicht
die betroffenen IDs an die SQL-Abfragen weiter — SQL kann den Katalog nicht
lesen.

Es heißt **nicht** mehr „volle Sterne fürs Beenden". Das war bis 2.9.0 so,
und das Ergebnis war, dass die Sterne dort nichts aussagten: zehn Fehler in
zehn Aufgaben gaben dieselben drei Sterne wie ein fehlerfreier Durchgang.
Dazu räumte ein einziger Durchgang je Lektion die ganze Gruppe aus dem
Katalog, denn die erste Stufe von „Fertige Lektionen ausblenden" fragt nur
nach Sternen. Sorgfalt wird jetzt überall gleich gemessen.

Nicht alle Formen sind Rechnungen. `Task._isCalculation` entscheidet das, und
`result` liefert für die übrigen schlicht die Antwort: eine Uhr, die 9:45
zeigt, hatte sonst ein „Ergebnis" von 54.

Manche Vorräte sind winzig — ein Würfel hat sechs Seiten. Der Generator kann
dort keine Abstände zusichern, **aber** eine Aufgabe kommt nie zweimal
hintereinander; das gilt für jede Lektion und wird für alle geprüft.

## Zwei Eingabefelder, drei Aufgabenformen

`TaskForm.remainder`, `.money` und `.clock` fragen zwei Zahlen ab. Ob eine Form
das tut, sagt `Task.expectedSecond != null` — **nicht** ein Vergleich mit einer
bestimmten Form. Beschriftung und Einheit liefern `taskSecondLabel` und
`taskSecondUnit` (in `task_texts.dart`), damit der Übungsbildschirm nichts über die einzelnen Formen
wissen muss.

Geld wird durchgehend in **Cent** gerechnet und nur beim Anzeigen formatiert.
Zwei Felder statt einer Komma-Taste: die Tastatur bleibt dadurch überall die
gleiche, und ein Kind muss nicht lernen, wo das Komma sitzt.

Die Uhr ist gezeichnet (`ClockFace`), nicht als Bild eingebunden — sie muss
jede Zeit zeigen können. Der Zahlenstil wird von außen hereingereicht: ein
`CustomPainter` hat keinen umgebenden `DefaultTextStyle` und fiele sonst auf
die Systemschrift zurück.

## Sterne

Die Schwellen stehen in `domain/scoring.dart` (`threeStarErrorRate`,
`twoStarErrorRate`, `maxStars`). Seit die Sterne gespeichert werden, wendet
**nur noch `starsFor`** sie an — die SQL-Fassung im Repository ist weg, und
damit auch die Gefahr, dass zwei Kopien der Regel auseinanderlaufen. Die
einzige verbliebene SQL-Fassung steht in der Migration auf v8 und läuft genau
einmal.

Die Sterne werden **gespeichert**, nicht mehr aus den Runden errechnet:
`lesson_stars` (Kind × Lektion). Sobald ein Elternteil sie einer Gruppe
zurückgeben kann, ohne die Zeiten anzurühren, können die beiden auseinander
liegen — und dann kann nur ein gespeicherter Wert sagen, was tatsächlich
verdient wurde. `SessionRepository._awardStars` schreibt nach jedem
abgeschlossenen Lauf, **nur nach oben**: eine schlechte Runde nach einer guten
nimmt nichts weg.

`resetStarsInGroup` löscht die Zeilen einer Gruppe. Die Sitzungen bleiben, also
bleiben Bestzeiten, Lernkurve, Bestenlisten **und Blitze** — Blitze hängen an
der Zeit, und die Zeit ist ausdrücklich das, was erhalten bleiben soll.

Beide Schreibwege gehen über **Drifts API**, nicht über `customStatement`: ein
rohes Statement sagt Drift nicht, welche Tabelle es angefasst hat, und die
zwischengespeicherten Streams zeigten danach weiter den alten Stand. Das war
in der ersten Fassung genau der Fehler.

Die Migration auf v8 füllt die Tabelle **einmalig** aus den vorhandenen
Runden, mit derselben Regel, die die Statistik vorher laufend anwandte.
Niemand darf verlieren, was er gesammelt hat, weil die App die Buchführung
gewechselt hat. Der Ausdruck steht dort ausgeschrieben und nicht als Verweis
auf das Repository: die Fassung dort verschwindet mit diesem Schritt, und eine
Migration muss gegen das Schema ihres eigenen Moments funktionieren.

Der Gesamtstand läuft über `lessonsInGroup`, **nicht** über das, was der
Filter stehen lässt: fertige Lektionen auszublenden räumt die Liste auf und
nimmt keine Sterne weg. Was es zu holen gibt, hängt allein daran, welche
Bereiche freigeschaltet sind — ein Test hält beides fest.

In der Statuszeile trägt der Sternstand sein Maximum, der Blitzstand nur seine
Zahl. Die Ungleichheit ist die Aussage: Sorgfalt hat eine Marke, Tempo ist die
Zugabe. Mit zwei vollen Abzeichen läuft die Kopfzeile auf dem 10-Zoll-Tablet
außerdem um 24 Pixel über.

Der Gesamtstand zählt **pro Lektion die beste Runde, einmal**. Sonst wäre es
lohnender, dieselbe leichte Lektion zu wiederholen, als eine neue anzufangen.

`StarRow` zeigt immer alle drei Sterne, auch die leeren: die leeren sind die
Botschaft. `StarTotal` trägt selbst einen gefüllten Stern — Tests, die
Kachel-Sterne zählen, müssen deshalb auf `StarRow` einschränken.

## Was die App von sich aus sagt

`ShortRunHint` und `RemainingTimeHint` in `features/common/run_hints.dart`
stehen dort, wo sie eine Entscheidung ändern: unter der Auswahl im
Startdialog, nicht in einem Hilfetext. Beide Regeln waren vorher richtig und
stumm — drei leere Sterne nach fünf fehlerfreien Aufgaben, und eine Sperre,
die nach dem Durchgang aus dem Nichts kam.

Im Startdialog teilen sich **beide Zeilen einen Platz**: entweder was drei
Blitze kosten oder dass dieser Durchgang zu kurz ist, um etwas wert zu sein.
Die zwei gelten nie gleichzeitig — unter zehn Aufgaben gibt es keine Blitze zu
holen —, und der gemeinsame Platz ist es, was den Dialog davon abhält, unter
einem Finger auf dem Weg zum Knopf zu wachsen und zu schrumpfen.

Er war dabei nicht nur unruhig, sondern zu hoch: mit der 5 ragte er um 63 px
über ein 10-Zoll-Tablet hinaus. Der Layouttest maß nur die Vorauswahl 10 und
sah es deshalb nie. Er wechselt jetzt die Auswahl durch und prüft dabei, dass
sich der Dialog **nicht bewegt**.

Die Restzeit nennt immer die **knappere** der beiden Grenzen: eine Strecke mit
zwanzig freien Minuten nützt nichts, wenn der Tag noch fünf hat.

Auf dem Ergebnisbildschirm nimmt der Hinweis den Platz des Abstands darunter,
statt ihn zu ergänzen — die Spalte dort kann nicht wachsen, und ein
Layouttest fängt es sofort ab.

## Blitze

Zwei Achsen, absichtlich getrennt: **Sterne für Sorgfalt** (Fehlerquote),
**Blitze fürs Tempo** (Punktzeit pro Aufgabe). Deshalb dürfen Blitze **null**
werden, Sterne nie — ohne Untergrenze hieße „ein Blitz" gar nichts, und
umgekehrt soll niemand fürs saubere Rechnen mit leeren Sternen bestraft
werden.

Die Zielzeit steht **nicht** 54-mal von Hand im Katalog, sondern kommt aus
`LessonSpec.targetMsPerTask`: Grundwert je Gruppe, Faktoren für Aufgabenform,
Zehnerübergang, gemischte Rechenart und Einmaleins-Reihe. 54 erfundene
Zahlentripel könnte niemand untereinander konsistent halten; eine Regel mit
acht Faktoren schon. `scored == false` heißt Ziel 0 und damit keine Blitze —
in den Ersten Schritten wird nicht gemessen.

**Ein Ziel darf angehoben, nie gesenkt werden.** Blitze werden bei jedem Lesen
aus den gespeicherten Zeiten gerechnet; eine strengere Zielzeit nähme Kindern
Blitze weg, die sie schon haben. Deshalb bekamen 2.17.0 nur die beiden
Lektionen mit zweistelligem Faktor (× 1,5, also 10,5 s — `8 · 21` ist echtes
Rechnen, `30 · 4` ein Einmaleins mit Null) und die 24-Stunden-Uhr (× 1,25,
10 s) mehr Zeit. `target_time_test.dart` hält die Werte fest.

Die Schwellen (`twoBoltFactor`, `oneBoltFactor`, `maxBolts`) liegen wie die
Sternschwellen in `domain/scoring.dart`, und `_bolts` in
`stats_repository.dart` interpoliert sie ins SQL. Die Zieltabelle `_boltTarget`
wird genauso **aus dem Katalog erzeugt** wie `_unscored` — nicht abgeschrieben.
Ein Test lässt SQL- und Dart-Fassung gegeneinander laufen.

Auf einer Kachel erscheinen Blitze erst, wenn die Lektion geübt wurde. Sechs
Symbole nebeneinander verdrängen sonst „noch nicht geübt", und drei graue
Blitze sagen nichts, was die drei grauen Sterne nicht schon sagen. In der
Statistiktabelle stehen die beiden Reihen aus demselben Grund untereinander.

## Übungszeit am Stück

Ein **Stück** ist alles seit der letzten echten Pause. `watchPracticeStretch`
findet die Grenze in SQL mit `LAG` und einer laufenden Summe — sie in Dart zu
suchen hieße, sämtliche Sitzungen herüberzuholen, also genau das, was dieses
Repository vermeiden soll. Abgebrochene Durchgänge zählen mit: wer anfängt und
aufhört, hat trotzdem am Tablet gesessen.

`practiceAllowance` in `domain/practice_limit.dart` entscheidet daraus. Eine
**eingehaltene Pause setzt das Stück auf null zurück**, egal wie lang es war —
sonst wäre die Grenze nach dem ersten langen Nachmittag für immer erreicht.

Gesperrt wird nur der **Start**, nie ein laufender Durchgang. `PracticeScreen`
schaut die Erlaubnis **nirgends** an — das ist die Zusicherung, und ein Test
spielt einen Durchgang zu Ende, während die Zeit mitten darin abläuft. Mitten in einer
Aufgabe hinausgeworfen zu werden verlöre die Runde und brächte dem Kind bei,
dass der App nicht zu trauen ist. Die **verbindliche** Prüfung sitzt in `PracticeScreen._prepare()` — der einen
Stelle, durch die jeder Durchgang muss, egal welcher Knopf dorthin geführt
hat. Sie fragt **einmal**, bevor Aufgaben erzeugt werden; danach nie wieder.
Vorher stand die Prüfung an den Knöpfen, und es waren vier: Startdialog,
„Nochmal", die Empfehlungskachel und ihr „Los" — zwei davon gingen daran
vorbei.

Die Knöpfe fragen trotzdem, aber nur noch, um sich auszugrauen; alle über
denselben `practiceGateProvider`. Der antwortet, **solange etwas lädt, mit
„nein"**: weder Profil noch Grenzen zu kennen heißt nicht „keine Grenzen". Aus
demselben Grund wartet `practiceAllowanceForProvider` mit `await` auf
`usersProvider` und `preferencesProvider`, statt deren `AsyncValue` als „kein
Profil, also unbegrenzt" zu lesen.

`_prepare()` hält den Provider über das `await` hinweg mit `listenManual` fest.
Ohne Zuhörer wird er beim Lesen sofort entsorgt und sein Future wird nie
fertig — der Bildschirm hing dann still.

Die **Tagesgrenze** zählt unabhängig davon alle Durchgänge des Tages. Sie hat
Vorrang vor der Stückgrenze: wenn der Tag aufgebraucht ist, hilft keine Pause,
und eine Uhrzeit zu nennen wäre ein Versprechen, das die App nicht halten
kann. Die Tagesgrenze selbst wird als `dayStartMs` in die Abfrage gereicht
statt in SQL aus `now` gebildet — die App hat **eine** Uhr, und eine Regel,
die um Mitternacht umspringt, muss zu jeder Tageszeit prüfbar sein.

Diese Grenze kommt aus `dayStartProvider` und wird **nirgends sonst
ausgerechnet**. Jede Stelle, die „heute" zählt, hat sie sich vorher selbst aus
`clockProvider` gebildet — und damit genau einmal, beim Bau des Providers.
Auf einem Tablet wird die App nicht neu gestartet: sie wird abends
weggelegt und nachmittags wieder aufgenommen. Die Grenze stand dann noch auf
gestern, und die Übungszeit von gestern zählte gegen das heutige Tageslimit.
Über ein paar Tage sperrte das Profil sich selbst.

Verborgen hat es sich dadurch, dass der einzige Weckruf der App an
`breakUntil` hing, und das ist nur gesetzt, **während gesperrt ist**. Der Tag
sprang also genau dann um, wenn es am wenigsten nötig war, und sonst nie.

`refreshDay` stellt die Frage neu, und zwar beim **Zurückkehren in den
Vordergrund** (`app.dart`) — die eine Stelle, an der eine durchlebte Nacht
verlässlich auffällt. Der Pausenwecker macht es zusätzlich mit, denn wenn der
Weckruf Mitternacht ist, hat sich der Tag geändert.

`refreshDay` fragt dabei auch **die Erlaubnis selbst** neu
(`practiceAllowanceForProvider`), nicht nur über den Tagesbeginn. Am selben
Tag kommt dort derselbe Wert heraus, Riverpod sieht keine Änderung und sagt
niemandem Bescheid. Und auf den Pausenwecker ist nach dem Aufwachen kein
Verlass: ein Dart-`Timer` läuft auf der monotonen Uhr, und die steht still,
solange das Tablet schläft. Ein Kind, das um 11 Uhr gesperrt wurde, las um
13 Uhr noch „Weiter geht es um 11:15 - gleich".

Einen **eigenen Timer bis Mitternacht** hat `dayStartProvider` bewusst nicht:
ein schwebender Weckruf hält jeden Widget-Test wach, und das kostete beim
ersten Versuch fünfzehn Tests. Aus demselben Grund darf die Frage auch nicht
in `PracticeScreen._prepare()` gestellt werden — der Bildschirm darunter
beobachtet die Erlaubnis, und der ausgelöste Neuaufbau kam nie zur Ruhe.

`clockProvider` liefert die Uhrzeit. Die Übungsgrenze ist die einzige Regel,
die sich **ohne Zutun** ändert, und ohne steuerbare Uhr ließe sich weder
prüfen, dass die Pause sperrt, noch dass sie sich von selbst wieder öffnet.
Der Wecker aufs Pausenende ist ein echter `Timer`, kein `await` in einem
Generator: nur so bricht ihn das Abmelden wirklich ab. Er ruft
`ref.invalidateSelf()` statt bloß neu zu bewerten — wenn der Weckruf
Mitternacht ist, hat sich der Tag geändert und die Abfrage muss neu gestellt
werden.

## „Heute geübt"

`TodaySummary` oben im Übungsverlauf zählt mit **derselben Buchführung wie die
Tagesgrenze**: ab Tagesbeginn nach `clockProvider`, und **abgebrochene
Durchgänge zählen mit**. Anders gerechnet stünde dort „12 min", während die
App dem Kind sagt, die zwanzig seien um — und ein Elternteil würde dem einen
oder dem anderen nicht mehr glauben. Ein Test prüft beide Zahlen
gegeneinander.

Deshalb **nicht** `watchActivity` wiederverwendet: die zählt nur beendete
Läufe, was für eine Lernkurve richtig ist und für eine Zeitgrenze falsch wäre.

## Zwei Ebenen für die Übungszeit

Wie bei der Aufgabenzahl, nur mit zwei Ebenen statt dreien: `users` speichert
die drei Zeiten **nullable**, `app_settings` die Vorgabe für alle,
`resolvePracticeLimits` setzt sie zusammen.

Nullable und nicht 0, weil **null und 0 verschiedene Dinge sind**: „wie für
alle" und „dieses Kind hat keine Grenze". Wären beide 0, könnte ein Elternteil
eine Grenze für ein Kind nicht gezielt abschalten, ohne sie für alle
abzuschalten.

Die Vorgaben sind bewusst **nicht** „keine Grenze": 20 Minuten am Stück und
**eine Stunde** am Tag. Wer die Einstellungen nie öffnet, bekommt trotzdem
eine vernünftige Feierabendzeit fürs Tablet. Zwei Stunden, wie es anfangs
war, sind für ein Grundschulkind keine Grenze, sondern eine Formalie.

Die Migration auf v6 setzt genau die Werte auf NULL, die v5 selbst vergeben
hat (0 / 15 / 0). Was ein Elternteil tatsächlich gewählt hat, bleibt stehen —
alles andere hätte eine bewusste Entscheidung stillschweigend überschrieben.

## Wie oft eine Übung am Tag zählt

Sterne stehen für Sorgfalt, Blitze fürs Tempo — beides ließ sich aber
erarbeiten, indem man die leichteste Lektion so lange wiederholte, bis die
Zeit stimmte oder kein Fehler mehr passierte. Dagegen steht ein Deckel:
`scoredRunsPerLesson` sagt, wie viele Durchgänge **einer Lektion an einem
Tag** noch etwas einbringen dürfen. Vorgabe drei, null heißt kein Deckel.

Die **Ersten Schritte sind ausgenommen**, seit 2.9.4. Dort gibt es nichts zu
erschleichen: keine Uhr, keine Bestenliste, keine Blitze. Der Deckel hat nur
eines bewirkt, nämlich den Sternen eines vierten Anlaufs die Wertung zu
nehmen — ausgerechnet bei den Jüngsten, für die ein vierter Versuch genau das
ist, wofür die Gruppe da ist. `runStillCounts` nimmt dafür `lessonIsScored`
entgegen, und `scoredRunsTodayProvider` schweigt dort, statt „zählt heute
nicht mehr" zu behaupten.

Der Deckel sperrt **nichts**. Dieselbe Übung darf weiter gemacht werden, sie
zählt zur geübten Zeit, steht im Verlauf und erhöht „12× geübt" auf der
Kachel. Was sie nicht mehr tut: eine Bestzeit setzen, Sterne oder Blitze
vergeben, in eine Bestenliste kommen. Üben zu verbieten wäre die falsche
Antwort auf zu viel Üben.

Entschieden wird **einmal, beim Speichern**, und in `sessions.scored`
festgehalten. Später neu zu rechnen bräuchte den Deckel, wie er an jenem Tag
stand — und Eltern dürfen ihn morgen ändern. Abgebrochene Durchgänge sind nie
gewertet und verbrauchen deshalb auch keinen Platz.

In den Abfragen ist die Trennung genau die zwischen **Rekord und Tatsache**:
`best_score` und `best_bolts` in `watchLessonStats`, beide Bestenlisten und
`watchBoltTotals` sehen nur gewertete Läufe; `runs`, Durchschnitt,
Fehlerquote, geübte Zeit, Verlauf und Serie sehen alle. Ein Lauf über dem
Deckel hat wirklich stattgefunden.

Die Sterne hängen nicht am SQL, sondern an `_awardStars`, das nur noch bei
`scored` läuft. Ein perfekter vierter Lauf hebt den Stand also nicht.

Gesagt wird es an beiden Stellen, an denen es eine Entscheidung ändert: im
Startdialog teilt sich `UsedUpTodayHint` den Platz mit Blitzziel und
Kurzlauf-Hinweis (der Dialog darf nicht wachsen), und auf dem
Ergebnisbildschirm stehen dann **null Sterne und null Blitze** — dieselbe
Linie, die ein zu kurzer Lauf schon zieht. Drei goldene Sterne neben „zählt
nicht" wären zwei Antworten auf dieselbe Frage.

## Übungsverlauf: zwei Filter, ein Aufräumknopf

Der Verlauf im Elternbereich wird nach **zwei** Dingen eingegrenzt, und die
stehen bewusst in getrennten Chip-Reihen: nach Kind und nach Zeitraum
(`domain/history_range.dart`). In einer Reihe gemischt wäre nicht zu sehen,
dass sie unabhängig voneinander wirken.

Der Zeitraum zählt **ganze Kalendertage**, keine rollenden Stunden: „7 Tage"
heißt heute und die sechs Tage davor. Gerechnet wird über `DateTime` und
nicht über abgezogene Millisekunden — zweimal im Jahr fehlt eine Stunde, und
eine Grenze, die dann auf 23 Uhr fällt, nimmt still einen Tag mehr herein.
Die Grenze kommt aus `clockProvider` über `dayStartProvider`, also aus
derselben Uhr wie alles andere.

`deleteIncompleteSessions` bekommt **beide** Filter mit. Der Knopf räumt
genau die Zeilen weg, die auf dem Bildschirm stehen — dieselbe Überlegung wie
schon beim Filter nach Kind: die Liste aufzuräumen, die man ansieht, ist
etwas anderes, als stillschweigend weiter zu greifen. Die Rückfrage sagt
deshalb beides ausdrücklich, „von Mia aus den letzten 7 Tagen", statt es in
die Knopfbeschriftung zu quetschen.

## Sicherung erinnert an sich selbst

`app_settings.last_backup_ms` hält fest, wann zuletzt wirklich eine Sicherung
herausgegangen ist — **erst wenn das Teilen erfolgreich war**, denn ein
geöffnetes und wieder geschlossenes Teilen-Blatt hat nichts gesichert, und ein
Datum, das das behauptet, ist schlimmer als keins. `BackupAgeNotice` zeigt es
im Elternbereich und wird nach vier Wochen zur Ermahnung.

Der Grund steht schon über dem Knopf: alles, was diese App weiß, liegt auf
einem Tablet. Keine Wolke, keine zweite Kopie. Der Export gab es von Anfang
an, nur hat ihn nie jemand vorgeschlagen — zwischen einem Jahr Ergebnisse und
einem kaputten Gerät stand allein ein Elternteil, das von selbst daran dachte.

**Androids eigene Sicherung ist abgeschaltet** (`android:allowBackup="false"`
im Manifest, seit 2.15.2, GitHub #1). Vorher galt die Vorgabe, und die
SQLite-Datei samt Profilnamen und PIN-Hash ging mit der Google-Sicherung des
Geräts hinaus — das Gegenteil von dem, was `DATENSCHUTZ.md` verspricht. Die
einzige Sicherung ist die, die ein Elternteil selbst anstößt.
`test/android_backup_test.dart` hält das Attribut fest.

## Rückgängig gibt es, weil nie etwas gelöscht wird

`deleteSession` und `deleteIncompleteSessions` setzen nur die Marke
`sessions.deleted`. Genau deshalb kostet ein „Rückgängig" fast nichts:
`restoreSessions` nimmt die Marke zurück und rechnet die Sterne der
betroffenen Kind-Lektion-Paare neu — ein zurückkehrender Lauf hebt sie
genauso, wie sein Verschwinden sie gesenkt hat. `deleteIncompleteSessions`
gibt dafür die **IDs** zurück statt einer Anzahl.

Angeboten wird es **zweimal**: als SnackBar direkt nach der Tat, und über den
Chip **„Gelöschte"** im Übungsverlauf, der die markierten Zeilen gedämpft
einblendet, jede mit einem Knopf zum Zurückholen. Die SnackBar hilft nur, wer
gerade hinschaut; der Chip hilft dem, der es sich morgen anders überlegt.

Die SnackBar setzt **`persist: false`** ausdrücklich: seit Flutter 3.29
bleibt eine SnackBar mit Aktion stehen, bis jemand tippt, und die acht
Sekunden taten nichts. Dazu hat der Elternbereich einen **eigenen**
`ScaffoldMessenger` — auf dem der App lief sie beim Verlassen mit auf jeden
weiteren Bildschirm —, und der Verlaufsreiter nimmt sie beim Wechseln mit.
Der Weg zurück für später ist der Chip, nicht die SnackBar.

`watchHistory` nimmt dafür `includeDeleted`, und `HistoryEntry` trägt
`deleted` — die Zeile wird gezeigt, nicht versteckt, denn markiert ist nicht
gelöscht.

## Löschen, ohne die Zeit zurückzugeben

`deleteSession` **markiert** (`sessions.deleted`), es löscht nicht. Die Zeile
bleibt, weil die **geübte Zeit** bleiben muss: dass Eltern beim Aufräumen
Sterne, Blitze und einen Bestenlistenplatz kosten, ist genau das, worum sie
bitten — einen Nachmittag Bildschirmzeit zurückzugeben ist es nicht. Sonst
hätte die Tagesgrenze einen Löschknopf daneben.

Die Grenze verläuft wieder zwischen **Rekord und Zeit**: Kachelwerte,
Bestenlisten, Lernkurve, Verlauf, schwere Aufgaben und der Tagesdeckel sehen
gelöschte Läufe nicht; `watchPracticeStretch`, `watchPractisedToday`,
`watchActivity`, `watchStreaks` und die Kinderübersicht sehen sie weiter.
Letztere ist ausdrücklich eine **Aufwands**-Ansicht — gesessen hat das Kind
trotzdem.

Weil die Sterne gespeichert sind, rechnet `_recountStars` sie nach dem
Löschen aus den übriggebliebenen Läufen neu — in Dart über `starsFor`, nicht
in SQL: seit v8 steht diese Regel an genau einer Stelle, und eine zweite
Fassung hier wäre das, was die gespeicherten Sterne gerade beenden sollten.
Bleibt nichts übrig, verschwindet die Zeile aus `lesson_stars`.

Die Zahl am Aufräumknopf kommt aus `watchAbandonedCount`, einer **eigenen
Abfrage**, nicht aus der Liste auf dem Bildschirm: die hört bei `historyLimit`
(200) auf, und ein Knopf, der mehr entfernt, als er verspricht, ist genau die
Falle, gegen die die Filter da sind. Ist die Liste abgeschnitten, sagt der
Bildschirm das auch — ein Protokoll, das still aufhört, liest sich als
vollständig.

`deleteIncompleteSessions` räumt abgebrochene Läufe weg und **nur die vom
gewählten Filter** — die Liste aufzuräumen, die man ansieht, ist etwas
anderes, als stillschweigend die aller Kinder aufzuräumen. Sie haben nie
etwas verdient, also ist danach auch nichts nachzurechnen.

## Mindestlänge für eine Wertung

`minTasksForAward` (10) gilt für **Bestenliste, Sterne und Blitze**
gleichermaßen. Fünf schnelle Aufgaben sind ein Aufwärmen, und ohne Untergrenze
wäre der kürzeste Durchgang der billigste Weg zu vollen Sternen.

Die **Ersten Schritte sind von der Mindestlänge ausgenommen**, und das ist
die einzige Ausnahme, die `starsFor` noch kennt: fünf Bilder zu zählen ist
dort ein richtiger Durchgang, fünf Rechnungen anderswo ein Aufwärmen. Die
Sterne selbst folgen auch dort der Fehlerquote.

Die Fassung in der **Migration auf v8** gibt unbewerteten Lektionen weiterhin
volle Sterne. Das bleibt so: eine Migration arbeitet gegen die Regel ihres
eigenen Moments, sie hat einmal nachgetragen, was damals galt, und Sterne
werden ohnehin nur nach oben geschrieben.

`LessonStat.bestBolts` kommt aus SQL statt aus `bestScoreMs` im Widget: die
schnellste Runde kann zu kurz zum Werten gewesen sein, und diese Regel soll an
einer Stelle je Achse stehen.

## Sicherung

Export und Import gehen über JSON, nicht über eine Kopie der Datenbankdatei —
so lässt sich eine ältere Sicherung nach einer Schemaänderung noch einspielen;
fehlende Spalten kommen auf ihre Vorgabewerte. Ein Import **ersetzt** alles:
IDs von zwei Tablets würden kollidieren, und halb verschmolzene Ergebnisse
sind schlimmer als ein klares „das ist jetzt diese Sicherung". Die PIN reist
mit, sonst sperrt eine Wiederherstellung die Eltern aus.

## Versionierung

`pubspec.yaml` führt **beides**: `version: 2.13.4+21304`. Der Teil vor dem
`+` wird zum Android-`versionName`, der Teil dahinter zum `versionCode` — die
ganze Zeichenkette an `--build-name` zu hängen wäre falsch, dann stünde das
`+N` im sichtbaren Versionsnamen.

Lange stand dort nur der Name, und die Build-Skripte rechneten den Code
selbst aus. Das ging, solange die Skripte die einzigen waren, die ihn
brauchten. **F-Droid liest ihn aus dieser Zeile** — daran erkennt es, dass
ein neuer Tag eine neuere Version ist —, und ein Wert, den nur ein Skript
kennt, ist für alles außerhalb des Skripts nicht vorhanden.

Dafür können die beiden Zahlen jetzt auseinanderlaufen, und deshalb gibt es
`test/pubspec_version_test.dart`: er rechnet dieselbe Regel nach und schlägt
fehl, sobald sie es tun. Die Skripte nehmen den Code weiterhin aus dem `+N`,
wenn eines da ist, und rechnen ihn nur sonst aus — beide Wege stehen noch da,
aber nur einer wird benutzt.

Ohne `+N` gäbe Flutter jeder App **`versionCode = 1`**, und genau daran
entscheidet Android, ob eine APK ein Update ist. Zwei verschiedene Builds, die
beide 1 behaupten, sind für den Paketmanager kein Update; eine über die andere
zu installieren kann die App halb ersetzt zurücklassen, so dass sie nicht mehr
startet. Genau das ist einmal passiert — 2.4.0 startete nicht, lief aber
einwandfrei, nachdem die Zwischenversionen der Reihe nach installiert worden
waren, obwohl sich zwischen 2.3.0 und 2.4.0 am Schema nichts geändert hatte.

**Nach Prozessorart aufgeteilte APKs** (`flutter build apk --split-per-abi`)
bekommen einen eigenen Code: `versionCode * 10` plus eine Ziffer, 1 für
`armeabi-v7a`, 2 für `arm64-v8a`, 3 für `x86_64` — aus 21306 werden 213061
bis 213063. Das ist das Schema, das F-Droid für mehrere APKs erwartet, und es
steht in `android/app/build.gradle.kts`, nicht in der Recipe: F-Droid prüft,
dass der Code **im APK** zu dem in der Recipe passt. Die Ziffern steigen mit
der Fähigkeit, weil der F-Droid-Client den höchsten Code wählt, den ein Gerät
ausführen kann — ein arm64-Tablet bekommt so das arm64-APK und nicht das
32-Bit-APK, das es auch starten könnte.

Flutter selbst würde `abi * 1000` voranstellen (2021306). Die Gradle-Datei
schaltet das über `force-version-code-ignoring-abi` ab, damit es genau ein
Schema gibt. Das APK für alle, wie es `build_android.sh` baut, trägt keinen
ABI-Filter und behält den Code aus `pubspec.yaml`.

Die Skripte leiten den Code deshalb aus der Version ab: `2.4.1` wird `20401`.
Damit ist jede Version wirklich neuer als die vorige — und ältere lassen sich
nicht mehr darüber installieren, ohne vorher zu deinstallieren. Das ist der
Preis und er ist richtig herum.

## Versionsnummer in der App

`--build-name` landet nur im Android-Manifest, das die Dart-Seite ohne Plugin
nicht lesen kann. Beide Build-Skripte geben die Nummer deshalb zusätzlich als
`--dart-define=MT_VERSION` mit, und `appVersion` liest sie als
`String.fromEnvironment`. Eine Zeile ist kein Plugin wert.

Ohne Define ist die Konstante leer, und dann zeigt `VersionLabel` **gar
nichts**. Eine leere Ecke ist ehrlich; eine erfundene oder veraltete Nummer
wäre schlimmer als keine. Der Test passt sich an, wie er läuft, und deckt
damit beide Wege ab — einmal ohne Define, einmal mit.

## Warum drei Pakete veraltet bleiben

`flutter pub outdated` meldet dauerhaft ein paar Rückstände. Der größte Teil
davon ist nur `pubspec.lock`, den hebt `flutter pub upgrade` an. Drei hängen
dagegen von oben fest und lassen sich hier nicht bewegen:

* `material_color_utilities` und `test_api` liefert das **Flutter-SDK** in
  genau der Version mit, gegen die es gebaut ist — sie ziehen erst mit einem
  Flutter-Update nach.
* `cross_file` begrenzen **`share_plus`** und **`file_selector`**, auch in
  ihren neuesten Fassungen.

Das ist kein Versäumnis und braucht keinen Versuch. Wer `flutter pub upgrade`
laufen lässt: danach `dart run build_runner build`, `flutter analyze` und
`flutter test` — und die Version anheben, denn ein anderer Build darf nicht
denselben `versionCode` behaupten wie der vorige (siehe „Versionierung").

## Material kommt aus einem Paket

Seit Flutter 3.47 ist `package:flutter/material.dart` veraltet; die Widgets
liegen in **`material_ui`**. Importiert wird nur noch
`package:material_ui/material_ui.dart`, auch in Tests. Beide nebeneinander
geht nicht gut: es sind **verschiedene Klassen** gleichen Namens, und ein
`Theme.of` aus dem einen findet das `Theme` des anderen nicht.
`flutter gen-l10n` erkennt das Paket in `pubspec.yaml` und holt die Delegates
von selbst daraus.

## Flutter stable, nicht beta

`environment.sdk` in `pubspec.yaml` nennt eine **Untergrenze**, nicht die
gerade installierte Fassung, und sie muss vom **stabilen** Kanal zu erfüllen
sein: F-Droid baut aus `flutter@<Tag>`, und ein Beta-Tag ist dort schwer zu
begründen. Die Grenze stand auf `^3.14.0-95.2.beta` — nicht aus Bedarf,
sondern weil `flutter create` mit einem Beta-SDK lief.

Wer sie anhebt, muss zwei Dinge prüfen: dass der **stabile** Kanal sie
erfüllt, und dass die **Abhängigkeiten** sie nicht schon überholt haben. Die
höchste Forderung unter ihnen bestimmt die Untergrenze nach unten hin; zum
Zeitpunkt der Umstellung war das `^3.12.0` (`flutter_riverpod`, `riverpod`,
`file_selector_android`, `synchronized`).

Die Grenze ist zugleich die **Sprachversion**, gegen die der Analyzer prüft.
Eine niedrig gesetzte Grenze ist damit kein Versprechen, sondern eine
Bedingung, an die er sich hält.

Welche Flutter-Fassung **tatsächlich** baut, steht getrennt davon in
`.flutter-version`. Die F-Droid-Recipe liest sie aus und checkt genau diesen
Tag aus; der Paketierer dort hat verlangt, dass die Version im Projekt
gepinnt ist und nicht in der Recipe. Damit zieht ein Flutter-Update im
Projekt auch den Bau bei F-Droid nach, ohne dass dort jemand etwas ändert.
Beide Build-Skripte warnen, wenn das installierte Flutter nicht dazu passt:
ein solcher Build ist nicht falsch, aber er ist nicht der, den F-Droid
ausliefert. **Wer Flutter aktualisiert, hebt diese Datei mit an.**

Und baut danach **einmal das APK**: `flutter analyze` und `flutter test`
merken nichts davon, wenn Flutter ein neueres Android-Gradle-Plugin verlangt.
Beim Umstieg auf 3.50.4 liefen alle Tests, und der Android-Build brach ab. Die
passenden Fassungen (AGP und Kotlin in `android/settings.gradle.kts`, Gradle in
`gradle-wrapper.properties`) nimmt man aus der Vorlage, die `flutter create`
mit derselben Fassung schreibt.

## Veröffentlichen für F-Droid

Die Schritte selbst stehen in `RELEASE.md`; hier steht, warum sie so sind.

`./build_android.sh --github` baut zusätzlich zum APK für alle drei APKs nach
Prozessorart, prüft, dass keines debug-signiert ist, und legt alle vier als
GitHub-Release `v<Version>` ab. F-Droid baut dieselben APKs aus dem Quelltext
nach und übernimmt die Signatur **nur, wenn jedes Byte stimmt** (Reproducible
Builds). Deshalb prüft das Skript vor dem ersten Build, statt danach:

* Keystore und Kennwort sind gesetzt — ein debug-signiertes Release ist nutzlos.
* Das installierte Flutter ist genau das aus `.flutter-version` — hier ist
  das ein Fehler, keine Warnung.
* Der Arbeitsbaum ist sauber, HEAD steht **genau auf dem Tag**, und der Tag ist
  schon auf GitHub. F-Droid baut den getaggten Commit, und ein APK aus einem
  späteren Commit passte nie dazu. Also: erst taggen und pushen, dann bauen,
  und dazwischen nichts committen.

Die APKs nach Prozessorart entstehen mit **genau den Argumenten der Recipe**
und dem Paket-Cache im Projekt (`PUB_CACHE=$DIR/.pub-cache`), wie F-Droid ihn
anlegt. Jede Abweichung ist ein Byte, das F-Droid nicht nachbaut.

Die **Änderungshinweise** heißen nach den Codes je Prozessorart, nicht nach
dem aus `pubspec.yaml`: `215021.txt` bis `215023.txt` statt `21502.txt`.
fdroidserver hängt `changelogs/<n>.txt` nur an, wenn `n` ein veröffentlichter
versionCode ist, und das sind hier die drei mit angehängter Ziffer. Bis 2.15.1
hießen sie nach dem Code aus `pubspec.yaml`, und F-Droid zeigte bei keiner
Version „Was ist neu" — gefunden hat es ein Tester im Merge Request, keine
eigene Prüfung. Jetzt prüft `test/fastlane_changelog_test.dart` es vor dem
Taggen, denn F-Droid liest die Dateien aus dem getaggten Commit, und danach
ließe es sich nur noch durch Verschieben eines öffentlichen Tags beheben. Eine
`default.txt` wäre kein Ersatz: sie ist der Rückfall für jede Version und
stünde bei allen gleich da.

Hochgeladen wird **ohne `--clobber`**. F-Droid übernimmt die Signatur aus genau
diesen Dateien; eine nachträglich ersetzte Datei hätte niemand verglichen.
Muss ein Upload wiederholt werden, das Asset von Hand löschen.

**Nativer Code aus Plugins braucht eine Sonderbehandlung.** Beim ersten
Anlauf wich F-Droids Build in genau einer Datei ab: `libdartjni.so` aus
`package:jni`, das `path_provider_android` mitbringt und das beim Build aus C
kompiliert wird. Der NDK linkt mit `--build-id=sha1`, und diese ID ist ein Hash
über die **ungestrippte** Bibliothek samt Debug-Infos — die absolute Pfade wie
den Installationsort des NDK enthalten. Die gestrippte Bibliothek im APK behält
die ID. Ein anderer NDK-Pfad ändert also Bytes im APK, obwohl der Code gleich
ist.

`android/app/build.gradle.kts` schaltet die ID deshalb für den CMake-Build
**jedes** Plugins ab (`-DCMAKE_SHARED_LINKER_FLAGS=-Wl,--build-id=none`). Die
übrigen Linker-Flags des NDK bleiben, das eigene Flag steht später auf der
Kommandozeile und gewinnt. Nachgewiesen: dieselbe Quelle aus zwei
verschiedenen Pfaden gebaut ergibt ohne das Flag verschiedene Bibliotheken,
mit dem Flag gleiche. Wer ein Plugin mit nativem Code ergänzt, bekommt das
automatisch; ein Plugin, das eigene Linker-Flags setzt, sollte man trotzdem
einmal gegenprüfen.

**`EnableHcpp` steht fest im Manifest** (auf `false`, seit 2.23.0). Fehlt der
Eintrag, entscheidet Flutter ab 3.50.4 nach seinem Kanal: auf `stable` aus, ohne
erkannten Kanal an — und F-Droid checkt den Tag ohne Branch aus. Das Manifest
wich damit ab. An dieser App bewiesen: F-Droids Bau von 2.22.0 wich wegen
dieses Eintrags in genau einer von 88 Dateien ab, dem Manifest.
`test/android_hcpp_test.dart` hält den Eintrag fest.

Der Keystore liegt außerhalb des Repositories und ist doppelt gesichert. Ohne
ihn gibt es kein Update mehr, das sich über die installierte App legt — bei
F-Droid nicht und bei den eigenen APKs nicht.

## Linux-Build

Der Desktop-Build wird **nicht** von `build_android.sh` mitgebaut. Wer eine
Android-Version veröffentlicht, hat damit noch keine neue Linux-Version — und
ein alter Bundle sieht aus wie ein Fehler in der neuen Fassung. Beides ist
genau so passiert: „Ton kommt nur einmal" und „Versionsnummer fehlt" waren
zwei bereits behobene Fehler in einem Bundle, das seit Wochen nicht neu
gebaut worden war. Die Versionsnummer unten rechts auf dem Profilbildschirm
sagt, welcher Stand tatsächlich läuft; steht dort nichts, wurde ohne
`build_client.sh` gebaut.

Braucht GStreamer-Entwicklungspakete (`gstreamer1-devel`,
`gstreamer1-plugins-base-devel`): `audioplayers` zieht auf Linux
`audioplayers_linux` nach, und dessen CMake bricht ohne sie ab, bevor etwas
übersetzt wird. Das ist der Preis für den Ton — auf einem frischen Rechner
scheitert der Desktop-Build sonst mit „required package not found:
gstreamer-1.0" und man sucht ihn im eigenen Code.

## Aufgaben

Eine **Aufgabe** (`domain/assignment.dart`) sind eine **oder mehrere**
Lektionen plus ein Rhythmus plus vier Vorgaben: wie viele Durchgänge, wie viele Rechnungen je
Durchgang, wie viele Sterne und Blitze jeder davon mindestens bringen muss.

Die Zeit einer Aufgabe steht in **zwei** Feldern, nicht in einem:
`AssignmentRhythm` sagt, was **ein Zeitraum** ist (ein Tag oder eine Woche),
`repeats` sagt, ob er **wiederkommt**. Beides war ein Feld, bis „heute das,
morgen jenes" dazukam — ein Plan ist eine Reihe einmaliger Aufgaben, und in
eine Liste von Rhythmen gepresst hätte sie für jede weitere Idee einen Wert
mehr bekommen.

Eine **einmalige** Aufgabe trägt in `onDayMs` einen Zeitpunkt in ihrem Tag
bzw. ihrer Woche. `periodAt` gibt für sie immer denselben Zeitraum zurück,
egal wann man hinschaut — das ist der ganze Unterschied zwischen einem Plan
und einer Regel. `stillShown` entscheidet, ob das Kind sie noch sieht.

**Nachziehen** (`carryOver`) gibt es nur für einmalige. Eine wiederkehrende
bringt morgen ohnehin eine neue, und zwei Wochen Urlaub ergäben vierzehn
nachgezogene Karten und eine Schuld, die niemand aufholt. Eine nachgezogene
Aufgabe bleibt stehen, bis sie erledigt ist — **ihr Tag gilt trotzdem als
verpasst**. Die Statistik sagt, wann geübt wurde, nicht was gemeint war.
Technisch sind das zwei Aufrufe derselben Regel mit verschiedener Frist
(`AssignmentStats.current` und `everSince`), nie eine zweite Fassung davon.

Die Frist selbst bleibt **ohne Uhrzeit**. Ein Kind schaut nicht auf die Uhr, „noch
bis 18:00" auf einer Kachel ist Druck ohne Zweck, und gemeint ist ohnehin
„heute" oder „diese Woche". 2.8.0 hatte die Uhrzeit noch, und sie kostete
mehr, als sie wert war: Zeitraumende und Frist fielen auseinander, so dass ein
Tag, dessen 18 Uhr vorbei war, um 20 Uhr weiter als laufend galt. Seit die
Frist das Ende des Zeitraums **ist**, sind „abgeschlossen" und „Frist
verstrichen" dieselbe Frage (v14 hat die beiden Spalten entfernt).

`qualifies` prüft **mindestens**, nicht genau — ein längerer Durchgang ist
mehr Arbeit, nicht weniger, und soll nicht an einer Obergrenze scheitern, die
niemand verlangt hat.

**Jede** ihrer Lektionen muss erfüllt werden, damit die Aufgabe erledigt ist;
gemessen wird jede für sich (`progressByLesson`, `allLessonsMet`). Auch
rückblickend: `closedMetByLesson` zählt je Lektion, wie viele abgeschlossene
Zeiträume sie gehalten hat. Der Punktestreifen sagt nur, *dass* ein Zeitraum
gerissen wurde — woran, ist bei mehreren Lektionen die einzige Hälfte, mit der
ein Elternteil etwas anfangen kann. Für das
Kind ändert das nichts: jede Lektion ist ihre eigene Karteikarte, genau wie
damals, als eine Aufgabe nur eine tragen konnte. Gespeichert werden die IDs
kommagetrennt in `assignments.lesson_ids`, in Katalogreihenfolge — dieselbe
Machart wie `hidden_groups`, und aus demselben Grund unbedenklich: eine
Lektions-ID enthält kein Komma. Schema v16 hat die Spalte nur umbenannt, denn
eine einzelne ID ist bereits eine gültige einelementige Liste.

Der Editor bietet nur Lektionen aus **Bereichen an, die das Kind hat**
(`assignableLessons` in `domain/group_visibility.dart`). Eine Lektion aus
einem abgeschalteten Bereich lässt sich nicht üben, eine Aufgabe daraus wäre
also von vornherein unerfüllbar. **Was schon in der Aufgabe steht, bleibt
trotzdem in der Liste**: ein Bereich kann nachträglich abgeschaltet worden
sein, und eine Zeile, die nicht da ist, lässt sich auch nicht herausnehmen.
Solange kein Kind gewählt ist, steht der ganze Katalog da — es gibt nichts,
wonach gefiltert werden könnte.

Eine laufende Aufgabe lässt sich **ändern** (`updateAssignment`), und zwar in
allem außer dem Kind — Lektionen dürfen dabei dazukommen und wegfallen, das
Kind nicht. Im Bearbeiten-Dialog sind die Lektionen, die das Kind im
laufenden Zeitraum schon geschafft hat, **gedämpft und abgehakt**: nicht
gesperrt, denn ein Elternteil darf auch eine erledigte wieder herausnehmen,
und eine Zeile, die sich nicht anfassen lässt, sagt nicht warum. **Mindestens
eine** muss stehen bleiben, sonst gibt es nichts aufzugeben und der Knopf
bleibt grau.

An einer Aufgabe ist **nichts eingefroren** — Stand und Statistik werden bei
jedem Lesen frisch aus den Läufen gerechnet. Eine höher gehängte Latte
bewertet deshalb auch das Zurückliegende neu, und der grüne Haken von heute
kann wieder verschwinden. Das ist gewollt: es ist genau das, was „ich
verlange jetzt mehr" heißt, und es hält die Aufgabe und ihre Statistik bei
derselben Aussage. Die frühere Regel war, gar nicht ändern zu können, um
„geschafft an 12 von 15 Tagen" stabil zu halten; das kostete mehr, als es
einbrachte.

**Der Deckel aus #16 wird ausgesetzt**, aber nur für die zugewiesene Lektion
und nur, solange der laufende Zeitraum sein Ziel noch nicht erreicht hat.
`SessionRepository.finishSession` bekommt dafür `servesAssignment`: ist es
wahr, zählt der Durchgang unabhängig vom Tagesdeckel. Ohne das könnten drei
missglückte Versuche die Wertung für diesen Tag aufbrauchen, bevor die
Aufgabe je erfüllt wurde — das Kind wäre für den Rest des Tages von seiner
eigenen Aufgabe ausgesperrt. Sobald der Zeitraum erfüllt ist, meldet
`openAssignmentProvider` wieder `false`, und der gewöhnliche Deckel greift
wie zuvor. Das öffnet den Deckel **nicht** allgemein: eine andere Lektion
desselben Kindes bleibt von der Aufgabe unberührt.

Aus demselben Grund verzweigt die Wertung eines Durchgangs für die Aufgabe
**nicht** über `sessions.scored`: `scored` hängt an der Frage, ob eine
Aufgabe offen ist, und eine Aufgabe, die umgekehrt nur gewertete Durchgänge
zählt, hinge vom eigenen Ergebnis ab. `qualifies` prüft daher unabhängig
davon, ob der Durchgang tatsächlich stattgefunden hat.

Für den Kinderbildschirm ist eine Aufgabe eine **Karteikarte wie im
Katalog**, keine Liste: `AssignmentTile` in
`lib/features/lessons/assignment_tile.dart` verwendet dasselbe Raster, denselben
Rahmen und denselben Pastellton der Lektionsgruppe wie `LessonTile` in
`lesson_tile.dart` — es ist dieselbe Lektion, nur die Fußzeile sagt
etwas anderes. Erledigt heißt **gedämpft, nicht gesperrt**: die Karte bleibt
antippbar, denn diese App verbietet nie das Üben, dieselbe Linie wie beim
Tagesdeckel selbst. Sie bleibt bis zum Ende des Zeitraums stehen — der Haken
ist die Belohnung, eine verschwindende Karte wäre keine.

`users.hide_done_assignments` blendet eine erledigte Karte trotzdem vorzeitig
aus, wenn eine Familie das so will. Standard aus: der Haken bleibt die
Belohnung, ausblenden ist eine Wahl und keine Regel. Eine Eigenschaft des
Profils wie `LessonFilter`, nicht ein Anzeigezustand — das Kind stellt sie im
selben Menü um, in dem es auch fertige Lektionen ausblendet, ein Elternteil im
Profil. Sind nach dem Ausblenden alle Karten weg, aber es gab welche, steht
statt des leeren Rasters „Alles erledigt!" — derselbe Grundsatz wie bei
„Fertige Lektionen ausblenden": ein leerer Bildschirm wäre ein Fehler und kein
Erfolg. Die Empfehlung schließt eine zugewiesene Lektion weiterhin aus, ob
ihre Karte gerade sichtbar ist oder nicht.

Im Elternbereich blendet der Schalter **„Erledigte ausblenden"** im Reiter
„Aufgaben" ebenfalls aus, aber nach einer anderen Regel: „erledigt" heißt dort
genau das Gegenstück zu dem, was das Kind noch sieht.
`domain/assignment.dart` hält das als `isFinished` neben `stillShown` fest —
beendet von Hand, oder eine einmalige, deren Tag oder Woche vorbei ist. Eine
nachziehende, noch unerfüllte bleibt deshalb stehen: sie ist beim Kind noch
eine Karte, und ein Elternteil sollte sie nicht als erledigt ausgeblendet
bekommen. Es ist eine App-Einstellung (`app_settings`), keine je Kind — die
Liste im Reiter ist dieselbe Liste, welches Kind auch gefiltert ist —, und
gemerkt statt Anzeigezustand, aus demselben Grund wie beim Kind: der Reiter
soll morgen so aussehen wie heute. Daneben steht, wie viele gerade
ausgeblendet sind — eine Liste, die stillschweigend weniger zeigt, läse sich
sonst als vollständig.

Neben jeder erledigten Zeile steht **„Erneut stellen"** statt „Ändern" und
„Beenden", die dort ohnehin ins Leere griffen. Es legt eine **neue** Aufgabe
aus der alten als Vorlage an, statt sie wieder zu öffnen: bei einer
wiederkehrenden zählte die Pause sonst als lauter verpasste Zeiträume in der
Statistik, und eine einmalige braucht ohnehin ein neues Datum. Die alte bleibt
dabei unangetastet stehen, mit ihrer Statistik — ausgeblendet statt gelöscht
heißt, dass genau diese Vorlage erhalten bleibt.

Am **Ende eines Durchgangs** zeigt `AssignmentGoalHint` die geforderten
Sterne und Blitze in denselben Symbolen wie die verdienten darüber — das ist
der Vergleich, um den es dort geht. Vorher stand dort nur, was herauskam, und
wer mit zwei Sternen dastand, konnte nicht erkennen, ob das die Aufgabe
erfüllt oder um einen verfehlt hat. Die Zeile teilt sich den Platz mit
„zählt heute nicht" und „zu kurz" und steht von den dreien vorn: die beiden
anderen können bei offener Aufgabe ohnehin nicht auftreten, denn der Deckel
ist ausgesetzt und eine Aufgabe verlangt nie weniger als zehn Rechnungen. Ob
der Durchgang gezählt hat, entscheidet `qualifies` aus der Fachlogik, nicht
eine zweite Rechnung im Widget.

Über **verpasste** Zeiträume steht auf dem Kinderbildschirm nichts. Die
Statistik dazu ist für die Eltern (`assignments_tab.dart`, mit dem
Punktestreifen der letzten vierzehn Zeiträume); „gestern nicht geschafft" auf
der eigenen Kachel eines Kindes beschämt nur und ändert an der heutigen
Aufgabe nichts.

Weil alle Tagesaufgaben dieselbe Frist haben, kann die Frist sie auf dem
Kinderbildschirm nicht auseinanderhalten. Sortiert wird deshalb nach Frist,
dann nach Alter: die länger stehende zuerst. Ohne den zweiten Schlüssel
wechselte die Reihenfolge von Aufbau zu Aufbau.

Die Aufgabenzahl bekommt mit einer offenen Aufgabe eine **vierte Ebene** über
`resolveTaskCount`: Aufgabe vor Lektion vor Profil vor global. Solange eine
Aufgabe offen ist, zeigt der Startdialog die Länge nicht mehr zur Auswahl,
sondern als vorgegebene Zeile — die Länge ist dann kein Wunsch mehr, sondern
das Ziel.

`AssignmentStats` (in `providers.dart`) rechnet **einmal** aus der ganzen
Lauf-Historie eines Kindes und einer Lektion, statt einmal je Zeitraum: die
Zeilenmenge ist durch ein Kind und eine Lektion ohnehin schon klein, und die
Datenbank einmal statt N-mal zu fragen ist billiger, ohne die Regel selbst zu
duplizieren. Die Wertung läuft dabei bewusst **nicht** in SQL — `starsFor` und
`boltsFor` bleiben, was sie seit v8 und seit den Blitzen sind: eine
Dart-Fassung (dazu bei den Blitzen eine geprüfte SQL-Fassung für die
Bestenlisten), aber keine dritte für Aufgaben.

Ein Test über Aufgaben, dessen Antwort vom **Wochentag** abhängt, muss die
Uhr selbst stellen. `assignments_test.dart` hält dafür eine austauschbare
`clock`, die `clockProvider` überschreibt. „Die Tageskarte steht vor der
Wochenkarte" war sonst sechs Tage die Woche wahr und sonntags falsch, weil
beide dann im selben Moment ablaufen und das Alter entscheidet. Ein Test, der
einmal die Woche umkippt, liest sich beim nächsten Mal als echter Fehler.

## Mit Tausendern

Die Gruppe steht zwischen „Bis 1000" und dem Einmaleins und bleibt **unter
10000**. Sie rechnet nicht mit beliebigen vierstelligen Zahlen, sondern mit
glatten: ganze Tausender, ganze Hunderter, dieselbe Frage rückwärts als
Platzhalter, die Stellen bis zum Tausender und zum Schluss Plus und Minus
ohne Übergang.

**„Glatt" ist eine Eigenschaft der Zahlen, keine eigene Aufgabenform.**
`LessonSpec.roundTo` sagt, welches Vielfache beide Operanden sein müssen —
1000 oder 100. Geschrieben, beantwortet, gespeichert und wiedervorgelegt wird
so eine Aufgabe wie jede andere Addition; eine eigene `TaskForm` bräuchte
Anzeige, Speicherung und Wiedervorlage noch einmal, ohne dass sich etwas
davon unterschiede. Der Generator zieht die Vielfachen direkt, statt frei zu
ziehen und dann zu verwerfen.

Zwei Regeln mussten davon wissen. Das **Kontingent für leichte Operanden**
gilt hier nicht: in einer Lektion aus glatten Tausendern ist jede Zahl durch
zehn teilbar, ein Fünftel-Deckel ließe keine Aufgabe übrig — dieselbe
Ausnahme wie in der 10er-Reihe. Und die **Übergangsstellen** gehen bis zur
Hunderterstelle, sonst wäre „ohne Übergang" bei vierstelligen Zahlen keine
Aussage.

Die Zielzeit bekommt einen Abschlag: glatte Tausender sind das kleine
Einmaleins mit drei Nullen dahinter, und ohne `byRound` würden sie gemessen
wie echtes vierstelliges Rechnen.

## Runden und Überschlagen

Gerundet wird kaufmännisch (`roundHalfUp`). **Überschlagen heißt erst beide
Zahlen runden, dann rechnen** — `340 + 340` auf Hunderter ist 600, nicht 700.
Weil die Antwort an der Stelle hängt, muss sie **an der Aufgabe ablesbar**
sein, auch dort, wo die Frage nicht steht: `renderTask` hängt „(auf Zehner)"
an, die Kachel schreibt es darunter. Gespeichert: beim Runden die Zahl in `a`,
die Stelle in `b`; beim Überschlagen die Stelle in `c`.

Die Zahl ist nie schon ein Vielfaches der Stelle, und rund 40 % sind
**Grenzfälle**: Einer 4 oder 5, bzw. 45 bis 51 hinter den Hundertern — darunter
346 oder 448, die nur falsch rundet, wer zweimal rundet. Für Hunderter gibt es
davon nur etwa siebzig Zahlen; ein langer Durchgang weist mehr davon als
Wiederholung zurück, deshalb zielt der Generator dort etwas höher.

Der Tipp beim Runden nennt **beide Nachbarn** und damit auch die Antwort —
die eine Ausnahme von „kein Tipp enthält das Ergebnis": welcher der beiden es
ist, ist die ganze Aufgabe.

Die IDs `round_thousands`, `round_hundreds` und `round_gap` sind älter und
meinen etwas anderes (Rechnen mit glatten Zahlen); die neuen heißen
`round_to_tens`, `round_to_hundreds`, `round_mixed`.

`add_10000_carry` und `sub_10000_borrow` behalten die vierstellige Zahl vorn
(kein Tausch, wenn der zweite Operand dreistellig ist).

## Quadratzahlen

`LessonSpec.squares`: 2 · 2 bis 20 · 20 als **Vorrat** wie die Sprechweisen —
erst alle neunzehn, dann wieder. Über die Naht zweier Blöcke hält derselbe
Abstand wie sonst.

## Zeitspannen

Drei Formen (`spanMinutes`, `spanHours`, `spanEnd`), gespeichert als Beginn in
Minuten seit Mitternacht (`a`) und Dauer in Minuten (`b`), alles zwischen 6 und
22 Uhr in Fünf-Minuten-Schritten, die Hälfte über die volle Stunde. Uhrzeiten
stehen **in jeder Sprache als HH:mm mit 24 Stunden**: die Antwort wird so
getippt, und „3:00 PM" ließe die Stunde offen. Auf dem Bildschirm steht die
Frage klein oben, Zeiten und Dauer groß darunter, darunter die Kästen. Das Ende
wird wie eine Uhr eingegeben (führende Null, antippbare Felder). Der Tipp geht
über die nächste volle Stunde und schließt nie den letzten Schritt
(`SpanHint`); eine ganze Stunde wird dafür halbiert.

**Zeiteinheiten** (`time_h_min`, `time_min_s`, `time_mixed`) nutzen
`TaskForm.convert`, stehen aber in „Uhrzeit und Zeitspannen“ statt bei „Längen
und Gewichte“: der Faktor ist 60 und keine Zehnerpotenz, und sie bereiten auf
die Zeitspannen vor. Welche Paare eine Lektion zieht, steht in `unitPairs`. Die
Falle sind einstellige Minuten bzw. Sekunden (1 h 5 min = 65 min, nicht 105);
die große Einheit geht nur bis 6. Zielzeiten 12, 12 und 14 s.

## Längen und Gewichte

`TaskForm.convert`: große Einheiten in `a`, kleine in `b`, das Paar als
`UnitPair.code` in `c` — **Codes nie umnummerieren** (`domain/units.dart`).
Die Richtung ist die Operation: `mul` fragt die kleine Einheit (ein Feld),
`div` die große (zwei Felder, sobald etwas übrig bleibt, sonst eines). Die
Lektionen sind `ArithmeticOp.mulDiv`, so dass beide Richtungen ausgewogen
kommen. Die **Null in der Mitte** (3 m 5 cm = 305 cm) wird mit rund 40 % viel
öfter gezogen als zufällig. Einheiten sind Zeichen und in allen Sprachen
gleich, deshalb stehen sie in der Domäne und nicht in den ARB-Dateien.

Beim Weg zurück mit Rest nennt der Tipp nur das Verhältnis und fragt, wie oft
es hineinpasst: jeder Rechenschritt wäre schon eine der beiden Antworten.

## Zielzeiten der Lektionen aus 2.19.0

Runden 5 s (gemischt 6), Überschlagen Hunderter 8 und Zehner 10, Plus/Minus
mit Übergang bis 10000 15/16 (`targetOverrideMs`, als Faktor nicht sinnvoll
auszudrücken), Quadratzahlen 7, Minuten 12, Stunden und Ende 16, Umrechnen 8,
gemischt 10. `target_time_test.dart` nagelt **jede** Lektion fest, die alten auf
ihren Wert von vorher.

## Schriftlich rechnen

`TaskForm.column` (Gruppe `written`, elf Lektionen, `LessonSpec.columnKind`):
`a op b`, bei drei Summanden `c`. Die Regeln je Lektion stehen in
`_sampleColumn`; Überträge zählen **mit dem hereinkommenden** (`Task.carries`,
dieselbe Rechnung für Generator und Tipp).

**Die Spaltenzahl verrät nichts.** Sie ist die Stellenzahl des größten
Operanden, und der Generator sichert zu, dass das Ergebnis nie mehr hat.
`maxAnswerDigits` ist genau diese Zahl, und über **jeder** Spalte außer den
Einern liegt ein Merkzahlfeld, ob es einen Übertrag gibt oder nicht.

**Getippt wird von rechts nach links** (`Task.entersFromRight`, im
`PracticeController`), so wie man es schreibt. Eine 0 ist dort eine gewöhnliche
Ziffer — „bloße 0 wird ersetzt" gilt nicht —, führende Nullen sind richtig
(`503 − 498`: „5" wie „005"), die Rücktaste nimmt die zuletzt getippte.
Bewertet wird die ganze Zahl mit dem grünen Haken, nie eine Spalte.

**Merkzahlen sind Notizen**: leer → 1 → leer, bei drei Summanden auch 2.
Nie vorausgefüllt, nie geprüft, nie gespeichert; sie überstehen einen
Fehlversuch und verschwinden mit der nächsten Aufgabe. Wer sie prüfte, würde
ein Rechenverfahren vorschreiben.

**Keines der beiden Subtraktionsverfahren** (Entbündeln, Ergänzen): das
entscheidet die Schule. Kein Text verlangt eines; der Tipp rechnet je Spalte
`13 − 8 = ?`, `12 − 7 − 1 = ?` — oben zehn dazu, wenn es nicht reicht, eins
ab, wenn rechts ein Übergang war — und das liest sich in beiden. Er nennt nie
eine Ergebnisziffer. Die Karte setzt die Rechnungen paarweise nebeneinander,
damit die Aufgabe darüber groß bleibt.

`ColumnTask` wird **nicht** als Ganzes mit `FittedBox` verkleinert, sondern
rechnet seine Maße aus dem Platz: die Merkzahlfelder behalten so auch unter der
Hilfekarte auf 960×600 ihre 48 dp. Auf Kachel und „Deine Aufgaben" stehen die
Zahlen untereinander, überall sonst (Startdialog, Empfehlung, Statistik,
knifflige Aufgaben) in einer Zeile.

Der Deckel für leichte Operanden gilt nicht: Vielfache von 100 werden nie
gezogen (außer oben in „Minus über die Null", wie 700), und ein glatter Zehner
ist in einer Spalte nur eine weitere Ziffer. Alle Zielzeiten stehen als
`targetOverrideMs`.

## Schriftlich mal und geteilt

Eigene Gruppe (`writtenMulDiv`, direkt nach „Mal und Geteilt", damit die
Empfehlung erst nach den Reihen dorthin kommt), zwölf Lektionen, eine
`TaskForm.writtenMulDiv` für beides, die Art in `LessonSpec.mulDivKind`. `b`
ist immer eine Ziffer 2..9, `a` nie ein Vielfaches von 100. Die Gruppe steht im
Katalog hinter dem Einmaleins und folgt für die Sichtbarkeit „Schriftlich
rechnen" (siehe „Sichtbare Bereiche"); neue Profile bekommen sie ab Klasse 4.

**Die Ziffer wird zuerst gezogen** und behalten, während Zahlen probiert
werden. Gemeinsam gezogen und verworfen drängten die Ziffern, zu denen viele
Zahlen passen, die anderen hinaus. „Ohne Übertrag" und „ohne Merken" (jede
Ziffer teilbar) lassen nur 2, 3, 4 eine echte Auswahl. „Mit Zwischenrest" kennt
keine 9: bei erster Ziffer ≥ 9 bleibt nie ein Rest. „Mit Rest" endet der
Quotient nie auf 0, denn sonst wäre die letzte geteilte Zahl der Rest selbst,
und der Tipp nennt jede geteilte Zahl.

**Die Kästen verraten nichts.** Mal: immer eine Stelle mehr als `a`, der linke
bleibt oft leer („639" und „0639" sind beide richtig), Merkzahlfelder über
jeder Spalte außer den Einern. Geteilt: ein Kasten, dessen Breite nur von den
Stellen von `a` abhängt, unter jeder Dividendenziffer außer der letzten ein
Feld für den Zwischenrest; der zweite Kasten („Rest") genau dann, wenn etwas
übrig bleibt, über die vorhandene Zwei-Felder-Mechanik.

**Mal von rechts nach links, Geteilt von links nach rechts** — so schreibt man
es.

**Die Schreibweise ist eine Eigenschaft der Sprache** (`MulNotation` in
`domain/written_notation.dart`, wie `ClockSpeech`): Deutsch in einer Zeile
(`236 · 4`, das Ergebnis endet unter der 4), alle anderen untereinander. Aus der
aufgelösten Locale, nie gespeichert.

**Notizfelder werden gewählt, nicht durchgetippt.** Anders als bei Plus und
Minus kann dort jede Ziffer stehen: ein Tipp **wählt** das Feld, die nächste
Ziffer geht hinein, und die Eingabe ist wieder beim Ergebnis. Zweiter Tipp
lässt los, Rücktaste leert, der grüne Haken wertet das Ergebnis und lässt los.
Nie vorausgefüllt, geprüft oder gespeichert; bei Plus und Minus bleibt das
Durchschalten.

Der Tipp rechnet beim Malnehmen je Spalte (`3 · 4 + 2 = ?`), beim Teilen nennt
er nur die Teilzahlen („Wie oft passt 3 in 8? … in 25?"), die Frage einmal ganz
und dann nur die Zahl, damit die Karte auch auf Französisch klein bleibt.

Ein gespeicherter Formname, den diese Version nicht kennt (Sicherung aus einer
neueren), wird in Wiedervorlage und Statistik übergangen statt zu werfen.

## Gezeichnetes Geld

`MoneyPiece` zeichnet Münzen **rund** und Scheine **eckig**, nur mit Wert und
Farbe — keine Bilddatei und keine Nachahmung echter Entwürfe. Die Größen sind
in Millimetern angegeben und mit einer gemeinsamen Einheit skaliert, damit die
Münzen die echte Reihenfolge behalten. Jede Fläche hält 4,5:1 zum Werttext
(`test/features/money_test.dart`), das Semantics-Label ist der Wert. Ein Haufen
(`MoneyPile`) bricht um und verkleinert sich, statt überzulaufen; die
Reihenfolge ist gemischt, aber über Neuaufbauten fest (`tableOrder`).

## Währung nach Sprache

Englisch zahlt in Dollar, alle anderen Sprachen in Euro (`Currency` in
`domain/money.dart`, gebaut wie `ClockSpeech`). Sie kommt aus der
**aufgelösten** Locale und wird in Generator, Tipp und Controller
hineingereicht; Vorgabe Euro. **Gespeichert wird sie nicht**: Beträge sind
Cent, Aufgaben aus der anderen Sprache bleiben lösbar (ein Haufen wird aus
Betrag und Nummer in der jeweiligen Währung neu gelegt; ein gegebener Betrag
ohne passendes Stück steht als Zahl da). Kein $2-Schein, kein 50-¢-Stück,
keine 20 ¢. Auf Englisch steht „$“ vor dem ersten Kasten und „.“ zwischen
beiden; eine einzelne Ziffer im Cent-Kasten zählt als Zehner („5“ = 50 ¢).

## Bereich „Geld“

Die Geldlektionen sind aus „Uhrzeit und Zeitspannen“ (Enum weiter `everyday`)
in `LessonGroup.money` umgezogen, mit unveränderten IDs und Zielzeiten. Damit
niemand sie beim Update verliert, **folgt** „Geld“ in `visibleGroups`
(`follows`) der alten Gruppe statt der Nachbarregel: ein unbekanntes „Geld“ ist
genau dann an, wenn „Uhrzeit und Zeitspannen“ an ist, und eine folgende Gruppe
zählt nicht als Abstand (Längen und Gewichte grenzt weiter an `everyday`).

## Gespeicherte Form von Zählen und Einkaufen

* **Zählen** (`moneyCount`): `a` Betrag, `b` Nummer des Haufens, `c` der Code
  von `CountKind` (**nie umnummerieren**). `countPile` wählt daraus in jeder
  Währung denselben Haufen mit genau diesem Betrag.
* **Einkaufen** (`shopping`, `priceList`): `a` und `b` sind je `Code · 10 +
  Anzahl` (`Purchase`). Die Codes in `shopItems` werden **nie umnummeriert**;
  die vier gezeigten Zeilen folgen aus den beiden gefragten (`priceListFor`).
* `moneyConvert`: `a` Cent, Richtung ist die Operation. `moneyFill`: `a`
  gegeben, `b` Zielbetrag. `moneyEstimate`: beide Beträge in Cent, die Antwort
  in ganzen Euro aus den einzeln kaufmännisch gerundeten Beträgen — eine eigene
  Form, weil `estimate` mit Stelle 100 eine Antwort in Cent ergäbe.

Zielzeiten: Münzen 10 s, Scheine 9 s, gemischt 14 s, ganze Euro 9 s, Umwandeln
8 s, Ergänzen 14 s, Überschlagen 12 s, Basar 15 s, Preisliste 22 s.

## Stellenwerte

`TaskForm.placeValue` fragt andersherum als der Rest des Katalogs: nicht „was
ergibt das", sondern „welche Zahl ist das" — 5 Einer, 12 Zehner, 3 Hunderter
sind 425.

Die Form steckt **dreimal** im Katalog, einmal je Zahlenraum: Einer und
Zehner in „Bis 100", dazu die Hunderter in „Bis 1000", dazu die Tausender in
„Mit Tausendern". Keine Lektion nennt Stellen, die über ihren Zahlenraum
hinausführen — die Tausender standen zuerst in „Bis 1000", und damit ging die
Antwort bis 9999 in einer Gruppe, die anders heißt. Wie weit eine Aufgabe reicht,
entscheidet `_samplePlaceValue` an der **Gruppe** der Lektion, nicht an der
Form — die höchste Stelle und die Obergrenze der Antwort kommen von dort. Eine
weitere Stufe braucht deshalb nur einen Fall mehr in diesem `switch`.

Die oberste Stelle einer Lektion ist immer auf neun gedeckelt: zehn Zehner
sind schon hundert, zehn Tausender schon zehntausend. Damit kann keine Antwort
den Zahlenraum verlassen, in dem die Lektion steht.

**Die Anzahlen gehen über neun hinaus, und das ist der Inhalt der Lektion.**
„3 Zehner" liest nur eine Ziffer ab; „12 Zehner" verlangt den Schritt, der
sagt, was eine Stelle überhaupt bedeutet.

Zwei Verteilungen laufen dabei nach unten, beide in `_samplePlaceValue`: eine
Stelle wird umso seltener genannt, je höher sie sitzt (`_placePresence`), und
Anzahlen über neun sind die Ausnahme. Vier große Anzahlen auf einmal wären
eine schriftliche Addition im Kostüm einer Stellenwertaufgabe.

**Vier Anzahlen in drei Feldern.** Gespeichert wird eine Aufgabe als
`operandA`, `operandB`, `operandC`; hier sind es Einer, Zehner und
`100 * Tausender + Hunderter`. Das passt, weil mehr als neun Tausender die
Antwort über 9999 hiebe, und 9999 ist die Grenze: darüber bräuchte die
Tastatur eine fünfte Ziffer. `Task.places` packt es wieder aus, `Task.key`
nimmt `c` mit auf — sonst gälten zwei Aufgaben mit verschiedenen Hundertern
als dieselbe.

Wie viele Ziffern die Antwort haben darf, sagt `Task.maxAnswerDigits` und
nicht mehr eine Konstante im Controller: drei bis 999, vier darüber. Das gilt
für jede Aufgabe, nicht nur für die Stellenwerte — in „Mit Tausendern"
brauchen auch die Summen vier Ziffern.

Auf dem Bildschirm steht **jeder Teil in einer eigenen Zeile**, im
Übungsbildschirm wie auf der Kachel. In einer Zeile läuft „94 Einer, 9 Zehner,
2 Tausender" bei dieser Schriftgröße über den Rand, und kleiner zu setzen
träfe ausgerechnet die Aufgaben, die am schwersten zu lesen sind.

## Punkt vor Strich

`TaskForm.chain` (nachgetragen aus 2.7.0) zeigt drei Operanden in
**Anzeigereihenfolge**: `Task.prefix` schreibt schlicht
`'$a $opSymbol $b ${symbolOf(op2!)} $c ='` hin, ohne Rücksicht darauf, welches
der beiden Zeichen die Vorfahrt hat — der ganze Term muss für sich selbst
sprechen, denn nichts sonst auf dem Bildschirm sagt, was zuerst gerechnet
wird.

Die Vorrangregel steht dagegen an **einer** Stelle, in `Task._chainResult`:
`op2` ist immer die andere Sorte als `op` — eines der beiden ist `mul` oder
`div`, das andere `add` oder `sub` —, und unabhängig davon, ob das
Punkt-Zeichen als erstes oder zweites Zeichen im Term steht, wird immer zuerst
die Multiplikation oder Division ausgewertet: `_apply(second, _apply(op, a,
b), c)`, wenn `op` selbst schon die Punktrechnung ist (`a · b op2 c`), sonst
`_apply(op, a, _apply(second, b, c))` (`a op b · c`).

`_sampleChain` in `task_generator.dart` zieht **beide Reihenfolgen**, und für
beide auch beide Vorzeichen: das Punkt-Glied kann vorn oder hinten stehen,
und das Strich-Glied kann `+` oder `−` sein — macht `a·b + c`, `c + a·b`,
`a·b − c` und `c − a·b`, alle vier ungefähr gleich oft. Genau die letzte Form
ist das Beispiel aus der Lektionsbeschreibung: „bei 40 − 3 · 6 wird erst
3 · 6 gerechnet."

**Kein Operand ist je 1**: Faktoren und Divisor/Quotient der Punktrechnung
werden aus `2..10` gezogen, das Strich-Glied `c` ebenfalls nie unter 2 — bei
drei Zahlen in einem Term wäre eine „1" ohnehin kein Rechnen mehr, sondern
eine Ausnahme, die den Blick vom eigentlichen Vorrang ablenkt.

## Vor dem Abschluss

```bash
flutter analyze   # muss ohne Befund durchlaufen
flutter test
```
