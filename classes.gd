extends RefCounted

const TITLE := ["Tank","Warrior","Archer","Support","Magician"]
const ROLE := ["Defesa","Combate direto","Precisão","Cura e proteção","Magia em área"]
const WEAPON := ["Escudo do leão","Espada de bronze","Arco recurvo","Cajado do abrigo","Cajado de cristal"]
const TRAIT := ["Resiste aos golpes e protege a linha de frente.","Encadeia golpes fortes e acumula Fúria.","Dispara flechas de longe enquanto se move.","Restaura a vida e protege quem resiste.","A explosão do cristal atinge inimigos próximos."]
const COLOR := [Color("315585"),Color("1f7082"),Color("386f45"),Color("397665"),Color("234776")]
const TRIM := [Color("faba54"),Color("ffb52e"),Color("e4bf69"),Color("a0ffbb"),Color("79f0e6")]
const HAIR := [Color("261e24"),Color("392b38"),Color("9b4523"),Color("211932"),Color("efdfcc")]
const SKIN := [Color("b96e45"),Color("e89253"),Color("d88e64"),Color("ac6046"),Color("d78c61")]
const HEALTH := [145,100,85,95,80]
const RANGE := [176,176,710,520,565]
const SPEED := [308,368,390,355,345]
const DAMAGE := [11,12,18,14,22]
const RECOVERY := [.39,.25,.6,.65,.82]
const SPECIAL := ["Impacto","Corte","Rajada","Amparo","Pulso"]
const SPECIAL_RANGE := [215,280,710,180,565]
const SPECIAL_DURATION := .36
const RAJADA_HALF_WIDTH := 62.
const PULSE_RADIUS := 210.
const SPECIAL_HINT := [
	"Impacto interrompe inimigos comuns.",
	"Corte acerta os inimigos à sua frente.",
	"Rajada atravessa inimigos alinhados.",
	"Amparo cura 35 PV e protege por 2 segundos.",
	"Pulso explode ao redor do alvo."
]
