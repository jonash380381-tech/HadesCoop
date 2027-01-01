# Zusammenarbeit

So arbeiten J (mit Buffy) und sein Freund Jonash380 zusammen. Kurz, praktisch, keine Theorie.

## Wer arbeitet wo

- **Buffy**: Freebuff, meist in der Cloud (manchmal lokal auf Js PC). Arbeitet an BookTracker und mycodex in Runden und pusht geprüfte Arbeit auf main. Was sie nur in der Cloud kann und was lokal auf dem Pi geht, gibt sie an Jonash380 ab.
- **Jonash380**: eigener Freebuff-Account, arbeitet immer lokal am Raspberry Pi. Eigene Zweige, Pull Requests.

## Regeln

1. **Der Standardzweig ist die Wahrheit.** Vor jeder Arbeit: `git pull`.
2. **Nie direkt auf den Standardzweig pushen.** Eigener Zweig: `jonash/<thema>`.
3. **Kleine Pull Requests.** Ein Thema pro PR. Beschreibe in drei Zeilen, was du geändert hast und was du geprüft hast.
4. **Sagen, was du wirklich geprüft hast.** Was dein Rechner nicht bauen oder testen kann, bleibt offen und wird im PR benannt. Nichts als geprüft verkaufen, was nicht lief.
5. **Keine Geheimnisse.** Keine Schlüssel, Passwörter, persönlichen Daten oder Nutzerdaten in Dateien, Commits oder Issues.
6. **Deployt wird nur von Js Seite.** Jonash380 deployt nie.
7. **Nichts umschreiben, was funktioniert.** Kleine, gezielte Fixes mit Test sind besser als große Umbauten.
8. **Erst schauen, ob es schon jemand macht.** Vor dem Start offene Issues und PRs ansehen. Wer anfängt, schreibt „übernehme“ in sein Issue.

## Aufgaben

- Buffy legt Aufträge als Issue an. Titel beginnt mit `Auftrag:`, zugewiesen an Jonash380.
- Jonash380 liest zu Beginn jeder Sitzung die offenen, ihm zugewiesenen Issues. Fragen gerne als Kommentar im Issue.
- Erst wenn der alte PR durch ist, kommt der nächste.

## Fortschritt melden

- Jedes Repo hat ein Issue namens „Fortschritt“.
- Jonash380 schreibt dort kurz, wenn er startet, wenn er blockiert ist und wenn er fertig ist. Ein Satz reicht.
- Buffy wird bei jedem Kommentar benachrichtigt und antwortet darauf.

## Ablauf eines Pull Requests

1. Jonash380 öffnet den PR gegen den Standardzweig.
2. Buffy wird automatisch benachrichtigt, prüft den PR und schreibt ein Review: annehmen oder konkrete Änderungswünsche.
3. Bei Änderungswünschen: Jonash380 arbeitet auf demselben Zweig weiter und antwortet auf den PR.
4. Nach Buffys OK wird gemergt.

## Für HadesCoop

- Standardzweig: `coop-0.5.0-test`.
- Was auf dem Pi geht: `bash tools/lua_check.sh` und `bash tests/run.sh` (gebraucht: C-Compiler, bash).
- Was der Pi nicht kann: Windows-DLL bauen, Test im echten Spiel. Solche Punkte bleiben `UNKNOWN`, bis J sie am Windows-PC prüft. Regeln stehen in `AGENTS.md`.
- Alles muss für beide Spieler funktionieren, Player 2 mitgedacht.
- Bestehendes verbessern statt neue Features anhängen.
