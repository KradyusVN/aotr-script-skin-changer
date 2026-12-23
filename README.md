# ZeroXVN Hub · AOT:R V7.9

Hub de visualización local de cosméticos. Usa los modelos disponibles en el cliente y conserva la configuración de las versiones anteriores.

## Abrir

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/SkinChanger.lua"))()
```

La tecla **J** abre o minimiza el hub. El botón **X** lo cierra y restaura las modificaciones visuales que controla. Volver a ejecutarlo cierra primero la sesión anterior.

## Novedades de V7.9: organización y conjuntos con nombre

La navegación principal queda organizada en cuatro secciones:

| Sección | Contenido |
| --- | --- |
| **Cosméticos** | Catálogo, búsqueda, favoritos, objetos equipados y editores por objeto. |
| **Conjuntos** | Tres apariencias guardadas, con nombres editables y acciones para guardar, actualizar, cargar o eliminar. |
| **Rendimiento** | Opciones de FPS, contador y ambiente local. |
| **Ajustes** | Tarjetas agrupadas en uso diario, apariencia y animación, y herramientas avanzadas. |

Las categorías del catálogo se agrupan en **Equipo**, **Ropa** y **Complementos**. En ventanas de al menos 960 px de ancho lógico aparecen en una barra lateral; en ventanas menores se abren desde el botón de categoría junto al buscador. El panel desplegable se cierra al elegir una categoría, pulsar fuera, abrir una vista previa o cambiar de sección o tamaño. Mientras permanece abierto, la lista de fondo pausa su desplazamiento y la carga de miniaturas.

La barra de búsqueda y los filtros ocupan menos altura, dejando 44–46 px adicionales para el catálogo. Se conserva la cuadrícula compacta con cuatro columnas en el tamaño predeterminado, el tema negro y blanco y el desplazamiento suave. Redimensionar reorganiza las tarjetas existentes sin reconstruir el catálogo.

Para cambiar el nombre de un conjunto, abre **Conjuntos**, edita su nombre y pulsa **Renombrar** o **Enter**. Se admiten hasta 40 caracteres, incluidos acentos y emojis. Renombrar conserva los cosméticos y ajustes que ya estaban guardados. **Guardar conjunto / Actualizar** guarda tanto el nombre visible como la selección y los ajustes actuales.

Cada tarjeta indica si está vacía o cuántos elementos contiene. Puedes poner nombre a un espacio vacío antes de guardar; **Cargar** se habilita cuando ese espacio tiene una apariencia guardada. Los conjuntos anteriores siguen disponibles como **Conjunto 1**, **Conjunto 2** y **Conjunto 3** hasta que los renombres.

## Corrección de V7.8: brazos de Toji Shirt

Las piezas claras y neutras de los brazos y manos de **Toji Shirt / Toji's Attire** toman el color del miembro correspondiente del personaje. Así dejan de usar el blanco de la plantilla. Se respeta el color de cada brazo por separado y se usa `BodyColors` como respaldo si todavía no está disponible el miembro.

Estas piezas quedan separadas del color de la prenda: cambiar el tinte, elegir **Color sólido** o pulsar **Restore original appearance** conserva el tono de piel. La misma corrección se aplica al personaje equipado, las miniaturas, la vista previa y el editor de color. Una comprobación cada segundo actualiza las copias cuando cambia el personaje o su tono.

La identificación se limita a piezas claras de los grupos de brazos/manos de Toji en **Camisas / Atuendos**. Las piezas oscuras o con multiplicadores de color oscuros se mantienen como tela. Se conservan las texturas, mapas, materiales y geometría; pantalones, torso, piernas, pies y otras prendas no reciben esta adaptación.

## Novedad de V7.7: rueda del ratón más suave

El catálogo y las listas de ajustes del menú principal ahora se desplazan con una transición gradual al usar la rueda. La animación se adapta al tiempo entre fotogramas y frena al acercarse a su destino. Al invertir la rueda, se descarta el recorrido pendiente en la dirección anterior.

Roblox sigue gestionando la entrada de la rueda, la barra de desplazamiento y el control táctil. El hub suaviza únicamente la posición visual del contenido, con un solo contenedor; no añade otro desplazamiento a cada paso de rueda. Al pulsar una tarjeta se conserva su posición bajo el cursor. El cambio de pestaña, los filtros, las vistas previas, el redimensionado y el cierre sincronizan o cancelan la animación pendiente.

El suavizado está activo por defecto en la lista principal; no requiere cambiar ajustes ni el cargador.

## Novedades de V7.6

### Catálogo en cuadrícula

Los cosméticos aparecen en tarjetas compactas de 118 px de alto con miniatura, nombre, favorito y botón para equipar o quitar. Los objetos equipados conservan sus accesos a **Edit** y **Color**. La cuadrícula muestra **2 columnas en el tamaño mínimo, 4 por defecto y hasta 6 al ampliar**; los ajustes y las páginas de configuración siguen ocupando el ancho completo.

Cambiar el tamaño del menú reorganiza las tarjetas sin reconstruir el catálogo completo. La carga de miniaturas se concentra en los objetos visibles y próximos al área de desplazamiento, con una caché limitada a 64 vistas, o 32 en modo ligero. Se procesan como máximo dos miniaturas cada 100 ms, o una cada 180 ms en modo ligero; una operación costosa detiene el resto de esa tanda. Los modelos que aún no tengan geometría vuelven a intentarse después de 2 segundos. Cambiar un color invalida únicamente la miniatura afectada.

### Dos modos de color por objeto

El editor permite elegir **Con textura** o **Color sólido** para cada cosmético. El primer modo conserva los patrones originales; el segundo elimina las texturas y materiales de la copia visual para aplicar el color elegido directamente, incluso cuando la textura original es oscura.

El modo se guarda junto con el color, también dentro de los conjuntos. Las configuraciones anteriores siguen usando **Con textura**. El botón de restaurar recupera la apariencia original y desactiva el color personalizado de ese objeto.

### Kazeshini: En proceso

Kazeshini muestra **En proceso** en su tarjeta, en la vista previa y en el estado cuando está equipada. La búsqueda acepta también `kazenishi` y `kazanishi`. La advertencia identifica el ajuste pendiente de esta espada; se conserva el montaje por piezas restaurado en V7.5.

### Menos trabajo repetido

- Se reutilizan las entradas y el orden del catálogo mientras sus fuentes, selección, favoritos y opciones no cambien.
- Las miniaturas se actualizan con un presupuesto limitado, en lugar de revisar todos los objetos cada fotograma.
- El mantenimiento visual del catálogo se pausa con el menú oculto y se comprueba al abrirlo.
- Los recursos que llegan tarde continúan detectándose mediante el sondeo breve del catálogo.

## Funciones y compatibilidad

### Corrección de las espadas

Se restauró el sistema de montaje por piezas de V7.3. Cada `Handle` y `Blade_i` sigue el movimiento y la transparencia de su contraparte nativa.

Esto corrige dos regresiones de V7.4: una plantilla almacenada invisible podía dejar invisible la espada equipada, y se ocultaban piezas originales aunque su reemplazo no se hubiera creado. Ahora solo se oculta una pieza cuando su clon correspondiente está listo; si falta una plantilla o falla la clonación, la pieza original sigue visible.

Kazeshini vuelve a usar el montaje anterior. Se conservan las correcciones manuales de posición, rotación y escala en **Cosméticos → Espadas → Show blade adjustments → Both / Left / Right**. La comprobación visual final del agarre requiere el cliente de Roblox.

### Icono y contador de FPS movibles

Abre el hub con **J** para disponer del cursor; el icono también permanece visible con el menú abierto. Mantén pulsado el botón izquierdo sobre el icono o el contador de FPS y arrástralo. En pantalla táctil, mantén el dedo sobre el elemento y arrastra.

- Un clic corto en el icono abre o minimiza el hub; arrastrarlo no cambia la visibilidad del menú al soltar.
- El contador se puede activar desde **Rendimiento → Show FPS counter**.
- Ambos elementos permanecen dentro de la pantalla y se reajustan al cambiar la resolución.
- Sus posiciones se guardan al terminar el arrastre cuando el autoguardado está activo. **Ajustes → Preferencias → Guardar ajustes ahora** también las conserva.

### Tema negro y blanco

El fondo principal es negro, con paneles en gris oscuro y texto blanco. Los controles seleccionados y los botones claros usan texto negro para mantener el contraste. La paleta del editor de tintes continúa mostrando los colores que puedes aplicar a los cosméticos.

### Usar el editor de color

1. Equipa un accesorio en **Cosméticos → Accesorios**.
2. Pulsa **Color** en su tarjeta, o abre su editor de ajustes.
3. Elige **Con textura** o **Color sólido**.
4. Selecciona un color de la paleta o introduce HEX / RGB y pulsa **Apply HEX / Apply RGB**.
5. **Restore original appearance** recupera su apariencia original.

Cada accesorio tiene su propio color, incluso cuando hay varios equipados. El editor también admite capas, ropa, ODM y cartucheras. Incluye un selector desplazable de los cosméticos equipados y una vista previa estática.

**Con textura** modifica los multiplicadores de color de las copias visuales. Conserva los identificadores de textura, mapas PBR, materiales, UV y transparencia; también conserva la textura y forma temporal de los gradientes de partículas, haces y estelas.

**Color sólido** elimina las texturas de mallas, oculta las calcomanías y separa temporalmente los mapas PBR de la copia; usa un material liso y el RGB elegido directamente. Cambiar de modo restaura primero la apariencia base, por lo que los cambios no se acumulan. Los datos originales se conservan para restaurarlos y se liberan al eliminar la copia. Las piezas de pies preservadas no se tiñen.

El tinte con textura multiplica los colores que ya contiene la imagen: una zona negra no se vuelve clara al elegir blanco. El modo sólido resuelve ese límite en las mallas. En partículas, haces y estelas se conserva la textura que define su forma; el modo sólido aplica el RGB directamente a su secuencia de color, pero no convierte esas imágenes en una malla sin textura. Las vistas previas no simulan partículas ni la iluminación final del juego. [Referencia de Roblox: tintado de SurfaceAppearance](https://create.roblox.com/docs/art/modeling/surface-appearance#color-tinting).

### Navegación y rendimiento del catálogo

- Estrella para guardar favoritos; filtros **Todos / Favoritos / Equipados**.
- Orden **Orden: valor / Orden: A-Z** y botón **Actualizar**.
- Búsqueda por varias palabras, independiente del orden y de mayúsculas. También reconoce `kazenishi` y `kazanishi` como búsquedas de `Kazeshini`.
- Acceso directo a los ajustes y al color desde cada cosmético equipado.
- Caché breve de modelos y compatibilidad, invalidada cuando cambia la carpeta de recursos o al pulsar Actualizar.
- Búsqueda con una espera de 160 ms para agrupar pulsaciones y evitar reconstruir toda la lista por cada tecla.
- Catálogos bajo `Customisation` y `Customization`, incluso si ambas carpetas existen.

### Conjuntos y guardado

**Conjuntos** conserva tres apariencias con nombre. Al guardar una se incluyen los cosméticos, colores, modos de color, posiciones, rotaciones, escalas y ajustes de espadas, auras y alas. Los conjuntos antiguos, que solo guardaban la selección, siguen siendo compatibles. Cambiar el nombre modifica únicamente esa etiqueta; actualizar captura la apariencia actual.

Se conserva el archivo `AOTR_CosmeticLab_v6_0_<UserId>.json`. El autoguardado agrupa cambios durante 0.5 segundos y verifica la escritura. Antes de reemplazar un archivo válido guarda una copia `.bak`.

Si el archivo está dañado, no puede leerse o cambia externamente, el hub conserva los datos y pausa el guardado. **Ajustes → Preferencias → Respaldar el archivo conservado y reanudar el guardado** guarda una copia adicional antes de reanudarlo. El estado del guardado se muestra en Ajustes y Conjuntos. Si un nombre o conjunto solo pudo cambiarse durante la sesión, el aviso lo indica sin afirmar que se guardó en disco.

El cierre y la reaparición del personaje limpian conexiones, referencias y visualizaciones antiguas. La recopilación opcional de contribuciones conserva su comportamiento y continúa desactivada por defecto.

## Validación de esta versión

El archivo completo compila con el compilador oficial de Luau. La suite de regresión extrae las funciones del archivo actual en cada ejecución y realiza comprobaciones de regresión mediante dobles controlados:

| Área | Comprobaciones |
| --- | ---: |
| Compatibilidad de espadas, plantillas ocultas y reemplazos parciales | 34 |
| Catálogo, favoritos, caché, búsqueda y aviso de Kazeshini | 23 |
| Guardado, recuperación y validación de datos | 30 |
| Cierre y aislamiento entre sesiones | 6 |
| Tintes, color sólido, restauración, efectos y accesorios independientes | 112 |
| Arrastre, límites, clic y posiciones del icono y FPS | 47 |
| Reutilización del catálogo, recursos tardíos y mantenimiento del menú | 51 |
| Cuadrícula, acciones, escalado, desplazamiento y caché de miniaturas | 231 |
| Suavizado de rueda, cambios de sentido, navegación, barra y control táctil | 84 |
| Piel de Toji, separación de tela, vistas previas y actualización del personaje | 91 |
| Nombres de conjuntos, compatibilidad, tarjetas y persistencia | 109 |
| Navegación, categorías, panel desplegable y distribución adaptable | 188 |

En total son **1006 comprobaciones**, además de la compilación del archivo completo. Estas verificaciones comprueban el comportamiento del código; no representan una medición de FPS en el juego.

Las pruebas de espadas usan las funciones reales de creación y visibilidad. La regresión de plantilla oculta falla al ejecutarse contra V7.4 y pasa con el montaje restaurado.

También se verifican los 45 registros de animación y los 350 candidatos de montaje integrados. Los registros de plantilla de espadas no se usan como montajes corporales confirmados.

**Estas pruebas no ejecutan el motor de Roblox.** La apariencia final de Kazeshini, la iluminación, la carga de assets y las animaciones deben comprobarse en el cliente. El estado de una textura y sus permisos de carga puede variar entre lugares.

### Ejecutar las comprobaciones

Requiere Python 3 y los binarios oficiales `luau` y `luau-compile` del [proyecto Luau](https://github.com/luau-lang/luau).

```bash
python3 tests/verify_hub.py --luau /ruta/luau --compiler /ruta/luau-compile
```

Si ambos binarios están en `PATH`, basta con `python3 tests/verify_hub.py`. Los archivos de prueba generados se crean en un directorio temporal y se eliminan al terminar.
