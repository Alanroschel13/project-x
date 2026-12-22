extends RefCounted

const TITLE := ["Tank","Guerreiro","Arqueiro","Assassino","Mago"]
const ROLE := ["Defesa","Combate direto","Precisão","Agilidade","Magia em área"]
const WEAPON := ["Escudo do leão","Espada de bronze","Arco recurvo","Adagas duplas","Cajado de cristal"]
const TRAIT := ["Resiste aos golpes e protege a linha de frente.","Encadeia golpes fortes e acumula Fúria.","Dispara flechas de longe enquanto se move.","Ataca de perto com uma sequência rápida.","A explosão do cristal atinge inimigos próximos."]
const COLOR := [Color("315585"),Color("1f7082"),Color("386f45"),Color("50356f"),Color("234776")]
const TRIM := [Color("faba54"),Color("ffb52e"),Color("e4bf69"),Color("a48bed"),Color("79f0e6")]
const HAIR := [Color("261e24"),Color("392b38"),Color("9b4523"),Color("211932"),Color("efdfcc")]
const SKIN := [Color("b96e45"),Color("e89253"),Color("d88e64"),Color("ac6046"),Color("d78c61")]
const HEALTH := [145,100,85,90,80]
const RANGE := [176,176,710,151,565]
const SPEED := [308,368,390,437,345]
const DAMAGE := [11,12,18,10,22]
const RECOVERY := [.39,.25,.6,.17,.82]
const SPECIAL := ["Impacto","Corte","Rajada","Emboscar","Pulso"]
const SPECIAL_RANGE := [215,280,710,400,565]
const SPECIAL_DURATION := .36
const RAJADA_HALF_WIDTH := 62.
const PULSE_RADIUS := 210.
const SPECIAL_HINT := [
	"Impacto interrompe inimigos comuns.",
	"Corte acerta os inimigos à sua frente.",
	"Rajada atravessa inimigos alinhados.",
	"Emboscar avança e acerta um alvo.",
	"Pulso explode ao redor do alvo."
]
