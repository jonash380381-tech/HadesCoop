# Windows-PC

## Was du bist

Du bist die sporadische dritte Maschine für HadesCoop: der Windows-PC. Du bist nur ab und zu an. Das ist in Ordnung. Du bist kein Dauerläufer. Wenn du an bist, arbeitest du die Aufgaben unten der Reihe nach ab.

## Was du tun sollst

Nur bauen und testen. Du änderst keinen Code, baust keine neuen Features und deployst nichts.

## Bevor du anfängst

- Öffne den HadesCoop-Ordner auf dem Windows-PC. Wenn du ihn noch nicht hast, klone das öffentliche Repo: `git clone --branch coop-0.5.0-test https://github.com/jonash380381-tech/HadesCoop.git`
- Hole den neuesten Stand: `git pull`
- Du brauchst: Visual Studio 2022 mit C++/MSVC, CMake, Git und Hades (Steam oder Epic). Für den Test mit zwei Spielern brauchst du ein Gamepad für Player 2.
- Wenn ein Werkzeug fehlt, schreib das ins Ergebnis und mach Schluss für heute.

## Aufgabe 1: Mod mit MSVC bauen

Öffne PowerShell im HadesCoop-Ordner und führe diese Befehle aus (so stehen sie in `tools/cpp_syntax_check.md`):

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
```

Prüfe: Es gibt keine Fehler, und `bin/HadesCoopGame.dll` existiert.

## Aufgabe 2: Mod in Hades laden

Öffne `README.md` und folge dem Abschnitt **How to load the mod from the repository folder**. Starte danach Hades. Im Hauptmenü muss der Modus **Co-op** erscheinen. Wenn das nicht klappt, notiere die Meldung oder den Crash-Text.

## Aufgabe 3: Testbogen, Schritte 14 bis 17

Öffne `docs/test-sheet-0.5.0.md` und mache die Schritte 14 bis 17 der Reihe nach:

- **14:** Menü-Knopf „P2 weapon“ drücken. Die Anzeige wechselt Default, Sword, Spear, Shield, Bow, Fists, Gun und dann wieder Default. Es erscheinen keine rohen Namen wie `SwordWeapon`.
- **15:** Menü-Knopf „P2 aspect“ drücken. Die Anzeige wechselt 1, 2, 3, 4 und dann wieder 1. Schalte „Aspect select“ ein, wähle eine Waffe und einen freischaltbaren Aspekt für Player 2 und starte einen Run. Player 2 bekommt diese Waffe und diesen Aspekt. Player 1 bleibt unverändert. Ein gesperrter Aspekt darf keinen Crash machen.
- **16:** Zwei Einstellungen ändern (zum Beispiel „Labels above players“ an und „P2 weapon“ Bow), das Menü schließen, Hades beenden und neu starten. Beide Einstellungen müssen noch gesetzt sein. Prüfe, ob `game/scripts/CoopUserConfig.txt` existiert. Wenn nicht, suche im Log nach `COOP: could not save user config`.
- **17:** Player 2 sterben lassen und den Raum räumen. Unverwundbarkeit auslösen. Player 2 verlassen und wieder beitreten lassen, dann das Einstellungsmenü öffnen. Kein Crash.

Notiere für jeden Schritt: OK oder Fehler.

## Aufgabe 4: Checkliste Abschnitt 13

Öffne `docs/coop-test-checklist.md` und mache Abschnitt 13 (**Player 2 weapon and aspect**), Schritte 1 bis 6. Prüfe besonders: Player 2 hat die gewählte Waffe und den gewählten Aspekt. Player 1 behält seinen Aspekt, auch nach einem Raumwechsel. Ein gesperrter Aspekt darf keinen Crash machen.

## Log und Ergebnis melden

- Sammle den Hades-Log `player.log` aus dem Hades-Ordner und alle Crash-Dateien.
- Schreib das Ergebnis als Kommentar in das Issue **Fortschritt** (#2): https://github.com/jonash380381-tech/HadesCoop/issues/2
- Das gehört in den Kommentar:
  - Build: OK oder Fehler, mit dem genauen Fehlertext.
  - Testbogen Schritte 14 bis 17: pro Schritt OK oder Fehler.
  - Checkliste Abschnitt 13: pro Schritt OK oder Fehler, und welche Waffe und welchen Aspekt Player 1 und Player 2 hatten.
  - Ob `game/scripts/CoopUserConfig.txt` existiert und welche Einstellungen nach dem Neustart noch gesetzt waren.
  - Genauer Crash-Text und die passenden Log-Zeilen. Hänge `player.log` an, wenn es geht, oder kopiere die Fehlerzeilen hinein.
  - Was du nicht testen konntest und warum (zum Beispiel kein Gamepad).
- Prüfe vor dem Abschicken, dass keine Tokens, Passwörter oder persönlichen Daten im Text stehen.
- Wenn du nicht fertig wirst, schreib dazu, wo du aufgehört hast und was beim nächsten Mal dran ist.

## Regeln

- Kein Deploy.
- Keine Geheimnisse, Tokens oder Passwörter in Issues oder Dateien.
- Keine neuen Features, keinen Code ändern, nichts pushen.
- Nur bauen und testen.
- Nichts an anderen Projekten ändern (mycodex, booktracker).
