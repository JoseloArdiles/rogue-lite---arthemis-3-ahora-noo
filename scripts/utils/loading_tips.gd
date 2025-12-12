class_name LoadingTips
extends RefCounted

## 💡 SISTEMA DE TIPS PARA LOADING SCREEN
## Tips corporativos y de gameplay

static var tips: Array[Dictionary] = [
	{
		"icon": "💡",
		"text": "Consejo: Los bosses marcan sus ataques especiales. ¡Esquívalos!"
	},
	{
		"icon": "📋",
		"text": "Tip: Revisa tu correo corporativo antes de cada expedición. Podría contener información vital."
	},
	{
		"icon": "🛡️",
		"text": "Supervivencia: El Caballero puede bloquear ataques, pero solo por tiempo limitado."
	},
	{
		"icon": "🏹",
		"text": "Arquera: Mantén distancia de los enemigos."
	},
	{
		"icon": "☕",
		"text": "Clérigo: Tus tazas de café curan aliados. ¡No las desperdicies en enemigos!"
	},
	{
		"icon": "💬",
		"text": "Comunicación: Presiona ESPACIO para abrir la rueda de mensajes rápidos."
	},
	{
		"icon": "📊",
		"text": "Productividad: Completar objetivos secundarios aumenta tu evaluación de desempeño."
	},
	{
		"icon": "⏰",
		"text": "Tiempo: Cada ronda tiene un límite de tiempo. ¡Gestiona bien tus recursos!"
	},
	{
		"icon": "🎯",
		"text": "Estrategia: Los enemigos tienen patrones de ataque. Observa y aprende."
	},
	{
		"icon": "💼",
		"text": "Recursos Humanos: No olvides llenar tu reporte de incidentes después de cada misión."
	},
	{
		"icon": "📈",
		"text": "Progreso: Derrotar jefes desbloquea nuevas áreas del edificio corporativo."
	},
	{
		"icon": "🔄",
		"text": "Cooperación: En multiplayer, revive a tus compañeros antes de que mueran permanentemente."
	},
	{
		"icon": "⚡",
		"text": "Habilidades Potenciadas: Las habilidades especiales tienen cooldown. Úsalas con sabiduría."
	},
	{
		"icon": "🗂️",
		"text": "Archivos: Recoger documentos desbloquea lore sobre RogueCorp."
	},
	{
		"icon": "🎲",
		"text": "RNG: Las recompensas son aleatorias, pero puedes mejorar tus probabilidades con combo task."
	},
	{
		"icon": "🏢",
		"text": "Oficina: Cada piso tiene un jefe diferente. Estudia sus mecánicas de ataque."
	},
	{
		"icon": "🍕",
		"text": "Break Time: Usa los tiempos descanso en cada piso para recuperar salud."
	},
	{
		"icon": "📞",
		"text": "Emergencia: Si todo falla, llama al 0800-HELP. (No garantizamos respuesta rápida)"
	},
	{
		"icon": "⚠️",
		"text": "Advertencia: Deadline puede aparecer sin previo aviso. Mantente alerta."
	},
	{
		"icon": "🔍",
		"text": "Exploración: Revisa todos los cubículos. Algunos contienen suministros ocultos."
	},
	{
		"icon": "💪",
		"text": "Teamwork: Un equipo coordinado es más eficiente que heroes individuales."
	}
]

## Obtener un tip aleatorio
static func get_random_tip() -> Dictionary:
	if tips.is_empty():
		return {"icon": "💡", "text": "¡Buena suerte en tu expedición!"}
	
	return tips[randi() % tips.size()]

## Obtener tip por categoría
static func get_tip_by_category(category: String) -> Dictionary:
	var filtered = tips.filter(func(tip): return tip.text.begins_with(category))
	
	if filtered.is_empty():
		return get_random_tip()
	
	return filtered[randi() % filtered.size()]

## Obtener varios tips (sin repetir)
static func get_multiple_tips(count: int) -> Array[Dictionary]:
	var shuffled = tips.duplicate()
	shuffled.shuffle()
	
	var result: Array[Dictionary] = []
	for i in range(min(count, shuffled.size())):
		result.append(shuffled[i])
	
	return result
