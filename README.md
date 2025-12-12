# COFFEE BREAKERS

<p align="center"><img src="assets/README_COVER.png" width="900px" height="auto" alt="Artemis 3 Cover"></p>

## 📌 Introducción

El juego transcurre en una oficina contemporánea que hemos reinterpretado como un entorno de caos, donde cada
sector servirá como un escenario de combate. Los cubículos y pasillos se llenarán de pendientes voladores y archivos
que te perseguirán hasta que lides con ellos, y un “boss final” que encarna la presión ejecutiva de un cierre de
proyecto.
En este mundo, el café es la energía vital que mantiene al equipo en pie, mientras que los objetos de oficina se
convierten en herramientas de supervivencia: el DPS rango dispara lapiceras, el melee usa sellos corporativos y el
healer lanza cafés que hacen las veces de kits de primeros auxilios.
Esta transformación del ámbito cotidiano en un entorno lúdico establece un tono humorístico y paródico que
atraviesa toda la experiencia. Las reglas del universo son simples y consistentes: el trabajo nunca se acaba, los problemas siempre vuelven en oleadas y la única forma de llegar al final del día es colaborar, coordinar acciones y
comunicarse como equipo, en esta oficina nadie sobrevive solo.

---

## 👥 Equipo de Desarrollo

<div align="left">

<table>
  <thead>
    <tr>
      <th>Hugleidys Ortega</th>
      <th>Arte</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td><b>JOSE ARDILES UGAZ</b></td>
      <td>Game Developer / Architect</td>
    </tr>
    <tr>
      <td><b>Fernanda Di Zoccolo</b></td>
      <td>Game Designer</td>
    </tr>
  </tbody>
</table>

</div>


---

## ⚙️ Funcionalidades Principales

- **3 Arquetipos de Personajes**: Caballero (defensa), Arquero (rango), Clérigo (soporte).
- **Generación Procedural de Niveles**: Cada run genera un nivel único con múltiples salas y enemigos.
- **Sistema de Habilidades Dinámico**: Mejoras temporales y permanentes que afectan el gameplay.
- **IA Táctica Avanzada**: Enemigos que adaptan su estrategia según el comportamiento del jugador.
- **Jefes Épicos**: Encuentros memorables con patrones únicos y ataques telegráficos.
- **Multijugador Cooperativo**: Juega con amigos en partidas compartidas en tiempo real.
- **Efectos Visuales Pulidos**: Sistemas de impacto, explosiones y feedback visual inmediato.
- **Audio Dinámico**: Música adaptativa y SFX contextuales que reaccionan al gameplay.
- **Sistema de Progresión**: Desbloques permanentes que mejoran futuras runs.

---

## 🧠 Estructura del Juego

Artemis 3 se divide en módulos principales que trabajan en armonía para crear una experiencia fluida y desafiante.

### 🏠 Menú Principal y Selección de Personaje

<p align="center">
  <img src="assets/menu_preview.png" width="90%" alt="Menú Principal">
</p>

El menú principal te recibe con una atmósfera épica. Desde aquí, accedes a:
- **Nueva Partida**: Inicia un roguelike con un personaje elegido
- **Multijugador**: Invita amigos o únete a partidas existentes
- **Logros**: Visualiza tu progresión permanente
- **Opciones**: Ajusta sonido, gráficos y controles

La selección de personaje muestra:
- **Caballero**: Alto HP, defensa mejorada, golpes poderosos
- **Arquero**: Baja resistencia pero daño a rango y velocidad
- **Clérigo**: Soporte médico, buffs de equipo y sanación


<p align="center">
  <img src="assets/gameplay_preview.png" width="90%" alt="Gameplay Principal">
</p>

El combate en Artemis 3 es rápido, reactivo y exigente:

- **Movimiento Dinámico**: WASD para movimiento fluido
- **Ataque Básico**: Click izquierdo para ofensiva continua
- **Habilidades Especiales**: Teclas 1-4 para activar poderes únicos
- **Esquiva**: Space para evitar ataques telegráficos
- **Salud y Recursos**: Barra de vida visible con regeneración lenta

Cada sala presenta oleadas de enemigos con dificultad escalable. Derrota todos para avanzar.

### 📊 Salas y Generación Procedural

<p align="center">
  <img src="assets/level_generation.png" width="90%" alt="Generación de Niveles">
</p>

La generación procedural garantiza que cada run sea única:

- **Tilesets Variados**: Oficina, catacumbas, templos antiguos
- **Disposición Aleatoria**: Salas conectadas de forma orgánica





### 📱 Multijugador Cooperativo

<p align="center">
  <img src="assets/multiplayer.png" width="90%" alt="Modo Multijugador">
</p>

Juega con amigos en tiempo real:

- **Hasta 12 Jugadores**: Coordina estrategia con tu equipo
- **Sincronización en Red**: Combate fluido sin lag perceptible
- **Rebalanceo Dinámico**: La dificultad aumenta con más jugadores
- **Revividas Cooperativas**: Ayuda a aliados derribados
- **Recompensas Compartidas**: El botín se divide equitativamente

---

## 🛠️ Tecnologías Utilizadas

### Engine y Lenguajes:
![Godot Engine](https://img.shields.io/badge/Godot-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-478CBF?logo=godotengine&logoColor=white)

### Sistemas y Procedurales:
![Wave Function Collapse](https://img.shields.io/badge/Wave%20Function%20Collapse-FF6B6B?logoColor=white)
![Perlin Noise](https://img.shields.io/badge/Perlin%20Noise-FF6B6B?logoColor=white)
![Finite State Machines](https://img.shields.io/badge/Finite%20State%20Machines-FF6B6B?logoColor=white)

### Audio y Gráficos:
![GLSL](https://img.shields.io/badge/GLSL-5ACAED?logo=opengl&logoColor=white)
![WAV/OGG](https://img.shields.io/badge/Audio-Vorbis-FF6B6B?logoColor=white)

### Gestión del Proyecto:
![Git](https://img.shields.io/badge/Git-F05032?logo=git&logoColor=white)
![GitHub](https://img.shields.io/badge/GitHub-181717?logo=github&logoColor=white)

---

## 🚀 Cómo Jugar

### Requisitos Previos

- **Godot 4.x**: Descargador desde [godotengine.org](https://godotengine.org)
- **Sistema**: Windows 10+, macOS 10.12+, o Linux (Ubuntu 20.04+)

### Instalación y Ejecución

#### Opción 1: Ejecutar desde Godot Editor

1. **Clona o descarga** el repositorio.
2. **Abre Godot 4.x**.
3. **Abre el Proyecto**: Selecciona la carpeta raíz del proyecto.
4. **Presiona F5** o haz clic en **Play** para ejecutar.

#### Opción 2: Ejecutar versión compilada (cuando esté disponible)

1. **Descarga** la versión compilada desde Releases.
2. **Descomprime** el archivo.
3. **Ejecuta** `COFFEEBRAKERS.exe` (Windows) o `COFFEEBRAKERS.app` (macOS).

### Controles

| Acción | Tecla |
|--------|-------|
| Movimiento | WASD |
| Ataque Básico | Click Izquierdo |
| Pausa | ESC |

---

## 📂 Estructura del Proyecto

```
artemis-3/
├── scenes/              # Escenas principales del juego
│   ├── characters/      # Prefabs de personajes
│   ├── enemies/         # Prefabs de enemigos y jefes
│   ├── levels/          # Generadores de niveles
│   ├── ui/              # Interfaz de usuario
│   └── multiplayer/     # Escenas multijugador
├── scripts/             # Lógica GDScript
│   ├── character_spawner.gd
│   ├── finite_state_machine.gd
│   ├── level_generator.gd
│   └── ...
├── assets/              # Sprites, tilesets y recursos visuales
├── audio/               # Música y efectos de sonido
├── resources/           # Configuraciones y presets
└── docs/                # Documentación técnica
```


---

## 🔗 Enlaces

- [Video](#)

---

## 📄 Licencia

Este proyecto está licenciado bajo la **Licencia MIT** – ver archivo [LICENSE](LICENSE.txt) para más detalles.

---
