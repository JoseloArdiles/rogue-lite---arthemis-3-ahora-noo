# Barras de Vida (Health Bars)

Sistema completo de visualización de vida con soporte para barras estándar, especializadas (jefes, mundo) y efectos visuales de daño diferido.

## Arquitectura

```
HealthBarManager (coordinador)
├── HealthBar (estándar)
├── BossHealthBar (especializada jefe)
├── WorldHealthBar (flotante en mundo)
└── HealthBarPool (object pooling)

Features:
├── Efecto daño diferido (delayed drain)
├── Colores dinámicos por tipo
├── Animaciones suaves
└── Rendimiento optimizado
```

## HealthBar

**Ubicación:** `scripts/ui/hud/health_bar.gd`

Barra de vida estándar con efecto de daño diferido.

### Atributos

```gdscript
## Tiempo de espera antes de drenar (segundos)
@export var damage_delay: float = 0.5

## Velocidad de drenado (HP/segundo)
@export var damage_drain_speed: float = 20.0

# Referencias
var health_bar_front: ProgressBar    # Barra roja (vida actual)
var health_bar_back: ProgressBar     # Barra amarilla (daño diferido)
var health_label: Label              # Texto HP

# Variables
var target_character: Character = null
var current_displayed_hp: float = 0.0
var damage_timer: float = 0.0
var is_draining: bool = false
```

### Métodos

#### `initialize(character: Character) -> void`

Inicializa la barra para un personaje.

```gdscript
func initialize(character: Character) -> void:
    target_character = character
    
    if target_character:
        # Configurar máximo valor
        health_bar_front.max_value = target_character.combat_stats.max_hp
        health_bar_back.max_value = target_character.combat_stats.max_hp
        
        # Valores iniciales
        health_bar_front.value = target_character.current_hp
        health_bar_back.value = target_character.current_hp
        current_displayed_hp = target_character.current_hp
        
        # Actualizar label
        update_label()
```

#### `_process(delta: float) -> void`

Actualiza animación de daño diferido.

```gdscript
func _process(delta: float) -> void:
    if not target_character:
        return
    
    var target_hp = target_character.current_hp
    
    # Actualizar barra frontal (instantáneamente)
    if health_bar_front.value != target_hp:
        health_bar_front.value = target_hp
        
        # Si recibió daño
        if target_hp < current_displayed_hp:
            damage_timer = damage_delay
            is_draining = false
        
        # Si se curó
        if target_hp > current_displayed_hp:
            health_bar_back.value = target_hp
            current_displayed_hp = target_hp
        
        update_label()
    
    # Sistema de drenado diferido (barra amarilla)
    if health_bar_back.value > health_bar_front.value:
        if damage_timer > 0:
            # Esperar delay
            damage_timer -= delta
        else:
            # Drenar hacia el valor actual
            is_draining = true
            health_bar_back.value = lerp(
                health_bar_back.value,
                health_bar_front.value,
                damage_drain_speed * delta / (health_bar_back.value - health_bar_front.value)
            )
            
            # Completar si está muy cerca
            if abs(health_bar_back.value - health_bar_front.value) < 1:
                health_bar_back.value = health_bar_front.value
                current_displayed_hp = target_hp
```

### Colores Dinámicos

```gdscript
func update_label() -> void:
    if health_label and target_character:
        health_label.text = "%d/%d" % [
            int(health_bar_front.value),
            target_character.combat_stats.max_hp
        ]
        
        # Color según porcentaje
        var hp_percent = health_bar_front.value / target_character.combat_stats.max_hp
        
        match hp_percent:
            0.0 to 0.25:
                health_label.add_theme_color_override("font_color", Color.RED)
            0.25 to 0.5:
                health_label.add_theme_color_override("font_color", Color.ORANGE)
            0.5 to 0.75:
                health_label.add_theme_color_override("font_color", Color.YELLOW)
            0.75 to 1.0:
                health_label.add_theme_color_override("font_color", Color.GREEN)
```

## BossHealthBar

**Ubicación:** `scripts/ui/hud/boss_health_bar.gd`

Barra de vida especializada para jefes con efectos épicos.

### Atributos

```gdscript
# Hereda de HealthBar
class_name BossHealthBar
extends HealthBar

@export var enable_pulsing: bool = true
@export var pulse_speed: float = 0.5
@export var enable_glow: bool = true

var boss_name_label: Label
var phase_indicator: Label
var current_phase: int = 1
var max_phases: int = 3
```

### Métodos Especiales

#### `set_boss_phase(phase: int, max: int) -> void`

Actualiza indicador de fase.

```gdscript
func set_boss_phase(phase: int, max: int) -> void:
    current_phase = phase
    max_phases = max
    
    if phase_indicator:
        phase_indicator.text = "Phase %d/%d" % [phase, max]
    
    # Cambiar color según fase
    var color_progress = float(phase) / float(max)
    var phase_color = Color.GREEN.lerp(Color.RED, color_progress)
    
    health_bar_back.add_theme_color_override("font_color", phase_color)
```

#### `_process(delta: float) -> void`

Agrega efectos de pulsación.

```gdscript
func _process(delta: float) -> void:
    super(delta)  # Llamar a padre
    
    if enable_pulsing and health_bar_front.value > 0:
        # Pulso suave
        var pulse = sin(Time.get_ticks_msec() / 1000.0 * pulse_speed) * 0.1 + 0.9
        health_bar_front.modulate.a = pulse
```

## WorldHealthBar

**Ubicación:** `scripts/ui/hud/world_health_bar.gd`

Barra de vida flotante que aparece encima del personaje en el mundo.

### Atributos

```gdscript
class_name WorldHealthBar
extends Control

@export var show_on_damage_only: bool = true
@export var hide_delay: float = 3.0

var target_character: Node2D
var health_bar: ProgressBar
var visibility_timer: float = 0.0
```

### Métodos

#### `_ready() -> void`

Posicionamiento y setup.

```gdscript
func _ready() -> void:
    # Crear barra
    health_bar = ProgressBar.new()
    health_bar.custom_minimum_size = Vector2(40, 5)
    add_child(health_bar)
    
    # Ocultar por defecto si está configurado
    if show_on_damage_only:
        visible = false
```

#### `_process(delta: float) -> void`

Sigue al personaje y actualiza vida.

```gdscript
func _process(delta: float) -> void:
    if not target_character:
        return
    
    # Seguir posición del personaje
    global_position = target_character.global_position + Vector2(0, -25)
    
    # Actualizar barra
    if target_character.has_method("get_current_hp"):
        health_bar.value = target_character.get_current_hp()
    
    # Timer de ocultamiento
    if show_on_damage_only:
        visibility_timer -= delta
        if visibility_timer <= 0:
            visible = false
```

#### `show_damage() -> void`

Muestra barra temporalmente al recibir daño.

```gdscript
func show_damage() -> void:
    visible = true
    visibility_timer = hide_delay
    
    # Fade in
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 1.0, 0.2)
```

## HealthBarManager

**Ubicación:** `scripts/ui/hud/health_bar_manager.gd`

Gestor centralizado de todas las barras de vida.

### Atributos

```gdscript
class_name HealthBarManager
extends Node

var health_bars: Dictionary = {}  # character_id → HealthBar
var world_health_bars: Dictionary = {}

var health_bar_scene: PackedScene = preload("res://scenes/ui/health_bar.tscn")
var world_health_bar_scene: PackedScene = preload("res://scenes/ui/world_health_bar.tscn")
```

### Métodos

#### `register_character(character: Character, is_player: bool = false) -> void`

Registra un personaje para mostrar su barra.

```gdscript
func register_character(character: Character, is_player: bool = false) -> void:
    if character.get_multiplayer_authority() in health_bars:
        return  # Ya registrado
    
    # Crear barra apropiada
    var bar: HealthBar
    
    if character is BossCharacter:
        bar = BossHealthBar.new()
        bar.set_boss_phase(1, 3)
    else:
        bar = HealthBar.new()
    
    bar.initialize(character)
    health_bars[character.get_multiplayer_authority()] = bar
    
    # Agregar a UI
    if is_player:
        hud_container.add_child(bar)
    else:
        world_bars_container.add_child(bar)
    
    # Crear barra flotante en mundo
    var world_bar = world_health_bar_scene.instantiate()
    world_bar.target_character = character
    world_bars_container.add_child(world_bar)
    
    world_health_bars[character.get_multiplayer_authority()] = world_bar
```

#### `unregister_character(character: Character) -> void`

Remueve barra de vida al morir personaje.

```gdscript
func unregister_character(character: Character) -> void:
    var auth = character.get_multiplayer_authority()
    
    if auth in health_bars:
        health_bars[auth].queue_free()
        health_bars.erase(auth)
    
    if auth in world_health_bars:
        world_health_bars[auth].queue_free()
        world_health_bars.erase(auth)
```

## Visual Feedback

### Estados de Color

```
┌─ HP 75-100% → Verde
├─ HP 50-75%  → Amarillo
├─ HP 25-50%  → Naranja
└─ HP 0-25%   → Rojo
```

### Animaciones

| Evento | Animación |
|--------|-----------|
| Daño recibido | Barra frontal roja desciende, amarilla con delay |
| Curación | Ambas barras suben instantáneamente |
| Boss Phase Change | Cambio de color, pulsación |

## Flujo de Actualización

```
Character.take_damage(50)
├─ current_hp -= 50
├─ Emitir signal: damaged
│
HealthBar._process()
├─ health_bar_front.value = 50
├─ damage_timer = 0.5
│
[Esperar 0.5s]
├─ health_bar_back empieza a drenar
├─ Lerp hacia health_bar_front
└─ Se completa suavemente
```

## Optimización

### Object Pooling

```gdscript
var health_bar_pool: Array[HealthBar] = []

func get_health_bar() -> HealthBar:
    if not health_bar_pool.is_empty():
        return health_bar_pool.pop_back()
    return HealthBar.new()

func return_health_bar(bar: HealthBar) -> void:
    bar.reset()
    health_bar_pool.append(bar)
```

### Culling

Solo actualizar barras visibles:

```gdscript
func _process(delta: float) -> void:
    for bar in health_bars.values():
        # Solo actualizar si está en viewport
        if get_viewport().get_camera_2d().get_screen_center_rect().has_point(bar.global_position):
            bar._process(delta)
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/ui/hud/health_bar.gd` | Barra estándar |
| `scripts/ui/hud/boss_health_bar.gd` | Barra jefe |
| `scripts/ui/hud/world_health_bar.gd` | Barra flotante |
| `scripts/ui/hud/health_bar_manager.gd` | Gestor central |
| `scenes/ui/health_bar.tscn` | Escena HealthBar |
| `scenes/ui/world_health_bar.tscn` | Escena WorldHealthBar |

## Parámetros de Configuración

```
Damage Delay: 0.5s          # Espera antes de drenar
Damage Drain Speed: 20 HP/s # Velocidad de drenado
Bar Width: 100px
Bar Height: 8px
Update Frequency: 60 FPS
```

## Próximas Mejoras

- Indicadores de daño crítico (efecto especial)
- Barras de recursos secundarios (mana, stamina)
- Animaciones de curación más épicas
- Efectos de debris al perder HP
