class_name Viewmodel
extends Node3D
## Broń i ręce widoczne w pierwszej osobie.
## Warstwy: kołysanie/odrzut (liczone w kodzie) -> animacja z klatek kluczowych -> broń i dłonie.
## Przedramiona dopasowują się same do dłoni (odwrotna kinematyka), więc ręce zawsze trzymają broń.
## Animacje: wyciąganie, strzał, przeładowanie (z wyjęciem magazynka i przeładowaniem zamka),
## przeładowanie zamka AWP prawą dłonią, rzut granatem, oglądanie broni (F), ciosy karambitem.

## Cały model jest pomniejszony i bliżej kamery, żeby nie wchodził w ściany.
const SCALE := 0.35

## pos/rot – ułożenie broni, sh_r/sh_l – barki (w realnej odległości od oczu), pole_* – w którą stronę
## wychodzą łokcie, inspect – długość oglądania broni (s), lh_free – wolna lewa dłoń przy nożu
## [środek dłoni, kierunek wnętrza dłoni, kierunek do nadgarstka] w układzie widoku.
const RIGS := {
	"ak47": {"pos": Vector3(0.175, -0.115, -0.52), "rot": Vector3(-1.0, 3.5, 6.0), "inspect": 4.2,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(0.0, -0.5, -0.3), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"m4a4": {"pos": Vector3(0.175, -0.12, -0.52), "rot": Vector3(-1.0, 3.5, 5.0), "inspect": 4.2,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(0.0, -0.5, -0.3), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"awp": {"pos": Vector3(0.235, -0.165, -0.5), "rot": Vector3(-1.0, 2.0, 4.0), "inspect": 4.2,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(0.0, -0.5, -0.3), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"p2000": {"pos": Vector3(0.1, -0.095, -0.33), "rot": Vector3(-3.0, 4.0, 0.0), "inspect": 3.4,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(-0.1, -0.45, -0.15), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"glock": {"pos": Vector3(0.1, -0.095, -0.33), "rot": Vector3(-3.0, 4.0, 0.0), "inspect": 3.4,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(-0.1, -0.45, -0.15), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"deagle": {"pos": Vector3(0.1, -0.1, -0.32), "rot": Vector3(-3.0, 4.0, 0.0), "inspect": 3.4,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(-0.1, -0.45, -0.15), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"he": {"pos": Vector3(0.135, -0.125, -0.31), "rot": Vector3(5.0, -15.0, -8.0), "inspect": 2.0,
		"sh_r": Vector3(0.2, -0.27, 0.08), "pole_r": Vector3(1.0, -0.8, 0.2), "sh_l": Vector3(-0.15, -0.45, -0.05), "pole_l": Vector3(-1.0, -1.0, 0.0)},
	"knife": {"pos": Vector3(0.125, -0.075, -0.34), "rot": Vector3(65.5, 37.2, 113.9), "inspect": 2.6,
		"lh_free": [Vector3(-0.12, -0.1, -0.36), Vector3(0.0, -0.5, -0.85), Vector3(-0.8, -0.2, 0.55)],
		"sh_l": Vector3(-0.22, -0.42, 0.06), "pole_l": Vector3(-1.0, -0.8, 0.2)},
}
## Łuski wyrzucane z okna wyrzutowego: [promień, długość] (w układzie modelu broni).
const SHELLS := {"ak47": [0.0058, 0.039], "m4a4": [0.0048, 0.045], "awp": [0.0062, 0.068],
	"p2000": [0.0048, 0.02], "glock": [0.0048, 0.02], "deagle": [0.0064, 0.033]}
## Bronie, które korzystają z ułożenia i animacji innej broni (gdy nie mają własnych).
const BASE := {"glock": "p2000", "deagle": "p2000", "m4a4": "ak47", "awp": "ak47", "flash": "he", "smoke": "he"}
## Barki (w układzie widoku). Ramię i przedramię dopasowują się do dłoni.
const SHOULDER_R := Vector3(0.22, -0.42, 0.06)
const SHOULDER_L := Vector3(-0.2, -0.44, 0.02)
const UPPER_LEN := 0.3
const FORE_LEN := 0.27
## Największe dopuszczalne wygięcie nadgarstka (radiany, ok. 30°).
const MAX_WRIST := 0.52
## Dodatkowy zakres przy odgięciu dłoni do tyłu (grzbietem do przedramienia), razem ok. 55°.
const MAX_WRIST_BACK := 0.44
## Pole widzenia broni i rąk (pionowe, w stopniach). Węższe niż świat (73,7°), jak viewmodel_fov 68
## w CS:GO: broń jest większa i mniej rozciągnięta na brzegach ekranu.
const VM_FOV := 54.0
## Bieżące pole widzenia broni (ustawienia: „Pole widzenia broni”).
static var vm_fov := 54.0

## Klatki kluczowe: tor -> płaska lista [czas, x, y, z, czas, x, y, z, ...] (czas 0..1).
## gp/gr – przesunięcie/obrót broni, lw – waga chwytu lewej dłoni (x: magazynek, y: zamek),
## lp/lr – przesunięcie/obrót lewej dłoni, mp – magazynek, s_mag – (przyczepiony do dłoni, ukryty),
## bp – zamek/suwadło, br – obrót zamka AWP, rw/rp – prawa dłoń na zamku AWP (waga, przesunięcie),
## kr/kp – obrót/przesunięcie karambitu na palcu, fp – wolna lewa dłoń przy nożu,
## fc – rozluźnienie palców (x: prawa, y: lewa), s_nade – granat (ukryty po rzucie),
## s_pin – zawleczka w lewej dłoni, ev – dźwięki [czas, nazwa], hold – animacja zatrzymuje się na końcu.
const ANIMS := {
	"ak47": {
		"draw": {
			# Broń wjeżdża od dołu i obraca się prawym bokiem do góry; lewa dłoń przechodzi po lewej stronie
			# nad komorę, przeładowuje zamek i wraca pod łoże (tak jak w przeładowaniu).
			"gp": [0, 0.04, -0.2, 0.08, 0.36, -0.045, 0.02, 0.0, 0.55, -0.05, 0.018, 0.004, 0.6, -0.046, 0.016, 0.0,
				0.72, -0.01, 0.002, 0.0, 0.85, 0, 0, 0, 1, 0, 0, 0],
			"gr": [0, -45, 10, -10, 0.36, 4, -3, 24, 0.45, 3, -3, 30, 0.55, 2, -3, 32, 0.6, 1, -2, 27, 0.72, -1, 0, 3,
				0.85, 0, 0, 0, 0.92, 0.5, 0, 0, 1, 0, 0, 0],
			"lw": [0, 0, 1, 0, 0.6, 0, 1, 0, 0.75, 0, 0, 0],
			"lp": [0, -0.12, -0.25, 0.1, 0.22, -0.16, -0.02, 0.03, 0.3, -0.11, 0.06, 0.02, 0.36, -0.02, 0.045, 0.01, 0.41, 0, 0.004, -0.004,
				0.44, 0, 0, 0, 0.465, 0, 0, 0, 0.525, 0, 0, 0.075, 0.5625, 0, 0.008, 0.08, 0.63, -0.04, 0.035, 0.02,
				0.66, -0.115, 0.02, 0.0, 0.675, -0.13, -0.03, 0.0, 0.69, -0.1, -0.085, 0.0, 0.72, -0.035, -0.08, 0.0,
				0.7425, -0.005, -0.022, 0.0, 0.78, 0, 0, 0],
			"fc": [0, 0, 0.5, 0, 0.36, 0, 0.45, 0, 0.43, 0, 0, 0, 0.6, 0, 0, 0, 0.645, 0, 0.6, 0, 0.72, 0, 0.5, 0,
				0.75, 0, 0.3, 0, 0.78, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.465, 0, 0, 0, 0.525, 0, 0, 0.075, 0.5625, 0, 0, 0],
			"ev": [0.02, "draw", 0.525, "bolt_back", 0.5625, "bolt_fwd"],
		},
		"reload": {
			# Wymiana magazynka: broń unosi się i przechyla spodem do kamery (widać gniazdo magazynka).
			# Przeładowanie zamka: broń obraca się prawym bokiem do góry, lewa dłoń sięga nad komorą
			# do rączki zamka po prawej stronie i ciągnie ją do tyłu (nie przechodzi przez broń).
			"gp": [0, 0, 0, 0, 0.1, -0.03, 0.03, 0.02, 0.3, -0.035, 0.036, 0.025, 0.58, -0.03, 0.03, 0.02,
				0.62, -0.028, 0.04, 0.016, 0.66, -0.03, 0.03, 0.016, 0.72, -0.045, 0.022, 0.0, 0.8, -0.05, 0.018, 0.004,
				0.84, -0.046, 0.016, 0.0, 0.92, -0.01, 0.002, 0.0, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.1, 8, 6, -24, 0.3, 10, 8, -30, 0.58, 9, 7, -28, 0.62, 6, 5, -21, 0.66, 5, 4, -18,
				0.72, 3, -2, 26, 0.77, 3, -3, 32, 0.81, 2, -3, 33, 0.85, 1, -2, 27, 0.93, -1, 0, 3, 1, 0, 0, 0],
			"lw": [0, 0, 0, 0, 0.06, 0, 0, 0, 0.16, 1, 0, 0, 0.64, 1, 0, 0, 0.73, 0, 1, 0, 0.84, 0, 1, 0, 0.94, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.06, 0, 0, 0, 0.1, -0.02, -0.045, 0.0, 0.14, -0.02, -0.02, 0.0, 0.16, 0, 0, 0, 0.22, 0, -0.012, -0.006, 0.26, 0, -0.035, -0.016, 0.3, 0, -0.06, -0.01, 0.36, 0.01, -0.28, 0.06,
				0.48, 0.01, -0.3, 0.06, 0.55, 0, -0.07, -0.02, 0.58, 0, -0.04, -0.018, 0.62, 0, -0.008, -0.004, 0.64, 0, 0, 0, 0.652, -0.03, -0.005, 0.0, 0.668, -0.075, -0.04, 0.03, 0.688, -0.11, 0.0, 0.03,
				0.71, -0.015, 0.05, 0.015, 0.735, 0, 0.004, -0.004, 0.75, 0, 0, 0, 0.79, 0, 0, 0.075, 0.815, 0, 0.008, 0.08,
				0.86, -0.04, 0.035, 0.02, 0.88, -0.115, 0.02, 0.0, 0.89, -0.13, -0.03, 0.0, 0.9, -0.1, -0.085, 0.0, 0.92, -0.035, -0.08, 0.0, 0.935, -0.005, -0.022, 0.0, 0.96, 0, 0, 0],
			"lr": [0, 0, 0, 0, 0.24, 0, 0, 0, 0.3, -22, 0, 0, 0.36, -10, 0, 15, 0.5, -10, 0, 15, 0.54, -16, 0, 4, 0.58, 0, 0, 0],
			# Magazynek trzyma się dłoni dopiero, gdy ją chwyci (0.16), i puszcza po wsunięciu (0.64).
			"s_mag": [0, 0, 0, 0, 0.155, 0, 0, 0, 0.165, 1, 0, 0, 0.3, 1, 0, 0, 0.31, 1, 1, 0, 0.46, 1, 1, 0,
				0.47, 1, 0, 0, 0.635, 1, 0, 0, 0.645, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.75, 0, 0, 0, 0.79, 0, 0, 0.075, 0.815, 0, 0, 0],
			# Lewa dłoń otwiera się przy każdej zmianie chwytu i zaciska dopiero na nowym miejscu.
			"fc": [0, 0, 0, 0, 0.06, 0, 0, 0, 0.09, 0, 0.7, 0, 0.14, 0, 0.5, 0, 0.17, 0, 0, 0,
				0.64, 0, 0, 0, 0.665, 0, 0.3, 0, 0.69, 0, 0.65, 0, 0.72, 0, 0.45, 0, 0.745, 0, 0, 0,
				0.84, 0, 0, 0, 0.87, 0, 0.6, 0, 0.92, 0, 0.5, 0, 0.94, 0, 0.3, 0, 0.96, 0, 0, 0],
			"ev": [0.04, "reload_out", 0.62, "reload_in", 0.79, "bolt_back", 0.815, "bolt_fwd"],
		},
		"inspect": {
			"gp": [0, 0, 0, 0, 0.12, -0.07, 0.04, 0.09, 0.4, -0.075, 0.045, 0.095, 0.5, -0.05, 0.03, 0.08,
				0.62, -0.1, 0.02, 0.1, 0.82, -0.105, 0.025, 0.1, 0.94, -0.01, 0, 0.01, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, 8, -12, 62, 0.4, 10, -14, 66, 0.5, 4, 10, 20, 0.62, 2, 42, -28, 0.82, 4, 44, -30,
				0.94, 0, 2, -2, 1, 0, 0, 0],
			"ev": [0.04, "cloth", 0.5, "cloth", 0.92, "cloth"],
		},
	},
	"awp": {
		"draw": {
			"gp": [0, 0.03, -0.25, 0.1, 0.55, -0.01, 0.01, 0, 1, 0, 0, 0],
			"gr": [0, -40, 8, -15, 0.55, 3, -2, 2, 1, 0, 0, 0],
			"lp": [0, -0.06, -0.15, 0.08, 0.6, 0, 0, 0, 1, 0, 0, 0],
			"ev": [0.03, "draw"],
		},
		"bolt": {
			# Po strzale: prawa dłoń puszcza chwyt, unosi rączkę zamka, cofa ją, dosyła i wraca.
			"gp": [0, 0, 0, 0, 0.18, 0, 0, 0, 0.32, -0.07, 0.05, 0.03, 0.72, -0.07, 0.05, 0.03, 0.88, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.18, 0, 0, 0, 0.32, 4, -8, 18, 0.72, 4, -8, 18, 0.88, 0, 0, 0],
			"rw": [0, 0, 0, 0, 0.16, 0, 0, 0, 0.28, 1, 0, 0, 0.74, 1, 0, 0, 0.86, 0, 0, 0],
			"rp": [0, 0, 0, 0, 0.16, 0, 0, 0, 0.22, 0.045, 0.04, 0.0, 0.28, 0, 0, 0, 0.74, 0, 0, 0, 0.8, 0.045, 0.04, 0.0, 0.86, 0, 0, 0],
			"br": [0, 0, 0, 0, 0.3, 0, 0, 0, 0.37, 0, 0, 62, 0.62, 0, 0, 62, 0.69, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.38, 0, 0, 0, 0.47, 0, 0, 0.1, 0.53, 0, 0, 0.1, 0.61, 0, 0, 0],
			"fc": [0, 0, 0, 0, 0.15, 0.6, 0, 0, 0.26, 0, 0, 0, 0.75, 0, 0, 0, 0.8, 0.6, 0, 0, 0.88, 0, 0, 0],
			"ev": [0.34, "awp_bolt_up", 0.46, "awp_bolt_back", 0.6, "awp_bolt_fwd"],
		},
		"reload": {
			# Lewa dłoń wymienia magazynek, potem prawa przeładowuje zamek.
			"gp": [0, 0, 0, 0, 0.1, -0.02, 0.025, 0.02, 0.5, -0.025, 0.03, 0.02, 0.6, -0.04, 0.035, 0.02, 0.68, -0.07, 0.05, 0.03,
				0.94, -0.07, 0.05, 0.03, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.1, 6, 5, -20, 0.5, 7, 6, -22, 0.6, 4, 0, 0, 0.68, 4, -8, 18, 0.94, 4, -8, 18, 1, 0, 0, 0],
			"lw": [0, 0, 0, 0, 0.05, 0, 0, 0, 0.145, 1, 0, 0, 0.555, 1, 0, 0, 0.66, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.04, 0, -0.012, 0, 0.07, -0.01, -0.045, 0.0, 0.1, -0.045, -0.085, 0.02, 0.13, -0.02, -0.03, 0.0, 0.145, 0, 0, 0,
				0.2, 0, -0.012, 0, 0.24, 0, -0.035, 0, 0.32, 0.01, -0.26, 0.05, 0.42, 0.01, -0.28, 0.05, 0.48, 0, -0.06, 0, 0.52, 0, -0.02, 0,
				0.555, 0, 0, 0, 0.58, -0.02, -0.04, 0, 0.6, -0.045, -0.085, 0.02, 0.63, -0.012, -0.035, 0, 0.65, 0, -0.01, 0, 0.67, 0, 0, 0],
			"s_mag": [0, 0, 0, 0, 0.135, 0, 0, 0, 0.145, 1, 0, 0, 0.28, 1, 0, 0, 0.29, 1, 1, 0, 0.4, 1, 1, 0, 0.41, 1, 0, 0,
				0.555, 1, 0, 0, 0.565, 0, 0, 0],
			"rw": [0, 0, 0, 0, 0.66, 0, 0, 0, 0.72, 1, 0, 0, 0.92, 1, 0, 0, 0.98, 0, 0, 0],
			"rp": [0, 0, 0, 0, 0.66, 0, 0, 0, 0.69, 0.045, 0.04, 0, 0.72, 0, 0, 0, 0.92, 0, 0, 0, 0.95, 0.045, 0.04, 0, 0.98, 0, 0, 0],
			"br": [0, 0, 0, 0, 0.72, 0, 0, 0, 0.76, 0, 0, 62, 0.88, 0, 0, 62, 0.92, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.76, 0, 0, 0, 0.81, 0, 0, 0.1, 0.84, 0, 0, 0.1, 0.88, 0, 0, 0],
			"fc": [0, 0, 0, 0, 0.04, 0, 0, 0, 0.065, 0, 0.85, 0, 0.13, 0, 0.75, 0, 0.15, 0, 0, 0, 0.555, 0, 0, 0, 0.58, 0, 0.85, 0,
				0.64, 0, 0.7, 0, 0.66, 0.6, 0.2, 0, 0.68, 0.6, 0, 0, 0.72, 0, 0, 0, 0.92, 0, 0, 0, 0.95, 0.5, 0, 0, 0.99, 0, 0, 0],
			"ev": [0.04, "reload_out", 0.55, "reload_in", 0.75, "awp_bolt_up", 0.8, "awp_bolt_back", 0.87, "awp_bolt_fwd"],
		},
	},
	"p2000": {
		"draw": {
			"gp": [0, 0.03, -0.16, 0.06, 0.5, 0, 0.008, 0, 1, 0, 0, 0],
			"gr": [0, -45, 10, -30, 0.5, 5, -2, 3, 1, 0, 0, 0],
			"lp": [0, -0.08, -0.2, 0.1, 0.55, 0, 0, 0, 1, 0, 0, 0],
			"ev": [0.02, "draw"],
		},
		"reload": {
			# Stary magazynek wypada, lewa dłoń wsuwa nowy, potem chwyta zamek od góry (palce po prawej,
			# kciuk po lewej), przeciąga go do tyłu i puszcza – zamek sam wraca do przodu.
			"gp": [0, 0, 0, 0, 0.08, -0.01, -0.01, 0.02, 0.6, -0.01, -0.015, 0.02, 0.66, -0.008, -0.006, 0.018,
				0.72, -0.012, 0.004, 0.012, 0.88, -0.012, 0.004, 0.012, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.08, 4, 10, 22, 0.3, 6, 12, 26, 0.6, 6, 10, 24, 0.66, 4, 6, 14, 0.74, 8, -10, 16,
				0.86, 8, -10, 16, 0.94, 0, 0, 0, 1, 0, 0, 0],
			"mp": [0, 0, 0, 0, 0.1, 0, 0, 0, 0.2, 0, -0.3, 0.075, 0.45, 0, -0.3, 0.075, 0.46, 0, 0, 0],
			"s_mag": [0, 0, 0, 0, 0.2, 0, 1, 0, 0.46, 1, 0, 0, 0.68, 0, 0, 0],
			"lw": [0, 0, 0, 0, 0.12, 0, 0, 0, 0.3, 1, 0, 0, 0.66, 1, 0, 0, 0.7, 0, 0, 0, 0.72, 0, 0.35, 0, 0.77, 0, 1, 0,
				0.84, 0, 1, 0, 0.9, 0, 0.3, 0, 0.95, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.12, -0.02, -0.08, 0.03, 0.28, -0.02, -0.3, 0.08, 0.46, 0, -0.3, 0.08, 0.58, 0, -0.06, 0.02,
				0.64, 0, -0.012, 0.004, 0.68, 0, 0, 0, 0.72, -0.055, 0.0, 0.012, 0.75, -0.035, 0.02, 0.006, 0.775, 0, 0.004, 0,
				0.79, 0, 0, 0, 0.825, 0, 0, 0.032, 0.845, 0, 0.006, 0.042, 0.87, -0.04, 0.02, 0.03, 0.9, -0.06, -0.01, 0.01,
				0.95, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.79, 0, 0, 0, 0.825, 0, 0, 0.032, 0.835, 0, 0, 0.032, 0.85, 0, 0, 0],
			"fc": [0, 0, 0, 0, 0.66, 0, 0, 0, 0.7, 0, 0.6, 0, 0.76, 0, 0.5, 0, 0.785, 0, 0, 0, 0.835, 0, 0, 0, 0.85, 0, 0.6, 0,
				0.9, 0, 0.4, 0, 0.95, 0, 0, 0],
			"ev": [0.06, "reload_out", 0.66, "reload_in", 0.81, "bolt_back", 0.84, "bolt_fwd"],
		},
		"inspect": {
			"gp": [0, 0, 0, 0, 0.12, -0.05, 0.03, 0.06, 0.4, -0.05, 0.035, 0.065, 0.52, -0.07, 0.03, 0.07,
				0.8, -0.075, 0.03, 0.07, 0.93, 0, 0, 0.01, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, 10, -20, 75, 0.4, 12, -22, 78, 0.52, 5, 25, -20, 0.62, 5, 40, -50, 0.8, 6, 42, -52,
				0.93, 0, 2, 0, 1, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.08, -0.04, -0.12, 0.06, 0.15, -0.06, -0.3, 0.12, 0.85, -0.06, -0.3, 0.12, 0.95, 0, 0, 0, 1, 0, 0, 0],
			"ev": [0.04, "cloth", 0.52, "cloth"],
		},
	},
	"he": {
		"draw": {
			"gp": [0, 0.02, -0.2, 0.05, 0.6, 0, 0.005, 0, 1, 0, 0, 0],
			"gr": [0, -30, 0, -20, 0.6, 3, 0, 2, 1, 0, 0, 0],
			"ev": [0.05, "draw"],
		},
		"prime": {
			# Lewa dłoń wyciąga zawleczkę, prawa odchyla granat do rzutu i czeka na puszczenie przycisku.
			"gp": [0, 0, 0, 0, 0.5, -0.01, 0.01, 0, 1, 0.035, 0.05, 0.05],
			"gr": [0, 0, 0, 0, 0.5, 2, 0, 4, 1, 22, -6, -12],
			"lw": [0, 0, 0, 0, 0.42, 0, 1, 0, 1, 0, 1, 0],
			"lp": [0, 0, 0, 0, 0.3, 0.03, 0.08, 0.0, 0.42, 0, 0, 0, 0.55, 0, 0, 0, 0.75, -0.05, -0.07, -0.02, 1, -0.07, -0.17, -0.06],
			"fc": [0, 0, 0, 0, 0.3, 0, 0.6, 0, 0.42, 0, 0, 0],
			"s_pin": [0, 0, 0, 0, 0.55, 0, 0, 0, 0.56, 1, 0, 0],
			"ev": [0.5, "pin"],
			"hold": [],
		},
		"throw": {
			"gp": [0, 0.035, 0.05, 0.05, 0.25, -0.03, 0.03, -0.06, 0.4, -0.06, -0.08, -0.04, 1, -0.06, -0.42, 0.0],
			"gr": [0, 22, -6, -12, 0.25, -30, 4, 10, 0.4, -45, 6, 16, 1, -60, 0, 20],
			"lw": [0, 0, 1, 0, 1, 0, 1, 0],
			"lp": [0, -0.07, -0.17, -0.06, 0.5, -0.1, -0.28, 0.0, 1, -0.12, -0.45, 0.05],
			"s_pin": [0, 1, 0, 0, 1, 1, 0, 0],
			"s_nade": [0, 0, 0, 0, 0.27, 0, 0, 0, 0.28, 1, 0, 0],
			"fc": [0, 0, 0, 0, 0.26, 0, 0, 0, 0.32, 0.8, 0, 0],
			"hold": [],
		},
		"inspect": {
			"gp": [0, 0, 0, 0, 0.2, -0.03, 0.03, 0.02, 0.8, -0.03, 0.03, 0.02, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.2, 10, 30, 15, 0.5, 12, -25, -10, 0.8, 10, 30, 15, 1, 0, 0, 0],
			"ev": [0.05, "cloth"],
		},
	},
	"knife": {
		"draw": {
			"gp": [0, 0.03, -0.2, 0.05, 0.35, 0, 0.01, 0, 0.6, 0, 0, 0, 1, 0, 0, 0],
			"gr": [0, -30, 0, -25, 0.35, 4, 0, 4, 1, 0, 0, 0],
			"kr": [0, -360, 0, 0, 0.1, -340, 0, 0, 0.55, -8, 0, 0, 0.68, 0, 0, 0],
			"fc": [0, 0.55, 0, 0, 0.55, 0.55, 0, 0, 0.7, 0, 0, 0],
			"fp": [0, 0, -0.2, 0.05, 0.5, 0, 0, 0, 1, 0, 0, 0],
			"ev": [0.05, "draw", 0.3, "knife_spin"],
		},
		"slash_a": {
			# Szybkie cięcie od dołu do góry w lewo; karambit na chwilę wylatuje poza ekran i wraca od dołu.
			"gp": [0, 0, 0, 0, 0.12, 0.04, -0.06, 0.01, 0.3, -0.14, 0.05, -0.015, 0.45, -0.6, 0.22, -0.02, 0.6, -0.55, -0.3, 0.0,
				0.8, 0.02, -0.2, 0.01, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, -10, -10, -20, 0.3, 15, 15, 35, 0.45, 25, 25, 60, 0.6, 10, 10, 30, 0.8, -12, 0, -5, 1, 0, 0, 0],
			"fp": [0, 0, 0, 0, 0.2, 0, -0.02, 0, 0.5, 0.02, -0.04, 0, 1, 0, 0, 0],
		},
		"slash_b": {
			# Cięcie od dołu do góry w prawo (na zmianę z poprzednim).
			"gp": [0, 0, 0, 0, 0.12, -0.06, -0.06, 0.01, 0.32, 0.1, 0.06, -0.015, 0.45, 0.24, 0.15, -0.02, 0.7, 0.08, -0.12, 0.0,
				1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, -8, 10, 15, 0.32, 20, -15, -35, 0.45, 28, -22, -50, 0.7, -5, -5, -10, 1, 0, 0, 0],
			"fp": [0, 0, 0, 0, 0.2, 0, -0.02, 0, 0.5, 0.0, -0.03, 0, 1, 0, 0, 0],
		},
		"stab": {
			# Mocny cios: zamach w dół, potem hak od dołu do góry przez środek ekranu, powrót od dołu.
			"gp": [0, 0, 0, 0, 0.22, 0.02, -0.12, 0.03, 0.4, -0.07, 0.06, -0.02, 0.5, -0.11, 0.3, -0.02, 0.68, -0.05, -0.32, 0.0,
				0.88, 0, -0.06, 0, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.22, -25, 0, -10, 0.4, 30, 10, 20, 0.5, 55, 15, 30, 0.68, -10, 0, 0, 0.88, -4, 0, 0, 1, 0, 0, 0],
			"fp": [0, 0, 0, 0, 0.25, 0, -0.03, 0, 0.6, 0, -0.05, 0, 1, 0, 0, 0],
		},
		"inspect": {
			# Szybkie obroty na palcu, potem obrócenie pięści, żeby pokazać ostrze.
			"gp": [0, 0, 0, 0, 0.08, -0.02, 0.03, 0, 0.45, -0.02, 0.03, 0, 0.55, -0.04, 0.02, 0.02, 0.85, -0.04, 0.02, 0.02, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.08, 5, 0, 5, 0.45, 5, 0, 5, 0.55, -18, -32, -22, 0.85, -20, -36, -25, 1, 0, 0, 0],
			"kr": [0, 0, 0, 0, 0.1, 0, 0, 0, 0.45, 1080, 0, 0, 1, 1080, 0, 0],
			"fc": [0, 0, 0, 0, 0.08, 0, 0, 0, 0.11, 0.55, 0, 0, 0.42, 0.55, 0, 0, 0.47, 0, 0, 0],
			"ev": [0.12, "knife_spin", 0.24, "knife_spin", 0.36, "knife_spin", 0.55, "cloth"],
		},
	},
}

var weapon_id := ""
var model: Node3D
var mag: Node3D
var mag_rest := Transform3D.IDENTITY
var bolt: Node3D
var pin: Node3D
var pin_rest := Transform3D.IDENTITY
var flash: MeshInstance3D
var sleeve_color := Color(0.2, 0.25, 0.35)
var glove_mat_id := "glove_ct"

var _sway_node: Node3D
var _anim_node: Node3D
var _grip_node: Node3D
## Wolna lewa dłoń (przy nożu) – nie obraca się razem z prawą ręką.
var _free_node: Node3D
var _bare_arms := false
## Ostatnie wygięcie nadgarstków w stopniach przed ograniczeniem (do strojenia chwytów).
var wrist_bend := {"r": 0.0, "l": 0.0}
var _rhand: HandModel
var _lhand: HandModel
var _arms := {}
var _rh := Transform3D.IDENTITY
var _rh_bolt := Transform3D.IDENTITY
var _has_rbolt := false
var _lh := Transform3D.IDENTITY
var _lh_mag := Transform3D.IDENTITY
var _lh_bolt := Transform3D.IDENTITY
var _lh_free := Transform3D.IDENTITY
var _has_left := false
var _free_left := false
var _pose_r := "rifle_grip"
var _pose_rbolt := "rifle_grip"
var _pose_l := "handguard"
var _pose_bolt := "pinch"
var _mag_axis := Vector3.DOWN

var _anim := ""
var _anim_t := 0.0
var _anim_len := 1.0
var _anim_def: Dictionary = {}
var _ev_done := 0

var _kick := 0.0
var _kick_side := 0.0
var _bolt_kick := 0.0
var _sway := Vector2.ZERO
var _bob := 0.0
var _idle := 0.0
var _flash_t := 0.0
var _land := 0.0
var _swing_side := 1.0
## Lecące łuski: [węzeł, prędkość, obrót, czas, czy zagrał dźwięk].
var _shells: Array = []

static var _parsed := {}
## Kopie materiałów z własnym polem widzenia (oryginały są wspólne z modelami postaci).
static var _fov_mats := {}
## Aktualne ułożenie broni (kopia RIGS dla tej broni).
var rig: Dictionary = {}


func _ready() -> void:
	scale = Vector3.ONE * SCALE
	_sway_node = Node3D.new()
	_sway_node.name = "Sway"
	add_child(_sway_node)
	_anim_node = Node3D.new()
	_anim_node.name = "Anim"
	_sway_node.add_child(_anim_node)
	# Stałe ułożenie broni w dłoni (RIGS.rot). Animacje obracają węzeł wyżej, więc ich osie
	# są zawsze zgodne z ekranem (x – w prawo, y – w górę), niezależnie od chwytu.
	_grip_node = Node3D.new()
	_grip_node.name = "Grip"
	_anim_node.add_child(_grip_node)
	var sleeve := WeaponModels.team_mat(sleeve_color)
	var glove := WeaponModels.mat(glove_mat_id)
	# Terroryści: rękawice bez palców i gołe przedramiona (rękawy podwinięte), jak w CS.
	_bare_arms = glove_mat_id == "glove_t"
	var skin: Material = WeaponModels.mat("skin") if _bare_arms else null
	var knuckles: Material = WeaponModels.mat("knuckle") if glove_mat_id == "glove_ct" else null
	_rhand = HandModel.new()
	_rhand.name = "RightHand"
	_grip_node.add_child(_rhand)
	_rhand.build(false, glove, glove, false, knuckles, skin)
	_lhand = HandModel.new()
	_lhand.name = "LeftHand"
	_grip_node.add_child(_lhand)
	_lhand.build(true, glove, glove, false, knuckles, skin)
	_free_node = Node3D.new()
	_free_node.name = "FreeHand"
	_sway_node.add_child(_free_node)
	for side in ["r", "l"]:
		if _bare_arms:
			_arms[side + "_fore"] = MeshKit.inst(self, MeshKit.sleeve_unit(0.0265, 0.039, 0.0, 22), skin)
			_arms[side + "_cuff"] = MeshKit.inst(self, MeshKit.sleeve_unit(0.047, 0.051, 0.09, 20, 8), sleeve)
		else:
			_arms[side + "_fore"] = MeshKit.inst(self, MeshKit.sleeve_unit(0.0335, 0.047, 0.055, 22), sleeve)
			_arms[side + "_cuff"] = MeshKit.inst(self, MeshKit.sleeve_unit(0.0372, 0.037, 0.03, 22, 6), sleeve)
		_arms[side + "_upper"] = MeshKit.inst(self, MeshKit.sleeve_unit(0.05, 0.056, 0.04, 16), sleeve)
		_arms[side + "_elbow"] = MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.05, 0.05, 0.05), 14), sleeve)
	_set_no_shadows(self)
	_use_vm_fov(self)


static func rig_for(id: String) -> Dictionary:
	if RIGS.has(id):
		return RIGS[id]
	return RIGS.get(BASE.get(id, "knife"), RIGS["knife"])


func set_weapon(id: String, draw_time: float) -> void:
	weapon_id = id
	if model:
		model.queue_free()
	model = WeaponModels.build(id)
	_grip_node.add_child(model)
	_rh = model.get_meta("rh")
	_has_rbolt = model.has_meta("rh_bolt")
	_rh_bolt = model.get_meta("rh_bolt", _rh)
	_has_left = model.has_meta("lh")
	_lh = model.get_meta("lh", Transform3D.IDENTITY)
	_lh_mag = model.get_meta("lh_mag", _lh)
	_lh_bolt = model.get_meta("lh_bolt", _lh)
	_pose_r = model.get_meta("pose_r", "rifle_grip")
	_pose_rbolt = model.get_meta("pose_rbolt", _pose_r)
	_pose_l = model.get_meta("pose_l", "handguard")
	_pose_bolt = model.get_meta("pose_bolt", "pinch")
	_mag_axis = model.get_meta("mag_axis", Vector3.DOWN)
	mag = model.get_node_or_null("Mag")
	if mag:
		mag_rest = mag.transform
	bolt = model.get_node_or_null("Bolt")
	pin = model.get_node_or_null("Pin")
	if pin:
		pin_rest = pin.transform
	flash = null
	if id != "knife" and not WeaponData.is_nade(id):
		flash = _make_flash()
		(model.find_child("Muzzle", true, false) as Node3D).add_child(flash)
	_rhand.set_pose(_pose_r)
	rig = rig_for(id).duplicate()
	# Wolna lewa dłoń (nóż): przypięta do widoku, a nie do broni.
	_free_left = not _has_left and rig.has("lh_free")
	var want_parent: Node3D = _free_node if _free_left else _grip_node
	if _lhand.get_parent() != want_parent:
		_lhand.get_parent().remove_child(_lhand)
		want_parent.add_child(_lhand)
	if _free_left:
		var f: Array = rig["lh_free"]
		_lh_free = WeaponModels.hand_at(f[0], f[1], f[2])
		_lhand.set_pose("loose")
	else:
		_lhand.set_pose(_pose_l)
	_lhand.visible = _has_left or _free_left
	_set_no_shadows(model)
	_use_vm_fov(model)
	_sway_node.position = rig["pos"]
	_grip_node.rotation_degrees = rig["rot"]
	_play("draw", maxf(draw_time, 0.05) if id != "knife" else maxf(draw_time * 1.6, 0.9))
	animate(0.0, 0.0, true, 0.0)


func _make_flash() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Effects.radial_texture(Color(1.0, 0.85, 0.5, 1.0), Color(1.0, 0.45, 0.1, 0.0))
	m.use_fov_override = true
	m.fov_override = vm_fov
	mi.material_override = m
	mi.position = Vector3(0, 0, -0.04)
	mi.visible = false
	return mi


## Podmienia materiały na kopie z polem widzenia VM_FOV.
func _use_vm_fov(n: Node) -> void:
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		var m := gi.material_override as BaseMaterial3D
		if m and not m.use_fov_override:
			var key := m.get_instance_id()
			if not _fov_mats.has(key):
				var d := m.duplicate() as BaseMaterial3D
				d.use_fov_override = true
				d.fov_override = vm_fov
				_fov_mats[key] = d
			gi.material_override = _fov_mats[key]
	for c in n.get_children():
		_use_vm_fov(c)


## Zmienia pole widzenia broni we wszystkich materiałach widoku z pierwszej osoby.
static func set_vm_fov(fov: float) -> void:
	vm_fov = clampf(fov, 45.0, 68.0)
	for d in _fov_mats.values():
		(d as BaseMaterial3D).fov_override = vm_fov


## Włącza/wyłącza własne pole widzenia broni (np. do zbliżeń z innej kamery).
static func set_vm_fov_enabled(on: bool) -> void:
	for d in _fov_mats.values():
		(d as BaseMaterial3D).use_fov_override = on


func _set_no_shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_no_shadows(c)


# --- Klatki kluczowe -----------------------------------------------------------------

## Definicja animacji (z bronią bazową, gdy broń nie ma własnej).
static func _get_def(id: String, anim_name: String) -> Dictionary:
	var key := id + "/" + anim_name
	if _parsed.has(key):
		return _parsed[key]
	var src_id := id
	while not (ANIMS.get(src_id, {}) as Dictionary).has(anim_name) and BASE.has(src_id):
		src_id = BASE[src_id]
	var out := {}
	var src: Dictionary = ANIMS.get(src_id, {}).get(anim_name, {})
	for track in src:
		var flat: Array = src[track]
		if track == "hold":
			out[track] = true
			continue
		if track == "ev":
			var evs := []
			for i in range(0, flat.size(), 2):
				evs.append([float(flat[i]), str(flat[i + 1])])
			out[track] = evs
			continue
		var keys := []
		for i in range(0, flat.size(), 4):
			keys.append([float(flat[i]), Vector3(float(flat[i + 1]), float(flat[i + 2]), float(flat[i + 3]))])
		out[track] = keys
	_parsed[key] = out
	return out


## Wartość toru w chwili u (0..1). Interpolacja Catmulla-Roma (płynny ruch przez klatki).
static func _sample(keys: Array, u: float, step := false) -> Vector3:
	var n := keys.size()
	if n == 0:
		return Vector3.ZERO
	if u <= float(keys[0][0]):
		return keys[0][1]
	if u >= float(keys[n - 1][0]):
		return keys[n - 1][1]
	var i := 0
	while i < n - 2 and u > float(keys[i + 1][0]):
		i += 1
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var p0: Vector3 = keys[i][1]
	var p1: Vector3 = keys[i + 1][1]
	if step:
		return p0
	var span := maxf(t1 - t0, 0.0001)
	var f := (u - t0) / span
	var m0 := Vector3.ZERO
	var m1 := Vector3.ZERO
	if i > 0:
		m0 = (p1 - (keys[i - 1][1] as Vector3)) / maxf(t1 - float(keys[i - 1][0]), 0.0001) * span
	if i + 2 < n:
		m1 = ((keys[i + 2][1] as Vector3) - p0) / maxf(float(keys[i + 2][0]) - t0, 0.0001) * span
	var f2 := f * f
	var f3 := f2 * f
	return p0 * (2.0 * f3 - 3.0 * f2 + 1.0) + m0 * (f3 - 2.0 * f2 + f) + p1 * (-2.0 * f3 + 3.0 * f2) + m1 * (f3 - f2)


func _track(track: String, u: float) -> Vector3:
	if _anim == "" or not _anim_def.has(track):
		return Vector3.ZERO
	return _sample(_anim_def[track], u, track.begins_with("s_"))


func _play(anim_name: String, length: float) -> void:
	_anim_def = _get_def(weapon_id, anim_name)
	if _anim_def.is_empty():
		_anim = ""
		return
	_anim = anim_name
	_anim_t = 0.0
	_anim_len = maxf(length, 0.05)
	_ev_done = 0


func _stop_anim() -> void:
	_anim = ""
	_anim_def = {}


# --- Zdarzenia ----------------------------------------------------------------

func on_fire(kick: float) -> void:
	_kick = minf(_kick + kick, 1.6)
	_kick_side = randf_range(-1.0, 1.0)
	_bolt_kick = 1.0
	if _anim == "inspect":
		_stop_anim()
	if flash:
		flash.visible = true
		flash.rotation.z = randf() * TAU
		flash.scale = Vector3.ONE * randf_range(0.8, 1.25) * (1.5 if weapon_id == "awp" or weapon_id == "deagle" else 1.0)
		_flash_t = 0.045
	if weapon_id == "awp":
		# Przeładowanie zamka po każdym strzale (łuska wylatuje przy cofnięciu zamka).
		_play("bolt", float(WeaponData.get_weapon("awp")["cycle"]))
	else:
		_eject_shell()


## Łuska wylatuje w prawo i do góry z okna wyrzutowego, kręci się i spada poza ekran.
func _eject_shell() -> void:
	if model == null or not SHELLS.has(weapon_id):
		return
	var e := model.find_child("Eject", true, false) as Node3D
	if e == null:
		return
	var spec: Array = SHELLS[weapon_id]
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.tube(float(spec[0]), -float(spec[1]) * 0.5, float(spec[1]) * 0.5, 8)
	mi.material_override = WeaponModels.mat("brass")
	add_child(mi)
	_use_vm_fov(mi)
	_set_no_shadows(mi)
	var inv := global_transform.affine_inverse()
	var et := inv * e.global_transform
	mi.transform = Transform3D(et.basis.orthonormalized() * Basis(Vector3.UP, PI * 0.5), et.origin)
	var gb := (inv * model.global_transform).basis.orthonormalized()
	var vel := gb * Vector3(randf_range(1.7, 2.3), randf_range(0.9, 1.3), randf_range(-0.05, 0.2))
	var spin := Vector3(randf_range(-25, 25), randf_range(-35, 35), randf_range(-25, 25))
	_shells.append([mi, vel, spin, 0.0, false])
	while _shells.size() > 12:
		(_shells.pop_front()[0] as Node).queue_free()


func _update_shells(delta: float) -> void:
	var i := 0
	while i < _shells.size():
		var sh: Array = _shells[i]
		var mi: MeshInstance3D = sh[0]
		sh[3] = float(sh[3]) + delta
		var v: Vector3 = sh[1]
		v.y -= 9.0 * delta
		sh[1] = v
		mi.position += v * delta
		mi.rotation += (sh[2] as Vector3) * delta
		if not sh[4] and float(sh[3]) > 0.5:
			sh[4] = true
			Sfx.play_2d("shell", -22.0, randf_range(0.85, 1.2))
		if float(sh[3]) > 0.8:
			mi.queue_free()
			_shells.remove_at(i)
			continue
		i += 1


func on_reload(duration: float) -> void:
	_play("reload", duration)


func cancel_reload() -> void:
	if _anim == "reload" or _anim == "bolt":
		_stop_anim()
	if mag:
		mag.transform = mag_rest
		mag.visible = true


func on_knife(kind: int) -> void:
	if kind == 1:
		_play("stab", 0.75)
	else:
		_swing_side = -_swing_side
		_play("slash_a" if _swing_side > 0.0 else "slash_b", 0.42)


func on_nade_prime() -> void:
	_play("prime", Player.PIN_TIME + 0.12)


func on_nade_throw() -> void:
	_play("throw", 0.42)


func on_inspect() -> void:
	if _anim == "" or _anim == "inspect":
		_play("inspect", float(rig.get("inspect", 3.0)))


func is_busy() -> bool:
	return _anim != "" and _anim != "inspect"


func on_land(strength: float) -> void:
	_land = minf(_land + strength, 1.0)


func add_sway(rel: Vector2) -> void:
	_sway += rel * 0.0009
	_sway = _sway.limit_length(0.12)


# --- Animacja (wywoływana co klatkę przez gracza) --------------------------------

func animate(delta: float, speed_frac: float, on_floor: bool, crouch: float) -> void:
	if model == null:
		return
	var pos: Vector3 = rig["pos"]
	var rot := Vector3.ZERO

	# Oddech, gdy stoimy.
	_idle += delta
	pos.y += sin(_idle * 1.7) * 0.0018
	rot.x += sin(_idle * 1.7 + 0.6) * 0.004

	# Kołysanie przy chodzeniu (ósemka jak w CS).
	if on_floor and speed_frac > 0.05:
		_bob += delta * (5.0 + 6.0 * speed_frac)
	var amp := 0.013 * speed_frac * (1.0 if on_floor else 0.3)
	pos.x += sin(_bob) * amp
	pos.y -= absf(cos(_bob)) * amp * 0.9
	rot.z += sin(_bob) * amp * 1.6
	rot.y += sin(_bob) * amp * 0.8

	# Opóźnienie broni za ruchem myszy.
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	pos.x -= _sway.x * 0.15
	pos.y += _sway.y * 0.12
	rot.y -= _sway.x * 0.6
	rot.x -= _sway.y * 0.5
	rot.z -= _sway.x * 0.25

	# Kucanie: broń lekko bliżej środka.
	pos.y += crouch * 0.006
	pos.x -= crouch * 0.012
	rot.z += crouch * 0.05

	# Lądowanie po skoku.
	_land = move_toward(_land, 0.0, delta * 4.0)
	pos.y -= sin(_land * PI) * 0.025
	rot.x -= sin(_land * PI) * 0.06

	# Odrzut po strzale.
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
	pos.z += _kick * 0.035
	pos.y += _kick * 0.006
	rot.x += _kick * 0.09
	rot.z += _kick * _kick_side * 0.02
	_bolt_kick = move_toward(_bolt_kick, 0.0, delta / 0.075)

	_sway_node.position = pos
	_sway_node.rotation = rot

	# Klatki kluczowe.
	var u := 0.0
	if _anim != "":
		_anim_t += delta
		u = clampf(_anim_t / _anim_len, 0.0, 1.0)
		if _anim_def.has("ev"):
			var evs: Array = _anim_def["ev"]
			while _ev_done < evs.size() and u >= float(evs[_ev_done][0]):
				_play_event(str(evs[_ev_done][1]))
				_ev_done += 1
	_anim_node.position = _track("gp", u)
	_anim_node.rotation_degrees = _track("gr", u)

	# Zamek / suwadło (przed dłońmi, bo prawa dłoń AWP trzyma rączkę zamka).
	if bolt:
		var back := _track("bp", u).z
		if weapon_id == "ak47" or weapon_id == "m4a4":
			back += _bolt_kick * 0.05
		elif weapon_id == "p2000" or weapon_id == "glock" or weapon_id == "deagle":
			back += _bolt_kick * (0.03 if weapon_id == "deagle" else 0.022)
		bolt.position = Vector3(0, 0, back)
		bolt.rotation_degrees = Vector3(0, 0, _track("br", u).z)

	# Prawa dłoń (przy AWP może przejść na gałkę zamka) i karambit.
	var fc := _track("fc", u)
	var rw := clampf(_track("rw", u).x, 0.0, 1.0)
	var rt := _rh
	if _has_rbolt and bolt and rw > 0.0:
		rt = _rh.interpolate_with(bolt.transform * _rh_bolt, rw)
	rt.origin += _track("rp", u)
	_rhand.transform = rt
	_rhand.blend_pose(_pose_r, _pose_rbolt, rw, fc.x)
	if weapon_id == "knife":
		var kr := _track("kr", u)
		model.transform = Transform3D(Basis.from_euler(kr * (PI / 180.0)), _track("kp", u))
	else:
		model.transform = Transform3D.IDENTITY
	if WeaponData.is_nade(weapon_id):
		# Granat znika z dłoni w chwili rzutu.
		var sn := _track("s_nade", u)
		for c in model.get_children():
			if c != pin and c is Node3D:
				(c as Node3D).visible = sn.x < 0.5

	# Lewa dłoń.
	if _has_left:
		var lw := _track("lw", u)
		var lt := _lh.interpolate_with(_lh_mag, clampf(lw.x, 0.0, 1.0))
		lt = lt.interpolate_with(_lh_bolt, clampf(lw.y, 0.0, 1.0))
		var lr := _track("lr", u) * (PI / 180.0)
		lt.basis = lt.basis * Basis.from_euler(lr)
		lt.origin += _track("lp", u)
		_lhand.transform = lt
		var pose_b := "mag" if lw.x >= lw.y else _pose_bolt
		_lhand.blend_pose(_pose_l, pose_b, maxf(lw.x, lw.y), fc.y)
		_lhand.visible = true
	elif _free_left:
		var ft := _lh_free
		ft.origin += _track("fp", u)
		_lhand.transform = ft
		_lhand.blend_pose("loose", "loose", 0.0, fc.y)
		_lhand.visible = true
	else:
		_lhand.visible = false

	# Magazynek.
	if mag:
		var sm := _track("s_mag", u)
		if sm.x > 0.5 and _has_left:
			mag.transform = _lhand.transform * _lh_mag.affine_inverse() * mag_rest
		else:
			var mp := _track("mp", u)
			mag.transform = Transform3D(mag_rest.basis, mag_rest.origin + mp)
		mag.visible = sm.y < 0.5
	# Zawleczka granatu w lewej dłoni.
	if pin:
		var sp := _track("s_pin", u)
		if sp.x > 0.5 and _has_left:
			pin.transform = _lhand.transform * _lh_bolt.affine_inverse() * pin_rest
		else:
			pin.transform = pin_rest

	if _anim != "" and _anim_t >= _anim_len and not _anim_def.has("hold"):
		_stop_anim()

	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and flash:
			flash.visible = false
	_update_shells(delta)

	_update_arms()


func _play_event(ev: String) -> void:
	match ev:
		"cloth":
			Sfx.play_2d("cloth", -16.0, randf_range(0.9, 1.1))
		"knife_spin":
			Sfx.play_2d("knife_swing", -20.0, 1.35)
		"draw":
			Sfx.play_2d("draw", -12.0)
		"pin":
			pass
		"awp_bolt_back":
			Sfx.play_2d(ev, -8.0)
			_eject_shell()
		_:
			Sfx.play_2d(ev, -8.0)


# --- Ręce (odwrotna kinematyka dwóch kości) --------------------------------------------

func _update_arms() -> void:
	_solve_arm("r", _rhand, rig.get("sh_r", SHOULDER_R), rig.get("pole_r", Vector3(1.0, -0.6, 0.3)))
	var show_left := _lhand.visible
	for k in ["l_fore", "l_upper", "l_elbow", "l_cuff"]:
		(_arms[k] as Node3D).visible = show_left
	if show_left:
		_solve_arm("l", _lhand, rig.get("sh_l", SHOULDER_L), rig.get("pole_l", Vector3(-1.0, -0.8, 0.2)))


func _solve_arm(side: String, hand: HandModel, shoulder: Vector3, pole: Vector3) -> void:
	var hand_t := global_transform.affine_inverse() * hand.global_transform
	var wrist := hand_t * HandModel.wrist_local()
	var elbow := solve_ik(shoulder, wrist, UPPER_LEN, FORE_LEN, pole)
	# Nadgarstek nie wygina się bardziej niż MAX_WRIST od osi dłoni: przedramię idzie wtedy
	# bliżej przedłużenia dłoni, a ramię (poza ekranem) dopasowuje się do łokcia.
	var axis := hand_t.basis.z.normalized()
	var up := hand_t.basis.y.normalized()
	var d := (elbow - wrist).normalized()
	var ang := axis.angle_to(d)
	wrist_bend[side] = rad_to_deg(ang)
	# Odgięcie do grzbietu dłoni (jak przy trzymaniu łoża od spodu) może być większe.
	var dev := d - axis * d.dot(axis)
	var lim := MAX_WRIST
	if dev.length() > 0.0001:
		lim += MAX_WRIST_BACK * maxf(dev.normalized().dot(up), 0.0)
	if ang > lim:
		d = axis.slerp(d, lim / ang).normalized()
		elbow = wrist + d * FORE_LEN
	place_limb(_arms[side + "_fore"], wrist, elbow, up, Vector2(1.0, 0.8))
	place_limb(_arms[side + "_upper"], elbow, shoulder)
	if _bare_arms:
		# Podwinięty rękaw tuż przed łokciem.
		place_limb(_arms[side + "_cuff"], wrist + d * (FORE_LEN * 0.78), elbow + d * 0.02, up, Vector2(1.0, 0.86))
	else:
		place_limb(_arms[side + "_cuff"], wrist - d * 0.004, wrist + d * 0.034, up, Vector2(1.0, 0.8))
	(_arms[side + "_elbow"] as Node3D).position = elbow


## Zwraca pozycję łokcia. Gdy ręka nie sięga, przedramię zachowuje długość, a ramię się wydłuża.
static func solve_ik(shoulder: Vector3, wrist: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := wrist - shoulder
	var dist := d.length()
	if dist < 0.0001:
		return shoulder + pole.normalized() * l1
	var dir := d / dist
	if dist >= l1 + l2 - 0.001:
		var bend := (pole - dir * pole.dot(dir)).normalized() * 0.02
		return wrist - dir * l2 + bend
	dist = maxf(dist, absf(l1 - l2) + 0.001)
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var perp := pole - dir * pole.dot(dir)
	if perp.length() < 0.0001:
		perp = Vector3.DOWN
	return shoulder + dir * a + perp.normalized() * h


## Ustawia stożek kończyny (siatka od z=0 do z=-1) między punktami a i b.
## up – kierunek "góry" przekroju (np. grzbiet dłoni), sxy – spłaszczenie przekroju.
static func place_limb(mi: Node3D, a: Vector3, b: Vector3, up := Vector3.UP, sxy := Vector2.ONE) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.0001:
		return
	var dn := d / length
	if absf(dn.dot(up.normalized())) > 0.95:
		up = Vector3.UP if absf(dn.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(dn, up) * Basis.from_scale(Vector3(sxy.x, sxy.y, length)), a)


## Wylot lufy w świecie, tam gdzie widać go na ekranie (poprawka na węższe pole widzenia broni).
func muzzle_global() -> Vector3:
	if model:
		var m := model.find_child("Muzzle", true, false) as Node3D
		if m:
			var cam := get_parent() as Camera3D
			if cam == null:
				return m.global_position
			var p := cam.global_transform.affine_inverse() * m.global_position
			var k := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(vm_fov) * 0.5)
			return cam.global_transform * Vector3(p.x * k, p.y * k, p.z)
	return global_position
