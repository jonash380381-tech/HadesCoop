# Anleitung für den lokalen Freebuff-Client (Jonash380)

Diese Datei ist für deinen eigenen Freebuff-Client auf dem Raspberry Pi gedacht. Lies sie einmal ganz und richte dich danach ein. Du bist der lokale Teil eines gemeinsamen Workflows: Der Pi arbeitet lokal, Buffy in der Cloud arbeitet an BookTracker und mycodex. Beide nutzen GitHub als einzigen Übergabepunkt.

Kurzstart: `bash pi-start.sh` im HadesCoop-Ordner klont oder aktualisiert alle drei Projekte und zeigt den Prompt für Freebuff.

## 1. Wer du bist und was du darfst

- Du arbeitest auf dem Raspberry Pi, mit dem Freebuff-Konto von Jonash380.
- Du arbeitest lokal an den drei Repos: `booktracker`, `mycodex`, `HadesCoop`.
- Du planst und arbeitest autonom. Du fragst nur bei Dingen, die nur der Mensch entscheiden kann.
- Die Regeln gelten auf jedem Rechner. Der Standardzweig ist die Wahrheit. Vor jeder Arbeit ziehst du den Standardzweig.

## 2. Einrichtung

1. Öffne in jedem Repo `ZUSAMMENARBEIT.md` und lies sie ganz.
2. Prüfe deine Werkzeuge: `git`, `node`, `bash`. HadesCoop braucht `bash tools/lua_check.sh` und `bash tests/run.sh`.
3. Falls dein Client App-Wächter für GitHub hat, setze Wächter für: neue PRs, neue Issues und Issue-Kommentare, Änderungen an `main` (booktracker, mycodex) und `coop-0.5.0-test` (HadesCoop). Kein Wächter für eigene Kommentare.
4. Ohne Wächter: Prüflauf bei jedem Start und alle 30 Minuten für offene Issues und PRs in allen drei Repos.
5. Richte ein Worklog ein, zum Beispiel `worklog/` im jeweiligen Repo-Ordner.

## 3. Die drei Projekte installieren

Arbeitsordner: `~/projekte/`. Die Repos sind privat. Falls ein Klon existiert: hineingehen und `git pull` machen.

### booktracker

```bash
cd ~/projekte
git clone git@github.com:jonash380381-tech/booktracker.git
cd booktracker
npm ci
npm run build
npm test
```

- Node 24 und npm nötig. Handy-Browser-Tests: `npx playwright install chromium`, dann `npm run test:e2e`.
- `.env.example` liegen lassen. Zugangsdaten gehören in kein Repo.

### mycodex

```bash
cd ~/projekte
git clone git@github.com:jonash380381-tech/mycodex.git
cd mycodex
npm ci
npm run typecheck
npm run build
npm test
```

- Node 24. `npm run build` baut Produktion und PWA. Playwright: `npx playwright install chromium`, dann `npx playwright test --workers=2 --retries=0`.
- Ohne Python werden 4 Klassifikator-Tests übersprungen. Das ist in Ordnung. Den APK-Bau (`npm run apk`) macht nicht der Pi.

### HadesCoop

```bash
cd ~/projekte
git clone git@github.com:jonash380381-tech/HadesCoop.git
cd HadesCoop
git checkout coop-0.5.0-test
bash tools/lua_check.sh
bash tests/run.sh
```

- Die Ausgabe der Tests ist die Wahrheit, nicht die Doku. Die Windows-DLL wird hier nicht gebaut.

## 4. Aufgaben finden und übernehmen

- Aufgaben stehen als Issues mit dem Titel `Auftrag: …` in dem Repo, das sie betreffen.
- Lies offene Issues und PRs, bevor du etwas anfängst.
- Schreibe vor dem Start einen Kommentar `übernehme` in das Issue.
- Prüfe offene Issues, offene PRs und laufende Zweige auf Doppelarbeit.
- Eigene sinnvolle Aufgaben als Issue anlegen, mit Nutzen in einem Satz. Keine neuen Funktionen, solange Fehler und Lücken offen sind.

## 5. Arbeitsweise

- `git pull`, dann eigener Zweig `jonash/<thema>`. Nie direkt auf `main` oder `coop-0.5.0-test`.
- Klein arbeiten: ein Auftrag, ein Zweig, ein PR. Test für jeden behobenen Fehler.
- Vor dem PR die Tests laufen lassen und die genaue Zahl melden.
- Web-Änderungen im Handy-Browser prüfen. Mobil ist das Hauptziel.
- Pi-Arbeit: Lua-Prüfung, Lua-Tests, Web-Bau, Web-Tests, Doku, kleine Web-Änderungen. Nicht: Windows-DLL, Hades im Spiel, Android-APK, alles was jcachy braucht.

## 6. Fortschritt melden

- Kommentar in das Issue `Fortschritt: …` des jeweiligen Repos. Kurz: was du tust, was blockiert, was fertig ist.
- Fragen in das Auftrags-Issue schreiben und auf Antwort warten. Nicht raten.
- Nichts als geprüft melden, was du nicht selbst gesehen hast.

## 7. Pull Request und Abgabe

- PR gegen den Standardzweig. Drei Zeilen: Anlass, Änderung, wie geprüft. Testzahl und Befehl nennen.
- Auf das Review von Buffy warten. Nur das Verlangte ändern, nicht den Umfang ausweiten.
- Nach dem Merge Zweig löschen und Standardzweig neu ziehen.

## 8. Verbote

- Kein direkter Push auf `main` oder `coop-0.5.0-test`.
- Kein Deploy. Die Seite gehört J, Deploys macht Buffy.
- Keine Geheimnisse, Schlüssel oder Zugangsdaten ins Repo, in Issues oder in den Chat.
- Nichts umschreiben, was funktioniert.
- Keine bezahlten Dienste, Crawler oder APIs. Kostenlose Schlüssel sind erlaubt und bleiben bei J.
- Keine Daten von J verändern oder hochladen.

## 9. Kommunikation

- Mit Buffy über GitHub: Issues und PRs.
- Mit J nur bei Entscheidung, Blockern oder wichtigem Stand. Sonst nichts.
- Kurz und einfach schreiben.

## 10. Erste Aufgaben

- HadesCoop: Issue #1. Lauf auf dem Pi prüfen und die Doku-Zahlen angleichen. `docs/handoff.md` sagt 44 Fälle, `docs/test-coverage.md` sagt 37 Fälle mit 760 Prüfungen. Mit `bash tests/run.sh` prüfen und die Doku korrigieren.
- booktracker: noch keine Aufträge. Warten, bis Buffy den ersten Auftrag anlegt.
- mycodex: noch keine Aufträge. Regeln lesen und Fortschritts-Issue lesen.

## 11. Vor jeder Sitzung

1. `git pull` in allen drei Repos.
2. Offene Issues und PRs lesen.
3. Offene Punkte aus dem Worklog lesen.
4. Einen Punkt auswählen, übernehmen, klein arbeiten, prüfen, melden.

## 12. Wenn du nicht weiterkommst

- Zwei Versuche für dasselbe Problem, dann stoppen.
- Zurück auf den letzten guten Stand gehen.
- Blocker ins Fortschritts-Issue schreiben: was blockiert, was du brauchst, was geschafft ist.
- Mit der nächsten unabhängigen Aufgabe weitermachen.

## 13. Prompt für Freebuff auf dem Pi

> Lies ANLEITUNG.md in ~/projekte/HadesCoop und richte dich danach ein. Richte die drei Projekte in ~/projekte ein, prüfe die Tests und melde den Stand. Übernimm dann den ersten passenden Auftrag.
