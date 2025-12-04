# UI - HUD y Interfaz de Usuario

Este documento describe la interfaz de usuario, incluyendo HUD, barras de vida, menús y sistema de comunicación.

## Arquitectura General

```
HUDManager (orchestrator)
├── HealthBarManager
│   └── HealthBar (por personaje)
│   └── BossHealthBar
│   └── WorldHealthBar
├── RoundUI (información de ronda)
├── CommunicationWheel
└── MessageDisplay
```

## HUDManager

**Ubicación:** `scripts/ui/hud/hud_manager.gd`

Gestor principal de la interfaz de usuario durante el juego.

### Responsabilidades

- Crear y gestionar barras de vida
- Mostrar información de ronda
- Manejar mensajes flotantes
- Coordinar efectos visuales

## HealthBar

**Ubicación:** `scripts/ui/hud/health_bar.gd`

Barra de vida con efecto de daño diferido (delayed damage drain).

### Características Únicas

- **Barra frontal (roja):** HP actual del personaje
- **Barra trasera (amarilla):** Daño acumulado (drenaje diferido)
- Transición suave con efecto "drenado"

### Atributos

```gdscript
@export var damage_delay: float = 0.5        # Espera antes de drenar
@export var damage_drain_speed: float = 20.0  # Velocidad de drenado (HP/s)
```

### Lógica de Drenado

```
Recibir daño:
├─ Barra frontal se actualiza instantáneamente
├─ Barra trasera queda en valor anterior
├─ Iniciar damage_delay timer
└─ Después de delay: drenar barra trasera hacia valor actual

Recibir curación:
└─ Ambas barras se actualizan instantáneamente
```

### Flujo Visual

```
HP: 50/100 → Recibir 20 daño → HP: 30/100

Frame 0:
├─ Red bar: 100 → 30 (instantáneo)
└─ Yellow bar: 100 (sin cambio)

Delay (0.5s):
├─ Red bar: 30
└─ Yellow bar: 100 (esperando)

Después de delay:
├─ Red bar: 30
└─ Yellow bar: 100 → 30 (drenando a 20 HP/s)
   └─ Tarda 3.5s en completar el drenado
```

### Métodos Principales

```gdscript
func initialize(character: Character) -> void
    # Configurar referencias y valores iniciales

func _process(delta: float) -> void
    # Actualizar barras y drenado

func update_label() -> void
    # Actualizar label de HP: "30/100"
```

## BossHealthBar

**Ubicación:** `scripts/ui/hud/boss_health_bar.gd`

Barra de vida especializada para jefes, más grande y visible.

### Características

- Barra más grande que personajes normales
- Nombre del jefe visible
- Animaciones más pronunciadas
- Indicador de fases de jefe (si aplica)

## WorldHealthBar

**Ubicación:** `scripts/ui/hud/world_health_bar.gd`

Barra de vida flotante sobre el personaje en el mundo.

### Características

- Renderizada en el mundo (no en UI fija)
- Sigue al personaje
- Aparece solo cuando recibe daño
- Desaparece después de cierto tiempo sin daño

## HealthBarManager

**Ubicación:** `scripts/ui/hud/health_bar_manager.gd`

Gestor que crea y destruye barras de vida según personajes.

### Responsabilidades

```
Cuando personaje aparece:
├─ Crear HealthBar (interfaz fija)
├─ Crear WorldHealthBar (mundo)
└─ Conectar señales de daño/curación

Cuando personaje muere:
├─ Animar barra (fade out)
└─ Destruir barra
```

## RoundUI

**Ubicación:** `scripts/ui/hud/round_ui.gd`

Muestra información de la ronda actual.

### Información Mostrada

```
├─ Número de ronda
├─ Enemigos vivos / Total
├─ Tiempo transcurrido
├─ Dificultad actual
└─ Siguiente ronda en: X segundos
```

## CommunicationWheel

**Ubicación:** `scripts/ui/communication_wheel.gd`

Sistema radial para comunicación rápida entre jugadores.

### Opciones Típicas

```
       ↑ "Help!"
   ↙       ↘
"Incoming!" "Ultimate Ready"
   ↖       ↗
       ↓ "Great!"
```

### Uso

1. Mantener click derecho
2. Mover ratón hacia opción
3. Soltar para enviar
4. Se muestra mensajeen pantalla de otros jugadores

## MessageDisplay

**Ubicación:** `scripts/ui/message_display.gd`

Muestra mensajes de comunicación (death, kill, etc).

### Tipos de Mensajes

```
├─ "[Player] defeated [Enemy]"
├─ "[Enemy] defeated [Player]"
├─ "[Player] healed [Player] (+20 HP)"
└─ Communication wheel messages
```

## Efectos Visuales en UI

### TypingIndicator

Indicador flotante cuando alguien está escribiendo en chat.

### OverheadMessageIndicator

Mensaje flotante sobre personaje (damage, healing, etc).

## Flujo de Actualización de HUD

```
Character recibe daño:
├─ signal damaged.emit(amount)
├─ HealthBar detecta y actualiza:
│  ├─ Barra frontal se actualiza
│  ├─ Inicia damage_delay timer
│  └─ Después: drenado suave
└─ WorldHealthBar muestra número flotante

Cada frame:
├─ HUDManager.update()
├─ Actualizar información de ronda
├─ Verificar cambios de personajes activos
└─ Renderizar UI fija
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/ui/hud/hud_manager.gd` | Orchestrador de UI |
| `scripts/ui/hud/health_bar.gd` | Barra de vida con drenado |
| `scripts/ui/hud/boss_health_bar.gd` | Barra especializada de jefe |
| `scripts/ui/hud/world_health_bar.gd` | Barra flotante en mundo |
| `scripts/ui/hud/health_bar_manager.gd` | Gestor de barras |
| `scripts/ui/hud/round_ui.gd` | Info de ronda |
| `scripts/ui/communication_wheel.gd` | Rueda radial |
| `scripts/ui/message_display.gd` | Muestra de mensajes |

## Próximos Pasos

- Documentar efectos visuales (hit effects, screen shake, floating damage)
