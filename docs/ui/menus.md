# Sistema de Menús

Sistema jerárquico de menús con animaciones de transición, navegación y flujo de juego.

## Arquitectura

```
BaseMenu (clase base)
├── MainMenu
├── CharacterSelection
├── GameModeMenu
├── OptionsMenu
└── PartyComposition

Features:
├── Animaciones de entrada/salida
├── Navegación automática con Tab
├── Enfoque inteligente de botones
└── Transiciones suaves
```

## BaseMenu

**Ubicación:** `scripts/ui/menus/base_menu.gd`

Clase base que proporciona funcionalidad común a todos los menús.

### Atributos

```gdscript
@export var enable_entrance_animation: bool = true
@export var enable_exit_animation: bool = true
@export var animation_duration: float = 0.3
@export var auto_focus_first_button: bool = true

var is_animating: bool = false
var buttons: Array[Button] = []
```

### Métodos Principales

#### `_on_menu_ready() -> void`

Virtual method que subclases pueden sobrescribir para setup personalizado.

```gdscript
func _on_menu_ready() -> void:
    pass  # Override en subclases
```

#### `animate_entrance() -> void`

Anima fade-in del menú.

```gdscript
func animate_entrance() -> void:
    is_animating = true
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 1.0, animation_duration)
    await tween.finished
    is_animating = false
```

#### `animate_exit() -> void`

Anima fade-out del menú.

```gdscript
func animate_exit() -> void:
    is_animating = true
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, animation_duration)
    await tween.finished
    is_animating = false
```

#### `go_to_scene(scene_name: String) -> void`

Navega a otra escena con transición suave.

```gdscript
func go_to_scene(scene_name: String) -> void:
    if enable_exit_animation:
        await animate_exit()
    
    # Cambiar escena
    var level = load("res://scenes/%s.tscn" % scene_name)
    if level:
        get_tree().change_scene_to_packed(level)
    else:
        printerr("Scene not found: scenes/%s.tscn" % scene_name)
```

## MainMenu

**Ubicación:** `scripts/ui/menus/main_menu.gd`

Menú principal con opciones: Play, Options, Quit.

### Flujo

```
MainMenu
├─ Play Button
│  └─ Verifica conexión multiplayer residual
│  └─ Navega a game_mode_menu
├─ Options Button
│  └─ Muestra panel de opciones
└─ Quit Button
   └─ Limpia multiplayer
   └─ Cierra aplicación
```

### Métodos

#### `_cleanup_multiplayer() -> void`

Cierra conexión multiplayer activa.

```gdscript
func _cleanup_multiplayer() -> void:
    if multiplayer.multiplayer_peer:
        print("⚠️ Cleaning up residual multiplayer connection")
        multiplayer.multiplayer_peer.close()
        await get_tree().process_frame
```

## CharacterSelection

**Ubicación:** `scripts/ui/menus/character_selection.gd`

Menú para seleccionar clase de personaje.

### Información de Personajes

```gdscript
const CHARACTER_INFO = {
    KNIGHT: {
        "name": "Knight",
        "description": "⚔️ Guerrero cuerpo a cuerpo\n\nAtaque: Alto\nVelocidad: Media\nRango: Corto"
    },
    ARCHER: {
        "name": "Archer",
        "description": "🏹 Atacante a distancia\n\nAtaque: Medio\nVelocidad: Alta\nRango: Largo"
    },
    CLERIC: {
        "name": "Cleric",
        "description": "☕ Sanador del equipo\n\nAtaque: Bajo\nVelocidad: Media\nRango: Medio"
    }
}
```

### Métodos

#### `_select_character(character_type: int) -> void`

Selecciona un personaje y actualiza UI.

```gdscript
func _select_character(character_type: int) -> void:
    selected_character = character_type
    
    # Actualizar descripción
    var info = CHARACTER_INFO[character_type]
    character_description.text = info["description"]
    
    # Habilitar botón confirmar
    confirm_button.disabled = false
    
    # Highlight del botón
    _highlight_button(character_type)
    
    print("Character selected: ", info["name"])
```

#### `_on_confirm_pressed() -> void`

Confirma selección y guarda en PlayerManager.

```gdscript
func _on_confirm_pressed() -> void:
    if selected_character == -1:
        return
    
    # Guardar en PlayerManager
    if has_node("/root/PlayerManager"):
        PlayerManager.set_selected_character(selected_character)
    
    # Navegar a siguiente pantalla
    go_to_scene("multiplayer_lobby" if GameState.is_multiplayer_mode() else "main")
```

## GameModeMenu

**Ubicación:** `scripts/ui/menus/game_mode_menu.gd`

Menú para seleccionar modo de juego (Solo/Multiplayer).

### Opciones

```
┌─ SOLO
├─ MULTIPLAYER (Local)
└─ MULTIPLAYER (Online)
```

## OptionsMenu

**Ubicación:** `scripts/ui/menus/options_menu.gd`

Menú de configuración con volumen y gráficos.

### Controles

#### Volumen

```gdscript
# Audio buses configurables
const MASTER_BUS = "Master"
const MUSIC_BUS = "Music"
const SFX_BUS = "SFX"

# Sliders con rango 0-100
master_volume_slider: HSlider  # Volume Master
music_volume_slider: HSlider   # Volume Música
sfx_volume_slider: HSlider     # Volume Efectos
```

### Métodos

#### `_on_master_volume_changed(value: float) -> void`

Ajusta volumen master.

```gdscript
func _on_master_volume_changed(value: float) -> void:
    var db = linear_to_db(value / 100.0)
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MASTER_BUS), db)
    master_volume_label.text = "%d%%" % int(value)
```

#### `_on_fullscreen_toggled(pressed: bool) -> void`

Alterna modo pantalla completa.

```gdscript
func _on_fullscreen_toggled(pressed: bool) -> void:
    var mode = DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED
    DisplayServer.window_set_mode(mode)
```

## PartyComposition

**Ubicación:** `scripts/ui/menus/party_composition.gd`

Menú para composición del equipo en multiplayer.

### Validaciones

```gdscript
# Límites de composición
max_knights: int = 2
max_archers: int = 2
max_clerics: int = 2
require_min_healer: bool = true
```

## Flujo de Menús

```
START
  │
  ├─► MainMenu
  │    ├─► Play
  │    │   └─► GameModeMenu
  │    │       ├─► Solo → CharacterSelection → Level
  │    │       └─► Multiplayer → MultiplayerLobby → PartyComposition → Level
  │    ├─► Options
  │    │   └─► OptionsMenu
  │    └─► Quit
  │        └─► Exit
  │
  └─► (Cargado en startup)
```

## Navegación Automática

```gdscript
# Enfoque automático
func _ready() -> void:
    _find_all_buttons()  # Buscar todos los botones
    
    if auto_focus_first_button and not buttons.is_empty():
        buttons[0].grab_focus()  # Enfocar primer botón

# Tab navigation
func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_focus_next"):
        var focused = get_focus_owner()
        if focused is Button:
            var idx = buttons.find(focused)
            var next_idx = (idx + 1) % buttons.size()
            buttons[next_idx].grab_focus()
```

## Estados de Botón

| Estado | Visual | Acción |
|--------|--------|--------|
| Normal | Blanco | --- |
| Hover | Highlight | Sonido (opcional) |
| Pressed | Deprimido | Ejecutar función |
| Selected | Amarillo | Destacado |
| Disabled | Gris | No interactivo |

## Transiciones entre Menús

### Fade Out → Cambio Escena → Fade In

```gdscript
# Transición típica
func transition_to_scene(scene_path: String) -> void:
    # 1. Fade out actual
    await animate_exit()
    
    # 2. Cargar nueva escena
    var packed_scene = load(scene_path)
    get_tree().change_scene_to_packed(packed_scene)
    
    # 3. Nueva escena hace fade in en su _ready()
```

## Mapeo de Archivos

| Archivo | Propósito |
|---------|-----------|
| `scripts/ui/menus/base_menu.gd` | Clase base |
| `scripts/ui/menus/main_menu.gd` | Menú principal |
| `scripts/ui/menus/character_selection.gd` | Selección de personaje |
| `scripts/ui/menus/game_mode_menu.gd` | Selección de modo |
| `scripts/ui/menus/options_menu.gd` | Configuración |
| `scripts/ui/menus/party_composition.gd` | Composición equipo |
| `scenes/main_menu.tscn` | Escena MainMenu |

## Próximas Mejoras

- Persistencia de configuración (JSON)
- Controles de entrada remapeable
- Animaciones más elaboradas
- Localizaciones multiidioma
