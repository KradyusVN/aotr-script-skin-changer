# ZeroXVN Hub · AOT:R V7.5

Hub de visualización local de cosméticos. Usa los modelos disponibles en el cliente y conserva la configuración de las versiones anteriores.

## Abrir

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/SkinChanger.lua"))()
```

La tecla **J** abre o minimiza el hub. El botón **X** lo cierra y restaura las modificaciones visuales que controla. Volver a ejecutarlo cierra primero la sesión anterior.

## Cambios de V7.5

### Corrección de las espadas

Se restauró el sistema de montaje por piezas de V7.3. Cada `Handle` y `Blade_i` sigue el movimiento y la transparencia de su contraparte nativa.

Esto corrige dos regresiones de V7.4: una plantilla almacenada invisible podía dejar invisible la espada equipada, y se ocultaban piezas originales aunque su reemplazo no se hubiera creado. Ahora solo se oculta una pieza cuando su clon correspondiente está listo; si falta una plantilla o falla la clonación, la pieza original sigue visible.

Kazeshini vuelve a usar el montaje anterior. Se conservan las correcciones manuales de posición, rotación y escala en **Blades → Show blade adjustments → Both / Left / Right**. La comprobación visual final del agarre requiere el cliente de Roblox.

### Icono y contador de FPS movibles

Abre el hub con **J** para disponer del cursor; el icono también permanece visible con el menú abierto. Mantén pulsado el botón izquierdo sobre el icono o el contador de FPS y arrástralo. En pantalla táctil, mantén el dedo sobre el elemento y arrastra.

- Un clic corto en el icono abre o minimiza el hub; arrastrarlo no cambia la visibilidad del menú al soltar.
- El contador se puede activar desde **FPS & Weather → Show FPS counter**.
- Ambos elementos permanecen dentro de la pantalla y se reajustan al cambiar la resolución.
- Sus posiciones se guardan al terminar el arrastre cuando el autoguardado está activo. **Settings → General → Save settings now** también las conserva.

### Tema negro y blanco

El fondo principal es negro, con paneles en gris oscuro y texto blanco. Los controles seleccionados y los botones claros usan texto negro para mantener el contraste. La paleta del editor de tintes continúa mostrando los colores que puedes aplicar a los cosméticos.

### Colores con texturas originales

1. Equipa un accesorio en **Cosmetics → Accessories**.
2. Pulsa **Color / original texture** en su tarjeta, o abre su editor de ajustes.
3. Selecciona un color de la paleta o introduce HEX / RGB y pulsa **Apply HEX / Apply RGB**.
4. **Restore original colors** restaura sus colores originales.

Cada accesorio tiene su propio color, incluso cuando hay varios equipados. El editor también admite capas, ropa, ODM y cartucheras. Incluye un selector desplazable de los cosméticos equipados y una vista previa estática.

El tinte modifica los multiplicadores de color de las copias visuales. Conserva los identificadores de textura, mapas PBR, materiales, UV y transparencia; también conserva la textura y forma temporal de los gradientes de partículas, haces y estelas. Los cambios no se acumulan al pasar de un color a otro. Las piezas de pies preservadas no se tiñen.

El tinte multiplica los colores que ya contiene la textura: conserva los patrones, pero una zona negra no se vuelve clara al elegir blanco. Las vistas previas no simulan partículas ni la iluminación final del juego. [Referencia de Roblox: tintado de SurfaceAppearance](https://create.roblox.com/docs/art/modeling/surface-appearance#color-tinting).

### Navegación y rendimiento del catálogo

- Estrella para guardar favoritos; filtros **All / Favorites / Equipped**.
- Orden **Sort: value / Sort: A-Z** y botón **Refresh**.
- Búsqueda por varias palabras, independiente del orden y de mayúsculas. También reconoce `kazenishi` como búsqueda de `Kazeshini`.
- Acceso directo a los ajustes y al color desde cada cosmético equipado.
- Caché breve de modelos y compatibilidad, invalidada cuando cambia la carpeta de recursos o al pulsar Refresh.
- Búsqueda con una espera de 160 ms para agrupar pulsaciones y evitar reconstruir toda la lista por cada tecla.
- Catálogos bajo `Customisation` y `Customization`, incluso si ambas carpetas existen.

### Conjuntos y guardado

**Settings → Loadouts** conserva tres conjuntos. Al guardar uno se incluyen los cosméticos, colores, posiciones, rotaciones, escalas y ajustes de espadas, auras y alas. Los conjuntos antiguos, que solo guardaban la selección, siguen siendo compatibles.

Se conserva el archivo `AOTR_CosmeticLab_v6_0_<UserId>.json`. El autoguardado agrupa cambios durante 0.5 segundos y verifica la escritura. Antes de reemplazar un archivo válido guarda una copia `.bak`.

Si el archivo está dañado, no puede leerse o cambia externamente, el hub conserva los datos y pausa el guardado. **Settings → General → Back up preserved file and resume saving** guarda una copia adicional antes de reanudarlo. El estado del guardado se muestra en Settings.

El cierre y la reaparición del personaje limpian conexiones, referencias y visualizaciones antiguas. La recopilación opcional de contribuciones conserva su comportamiento y continúa desactivada por defecto.

## Validación de esta versión

El archivo completo compila con el compilador oficial de Luau. La suite de regresión extrae las funciones del archivo actual en cada ejecución y realiza comprobaciones de regresión mediante dobles controlados:

| Área | Comprobaciones |
| --- | ---: |
| Compatibilidad de espadas, plantillas ocultas y reemplazos parciales | 34 |
| Catálogo, favoritos, caché y búsqueda | 17 |
| Guardado, recuperación y validación de datos | 30 |
| Cierre y aislamiento entre sesiones | 6 |
| Tintes, texturas, efectos y accesorios independientes | 51 |
| Arrastre, límites, clic y posiciones del icono y FPS | 47 |

Las pruebas de espadas usan las funciones reales de creación y visibilidad. La regresión de plantilla oculta falla al ejecutarse contra V7.4 y pasa con el montaje restaurado.

También se verifican los 45 registros de animación y los 350 candidatos de montaje integrados. Los registros de plantilla de espadas no se usan como montajes corporales confirmados.

**Estas pruebas no ejecutan el motor de Roblox.** La apariencia final de Kazeshini, la iluminación, la carga de assets y las animaciones deben comprobarse en el cliente. El estado de una textura y sus permisos de carga puede variar entre lugares.

### Ejecutar las comprobaciones

Requiere Python 3 y los binarios oficiales `luau` y `luau-compile` del [proyecto Luau](https://github.com/luau-lang/luau).

```bash
python3 tests/verify_hub.py --luau /ruta/luau --compiler /ruta/luau-compile
```

Si ambos binarios están en `PATH`, basta con `python3 tests/verify_hub.py`. Los archivos de prueba generados se crean en un directorio temporal y se eliminan al terminar.
