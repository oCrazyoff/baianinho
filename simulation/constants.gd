class_name SimConstants
extends RefCounted
## Constantes de gameplay. Todas as medidas em metros, segundos e m/s.
## Único lugar para ajustar tamanho de mesa, atrito, raio da bola etc.

# Mesa (área de jogo, sem as tabelas). Mesa de 8 pés.
const TABLE_LENGTH: float = 2.24
const TABLE_WIDTH: float = 1.12
const HALF_L: float = TABLE_LENGTH * 0.5
const HALF_W: float = TABLE_WIDTH * 0.5

# Bola
const BALL_RADIUS: float = 0.028575
const BALL_COUNT: int = 16 # 0 = branca, 1..15 = bolas numeradas

# Passo de simulação
const TICK_HZ: int = 120
const SUBSTEPS: int = 4
const TICK_DT: float = 1.0 / TICK_HZ
const SUB_DT: float = TICK_DT / SUBSTEPS
const MAX_SIM_TICKS: int = TICK_HZ * 25

# Atrito: desaceleração constante + amortecimento proporcional à velocidade
const ROLLING_DECEL: float = 0.35
const LINEAR_DAMPING: float = 0.25
const STOP_SPEED: float = 0.012

# Colisões
const BALL_RESTITUTION: float = 0.95
const CUSHION_RESTITUTION: float = 0.78

# Tacada
const MAX_SHOT_SPEED: float = 5.5
const MIN_POWER: float = 0.03 # abaixo disso a tacada é cancelada

# Caçapas
const CORNER_MOUTH: float = 0.075 # distância do canto até onde a tabela começa
const SIDE_MOUTH: float = 0.058 # meia abertura da caçapa do meio
const CORNER_POCKET_OFFSET: float = 0.015
const SIDE_POCKET_OFFSET: float = 0.03
const CORNER_CAPTURE: float = 0.07
const SIDE_CAPTURE: float = 0.05
