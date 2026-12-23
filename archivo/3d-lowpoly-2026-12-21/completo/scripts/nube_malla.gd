class_name NubeMalla
extends RefCounted
## Icosaedro subdividido una vez (80 caras) con normales planas por
## cara: la malla «peluda» de los puffs de nube (Fase 3). Vértices
## duplicados por triángulo, como en TierraMalla: cada faceta cae
## entera en una banda de luz y la nube se lee como escultura,
## no como globo suave.

static func generar() -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	var caras: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	# subdivide una vez: cada cara -> 4, radio normalizado a 1
	var sub: Array = []
	for c in caras:
		var a: Vector3 = v[c[0]].normalized()
		var b: Vector3 = v[c[1]].normalized()
		var cc: Vector3 = v[c[2]].normalized()
		var ab := (a + b).normalized()
		var bc := (b + cc).normalized()
		var ca := (cc + a).normalized()
		sub.append([a, ab, ca])
		sub.append([ab, b, bc])
		sub.append([ca, bc, cc])
		sub.append([ab, bc, ca])
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	for c in sub:
		var n: Vector3 = (c[1] - c[0]).cross(c[2] - c[0]).normalized()
		for p in c:
			verts.append(p)
			norms.append(n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
