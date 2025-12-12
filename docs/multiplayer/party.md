# Composición del Equipo (Party)

Sistema de selección de personajes, composición del equipo, sinergia entre clases y gestión de límites de composición.

## Arquitectura de Equipo

```
Party Composition
├── Player Characters (1-4)
│   ├── Knight
│   ├── Archer
│   └── Cleric
├── Party Rules
│   ├── Max Players: 4
│   ├── Min Players: 1
│   ├── Sinergia de Clases
│   └── Balance Automático
└── Party State
    ├── Formation
    ├── Buffs Compartidos
    └── Combo Counter
```

## PartyComposition

**Ubicación:** `scripts/multiplayer/party_composition.gd`

Gestor centralizado de composición del equipo.

### Atributos

```gdscript
class_name PartyComposition
extends Node

# Configuración
@export var max_party_size: int = 4
@export var min_party_size: int = 1
@export var enable_class_synergy: bool = true
@export var enable_auto_balance: bool = true

# Estado
var party_members: Array[PlayerCharacter] = []
var composition_rules: CompositionRules
var synergy_bonuses: Dictionary = {}
```

### CompositionRules

```gdscript
class CompositionRules:
    # Límites por clase
    var max_knights: int = 2
    var max_archers: int = 2
    var max_clerics: int = 2
    
    # Requisitos mínimos
    var require_min_healer: bool = true
    var require_min_tank: bool = false
    
    # Restricciones especiales
    var allow_duplicates: bool = true
    var allow_all_same_class: bool = false
```

## Selección de Personaje

### Escena de Selección

```
PartyCompositionScene (escena)
├── CharacterSelectPanel
│   ├── Knight Option
│   ├── Archer Option
│   ├── Cleric Option
│   └── RandomOption
├── PartyPreview
│   ├── Selected Members Display
│   ├── Synergy Display
│   └── Stats Preview
└── Controls
    ├── ConfirmButton
    └── CancelButton
```

### Selección por Jugador

```gdscript
@rpc("reliable")
func player_select_character(peer_id: int, character_class: String) -> void:
    # Host valida la selección
    if not is_multiplayer_authority():
        return
    
    # Verificar si selección es válida
    if not _is_valid_character_selection(character_class, peer_id):
        invalid_selection.emit(peer_id, "Invalid selection")
        return
    
    # Agregar a composición
    var player_character = _instantiate_character(character_class)
    party_members.append(player_character)
    
    # Notificar a todos
    confirm_party_member.emit(peer_id, character_class)
    
    # Recalcular bonificaciones
    _recalculate_synergy_bonuses()
```

## Validación de Composición

```gdscript
func _is_valid_character_selection(character_class: String, peer_id: int) -> bool:
    # Verificar si ya está en party
    for member in party_members:
        if member.multiplayer_authority == peer_id:
            return false  # Ya tiene personaje seleccionado
    
    # Verificar límite de clase
    var class_count = 0
    for member in party_members:
        if member.character_class == character_class:
            class_count += 1
    
    var max_count = _get_max_for_class(character_class)
    if class_count >= max_count:
        return false
    
    # Verificar límite total
    if party_members.size() >= max_party_size:
        return false
    
    # Verificar requisito de healer
    if composition_rules.require_min_healer:
        var has_healer = false
        for member in party_members:
            if member.character_class == "Cleric":
                has_healer = true
                break
        
        if not has_healer and character_class != "Cleric":
            # Este sería último miembro sin healer
            if party_members.size() + 1 >= max_party_size:
                return false
    
    return true

func _get_max_for_class(character_class: String) -> int:
    match character_class:
        "Knight":
            return composition_rules.max_knights
        "Archer":
            return composition_rules.max_archers
        "Cleric":
            return composition_rules.max_clerics
        _:
            return 1
```

## Sinergia de Clases

### Cálculo de Sinergia

```gdscript
func _recalculate_synergy_bonuses() -> void:
    synergy_bonuses.clear()
    
    var class_counts = {
        "Knight": 0,
        "Archer": 0,
        "Cleric": 0
    }
    
    # Contar clases
    for member in party_members:
        class_counts[member.character_class] += 1
    
    # Aplicar bonificaciones de sinergia
    if class_counts["Knight"] >= 2:
        _apply_knight_synergy()
    
    if class_counts["Archer"] >= 2:
        _apply_archer_synergy()
    
    if class_counts["Cleric"] >= 2:
        _apply_cleric_synergy()
    
    # Bonificaciones de composición mixta
    if class_counts["Knight"] > 0 and class_counts["Archer"] > 0:
        _apply_knight_archer_synergy()
    
    if class_counts["Archer"] > 0 and class_counts["Cleric"] > 0:
        _apply_archer_cleric_synergy()
    
    if class_counts["Knight"] > 0 and class_counts["Cleric"] > 0:
        _apply_knight_cleric_synergy()
    
    synergy_calculated.emit(synergy_bonuses)
```

### Bonificaciones de Sinergia

```gdscript
# Doble Knight: +20% Defensa
func _apply_knight_synergy() -> void:
    for member in party_members:
        if member.character_class == "Knight":
            member.stats.defense_multiplier += 0.1
    synergy_bonuses["Double Knight"] = "Defense +20%"

# Doble Archer: +15% Velocidad de Ataque
func _apply_archer_synergy() -> void:
    for member in party_members:
        if member.character_class == "Archer":
            member.stats.attack_speed_multiplier += 0.15
    synergy_bonuses["Double Archer"] = "Attack Speed +15%"

# Doble Cleric: +30% Curación
func _apply_cleric_synergy() -> void:
    for member in party_members:
        if member.character_class == "Cleric":
            member.stats.heal_power_multiplier += 0.3
    synergy_bonuses["Double Cleric"] = "Healing +30%"

# Knight + Archer: Arrow Knights (Arcos físicos más fuertes)
func _apply_knight_archer_synergy() -> void:
    for member in party_members:
        if member.character_class == "Archer":
            member.stats.projectile_damage_multiplier += 0.2
    synergy_bonuses["Knight+Archer"] = "Archer Damage +20%"

# Archer + Cleric: Holy Arrows (Flechas curativas)
func _apply_archer_cleric_synergy() -> void:
    for member in party_members:
        if member.character_class == "Archer":
            member.can_shoot_healing_arrow = true
    synergy_bonuses["Archer+Cleric"] = "Healing Arrows unlocked"

# Knight + Cleric: Paladin (Defensa + Curación)
func _apply_knight_cleric_synergy() -> void:
    for member in party_members:
        if member.character_class == "Knight":
            member.stats.heal_received_multiplier += 0.2
            member.stats.defense_multiplier += 0.05
    synergy_bonuses["Knight+Cleric"] = "Def +5%, Healing +20%"
```

## Estadísticas de Equipo

```gdscript
class PartyStats:
    var total_health: int = 0
    var total_damage: int = 0
    var total_defense: int = 0
    var total_heal_power: int = 0
    var average_speed: float = 0.0
    var recommended_difficulty: int = 1

func calculate_party_stats() -> PartyStats:
    var stats = PartyStats.new()
    
    for member in party_members:
        stats.total_health += member.max_hp
        stats.total_damage += member.stats.attack_power
        stats.total_defense += member.stats.defense
        stats.total_heal_power += member.stats.heal_power
        stats.average_speed += member.stats.movement_speed
    
    stats.average_speed /= float(party_members.size())
    
    # Calcular dificultad recomendada
    var power_level = (stats.total_damage + stats.total_defense) / float(party_members.size())
    stats.recommended_difficulty = int(power_level / 50) + 1  # Normalizar
    stats.recommended_difficulty = clampi(stats.recommended_difficulty, 1, 5)
    
    return stats
```

## Equilibrio Automático

Si está habilitado, ajustar enemigos según party:

```gdscript
func _apply_auto_balance(level_config: LevelGeneratorConfig) -> void:
    if not enable_auto_balance:
        return
    
    var party_stats = calculate_party_stats()
    var difficulty_multiplier = party_stats.recommended_difficulty / 3.0
    
    # Ajustar spawner de enemigos
    level_config.enemy_spawn_multiplier = difficulty_multiplier
    level_config.enemy_health_multiplier = difficulty_multiplier * 0.8
    level_config.enemy_damage_multiplier = difficulty_multiplier * 0.9
```

## Formaciones de Equipo

```gdscript
enum Formation {
    BALANCED,      # Distribución uniforme
    OFFENSE,       # Más damage, menos defensa
    DEFENSE,       # Más defensa, menos damage
    SUPPORT,       # Enfoque en curación
    CUSTOM
}

func apply_formation(formation: Formation) -> void:
    match formation:
        Formation.BALANCED:
            # Mantener stats normales
            pass
        Formation.OFFENSE:
            for member in party_members:
                member.stats.attack_power_multiplier = 1.2
                member.stats.defense_multiplier = 0.8
        Formation.DEFENSE:
            for member in party_members:
                member.stats.attack_power_multiplier = 0.8
                member.stats.defense_multiplier = 1.3
        Formation.SUPPORT:
            for member in party_members:
                if member.character_class == "Cleric":
                    member.stats.heal_power_multiplier = 1.5
                else:
                    member.stats.attack_power_multiplier = 0.9
```

## Flujo de Selección

```
Game Start
├─ MultiplayerLobby
│  └─ Player Selects Character
│     ├─ Send RPC: player_select_character(peer_id, "Knight")
│     └─ Host Validates
│
├─ PartyCompositionScene
│  ├─ All Players Select
│  ├─ Host Checks Validity
│  └─ Calculate Synergies
│
└─ Level Generation
   ├─ Apply Auto-Balance
   ├─ Set Difficulty
   └─ Spawn Level & Party
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/multiplayer/party_composition.gd` | Gestor de composición |
| `scripts/multiplayer/character_spawner.gd` | Instanciación de personajes |
| `scenes/party_composition.tscn` | Escena de selección |
| `scripts/characters/*.gd` | Clases de personaje |

## Límites Predefinidos

```
Max Party Size: 4
- Max Knights: 2
- Max Archers: 2
- Max Clerics: 2

Min Requirements:
- Min Players: 1
- Recommend Min Healer: true
```

## Próximas Mejoras

- Personalización de límites por dificultad
- Bonificaciones dinámicas basadas en cooperación
- Sistema de combo de equipo (3+ hits coordinados)
- Estadísticas perseguidas de composición favoritas
