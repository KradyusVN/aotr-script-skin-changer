# ZeroXVN Hub · AOT:R V7.4

Hub de visualización local de cosméticos. Usa los modelos disponibles en el cliente y conserva la configuración de las versiones anteriores.

## Abrir

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/SkinChanger.lua"))()
```

La tecla **J** abre o minimiza el hub. El botón **X** lo cierra y restaura las modificaciones visuales que controla. Volver a ejecutarlo cierra primero la sesión anterior.

## Cambios de V7.4

### Kazeshini y montaje de espadas

Las piezas del arma comparten ahora una referencia de movimiento por mano. Se conserva la posición relativa de la geometría original, aunque las piezas del arma nativa tengan transformaciones diferentes. La visibilidad nativa sigue controlando las piezas al guardarlas o romperlas, sin perder la transparencia del modelo original.

El montaje utiliza los puntos de agarre y referencias de mano disponibles. Se eliminó la excepción que obligaba a Kazeshini a coincidir por el centro del mango. Se respetan los pivotes del mango y se prefiere el modelo de la mano correspondiente. Cuando el modelo no proporciona una referencia inequívoca, se mantiene un montaje ajustable: **Blades → Show blade adjustments → Both / Left / Right**. No se añadieron ángulos ni desplazamientos inventados a partir de los registros de plantilla.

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

El archivo completo compila con el compilador oficial de Luau. La suite de regresión extrae las funciones del archivo actual en cada ejecución y realiza **145 comprobaciones** mediante dobles controlados:

| Área | Comprobaciones |
| --- | ---: |
| Geometría, agarres y transparencia de espadas | 41 |
| Catálogo, favoritos, caché y búsqueda | 17 |
| Guardado, recuperación y validación de datos | 30 |
| Cierre y aislamiento entre sesiones | 6 |
| Tintes, texturas, efectos y accesorios independientes | 51 |

También se verifican los 45 registros de animación y los 350 candidatos de montaje integrados. Los registros de plantilla de espadas no se usan como montajes corporales confirmados.

**Estas pruebas no ejecutan el motor de Roblox.** La apariencia final de Kazeshini, la iluminación, la carga de assets y las animaciones deben comprobarse en el cliente. El estado de una textura y sus permisos de carga puede variar entre lugares.

### Ejecutar las comprobaciones

Requiere Python 3 y los binarios oficiales `luau` y `luau-compile` del [proyecto Luau](https://github.com/luau-lang/luau).

```bash
python3 tests/verify_hub.py --luau /ruta/luau --compiler /ruta/luau-compile
```

Si ambos binarios están en `PATH`, basta con `python3 tests/verify_hub.py`. Los archivos de prueba generados se crean en un directorio temporal y se eliminan al terminar.
