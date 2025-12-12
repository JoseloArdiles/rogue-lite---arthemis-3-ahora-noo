# Sistema de Combate

Este documento describe el sistema de combate del juego, incluyendo hitboxes, proyectiles, daño, knockback, efectos visuales y el flujo completo de resolución de ataques.

## Visión General

El combate funciona mediante:

1. **Detección de Colisiones:** Hitboxes (área de ataque) detectan contacto con enemigos/aliados
2. **Aplicación de Daño:** Se calcula daño base, se verifican condiciones (muerte, invulnerabilidad, etc.)
3. **Knockback y Efectos:** Se aplica retroceso, se generan efectos visuales
4. **Feedback Inmediato:** UI actualiza HP, se muestran números flotantes, screen shake, etc.

## Componentes Clave

### Hitbox (Area2D)

**Ubicación:** `scripts/combat/hitbox.gd`

Sistema de colisión para **aplicar daño** a objetivos. Extrae `Area2D` para detectar impactos.

**Responsabilidades:**
- Detectar cuándo un cuerpo entra en contacto (body_entered)
- Validar si el objetivo es válido (enemigo/jugador según config)
- Aplicar daño instantáneo o continuo
- Manejar cooldowns de daño para evitar múltiples aplicaciones en el mismo frame

**Atributos principales:**
```gdscript
# Daño
@export var damage: int = 1                    # Daño base
@export var knockback_force: int = 300        # Fuerza del retroceso
@export var knockback_direction: Vector2 = Vector2.ZERO  # Si es ZERO usa dirección al objetivo

# Targeting
@export var target_enemies: bool = false      # Puede golpear enemigos
@export var target_players: bool = true       # Puede golpear jugadores

# Daño continuo
@export var continuous_damage: bool = false   # Daño repetido mientras está en contacto
@export var damage_interval: float = 0.5      # Intervalo entre daños

# Activación
@export var start_disabled: bool = true       # Inicia desactivada
@export var auto_disable_after: float = 0.0   # Desactivación automática (0 = nunca)
```

**Métodos clave:**
```gdscript
func enable() -> void          # Activar hitbox
func disable() -> void         # Desactivar hitbox
func toggle() -> void          # Alternar estado

func _deal_damage_to(body: Node2D) -> void  # Aplicar daño a un cuerpo
```

**Flujo de Daño:**
```
body_entered(enemy)
├─ Validar si es objetivo válido
├─ Si es válido:
│  ├─ Guardar en bodies_inside
│  └─ _deal_damage_to(enemy)
│     ├─ Calcular dirección del knockback
│     ├─ Llamar enemy.take_damage(damage, direction, force)
│     └─ Imprimir debug info
└─ Si continuous_damage está activo:
   └─ Aplicar daño cada damage_interval segundos
```

**Ejemplo de uso (Knight):**
```gdscript
@onready var sword_hitbox: Area2D = sword.get_node('Node2D/Sprite2D/Hitbox')

func _on_player_ready() -> void:
    sword_hitbox.damage = combat_stats.base_damage
    sword_hitbox.knockback_force = combat_stats.knockback_force
    sword_hitbox.target_enemies = true
    sword_hitbox.target_players = false
    sword_hitbox.start_disabled = true
    sword_hitbox.disable()  # Inicia desactivada

func _perform_attack() -> void:
    sword_hitbox.enable()           # Activar hitbox
    # Mostrar animación de slash...
    await get_tree().create_timer(0.6).timeout  # Duración del ataque
    sword_hitbox.disable()          # Desactivar hitbox
```

### ProjectileBase (Area2D)

**Ubicación:** `scripts/combat/projectile_base.gd`

Clase base para todos los proyectiles (flechas, pociones, etc.). Maneja movimiento, lifetime y colisiones.

**Responsabilidades:**
- Movimiento lineal con velocidad configurable
- Rotación hacia dirección de movimiento
- Lifetime (se destruye tras cierto tiempo)
- Detección de impacto con enemigos/entorno
- Aplicación de daño al impactar

**Atributos principales:**
```gdscript
# Movimiento
@export var speed: float = 400.0              # Píxeles por segundo
@export var direction: Vector2 = Vector2.RIGHT # Dirección inicial
@export var rotate_with_direction: bool = true # Rotar sprite según dirección

# Lifetime
@export var lifetime: float = 3.0             # Segundos antes de destruirse

# Combate
@export var damage: int = 1                   # Daño al impactar
@export var knockback_force: int = 200        # Fuerza del knockback

# Targeting
@export var can_hit_enemies: bool = true      # Golpea enemigos
@export var can_hit_characters: bool = false  # Golpea personajes jugables
@export var can_hit_environment: bool = true  # Golpea paredes/entorno

@export var destroy_on_impact: bool = true    # Se destruye al impactar
```

**Métodos clave:**
```gdscript
func _physics_process(delta)      # Movimiento automático
func _physics_update(delta)       # Hook virtual para subclases
func _on_body_entered(body)       # Impacto con cuerpo
func _on_area_entered(area)       # Impacto con área
func _on_hit_success(target)      # Hook: se golpeó algo
func _on_environment_impact(body) # Hook: golpeó entorno
```

**Signals:**
```gdscript
signal hit_target(target: Node2D)     # Se golpeó un objetivo
signal projectile_destroyed()          # Se destruyó
```

**Ejemplo de flujo:**
```
1. Instancia proyectil
2. Setea direction, speed, damage
3. _ready() conecta señales de colisión
4. _physics_process() cada frame:
   ├─ Actualiza lifetime_timer
   ├─ Si timeout: _destroy()
   └─ Move: position += direction * speed * delta
5. Al impactar:
   ├─ _on_body_entered() o _on_area_entered()
   ├─ Validar target
   ├─ _on_hit_success()
   └─ Si destroy_on_impact: _destroy()
```

### Arrow

**Ubicación:** `scripts/combat/arrow.gd`

Proyectil de flechas lanzadas por el Archer. Hereda de `ProjectileBase`.

**Características:**
- Daño directo al impactar
- Se destruye al golpear
- Efecto visual fade-out

**Setup automático:**
```gdscript
func _on_projectile_ready() -> void:
    Constants.setup_collision(self, "player_projectile")
    can_hit_enemies = true
    can_hit_characters = false
    can_hit_environment = true
    destroy_on_impact = true
```

### HealingCup

**Ubicación:** `scripts/combat/healing_cup.gd`

Proyectil de curación lanzado por el Cleric. Cura en área al impactar.

**Características únicas:**
- Daño = Curación (es un aliado)
- Explota en el punto de impacto
- Cura a todos los aliados en un radio

**Atributos:**
```gdscript
@export var heal_amount: int = 2           # HP restaurados por aliado
@export var heal_radius: float = 80.0      # Radio de curación en píxeles
```

**Flujo de curación:**
```
1. Cleric lanza healing_cup.tscn
2. Copa vuela hacia posición objetivo
3. Al golpear entorno o aliado:
   ├─ explode_and_heal()
   ├─ Buscar todos los nodes PlayerCharacter en radio
   └─ Llamar heal() en cada uno
4. Copa se destruye
```

## Flujo Completo de Combate

### Knight (Melee)

```
Input (A1 click)
└─ Knight._physics_process()
   ├─ get_input() → actualiza mov_direction
   ├─ Auto-attack detection
   │  ├─ Si enemy cercano en auto_attack_range:
   │  └─ can_attack = true
   ├─ Si can_attack:
   │  ├─ sword_hitbox.enable()
   │  ├─ sword_animation_player.play("slash")
   │  ├─ can_attack = false
   │  ├─ Await animación (ej: 0.6s)
   │  └─ sword_hitbox.disable()
   │     └─ Enemigos en hitbox reciben daño
   └─ attack_cooldown_timer cuenta hacia 0

Enemy.take_damage(damage=5, direction=up, force=400)
├─ Verificaciones:
│  ├─ Si muerto → return
│  ├─ Si invulnerable → return
│  └─ Si está en servidor (multiplayer) → aplicar
├─ current_hp -= damage (5)
├─ Signals:
│  ├─ damaged.emit(5)
│  ├─ health_changed.emit(10, 25)
│  └─ Si HP ≤ 0: death.emit()
├─ Knockback:
│  ├─ velocity = direction * force
│  ├─ is_taking_knockback = true
│  └─ Await recovery time
└─ VFX:
   └─ VFXManager.damage_effect(self, 5, effects_config)
      ├─ Número flotante "5" en rojo
      ├─ Screen shake
      └─ Knockback trail visual
```

### Archer (Ranged)

```
Input (A1 click)
└─ Archer._physics_process()
   ├─ get_input()
   ├─ Auto-attack detection
   │  ├─ Si enemy cercano en auto_attack_range:
   │  └─ can_shoot = true
   ├─ Si can_shoot:
   │  ├─ arrow_scene = preload("res://scenes/arrow.tscn")
   │  ├─ arrow = arrow_scene.instantiate()
   │  ├─ arrow.position = arrow_spawn_point.global_position
   │  ├─ arrow.direction = (enemy.position - self.position).normalized()
   │  ├─ arrow.speed = arrow_speed
   │  ├─ arrow.damage = combat_stats.base_damage
   │  ├─ arrow.shooter = self
   │  ├─ add_child(arrow)
   │  ├─ can_shoot = false
   │  └─ await get_tree().create_timer(attack_cooldown).timeout
   └─ Repetir

Arrow._physics_process()
├─ lifetime_timer += delta
├─ position += direction * speed * delta
├─ Cada frame (hasta lifetime agotarse)
└─ Al impactar enemigo:
   └─ _on_body_entered(enemy)
      ├─ Validar: target_enemies=true
      ├─ Llamar: enemy.take_damage(damage, direction, knockback)
      ├─ _create_hit_effect()
      └─ queue_free()  [destroy_on_impact]
```

### Cleric (Support)

```
Similar a Archer, pero:
├─ Objetivo: aliado con menor HP (no enemigo)
├─ Proyectil: HealingCup en lugar de Arrow
└─ Al impactar: cura aliados en radio (explode_and_heal)
```

## Aplicación de Daño

### Función Principal: Character.take_damage()

**Ubicación:** `scripts/core/character_base.gd`

```gdscript
func take_damage(amount: int, direction: Vector2, force: int) -> void:
    # 1. Comprobaciones
    if is_dead:
        return  # Ya está muerto
    
    if has_meta("is_invulnerable") and get_meta("is_invulnerable"):
        return  # Invulnerable temporalmente
    
    # 2. Verificar downed y estado especial
    if downed_system and downed_system.is_character_downed(self):
        if not downed_system.config.enemies_attack_downed:
            return  # No pueden atacar derribados
        amount = int(amount * downed_system.config.enemies_attack_downed_damage_multiplier)
    
    # 3. Verificar autoridad (multiplayer)
    var is_authority = not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()
    if not is_authority:
        return  # Solo autoridad aplica daño
    
    # 4. Aplicar daño
    current_hp -= amount
    damaged.emit(amount)
    health_changed.emit(current_hp, combat_stats.max_hp)
    
    # 5. Knockback
    is_taking_knockback = true
    velocity = direction.normalized() * force
    await get_tree().create_timer(combat_stats.knockback_recovery).timeout
    is_taking_knockback = false
    
    # 6. VFX
    if hit_effects and VFXManager:
        VFXManager.damage_effect(self, amount, hit_effects)
    
    # 7. Muerte
    if current_hp <= 0:
        is_dead = true
        death.emit()
```

## Sistemas Asociados

### HitEffectsConfig

**Ubicación:** `scripts/effects/hit_effects_config.gd`

Resource que configura efectos visuales de daño:

```gdscript
@export var enable_knockback_trail: bool = true
@export var screen_shake_intensity: float = 0.5
@export var floating_damage_size: int = 20
@export var floating_damage_color: Color = Color.RED
```

### VFXManager

Gestiona efectos visuales globales (números flotantes, screen shake, trails).

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/combat/hitbox.gd` | Sistema de detección de colisiones para aplicar daño |
| `scripts/combat/projectile_base.gd` | Clase base de proyectiles |
| `scripts/combat/arrow.gd` | Proyectil de flecha del Archer |
| `scripts/combat/healing_cup.gd` | Proyectil de curación del Cleric |
| `scripts/core/character_base.gd` | `take_damage()` - aplicación de daño |

## Balance y Tuning

Para ajustar dificultad:

1. **Aumentar Daño:** Modificar `combat_stats.base_damage`
2. **Knockback:** Cambiar `combat_stats.knockback_force`
3. **Auto-attack Range:** `Knight.auto_attack_range`, `Archer.auto_attack_range`
4. **Attack Cooldown:** `combat_stats.attack_cooldown`
5. **Enemy Damage:** Cambiar en script específico del enemigo

## Próximos Pasos

- Documentar FSM y máquinas de estados en `sistemas/fsm.md`
- Documentar efectos visuales en `efectos/hit-effects.md`
- Documentar enemigos y spawning en `enemigos/enemy-base.md`
