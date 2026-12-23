class_name Idioma
extends RefCounted
## En qué idioma se lee el juego. Los textos se escriben en español en el
## código y pasan por t(); las traducciones están en textos.gd.
##
## De serie se usa el del aparato. Si no lo hay, el que se hable en su país
## (quien tiene el móvil en asturiano lee en español); y si tampoco, inglés.

const LISTA: Array[Array] = [["en", "ENGLISH"], ["es", "ESPAÑOL"], ["fr", "FRANÇAIS"], ["de", "DEUTSCH"],
	["it", "ITALIANO"], ["pt", "PORTUGUÊS"], ["ca", "CATALÀ"], ["eu", "EUSKARA"], ["gl", "GALEGO"]]
const PAISES := {
	"es": ["ES", "MX", "AR", "CO", "CL", "PE", "VE", "EC", "GT", "CU", "BO", "DO", "HN", "PY", "SV",
		"NI", "CR", "PA", "UY", "PR", "GQ"],
	"ca": ["AD"],
	"fr": ["FR", "MC", "SN", "CI", "ML", "BF", "NE", "TG", "BJ", "GA", "CG", "CD", "CM", "GN", "TD", "CF", "HT", "MG"],
	"de": ["DE", "AT", "LI", "CH", "LU"],
	"it": ["IT", "SM", "VA"],
	"pt": ["PT", "BR", "AO", "MZ", "CV", "GW", "ST", "TL"],
}

static var actual := "es"
static var faltan := {}      # textos pedidos sin traducción: lo miran las pruebas

static var _columna := -1    # en Textos.TABLA; -1 = español, el original

## El que toca para un código como «es_ES» o «ast_ES».
static func para(local: String) -> String:
	var trozos := local.replace("-", "_").split("_")
	for l in LISTA:
		if l[0] == trozos[0].to_lower():
			return l[0]
	for trozo in trozos.slice(1):
		for cual: String in PAISES:
			if trozo.to_upper() in PAISES[cual]:
				return cual
	return "en"

static func del_aparato() -> String:
	return para(TranslationServer.get_locale())

## Pone el elegido en los ajustes; sin elegir, el del aparato.
static func aplicar() -> void:
	actual = Ajustes.idioma if Ajustes.idioma != "" else del_aparato()
	_columna = Textos.COLUMNAS.find(actual)

static func nombre(cual := actual) -> String:
	for l in LISTA:
		if l[0] == cual:
			return l[1]
	return ""

static func t(texto: String) -> String:
	if _columna < 0:
		return texto
	if not Textos.TABLA.has(texto):
		faltan[texto] = true
		return texto
	return Textos.TABLA[texto][_columna]

static func si_no(si: bool) -> String:
	return t("SÍ") if si else t("NO")

## 12,4 en casi todos; 12.4 en inglés.
static func decimal(s: String) -> String:
	return s if actual == "en" else s.replace(".", ",")
