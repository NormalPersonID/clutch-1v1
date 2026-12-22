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
3. Host ma dwie możliwości:
   - kliknąć **Zaproś** przy nicku kolegi na liście znajomych (kolega musi mieć już włączoną grę, wtedy zobaczy okienko z przyciskiem **Dołącz**),
   - albo kliknąć **Kopiuj kod** i wysłać kod koledze. Kolega klika **Dołącz do gry (kod)**, wpisuje kod i klika **Dołącz**.
4. Mecz zaczyna się sam. Wygrywa ten, kto pierwszy wygra 8 rund. Po 7 rundach gracze zamieniają się stronami (CT i TT).

Bez kolegi możesz zagrać przez **Trening z botem**.

## Sterowanie

| Klawisz | Akcja |
|---|---|
| WASD | ruch |
| Spacja | skok |
| Ctrl | kucanie |
| Shift | ciche chodzenie (przeciwnik nie słyszy kroków) |
| Lewy przycisk myszy | strzał / cios nożem / rzut granatem (przytrzymaj i puść) |
| Prawy przycisk myszy | luneta AWP / seria w Glocku / mocny cios nożem / lekki rzut granatem |
| B | sklep (przed startem rundy i 15 s po starcie, przy swoim odrodzeniu) |
| G / E | wyrzuć broń / podnieś broń z ziemi (po broni można też po prostu przejść) |
| R | przeładowanie |
| 1 / 2 / 3 / 4, kółko myszy | karabin / pistolet / nóż / granaty (ponowne 4 zmienia granat) |
| Q | poprzednia broń |
| F | obejrzyj broń |
| TAB | tabela wyników |
| ESC | menu: czułość myszy (taka sama skala jak w CS), głośność, ekran, wygląd celownika |
| Alt+Enter | pełny ekran / okno |

## Co nowego w wersji 0.3

### Sklep i pieniądze (jak w CS:GO)
- Na start $800 i pistolet. Za wygraną rundę $3250, za przegraną od $1400 (więcej przy kolejnych porażkach, do $3400), za zabójstwo $300 (AWP $100, nóż $1500). Najwyżej $16000.
- Sklep pod klawiszem **B**: Glock-18 (TT), P2000 (CT), Desert Eagle, AK-47 (TT), M4A4 (CT), AWP, granaty HE, błyskowe i dymne, kamizelka, kamizelka z hełmem.
- Kto przeżyje rundę, zachowuje broń, granaty i pancerz. Kto zginie, zaczyna od pistoletu.
- Po 7 rundach zmiana stron, pieniądze od nowa.

### Mapy i boty
- Nowa mapa **Port**: kontenery w kolorach, otwarty kontener z cienkimi ścianami (można strzelać przez blachę), rampa załadunkowa, wózek widłowy, dźwigi nad wodą, zachód słońca i latarnie.
- **Pustynia** dostała miasteczko za murami, beczki, worki z piaskiem, framugi, markizy i płoty z desek, przez które przechodzą kule.
- Mapę wybiera host (i gracz w treningu). Kolega dostaje ją automatycznie.
- Bot sam kupuje broń, chodzi po mapie i szuka przeciwnika, nie widzi przez dym, a błysk go oślepia. Do wyboru poziom: łatwy, normalny, trudny.
- Tryb **Rozgrzewka**: $16000 na każdą rundę, bez oszczędzania (do treningu i gry ze znajomym).

### Nowe bronie
- **M4A4**: szybszy i łatwiejszy w serii niż AK, ale nie zabija jednym strzałem w głowę w hełmie.
- **AWP**: luneta pod prawym przyciskiem (dwa przybliżenia), zabija jednym strzałem w tułów, po każdym strzale przeładowanie zamka. Bez lunety bardzo niecelne, jak w CS.
- **Desert Eagle**: strzał w głowę zabija z bliska, duży odrzut.
- **Glock-18**: domyślny pistolet terrorystów (20 nabojów), prawy przycisk włącza serię 3 strzałów jak w CS.
- Zabity gracz upuszcza najlepszą broń. Można ją podnieść (E) albo wyrzucić swoją (G).
- Kule przebijają cienkie ściany (słabiej raniąc).

### Granaty
- **HE**: wybuch do 98 obrażeń, ranią też rzucającego.
- **Błyskowy**: oślepia każdego, kto patrzy w jego stronę (biały ekran i pisk w uszach).
- **Dymny**: gęsta zasłona na 18 sekund, bot przez nią nie widzi.
- Lewy przycisk – rzut daleki, prawy – lekki rzut z dołu. Granaty odbijają się od ścian.

### Wygląd i animacje
- Karambit: nowe, wąskie ostrze wygięte jak pazur, trzymany jak w CS (pięść, pierścień po lewej, ostrze po prawej, wolna lewa dłoń obok).
- Karambit: cięcia od dołu do góry (lewy przycisk na chwilę wynosi nóż poza ekran), mocny cios hakiem od dołu, szybsze oglądanie z obrotami na palcu.
- P2000 (i inne pistolety): po włożeniu magazynka lewa dłoń chwyta zamek od góry i przeładowuje go.
- AWP: prawa dłoń przeładowuje zamek po każdym strzale.
- Granaty w dłoni: wyciąganie zawleczki lewą dłonią i rzut.
- Celownik: wybór wyglądu (krzyżyk, krzyżyk z kropką, kropka), koloru i wielkości, opcja celownika statycznego.
- Ustawienie **Pole widzenia broni** (jak viewmodel_fov w CS).
- Łuski wylatują z broni przy strzale.
- Znacznik trafienia przy celowniku, lista wyposażenia, pieniądze w tabeli wyników.

## Co nowego w wersji 0.2

### 0.2.1 (wersja testowa wyglądu broni)
- Nowe dłonie: palce z trzech członów, dopasowane do chwytu każdej broni (AK, P2000). Drużyna T ma rękawiczki bez palców.
- AK-47: nowy model (AKM), muszka osadzona na lufie, broń większa na ekranie (jak viewmodel_fov w CS).
- AK-47: przeładowanie zamka bez przenikania. Broń obraca się prawym bokiem do góry, lewa dłoń sięga nad komorą do rączki zamka. To samo przy wyciąganiu broni.
- AK-47: magazynek wyjmowany i wkładany prosto, lewa dłoń otwiera się przy zmianie chwytu.
- P2000: broń wyżej i bliżej na ekranie, poprawione palce obu dłoni.
- Jeszcze nie zrobione: przeładowanie zamka P2000, nowy wygląd karambitu, szybsze oglądanie i nowe ciosy karambitem.

- Karambit zamiast zwykłego noża, trzymany jak w CS: palec wskazujący w pierścieniu, ostrze wychodzi spod małego palca.
- Nowe modele broni, dłoni w rękawicach i postaci (CT i T), ręce same dopasowują się do broni.
- Nowe animacje z pierwszej osoby: wyciąganie, przeładowanie z wyjęciem magazynka i przeładowaniem zamka, oglądanie broni (F), obracanie karambitu na palcu, cięcia i pchnięcie.
- Naprawione: po śmierci i odrodzeniu nie widać już własnej postaci nałożonej na widok z pierwszej osoby.
- Zapraszanie znajomych prosto z gry (lista znajomych ze Steama), przycisk **Kopiuj kod**, dołączanie przez **Dołącz do gry** na liście znajomych Steama.

## Co jest w wersji 0.1 (etap 1)

- Menu, gra przez Steama z kodem lub zaproszeniem, gra w sieci lokalnej (LAN / IP), trening z botem.
- Mapa „Pustynia” z trzema korytarzami, symetryczna dla obu stron.
- Ruch jak w CS (przyspieszenie, tarcie, strafe w powietrzu, kucanie, ciche chodzenie).
- AK-47, P2000 i nóż ze statystykami wzorowanymi na CS:GO: obrażenia, spadek z odległością, pancerz i hełm, mnożniki trafień (głowa ×4), szybkostrzelność, magazynki, czasy przeładowania, seria AK-47 do opanowania, celność zależna od ruchu.
- Rundy do 8 wygranych, tabela wyników (zabójstwa, śmierci, % w głowę, obrażenia na rundę, ping), informacja po śmierci.

Etap 2 (sklep, pieniądze, nowe bronie i granaty) jest w wersji 0.3.

## Dla programistów

- Silnik: [Godot 4.7.2](https://godotengine.org) z modułem [GodotSteam 4.24](https://godotsteam.com) (AppID 480).
- Sieć: lobby Steama + `SteamMultiplayerPeer` (serwery pośredniczące Valve), albo ENet na porcie 27777 dla LAN.
- Host liczy obrażenia, rundy i wyniki. Każdy gracz steruje swoją postacią u siebie, a przeciwnik jest płynnie interpolowany.
- Budowanie paczki na Windows: `tools/build_windows.sh`. Po każdej zmianie w kodzie GitHub Actions sam uruchamia test i wrzuca nową paczkę do Releases (wersja z `project.godot`).
- Testy automatyczne (bez ekranu):
  - `godot --headless --path . -- --autotest-practice` (bot kontra bot),
  - `godot --headless --path . -- --autotest-host` i w drugim oknie `-- --autotest-join` (dwie kopie gry przez sieć).
