class_name MeshKit
extends RefCounted
## Generator brył 3D w kodzie (bez plików z modelami):
## - profil 2D wyciągnięty na grubość z fazowanymi krawędziami (korpusy broni, kolby, buty),
## - bryły obrotowe (lufy, hełm, kończyny), kapsuły (palce), torus (pierścień karambitu),
## - ostrze z grzbietem, szlifem i ostrą krawędzią.
## Profil 2D podajemy jako punkty Vector2(z, y), czyli widok z boku. Przód broni to -z.
## Gotowe siatki są zapamiętywane, więc zmiana broni nie liczy ich od nowa.

static var _cache := {}


class Builder:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()

	func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
		# Godot rysuje przednią stronę trójkąta, gdy wierzchołki idą zgodnie z ruchem wskazówek
		# zegara. Kolejność ustawiamy sami na podstawie podanych normalnych.
		var g := (b - a).cross(c - a)
		if g.dot(na + nb + nc) > 0.0:
			verts.append(a)
			verts.append(c)
			verts.append(b)
			norms.append(na)
			norms.append(nc)
			norms.append(nb)
		else:
			verts.append(a)
			verts.append(b)
			verts.append(c)
			norms.append(na)
			norms.append(nb)
			norms.append(nc)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
		tri(a, b, c, na, nb, nc)
		tri(a, c, d, na, nc, nd)

	func commit() -> ArrayMesh:
		var m := ArrayMesh.new()
		if verts.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## Zwraca siatkę z pamięci albo tworzy ją funkcją maker.
static func cached(key: String, maker: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = maker.call()
	return _cache[key]


static func _p3(p: Vector2, x: float) -> Vector3:
	return Vector3(x, p.y, p.x)


static func _n3(n: Vector2) -> Vector3:
	return Vector3(0.0, n.y, n.x)


static func ccw(poly: PackedVector2Array) -> PackedVector2Array:
	var area := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		var r := poly.duplicate()
		r.reverse()
		return r
	return poly


# --- Profil wyciągnięty na grubość -------------------------------------------------

## poly – obrys w płaszczyźnie (z, y); hw – połowa grubości (oś X); bevel – szerokość fazy.
static func extrude(poly: PackedVector2Array, hw: float, bevel := 0.0, smooth_deg := 40.0) -> ArrayMesh:
	var b := Builder.new()
	add_extrude(b, poly, hw, bevel, smooth_deg)
	return b.commit()


static func add_extrude(b: Builder, poly_in: PackedVector2Array, hw: float, bevel := 0.0, smooth_deg := 40.0, x0 := 0.0) -> void:
	var poly := ccw(poly_in)
	var n := poly.size()
	if n < 3:
		return
	var en := PackedVector2Array()
	en.resize(n)
	for i in n:
		var d := (poly[(i + 1) % n] - poly[i]).normalized()
		en[i] = Vector2(d.y, -d.x)
	var cos_lim := cos(deg_to_rad(smooth_deg))
	var vn := PackedVector2Array()
	vn.resize(n)
	var smooth: Array[bool] = []
	for i in n:
		var p := en[(i - 1 + n) % n]
		var c := en[i]
		var s := p + c
		vn[i] = s.normalized() if s.length() > 0.001 else c
		smooth.append(p.dot(c) > cos_lim)
	bevel = minf(bevel, hw * 0.9)
	var inner := poly
	if bevel > 0.0:
		inner = PackedVector2Array()
		inner.resize(n)
		for i in n:
			var m := vn[i]
			var k := maxf(m.dot(en[i]), 0.35)
			inner[i] = poly[i] - m * (bevel / k)
	var tris := Geometry2D.triangulate_polygon(poly)
	var xi := hw - bevel
	for side in [1.0, -1.0]:
		var x: float = x0 + hw * side
		var nn := Vector3(side, 0, 0)
		for t in range(0, tris.size(), 3):
			b.tri(_p3(inner[tris[t]], x), _p3(inner[tris[t + 1]], x), _p3(inner[tris[t + 2]], x), nn, nn, nn)
	for i in n:
		var j := (i + 1) % n
		var na := _n3(vn[i] if smooth[i] else en[i])
		var nb := _n3(vn[j] if smooth[j] else en[i])
		b.quad(_p3(poly[i], x0 + xi), _p3(poly[j], x0 + xi), _p3(poly[j], x0 - xi), _p3(poly[i], x0 - xi), na, nb, nb, na)
		if bevel > 0.0:
			for side in [1.0, -1.0]:
				var sx := Vector3(side, 0, 0)
				var ba := (na + sx).normalized()
				var bb := (nb + sx).normalized()
				b.quad(_p3(poly[i], x0 + xi * side), _p3(poly[j], x0 + xi * side),
					_p3(inner[j], x0 + hw * side), _p3(inner[i], x0 + hw * side), ba, bb, bb, ba)


## Prostokąt z zaokrąglonymi rogami (w płaszczyźnie z, y).
static func rounded_rect(size_zy: Vector2, r: float, center := Vector2.ZERO, steps := 3) -> PackedVector2Array:
	var out := PackedVector2Array()
	var hx := size_zy.x * 0.5
	var hy := size_zy.y * 0.5
	r = minf(r, minf(hx, hy) * 0.95)
	var corners := [Vector2(hx - r, hy - r), Vector2(-hx + r, hy - r), Vector2(-hx + r, -hy + r), Vector2(hx - r, -hy + r)]
	for c in 4:
		var start := c * PI * 0.5
		for s in steps + 1:
			var a := start + (PI * 0.5) * float(s) / float(steps)
			out.append(center + corners[c] + Vector2(cos(a), sin(a)) * r)
	return out


## Zaokrąglony prostopadłościan: size = (x, y, z).
static func rbox(size: Vector3, r: float) -> Mesh:
	var key := "rbox_%s_%.4f" % [str(size), r]
	return cached(key, func():
		return extrude(rounded_rect(Vector2(size.z, size.y), r), size.x * 0.5, minf(r, size.x * 0.4), 50.0))


## Linia (ścieżka) pogrubiona do obrysu o szerokości w – np. kabłąk spustu.
static func stroke(path: PackedVector2Array, w: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := path.size()
	for i in n:
		var d := Vector2.ZERO
		if i > 0:
			d += (path[i] - path[i - 1]).normalized()
		if i < n - 1:
			d += (path[i + 1] - path[i]).normalized()
		d = d.normalized()
		var nn := Vector2(-d.y, d.x) * w * 0.5
		left.append(path[i] + nn)
		right.append(path[i] - nn)
	right.reverse()
	left.append_array(right)
	return left


static func bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / float(steps)
		var u := 1.0 - t
		out.append(p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t)
	return out


# --- Bryły obrotowe ------------------------------------------------------------------

## Bryła obrotowa wokół osi Z. profile: punkty Vector2(z, promień) w kolejności rosnącego z.
## basis/origin pozwalają obrócić i przesunąć bryłę (np. oś Y dla hełmu).
static func add_lathe(b: Builder, profile: PackedVector2Array, seg := 16, basis := Basis.IDENTITY,
		origin := Vector3.ZERO, smooth_deg := 40.0, scale_xy := Vector2.ONE) -> void:
	var n := profile.size()
	if n < 2:
		return
	var sn := PackedVector2Array()
	sn.resize(n - 1)
	for i in n - 1:
		var d := profile[i + 1] - profile[i]
		sn[i] = Vector2(-d.y, d.x).normalized()
	var cos_lim := cos(deg_to_rad(smooth_deg))
	for i in n - 1:
		var n0 := sn[i]
		var n1 := sn[i]
		if i > 0 and sn[i - 1].dot(sn[i]) > cos_lim:
			n0 = (sn[i - 1] + sn[i]).normalized()
		if i < n - 2 and sn[i + 1].dot(sn[i]) > cos_lim:
			n1 = (sn[i + 1] + sn[i]).normalized()
		var a := profile[i]
		var c := profile[i + 1]
		for s in seg:
			var t0 := TAU * float(s) / float(seg)
			var t1 := TAU * float(s + 1) / float(seg)
			var c0 := Vector2(cos(t0), sin(t0))
			var c1 := Vector2(cos(t1), sin(t1))
			var p00 := Vector3(a.y * c0.x * scale_xy.x, a.y * c0.y * scale_xy.y, a.x)
			var p01 := Vector3(a.y * c1.x * scale_xy.x, a.y * c1.y * scale_xy.y, a.x)
			var p10 := Vector3(c.y * c0.x * scale_xy.x, c.y * c0.y * scale_xy.y, c.x)
			var p11 := Vector3(c.y * c1.x * scale_xy.x, c.y * c1.y * scale_xy.y, c.x)
			var m00 := Vector3(n0.y * c0.x / scale_xy.x, n0.y * c0.y / scale_xy.y, n0.x).normalized()
			var m01 := Vector3(n0.y * c1.x / scale_xy.x, n0.y * c1.y / scale_xy.y, n0.x).normalized()
			var m10 := Vector3(n1.y * c0.x / scale_xy.x, n1.y * c0.y / scale_xy.y, n1.x).normalized()
			var m11 := Vector3(n1.y * c1.x / scale_xy.x, n1.y * c1.y / scale_xy.y, n1.x).normalized()
			b.quad(origin + basis * p00, origin + basis * p01, origin + basis * p11, origin + basis * p10,
				basis * m00, basis * m01, basis * m11, basis * m10)


static func lathe(profile: PackedVector2Array, seg := 16, smooth_deg := 40.0) -> ArrayMesh:
	var b := Builder.new()
	add_lathe(b, profile, seg, Basis.IDENTITY, Vector3.ZERO, smooth_deg)
	return b.commit()


## Walec wzdłuż osi Z (np. lufa) od z0 do z1, z zamkniętymi końcami.
static func tube(r: float, z0: float, z1: float, seg := 14) -> Mesh:
	var key := "tube_%.4f_%.4f_%.4f_%d" % [r, z0, z1, seg]
	return cached(key, func():
		return lathe(PackedVector2Array([Vector2(z0, 0.0), Vector2(z0, r), Vector2(z1, r), Vector2(z1, 0.0)]), seg))


## Kapsuła zwężająca się: od z=0 (promień r0) do z=-length (promień r1). Dobra na palce i kończyny.
static func capsule(r0: float, r1: float, length: float, seg := 10) -> Mesh:
	var key := "caps_%.4f_%.4f_%.4f_%d" % [r0, r1, length, seg]
	return cached(key, func():
		var prof := PackedVector2Array()
		var steps := 4
		for i in steps + 1:
			var a := PI * 0.5 * float(i) / float(steps)
			prof.append(Vector2(-length - r1 * cos(a), r1 * sin(a)))
		for i in steps + 1:
			var a := PI * 0.5 * float(i) / float(steps)
			prof.append(Vector2(r0 * sin(a), r0 * cos(a)))
		return lathe(prof, seg, 60.0))


## Stożek ścięty bez zaokrągleń, wzdłuż -Z od 0 do -1 (do skalowania na długość kończyny).
static func limb_unit(r0: float, r1: float, seg := 12) -> Mesh:
	var key := "limb_%.4f_%.4f_%d" % [r0, r1, seg]
	return cached(key, func():
		return lathe(PackedVector2Array([Vector2(-1.0, 0.0), Vector2(-1.0, r1), Vector2(0.0, r0), Vector2(0.0, 0.0)]), seg, 30.0))


## Rękaw / przedramię wzdłuż -Z od 0 do -1 (do skalowania na długość): poszerza się szybko przy
## nadgarstku, a wrinkle dodaje fałdy materiału, żeby nie wyglądał jak rura.
static func sleeve_unit(r0: float, r1: float, wrinkle := 0.05, seg := 20, rings := 16) -> Mesh:
	var key := "sleeve_%.4f_%.4f_%.3f_%d" % [r0, r1, wrinkle, seg]
	return cached(key, func():
		var rs := []
		for i in rings + 1:
			var t := float(i) / float(rings)
			var base := lerpf(r0, r1, sqrt(t))
			var pts := PackedVector3Array()
			for k in seg:
				var a := TAU * float(k) / float(seg)
				var w := 1.0 + wrinkle * (0.6 * sin(t * 19.0 + a + 1.3) * (0.5 + 0.5 * sin(a * 2.0 + t * 5.0)) + 0.4 * sin(t * 31.0 - a * 3.0))
				pts.append(Vector3(cos(a) * base * w, sin(a) * base * w, -t))
			rs.append(pts)
		return loft(rs))


## Elipsoida (kula przeskalowana).
static func ellipsoid(radii: Vector3, seg := 18) -> Mesh:
	var key := "ell_%s_%d" % [str(radii), seg]
	return cached(key, func():
		var prof := PackedVector2Array()
		var rings := maxi(seg / 2, 6)
		for i in rings + 1:
			var a := PI * float(i) / float(rings)
			prof.append(Vector2(-cos(a) * radii.z, sin(a)))
		var b := Builder.new()
		add_lathe(b, prof, seg, Basis.IDENTITY, Vector3.ZERO, 80.0, Vector2(radii.x, radii.y))
		return b.commit())


## Torus wokół osi X (pierścień). R – promień pierścienia, r – grubość.
static func torus_x(R: float, r: float, seg_major := 24, seg_minor := 10) -> Mesh:
	var key := "torus_%.4f_%.4f" % [R, r]
	return cached(key, func():
		var b := Builder.new()
		for i in seg_major:
			var u0 := TAU * float(i) / float(seg_major)
			var u1 := TAU * float(i + 1) / float(seg_major)
			for j in seg_minor:
				var v0 := TAU * float(j) / float(seg_minor)
				var v1 := TAU * float(j + 1) / float(seg_minor)
				var pts := []
				var nrm := []
				for uv in [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]:
					var u: float = uv[0]
					var v: float = uv[1]
					var nn := Vector3(sin(v), cos(v) * cos(u), cos(v) * sin(u))
					pts.append(Vector3(r * sin(v), (R + r * cos(v)) * cos(u), (R + r * cos(v)) * sin(u)))
					nrm.append(nn)
				b.quad(pts[0], pts[1], pts[2], pts[3], nrm[0], nrm[1], nrm[2], nrm[3])
		return b.commit())


# --- Bryły z przekrojów (dłonie, przedramiona, pokrywa zamka) ------------------------

## Pierścień w płaszczyźnie XY na wysokości z: zaokrąglony prostokąt (superelipsa).
## a – połowa szerokości, bt/bb – połowa grubości w górę/w dół, n – kształt (2 = elipsa, 3+ = bardziej kanciasty),
## arch – cofnięcie brzegów w osi +z (łuk kłykci), tilt – przesunięcie z zależne od x.
static func ring(z: float, a: float, bt: float, bb: float, center := Vector2.ZERO, n := 2.6, count := 22,
		arch := 0.0, tilt := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	var e := 2.0 / n
	for i in count:
		var t := TAU * float(i) / float(count)
		var c := cos(t)
		var s := sin(t)
		var x := a * signf(c) * pow(absf(c), e)
		var y := (bt if s >= 0.0 else bb) * signf(s) * pow(absf(s), e)
		var xn := x / maxf(a, 0.0001)
		out.append(Vector3(center.x + x, center.y + y, z + arch * xn * xn + tilt * xn))
	return out


## Bryła rozpięta na kolejnych pierścieniach (każdy ma tyle samo punktów). Gładkie normalne,
## końce zamknięte wachlarzem do środka pierścienia.
static func loft(rings: Array, cap_start := true, cap_end := true) -> ArrayMesh:
	var b := Builder.new()
	var nr := rings.size()
	var np: int = (rings[0] as PackedVector3Array).size()
	var centers: Array[Vector3] = []
	for r in nr:
		var c := Vector3.ZERO
		for p in (rings[r] as PackedVector3Array):
			c += p
		centers.append(c / float(np))
	var normals := []
	for r in nr:
		var ring_pts: PackedVector3Array = rings[r]
		var row := PackedVector3Array()
		for i in np:
			var t_ring: Vector3 = ring_pts[(i + 1) % np] - ring_pts[(i - 1 + np) % np]
			var t_long: Vector3 = (rings[mini(r + 1, nr - 1)] as PackedVector3Array)[i] - (rings[maxi(r - 1, 0)] as PackedVector3Array)[i]
			var nn := t_ring.cross(t_long).normalized()
			if nn.dot(ring_pts[i] - centers[r]) < 0.0:
				nn = -nn
			row.append(nn)
		normals.append(row)
	for r in nr - 1:
		var a: PackedVector3Array = rings[r]
		var c: PackedVector3Array = rings[r + 1]
		var na: PackedVector3Array = normals[r]
		var nc: PackedVector3Array = normals[r + 1]
		for i in np:
			var j := (i + 1) % np
			b.quad(a[i], a[j], c[j], c[i], na[i], na[j], nc[j], nc[i])
	for end in [0, nr - 1]:
		if (end == 0 and not cap_start) or (end == nr - 1 and not cap_end):
			continue
		var other := 1 if end == 0 else nr - 2
		var cn := (centers[end] - centers[other]).normalized()
		var pts: PackedVector3Array = rings[end]
		for i in np:
			b.tri(centers[end], pts[i], pts[(i + 1) % np], cn, cn, cn)
	return b.commit()


# --- Ostrze ------------------------------------------------------------------------

## Ostrze między grzbietem (spine) a krawędzią tnącą (edge). Obie krzywe mają tyle samo punktów
## i spotykają się w czubku. t_spine – połowa grubości grzbietu, grind – gdzie zaczyna się szlif.
static func blade(spine: PackedVector2Array, edge: PackedVector2Array, t_spine: float, grind := 0.5) -> ArrayMesh:
	var b := Builder.new()
	var n := mini(spine.size(), edge.size())
	var te := 0.00025
	var S: Array[Vector3] = []
	var Sm: Array[Vector3] = []
	var G: Array[Vector3] = []
	var Gm: Array[Vector3] = []
	var E: Array[Vector3] = []
	var Em: Array[Vector3] = []
	for i in n:
		var f := float(i) / float(n - 1)
		var ts := t_spine * lerpf(1.0, 0.25, f * f)
		var s2 := spine[i]
		var e2 := edge[i]
		var g2 := s2.lerp(e2, grind)
		S.append(_p3(s2, ts))
		Sm.append(_p3(s2, -ts))
		G.append(_p3(g2, ts))
		Gm.append(_p3(g2, -ts))
		E.append(_p3(e2, te))
		Em.append(_p3(e2, -te))
	for i in n - 1:
		var j := i + 1
		# Grzbiet (wąska ścianka).
		var sd := spine[j] - spine[i]
		var out2 := Vector2(sd.y, -sd.x).normalized()
		var mid_s := (spine[i] + spine[j]) * 0.5
		var mid_e := (edge[i] + edge[j]) * 0.5
		if out2.dot(mid_s - mid_e) < 0.0:
			out2 = -out2
		var on := _n3(out2)
		b.quad(S[i], S[j], Sm[j], Sm[i], on, on, on, on)
		# Płaskie boki.
		b.quad(S[i], S[j], G[j], G[i], Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT)
		b.quad(Sm[i], Sm[j], Gm[j], Gm[i], Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT)
		# Szlif do krawędzi.
		for side in [1.0, -1.0]:
			var g0: Vector3 = G[i] if side > 0 else Gm[i]
			var g1: Vector3 = G[j] if side > 0 else Gm[j]
			var e0: Vector3 = E[i] if side > 0 else Em[i]
			var e1: Vector3 = E[j] if side > 0 else Em[j]
			var fn := (g1 - g0).cross(e0 - g0).normalized()
			if fn.x * side < 0.0:
				fn = -fn
			if fn.length() < 0.5:
				fn = Vector3(side, 0, 0)
			b.quad(g0, g1, e1, e0, fn, fn, fn, fn)
		var ed := edge[j] - edge[i]
		var eo := Vector2(ed.y, -ed.x).normalized()
		if eo.dot(mid_e - mid_s) < 0.0:
			eo = -eo
		var en := _n3(eo)
		b.quad(E[i], E[j], Em[j], Em[i], en, en, en, en)
	return b.commit()


# --- Węzły -----------------------------------------------------------------------

static func inst(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi
