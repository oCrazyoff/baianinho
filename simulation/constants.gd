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
## Daqui para cima são brancas extras (Chuva de Brancas): só existem durante a tacada.
const EXTRA_CUE: int = 16

# Passo de simulação
const TICK_HZ: int = 120
const SUBSTEPS: int = 4
const TICK_DT: float = 1.0 / TICK_HZ
const SUB_DT: float = TICK_DT / SUBSTEPS
const MAX_SIM_TICKS: int = TICK_HZ * 25

# Atrito. A bola primeiro DESLIZA (atrito forte do pano) até começar a rolar;
# rolando, perde pouca velocidade. Isso cria o "stop", o "puxe" e o "siga".
const GRAVITY: float = 9.81
const SLIDE_FRICTION: float = 0.2 # coeficiente de atrito deslizando (pano)
const SLIDE_DECEL: float = SLIDE_FRICTION * GRAVITY
const ROLLING_DECEL: float = 0.13 # resistência ao rolamento (m/s²)
const LINEAR_DAMPING: float = 0.1 # perda proporcional à velocidade (1/s)
const SIDE_SPIN_DECAY: float = 1.2 # quanto o efeito lateral perde por segundo (m/s²)
const STOP_SPEED: float = 0.01

# Colisões
const BALL_RESTITUTION: float = 0.95
const CUSHION_RESTITUTION: float = 0.8
## Quanto do giro "pra frente" sobra (invertido) depois de bater na tabela.
const CUSHION_SPIN_KEEP: float = 0.5
## Quanto o efeito lateral muda o ângulo de saída da tabela.
const CUSHION_SIDE_GRIP: float = 0.25

# Tacada
const MAX_SHOT_SPEED: float = 7.0
const MIN_POWER: float = 0.03 # abaixo disso a tacada é cancelada
## Efeito máximo: bater a 50% do raio fora do centro dá giro de 1.25x a velocidade.
const MAX_SPIN_FACTOR: float = 1.25

# Taco inclinado (pulo). O ângulo vai de 0 (taco deitado) a MAX_ELEVATION.
## Ângulo máximo do taco, em radianos (~35°).
const MAX_ELEVATION: float = 0.6
## Quanto da velocidade "para baixo" do taco vira pulo (o pano devolve a bola para cima).
const JUMP_FACTOR: float = 0.45
## Abaixo dessa velocidade vertical a bola não sai do pano.
const JUMP_MIN_VZ: float = 0.35
## Quanto a bola quica ao cair no pano (0..1).
const LANDING_BOUNCE: float = 0.4

# Caçapas
const CORNER_MOUTH: float = 0.075 # distância do canto até onde a tabela começa
const SIDE_MOUTH: float = 0.058 # meia abertura da caçapa do meio
const CORNER_POCKET_OFFSET: float = 0.015
const SIDE_POCKET_OFFSET: float = 0.03
const CORNER_CAPTURE: float = 0.07
const SIDE_CAPTURE: float = 0.05
## Buraco Negro: a caçapa extra no meio da mesa.
const HOLE_CAPTURE: float = 0.075
