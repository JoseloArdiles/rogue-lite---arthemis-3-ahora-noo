extends Node
class_name NetworkSync

## ⚠️ DEPRECATED - No usar
## La sincronización de red ahora se maneja directamente en PlayerCharacter
## Este archivo se mantiene solo para referencia histórica

# Este componente fue reemplazado por sincronización integrada en:
# - player_character.gd: _sync_state() y _sync_take_damage()
# - character_base.gd: _sync_take_damage()
#
# Si intentas agregar este componente a un personaje, causará conflictos
# con los RPCs de sincronización.

func _ready() -> void:
	push_warning("NetworkSync is deprecated. Synchronization is now handled in PlayerCharacter.")
	queue_free()  # Auto-eliminarse si se agrega accidentalmente
