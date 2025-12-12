# Números Flotantes de Daño

Sistema de visualización de daño/curación mediante números que flotan desde el punto de impacto, con animación ascendente y desvanecimiento.

## Arquitectura

```
FloatingDamageNumber (instancia individual)
├── Label (texto)
├── Posición
├── Animación (Tween)
└── Destrucción automática
```

## FloatingDamageNumber

**Ubicación:** `scripts/effects/floating_damage_number.gd`

Escena/script individual para cada número flotante.

### Atributos

```gdscript
class_name FloatingDamageNumber
extends Label

# Configuración
var damage_amount: int = 0
var base_color: Color = Color.RED
var duration: float = 1.0

# Movimiento
var start_position: Vector2
var float_height: float = 80.0         # Píxeles que asciende
var horizontal_drift: float = 20.0     # Desviación lateral aleatoria
```

### Métodos Principales

#### `_init(amount: int, color: Color, duration: float) -> void`

Constructor que inicializa el número.

```gdscript
func _init(amount: int, color: Color = Color.RED, duration: float = 1.0):
    damage_amount = amount
    base_color = color
    self.duration = duration
    
    # Configurar Label
    text = str(amount)
    add_theme_font_size_override("font_sizes/font_size", 24)
    add_theme_color_override("font_color", color)
    
    # Ancla para centrado
    anchor_left = 0.5
    anchor_top = 0.5
    offset_left = -12
    offset_top = -12
```

#### `start_animation(world_position: Vector2) -> void`

Inicia la animación de flotación.

```gdscript
func start_animation(world_position: Vector2) -> void:
    start_position = world_position
    global_position = start_position
    
    # Desviación aleatoria
    var drift_x = randf_range(-horizontal_drift, horizontal_drift)
    var target_position = start_position + Vector2(drift_x, -float_height)
    
    # Crear tween de animación
    var tween = create_tween()
    tween.set_trans(Tween.TRANS_QUAD)
    tween.set_ease(Tween.EASE_OUT)
    
    # Movimiento paralelo (posición + fade)
    tween.set_parallel(true)
    
    # Animar movimiento
    tween.tween_property(self, "global_position", target_position, duration)
    
    # Animar opacidad (fade)
    tween.tween_property(self, "modulate:a", 0.0, duration)
    
    # Desvanecimiento de color a mitad (opcional)
    tween.tween_callback(
        func(): add_theme_color_override("font_color", base_color.darkened(0.3)),
        duration * 0.5
    )
    
    # Destruir al terminar
    await tween.finished
    queue_free()
```

## FloatingDamageNumberPool

**Ubicación:** `scripts/effects/floating_damage_number.gd`

Pool/Manager de números flotantes para evitar crear/destruir constantemente.

```gdscript
class FloatingDamageNumberPool:
    var pool: Array[FloatingDamageNumber] = []
    var pool_size: int = 20
    var damage_scene: Resource  # Precarga del recurso
    
    func _init() -> void:
        # Pre-crear pool
        for i in range(pool_size):
            var number = FloatingDamageNumber.new()
            pool.append(number)
    
    func get_number() -> FloatingDamageNumber:
        if pool.is_empty():
            # Crear si se agota pool
            return FloatingDamageNumber.new()
        return pool.pop_back()
    
    func return_number(number: FloatingDamageNumber) -> void:
        number.hide()
        number.modulate.a = 1.0
        if pool.size() < pool_size:
            pool.append(number)
        else:
            number.queue_free()
```

## Integración con VFXManager

En `hit_effect_manager.gd`:

```gdscript
class_name VFXManager
extends Node

var floating_damage_pool: FloatingDamageNumberPool

func _ready() -> void:
    floating_damage_pool = FloatingDamageNumberPool.new()

func floating_damage(
    position: Vector2,
    amount: int,
    color: Color = Color.RED,
    size: int = 24,
    duration: float = 1.0
) -> void:
    
    # Obtener número del pool
    var number = floating_damage_pool.get_number()
    
    # Configurar
    number.damage_amount = amount
    number.base_color = color
    number.duration = duration
    number.add_theme_font_size_override("font_sizes/font_size", size)
    number.text = str(amount)
    
    # Agregar a escena (capa UI)
    get_tree().get_first_node_in_group("ui_layer").add_child(number)
    
    # Iniciar animación
    number.start_animation(position)
```

## Colores Predefinidos

```gdscript
# En hit_effects_config.gd o constantes

const COLOR_DAMAGE = Color.RED           # Daño normal
const COLOR_CRITICAL = Color.YELLOW      # Daño crítico
const COLOR_HEAL = Color.GREEN           # Curación
const COLOR_SHIELD = Color.CYAN          # Absorción escudo
const COLOR_MISS = Color.GRAY            # Esquive
const COLOR_BUFF = Color.LIME_GREEN      # Buff aplicado
const COLOR_DEBUFF = Color.ORANGE        # Debuff aplicado
```

## Tamaños Dinámicos

```gdscript
func calculate_size(amount: int, base_size: int = 24) -> int:
    # Escalar tamaño según magnitud
    if amount < 10:
        return base_size - 4
    elif amount < 50:
        return base_size
    elif amount < 100:
        return base_size + 4
    else:
        return base_size + 8
```

## Variantes Especiales

### Número Crítico

```gdscript
class FloatingDamageCritical extends FloatingDamageNumber:
    func start_animation(world_position: Vector2) -> void:
        text = str(damage_amount) + "!"
        
        # Animación de escala para crítico
        var tween = create_tween()
        tween.set_trans(Tween.TRANS_BOUNCE)
        tween.set_ease(Tween.EASE_OUT)
        
        # Zoom in rápido, luego flotación normal
        tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1)
        tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)
        
        # Flotación estándar
        await super(world_position)
```

### Número Heal

```gdscript
func floating_heal(position: Vector2, amount: int) -> void:
    floating_damage(
        position,
        amount,
        COLOR_HEAL,
        22,
        1.2
    )
```

### Número de Miss

```gdscript
func floating_miss(position: Vector2) -> void:
    var number = floating_damage_pool.get_number()
    number.text = "MISS"
    number.duration = 0.8
    number.add_theme_font_size_override("font_sizes/font_size", 20)
    number.add_theme_color_override("font_color", COLOR_MISS)
    
    get_tree().get_first_node_in_group("ui_layer").add_child(number)
    number.start_animation(position)
```

## Configuración por Contexto

### Daño en Combate

```gdscript
# Parámetros típicos
var amount = 25
var color = COLOR_DAMAGE
var size = 24
var duration = 1.0

floating_damage(position, amount, color, size, duration)
```

### Curación Rápida

```gdscript
# Más pequeño, desaparece rápido
floating_damage(position, amount, COLOR_HEAL, 18, 0.7)
```

### Daño Masivo (Crítico/Especial)

```gdscript
# Grande, color especial, dura más
floating_damage(position, amount, COLOR_CRITICAL, 32, 1.5)
```

## Optimizaciones

### Batching

```gdscript
# Si hay muchos números, usar CanvasItem.canvas_item_set_sort_index()
# para agrupar renders
```

### Culling

```gdscript
func _process(delta):
    for number in active_numbers:
        # Remover si está fuera de pantalla
        if not get_viewport().get_camera_2d().get_screen_center_rect().has_point(number.global_position):
            number.queue_free()
```

## Flujo Completo

```
Character.take_damage(50)
├─ apply_damage(50)
├─ signal damaged.emit(50)
└─ VFXManager.floating_damage(
    position,
    50,
    COLOR_DAMAGE,
    24,
    1.0
)
    ├─ pool.get_number()
    ├─ add_child(number)
    └─ number.start_animation()
        ├─ Tween: posición y - 80px
        ├─ Tween: alpha 1 → 0
        └─ Tween finished → queue_free()
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/effects/floating_damage_number.gd` | Número individual y pool |
| `scripts/effects/hit_effect_manager.gd` | Integración principal |
| `scripts/effects/hit_effects_config.gd` | Configuración de colores |

## Configuración Recomendada

```gdscript
# En project.godot o autoload
FLOATING_DAMAGE_CONFIG = {
    "max_pool_size": 50,
    "default_duration": 1.0,
    "default_size": 24,
    "float_height": 80,
    "horizontal_drift": 20,
}
```

## Próximas Mejoras

- Sistema de agregación (múltiples hits = número más grande)
- Números flotantes con iconos (espada, corazón)
- Formato numérico (1K para 1000)
- Particles adicionales para números especiales
