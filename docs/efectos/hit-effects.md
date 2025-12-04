# Efectos Visuales

Este documento describe el sistema de efectos visuales, incluyendo números flotantes, screen shake, trails y configuración de hit effects.

## Arquitectura General

```
VFXManager (singleton/global)
├── HitEffectManager
│   ├── FloatingDamageNumber
│   ├── ScreenShake
│   └── KnockbackTrail
├── HitEffectsConfig (resource)
└── Efectos especiales
```

## HitEffectsConfig

**Ubicación:** `scripts/effects/hit_effects_config.gd`

Resource configurable que define todos los efectos visuales de daño/curación para un personaje.

### Atributos

```gdscript
@export var enable_knockback_trail: bool = true

@export_group("Screen Shake")
@export var screen_shake_enabled: bool = true
@export var screen_shake_intensity: float = 0.5       # 0.0 - 1.0
@export var screen_shake_duration: float = 0.2        # segundos

@export_group("Floating Damage")
@export var floating_damage_enabled: bool = true
@export var floating_damage_size: int = 20            # píxeles
@export var floating_damage_color: Color = Color.RED
@export var floating_damage_duration: float = 1.0     # segundos

@export_group("Knockback Trail")
@export var trail_color: Color = Color.WHITE
@export var trail_length: int = 10                    # segmentos
```

### Uso

```gdscript
# En character_base.gd:
@export var hit_effects: HitEffectsConfig

# Al recibir daño:
if hit_effects and VFXManager:
    VFXManager.damage_effect(self, amount, hit_effects)
```

## VFXManager

**Ubicación:** `scripts/effects/hit_effect_manager.gd` (Global/Autoload)

Gestor centralizado de efectos visuales que debe estar registrado como autoload en Godot.

### Métodos Principales

#### `damage_effect(character: Character, amount: int, config: HitEffectsConfig) -> void`

Ejecuta todos los efectos visuales al recibir daño.

```gdscript
func damage_effect(character: Character, amount: int, config: HitEffectsConfig) -> void:
    if not character or not config:
        return
    
    # 1. Screen Shake
    if config.screen_shake_enabled:
        screen_shake(config.screen_shake_intensity, config.screen_shake_duration)
    
    # 2. Número flotante de daño
    if config.floating_damage_enabled:
        floating_damage(
            character.global_position,
            amount,
            config.floating_damage_color,
            config.floating_damage_size,
            config.floating_damage_duration
        )
    
    # 3. Trail (ya configurado en character si enable_knockback_trail=true)
```

#### `heal_effect(character: Character, amount: int, config: HitEffectsConfig) -> void`

Similar a damage_effect pero para curación (color verde).

#### `screen_shake(intensity: float, duration: float) -> void`

Agita la cámara.

```gdscript
func screen_shake(intensity: float, duration: float) -> void:
    # Obtener cámara principal
    var camera = get_viewport().get_camera_2d()
    if not camera:
        return
    
    # Crear Tween para agitar
    var tween = create_tween()
    tween.set_trans(Tween.TRANS_SINE)
    tween.set_ease(Tween.EASE_IN_OUT)
    
    for _i in range(int(duration * 60)):  # Frames
        var offset = Vector2(
            randf_range(-intensity, intensity),
            randf_range(-intensity, intensity)
        )
        tween.tween_callback(func(): camera.offset = offset)
        tween.tween_interval(0.016)  # 1/60s
    
    # Volver a offset original
    tween.tween_callback(func(): camera.offset = Vector2.ZERO)
```

## FloatingDamageNumber

**Ubicación:** `scripts/effects/floating_damage_number.gd`

Número flotante que aparece al recibir daño/curación.

### Características

- Asciende mientras se desvanece
- Color configurable (rojo daño, verde curación)
- Tamaño escalable
- Duración configurable

### Ejemplo de Creación

```gdscript
func floating_damage(
    position: Vector2,
    amount: int,
    color: Color,
    size: int,
    duration: float
) -> void:
    
    # Crear número como Label
    var label = Label.new()
    label.text = str(amount)
    label.add_theme_font_size_override("font_sizes/font_size", size)
    label.add_theme_color_override("font_color", color)
    label.global_position = position
    
    # Agregar a viewport/UI layer
    get_tree().root.add_child(label)
    
    # Animar ascenso + fade
    var tween = create_tween()
    tween.set_parallel(true)  # Ejecutar en paralelo
    
    # Ascender
    tween.tween_property(label, "position:y", position.y - 80, duration)
    
    # Desvanecerse
    tween.tween_property(label, "modulate:a", 0.0, duration)
    
    # Destruir
    await tween.finished
    label.queue_free()
```

## ScreenShake

**Ubicación:** `scripts/effects/screen_shake.gd`

Componente especializado para agitar la pantalla.

### Parámetros

```gdscript
@export var intensity: float = 5.0        # Magnitud del shake
@export var duration: float = 0.2         # Duración total
@export var frequency: float = 60.0       # Frequencia (Hz)
```

### Métodos

```gdscript
func shake(intensity: float = -1, duration: float = -1) -> void
    # Ejecutar un shake
```

## KnockbackTrail

**Ubicación:** `scripts/effects/knockback_trail.gd`

Trail visual que sigue al personaje durante knockback.

### Características

- Se activa solo durante knockback
- Dibuja línea de movimiento
- Color configurable
- Se desvanece automáticamente

### Uso

```gdscript
# En character_base.gd:
if hit_effects.enable_knockback_trail:
    knockback_trail = KnockbackTrail.new()
    add_child(knockback_trail)

# Durante knockback:
func take_damage(amount, direction, force):
    # ... daño aplicado ...
    
    if knockback_trail:
        knockback_trail.start(direction, force)
```

## Flujo Completo de Efecto Visual

```
Enemy.take_damage(5, direction, force)
├─ current_hp -= 5
├─ Emitir signal: damaged.emit(5)
├─ VFXManager.damage_effect(self, 5, hit_effects):
│  ├─ screen_shake(0.5, 0.2)
│  │  └─ Camera agita 0.2 segundos
│  ├─ floating_damage(pos, 5, red, 20, 1.0)
│  │  └─ Label "5" asciende y desvanece 1s
│  └─ knockback_trail.start()
│     └─ Trail visual mientras se mueve
├─ Aplicar knockback: velocity = direction * force
└─ Await knockback_recovery timeout
```

## Configuraciones Presets

### Daño Ligero

```gdscript
screen_shake_intensity = 0.3
floating_damage_size = 14
```

### Daño Normal

```gdscript
screen_shake_intensity = 0.5
floating_damage_size = 20
```

### Daño Crítico / Jefe

```gdscript
screen_shake_intensity = 1.0
floating_damage_size = 30
floating_damage_color = Color.YELLOW
```

### Curación

```gdscript
floating_damage_color = Color.GREEN
floating_damage_size = 18
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/effects/hit_effects_config.gd` | Configuración de efectos |
| `scripts/effects/hit_effect_manager.gd` | Gestor centralizado (autoload) |
| `scripts/effects/floating_damage_number.gd` | Números flotantes |
| `scripts/effects/screen_shake.gd` | Agitación de cámara |
| `scripts/effects/knockback_trail.gd` | Trail de movimiento |
| `resources/*_effects.tres` | Presets de configuración |

## Autoload Requerido

Para usar VFXManager como singleton, debe estar registrado en Project Settings → Autoloads:

```
VFXManager → res://scripts/effects/hit_effect_manager.gd
```

## Próximos Pasos

- Integración completa de todas las Fases en documentación
- Crear guía de extensión para nuevos efectos
