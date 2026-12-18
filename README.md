# Clutch 1v1

Strzelanka 1 na 1 w stylu Counter-Strike na Windows. Gracie przez internet przez Steama, bez ustawiania routera i otwierania portów.

## Pobieranie

Najnowsza wersja: **[Releases → Clutch1v1-…-windows.zip](https://github.com/NormalPersonID/clutch-1v1/releases/latest)**

1. Kliknij plik `Clutch1v1-v…-windows.zip` w sekcji **Assets** i zapisz go.
2. Kliknij pobrany plik prawym przyciskiem myszy i wybierz **Wyodrębnij wszystkie…**, potem **Wyodrębnij**.
3. W rozpakowanym folderze kliknij dwa razy **Clutch1v1.exe**.
4. Jeśli Windows pokaże niebieskie okno „System Windows ochronił ten komputer”, kliknij **Więcej informacji**, a potem **Uruchom mimo to**.

Przed uruchomieniem włącz Steama i zaloguj się. Znajomi zobaczą na Steamie, że grasz w „Spacewar”. To darmowa testowa aplikacja Valve, dzięki której gra korzysta z serwerów Steama.

## Gra ze znajomym

1. Obaj uruchamiacie grę.
2. Jeden klika **Stwórz grę (host)** i dostaje 5-znakowy kod.
3. Drugi klika **Dołącz do gry (kod)**, wpisuje kod i klika **Dołącz**.
4. Mecz zaczyna się sam. Wygrywa ten, kto pierwszy wygra 8 rund.

Bez kolegi możesz zagrać przez **Trening z botem**.

## Sterowanie

| Klawisz | Akcja |
|---|---|
| WASD | ruch |
| Spacja | skok |
| Ctrl | kucanie |
| Shift | ciche chodzenie (przeciwnik nie słyszy kroków) |
| Lewy przycisk myszy | strzał / cios nożem |
| Prawy przycisk myszy | mocny cios nożem |
| R | przeładowanie |
| 1 / 2 / 3, kółko myszy | karabin / pistolet / nóż |
| Q | poprzednia broń |
| F | obejrzyj broń |
| TAB | tabela wyników |
| ESC | menu: czułość myszy (taka sama skala jak w CS), głośność, ekran |
| Alt+Enter | pełny ekran / okno |

## Co jest w wersji 0.1 (etap 1)

- Menu, gra przez Steama z kodem lub zaproszeniem, gra w sieci lokalnej (LAN / IP), trening z botem.
- Mapa „Pustynia” z trzema korytarzami, symetryczna dla obu stron.
- Ruch jak w CS (przyspieszenie, tarcie, strafe w powietrzu, kucanie, ciche chodzenie).
- AK-47, P2000 i nóż ze statystykami wzorowanymi na CS:GO: obrażenia, spadek z odległością, pancerz i hełm, mnożniki trafień (głowa ×4), szybkostrzelność, magazynki, czasy przeładowania, seria AK-47 do opanowania, celność zależna od ruchu.
- Rundy do 8 wygranych, tabela wyników (zabójstwa, śmierci, % w głowę, obrażenia na rundę, ping), informacja po śmierci.

Plan: etap 2 to sklep z broniami i pieniądze za rundy, etap 3 to prawdziwe modele postaci, animacje i nagrane dźwięki.

## Dla programistów

- Silnik: [Godot 4.7.2](https://godotengine.org) z modułem [GodotSteam 4.24](https://godotsteam.com) (AppID 480).
- Sieć: lobby Steama + `SteamMultiplayerPeer` (serwery pośredniczące Valve), albo ENet na porcie 27777 dla LAN.
- Host liczy obrażenia, rundy i wyniki. Każdy gracz steruje swoją postacią u siebie, a przeciwnik jest płynnie interpolowany.
- Budowanie paczki na Windows: `tools/build_windows.sh`. Po każdej zmianie w kodzie GitHub Actions sam uruchamia test i wrzuca nową paczkę do Releases (wersja z `project.godot`).
- Testy automatyczne (bez ekranu):
  - `godot --headless --path . -- --autotest-practice` (bot kontra bot),
  - `godot --headless --path . -- --autotest-host` i w drugim oknie `-- --autotest-join` (dwie kopie gry przez sieć).
