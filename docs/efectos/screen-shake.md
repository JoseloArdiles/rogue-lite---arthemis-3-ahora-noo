# Screen Shake y Tremores

Sistema de vibración de pantalla que proporciona retroalimentación visual de impacto, daño crítico y eventos importantes del juego.

## Arquitectura

```
ScreenShakeManager (singleton)
├── Tremor Effect (individual shake)
├── Camera Offset Calculation
├── Intensity Scaling
└── Frequency Control
```

## ScreenShakeManager

**Ubicación:** `scripts/effects/screen_shake.gd`

Manager centralizado que controla todos los tremores de pantalla.

### Atributos Principales

```gdscript
# Configuración base
@export var intensity: float = 5.0              # Magnitud píxeles
@export var duration: float = 0.2               # Duración segundos
@export var frequency: float = 60.0             # Frequencia Hz

# Control
var is_shaking: bool = false
var active_shakes: Array[ShakeData] = []
```

### Estructura ShakeData

```gdscript
class ShakeData:
    var intensity: float
    var duration: float
    var elapsed: float = 0.0
    var frequency: float
```

## Métodos Principales

### `shake(intensity: float = -1, duration: float = -1) -> void`

Inicia un tremor simple.

```gdscript
func shake(intensity: float = -1, duration: float = -1) -> void:
    if intensity < 0:
        intensity = self.intensity
    if duration < 0:
        duration = self.duration
    
    var shake_data = ShakeData.new()
    shake_data.intensity = intensity
    shake_data.duration = duration
    shake_data.frequency = frequency
    
    active_shakes.append(shake_data)
    is_shaking = true
```

### `impact_shake(force: float) -> void`

Shake intensidad proporcional al fuerza del impacto.

```gdscript
func impact_shake(force: float) -> void:
    # Escalar intensidad basado en fuerza (0.0 - 1.0)
    var intensity = force * 1.0  # Máximo 1.0 píxeles por unidad de fuerza
    shake(intensity, 0.15)
```

### `critical_hit_shake() -> void`

Tremor especial para golpes críticos.

```gdscript
func critical_hit_shake() -> void:
    # Múltiples shakes para efecto "spike"
    shake(0.8, 0.25)
    await get_tree().create_timer(0.05).timeout
    shake(0.5, 0.15)
```

### `boss_action_shake() -> void`

Tremor épico para acciones de jefe.

```gdscript
func boss_action_shake() -> void:
    shake(1.5, 0.4)    # Shake inicial
    await get_tree().create_timer(0.1).timeout
    shake(1.0, 0.3)    # Aftershock
```

## Cálculo de Offset

El offset se calcula usando Perlin noise para suavidad:

```gdscript
func _calculate_offset(elapsed: float, frequency: float, intensity: float) -> Vector2:
    var time_factor = elapsed * frequency
    
    # Usar noise para suavidad
    var noise = FastNoiseLite.new()
    var offset_x = noise.get_noise_1d(time_factor) * intensity
    var offset_y = noise.get_noise_1d(time_factor + 1000) * intensity
    
    return Vector2(offset_x, offset_y)
```

Alternativa simple con sin/cos:

```gdscript
func _calculate_offset_simple(elapsed: float, frequency: float, intensity: float) -> Vector2:
    var angle = elapsed * frequency * TAU
    var offset_x = sin(angle) * intensity
    var offset_y = cos(angle + PI/4) * intensity
    return Vector2(offset_x, offset_y)
```

## Procesamiento en _process()

```gdscript
func _process(delta: float) -> void:
    if not is_shaking:
        return
    
    # Actualizar shakes activos
    for i in range(active_shakes.size() - 1, -1, -1):
        var shake = active_shakes[i]
        shake.elapsed += delta
        
        # Remover si terminó
        if shake.elapsed >= shake.duration:
            active_shakes.pop_at(i)
            continue
    
    # Calcular offset combinado
    if active_shakes.size() == 0:
        is_shaking = false
        get_viewport().get_camera_2d().offset = Vector2.ZERO
        return
    
    var combined_offset = Vector2.ZERO
    for shake in active_shakes:
        # Decayment: intensidad disminuye al final
        var decay = 1.0 - (shake.elapsed / shake.duration)
        var offset = _calculate_offset(
            shake.elapsed,
            shake.frequency,
            shake.intensity * decay
        )
        combined_offset += offset
    
    # Aplicar offset a cámara
    get_viewport().get_camera_2d().offset = combined_offset
```

## Integración con VFXManager

En `hit_effect_manager.gd`:

```gdscript
func damage_effect(character: Character, amount: int, config: HitEffectsConfig) -> void:
    # ... otros efectos ...
    
    # Screen shake
    if config.screen_shake_enabled:
        if ScreenShakeManager:
            ScreenShakeManager.impact_shake(amount / 10.0)  # Escalar por daño
```

## Patrones de Shake Predefinidos

### Combo de Impactos

```gdscript
func multi_hit_shake(count: int) -> void:
    for i in range(count):
        shake(0.4, 0.1)
        await get_tree().create_timer(0.08).timeout
```

### Tremor Constante

```gdscript
func tremor_hold(duration: float) -> void:
    var elapsed = 0.0
    while elapsed < duration:
        shake(0.2, 0.1)
        await get_tree().create_timer(0.1).timeout
        elapsed += 0.1
```

### Crescendo

```gdscript
func crescendo_shake(steps: int) -> void:
    for i in range(steps):
        var intensity = float(i) / float(steps)  # Aumenta 0.0 a 1.0
        shake(intensity * 0.8, 0.15)
        await get_tree().create_timer(0.1).timeout
```

## Configuración por Tipo de Daño

| Tipo | Intensidad | Duración | Notas |
|------|-----------|----------|-------|
| Ataque Normal | 0.5 | 0.2s | Impacto estándar |
| Ataque Fuerte | 0.8 | 0.25s | Más notable |
| Crítico | 1.0 | 0.3s | Spike adicional |
| Jefe | 1.5+ | 0.4s | Épico |
| Explosión | 0.9 | 0.35s | Knockback fuerte |

## Deshabilitación de Screen Shake

Para jugadores sensibles a movimiento:

```gdscript
# En configuración de juego:
ScreenShakeManager.set_shake_enabled(false)

# O solo escalar:
ScreenShakeManager.intensity_multiplier = 0.5  # 50%
```

## Rendimiento

- Cada shake activo añade ~0.1ms por frame
- Máximo recomendado: 5-6 shakes simultáneos
- Usar `intensity` bajo para shakes frecuentes

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/effects/screen_shake.gd` | Manager principal |
| `scripts/effects/hit_effect_manager.gd` | Integración con daño |
| `scripts/effects/hit_effects_config.gd` | Parámetros configurables |

## Autoload

```
ScreenShakeManager → res://scripts/effects/screen_shake.gd
```

## Próximas Mejoras

- Sistema de perfiles de shake (suave, medio, intenso)
- Shake direccional según ángulo de impacto
- Feedback haptic para controllers
