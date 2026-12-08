# Prompts de Google Stitch — AmbuTrack Web

> Creado el 08/12/2026. Rediseño de la web completa en Stitch, respetando la rejilla de gestión actual
> (`lib/core/widgets/gestion/`: `GestionLayout` + `GestionGrid`, usada en 64 pantallas).
>
> Tokens base: los mismos que el rediseño móvil (`apps/mobile/docs/design/stitch/00_design_system/DESIGN.md`).

## Cómo usarlos

1. Pega el **prompt maestro** en un proyecto nuevo de Stitch: genera el sistema de diseño, el shell y el Dashboard.
2. Cuando el Dashboard esté bien, exporta el `DESIGN.md` del proyecto a `00_design_system/DESIGN.md`.
3. Genera las demás pantallas **una a una en el mismo proyecto** con los prompts de la sección 2.
4. Si Stitch se desvía, añade al final: *"Mantén idénticos la barra lateral, la barra superior, los colores y la rejilla de gestión de las pantallas anteriores."*
5. Guarda cada export en `NN_nombre/code.html` (+ `screen.png`) y pásalo a Flutter con `/design-to-code`.

---

## 1. Prompt maestro

```
Diseña la aplicación web de escritorio "AmbuTrack", un sistema de gestión integral para empresas de ambulancias de transporte sanitario en España. La usan coordinadores, despachadores, gestores de flota y administradores, muchas horas al día en monitores de 1440–1920 px. Tiene que ser densa en información pero tranquila, con mucho contraste y lectura rápida. Estilo médico profesional y limpio, al nivel de un SaaS moderno, nunca recargado.

SISTEMA DE DISEÑO (el mismo que la app móvil de AmbuTrack):
- Primario: azul médico #1E40AF (suave #EFEFFF). Secundario: verde salud #059669 (suave #ECFDF5).
- Estados: éxito #0B835C, aviso #A06707, error #D23C3C, información #3370D5, emergencia #DC2626.
- Prioridades: alta #EA580C, media #D97706, baja #059669. Inactivo #6B7280.
- Fondo de página #F8FAFC, tarjetas #FFFFFF, superficie sutil #F1F5F9, texto #111827, texto secundario #6B7280, bordes #E5E7EB.
- Tipografía Inter. JetBrains Mono para matrículas (1234-ABC), DNI, códigos de servicio e identificadores.
- Tamaños: título de página 24/700, título de sección 18/600, cuerpo 14/400, etiquetas 12/500.
- Esquinas: tarjetas 12px, botones e inputs 10px (6px en los controles compactos de gestión).
- Profundidad: borde 1px #E5E7EB y sombra muy sutil 0 2px 8px rgba(17,24,39,0.04). Sin degradados fuertes ni glassmorphism.
- Rejilla de 8px. Iconos de contorno Material Symbols Rounded.

ESTRUCTURA COMÚN (shell):
- Barra lateral izquierda fija de 264px (que se puede plegar a 72px con solo iconos), con fondo blanco y borde derecho. Arriba, el logo de AmbuTrack (cruz médica + ambulancia estilizada en azul primario) y el selector de empresa (multiempresa). Debajo, la sección "Favoritos" y los grupos plegables: Dashboard, Servicios, Tráfico diario, Flota, Taller, Personal, Cuadrante y turnos, Almacén, Vestuario, Informes, Tablas maestras y Administración. El elemento activo va con fondo azul suave y una barra de 3px a la izquierda.
- Barra superior de 56px: migas de pan, búsqueda global centrada (atajo ⌘K), campana de notificaciones con badge numérico, alertas de caducidad, y avatar con nombre del usuario EN MAYÚSCULAS y su rol.

PANTALLAS DE GESTIÓN (OBLIGATORIO RESPETARLAS TAL CUAL, son el estándar actual de la app):
Estilo de programa de gestión de escritorio (ERP), denso y sobrio, sin tarjetas alrededor de la tabla. El área de contenido se divide en 4 franjas de borde a borde, separadas por líneas de 1px #E5E7EB:

1. Barra de herramientas (46px, fondo blanco): a la izquierda, un icono de 18px en azul primario y el título de la pantalla (14px, 700). Luego grupos de botones compactos (icono + texto de 13px) separados por divisores verticales de 22px: "Nuevo" como único botón relleno en azul primario, Editar, Eliminar (icono rojo), Duplicar | Actualizar, Exportar, Imprimir | un interruptor "Modo edición". Los botones deshabilitados van en gris #9CA3AF.

2. Barra de filtros (46px, fondo #F9FAFB), en una sola línea: un campo de búsqueda de 300×32px con lupa, desplegables compactos con la etiqueta delante ("Estado: [Todos ▾]", "Tipo: [Todos ▾]", 32px de alto, borde #D1D5DB, radio 6px), un rango de fechas y un botón de texto "Limpiar" con icono de embudo tachado.

3. Zona central: la REJILLA a la izquierda y la FICHA LATERAL a la derecha (360px, borde izquierdo #D1D5DB, que se puede ocultar con un botón »).
   Rejilla densa tipo Excel:
   - Cabecera de 34px, fondo #F0F2F5, títulos EN MAYÚSCULAS 11.5px, 700, letter-spacing 0.3, color #333333. La primera columna es "#" (44px, número de fila, con un icono de ajustes para el menú de columnas). Columna opcional de casillas. Cada cabecera tiene un indicador de orden ▲▼ y un embudo de filtro tipo Excel al pasar el ratón.
   - Fila de buscadores opcional bajo la cabecera (32px, fondo #F9FAFB): un mini input de 24px por columna con el placeholder "Filtrar…" y una lupa en la columna "#".
   - Filas de 32px (26px en modo compacto), texto de 13px #111827, líneas de rejilla verticales y horizontales de 0.5px #E5E7EB, filas alternas blanco / #F9FAFB, hover #F3F4F6.
   - Fila seleccionada: fondo azul muy suave #F0F4FF con una barra de 3px en azul primario a la izquierda. Algunas filas llevan esa barra izquierda en el color de urgencia o prioridad (rojo, naranja, ámbar).
   - Al pasar el ratón por una fila, a la derecha aparece una cajita flotante blanca con borde y sombra suave con 3 iconos pequeños (ver, editar, eliminar).
   - Estados y tipos en las celdas: SIN badges rellenos, solo un punto de color de 8px y el texto de 12.5px, 500 (p. ej. ● Disponible en verde, ● En taller en ámbar, ● Baja en rojo).
   - Columnas fijadas a la izquierda con un borde derecho #D1D5DB y scroll horizontal para el resto.
   - Matrículas, DNI y códigos en JetBrains Mono.
   Ficha lateral (detalle del registro seleccionado): cabecera de fondo #F9FAFB con el nombre del registro (14px, 700) y un subtítulo con puntos de estado; pestañas de texto de 12.5px con subrayado azul (General, Documentación, Historial…); contenido en filas "Etiqueta    Valor" (etiqueta de 110px gris #6B7280, valor #111827, 13px) agrupadas por separadores de sección "── CONTACTO ──" (11px gris, mayúsculas); botones de acción abajo, con borde superior.

4. Barra de estado (34px, fondo #F9FAFB, textos de 12px #4B5563): a la izquierda el resumen ("248 registros · 12 seleccionados · 3 en taller"); a la derecha "Filas: [25 ▾]", "26–50 de 248" y 4 botones de 26px (primera, anterior, "2 / 10", siguiente, última).

No uses tarjetas con sombra, esquinas grandes ni tablas espaciadas en estas pantallas: tienen que parecer una herramienta profesional de oficina, rápida y densa. Las tarjetas, KPI y esquinas de 12px se reservan para el Dashboard, el login, los diálogos y los informes.

DIÁLOGOS:
- Formularios de crear/editar en diálogo modal centrado de 640–880px, en dos columnas, con los botones "Cancelar" y "Guardar"/"Actualizar" abajo a la derecha. No se cierran al pulsar fuera.
- Confirmaciones y resultados en diálogo profesional: icono grande de 48px en un círculo de color suave, título de 20px en negrita, descripción de 15px y botón a todo el ancho. Nada de snackbars para errores ni borrados.

CONTENIDO: español de España, directo y profesional. Títulos y botones en tipo oración. Nombres de personas SIEMPRE EN MAYÚSCULAS. Datos realistas: hospitales españoles (Hospital Universitario Virgen del Rocío, Hospital Clínico San Carlos), matrículas 1234-ABC, DNI con letra, localidades andaluzas, servicios de diálisis, rehabilitación, altas y consultas.

Primera pantalla: el DASHBOARD (esta sí con tarjetas). Una fila de 4 KPI (servicios de hoy, en curso, ambulancias disponibles/total, incidencias abiertas), un gráfico de servicios por hora del día, el estado de la flota en tiempo real (lista de unidades con un punto de estado: En servicio/Disponible/Taller/Fuera de servicio), los próximos servicios de la siguiente hora, las alertas de caducidad (ITV, seguros, carnés, material sanitario) con su semáforo y la cobertura del cuadrante de hoy por franja (mañana/tarde/noche) con barras de progreso.
```

---

## 2. Prompts por pantalla

### 2.1 Pantallas de gestión (rejilla)

Empieza cada uno con:

> **"Usando el mismo shell y el patrón exacto de PANTALLA DE GESTIÓN (barra de herramientas + barra de filtros + rejilla densa + ficha lateral + barra de estado), diseña…"**

| # | Pantalla | Continuación del prompt |
|---|---|---|
| 02 | Planificar servicios | …la pantalla "Planificar servicios". Filtros: fecha, estado, tipo de traslado, centro. Columnas: código (mono), paciente EN MAYÚSCULAS, tipo de traslado, origen → destino, hora de recogida, modo (camilla/silla/andando), unidad asignada, estado. Barra izquierda de fila según la prioridad. Ficha lateral con pestañas General, Trayecto (con un minimapa de la ruta) e Historial. |
| 03 | Tráfico diario | …la pantalla "Tráfico diario" de despacho del día. Filtros: fecha, base, estado, unidad. Columnas: hora, código (mono), paciente EN MAYÚSCULAS, origen → destino, unidad, conductor, estado (En camino, Recogido, Finalizado…). Barra izquierda de fila por urgencia. Ficha lateral de asignación con las unidades disponibles y su dotación, y el botón "Asignar". |
| 06 | Vehículos | …la pantalla "Vehículos". Filtros: tipo (A1, A2, B, C), base, estado. Columnas fijadas: matrícula (mono) y marca/modelo; después tipo, base, km, estado, próxima ITV con punto de semáforo. Ficha lateral con pestañas General, Documentación (seguro, ITV, permisos con caducidades), Mantenimiento, Averías y Equipamiento. |
| 08 | Taller | …la pantalla "Órdenes de reparación". Columnas: nº de orden (mono), vehículo (matrícula mono), taller, fecha de entrada, días parado, coste, estado. Ficha lateral con las líneas de repuestos y mano de obra, y el total. |
| 09 | Personal | …la pantalla "Personal". Filtros: categoría, base, estado. Columnas: nombre EN MAYÚSCULAS, DNI (mono), categoría (TES, conductor, enfermero), base, contrato, caducidad de carné y certificaciones con un punto de semáforo. Ficha lateral con pestañas Datos, Formación, Documentación, Vestuario y Ausencias. |
| 11 | Control horario | …la pantalla "Control horario / fichajes GPS". Filtros: rango de fechas, trabajador, base, "solo anomalías". Columnas: fecha, trabajador EN MAYÚSCULAS, entrada, salida, horas totales, ubicación (icono de mapa), anomalía con un punto rojo. Ficha lateral con un minimapa del fichaje. |
| 13 | Almacén | …la pantalla "Almacén / stock" de material sanitario. Columnas: producto, lote (mono), stock actual, stock mínimo, caducidad con punto de semáforo, ubicación, proveedor. Las filas bajo el mínimo llevan la barra izquierda en ámbar. Ficha lateral con pestañas Producto, Movimientos y Proveedor. |
| 14 | Vestuario | …la pantalla "Solicitudes de vestuario". Columnas: fecha, trabajador EN MAYÚSCULAS, prenda, talla, cantidad, estado. Ficha lateral con el stock de esa prenda por talla. |
| 16 | Tabla maestra | …una tabla maestra estándar, "Centros hospitalarios". Columnas: nombre, tipo, localidad, provincia, teléfono, activo (punto de estado). Ficha lateral con los datos de contacto y la dirección. |
| 17 | Usuarios | …la pantalla "Usuarios y roles". Columnas: nombre EN MAYÚSCULAS, email, rol, empresa, último acceso, estado. Ficha lateral con pestañas Datos, Permisos (matriz módulo × ver/crear/editar/eliminar con interruptores) y Auditoría. |
| 18 | Incidencias | …la pantalla "Incidencias de servicio". Columnas: fecha y hora, código del servicio (mono), conductor EN MAYÚSCULAS, tipo de incidencia, estado (Pendiente, Aceptada, Rechazada). Ficha lateral con el mensaje del conductor y los botones de decisión de coordinación. |

### 2.2 Pantallas especiales (sin rejilla)

Empieza cada uno con:

> **"Usando exactamente el mismo sistema de diseño y el mismo shell (barra lateral y barra superior), diseña…"**

| # | Pantalla | Continuación del prompt |
|---|---|---|
| 01 | Login | …la pantalla de login a pantalla completa, sin shell: a la izquierda un panel azul primario con el logo, el lema "Gestión integral de transporte sanitario" y una ilustración lineal sutil de una ambulancia; a la derecha una tarjeta con email, contraseña, "Recordarme", "¿Has olvidado tu contraseña?" y el botón "Entrar". |
| 04 | Tiempo real | …la pantalla "Geolocalización en tiempo real": un mapa que ocupa casi todo el contenido, con las ambulancias como marcadores de color según su estado, y una lista lateral compacta de unidades; al seleccionar una, se ve la velocidad, el último GPS, el servicio actual y la dotación. |
| 05 | Formulario de servicio | …un diálogo grande para crear un servicio, con pasos: Paciente → Trayecto (origen y destino con autocompletado de centros hospitalarios) → Programación (fecha única o recurrente con días de la semana) → Movilidad y acompañantes → Resumen. Botones "Cancelar", "Anterior" y "Siguiente"/"Guardar". |
| 07 | Ficha de vehículo | …la ficha completa de una ambulancia a página completa: cabecera con matrícula (mono), foto, tipo y punto de estado; pestañas General, Documentación, Mantenimiento, Averías, Consumo y Km (con un gráfico de líneas) y Equipamiento. |
| 10 | Cuadrante | …el cuadrante mensual de turnos: filas = trabajadores EN MAYÚSCULAS, columnas = días, celdas compactas con el código de turno de color (M, T, N, L, V); arriba, una fila de cobertura por franja que se pone roja cuando faltan puestos. Barra de herramientas compacta: mes anterior/siguiente, copiar la semana, aplicar una plantilla. |
| 12 | Vacaciones y ausencias | …un calendario tipo Gantt por trabajador con barras de colores por tipo de ausencia y un panel lateral de solicitudes pendientes con los botones Aprobar/Rechazar. |
| 15 | Informes | …una galería de informes en tarjetas (servicios realizados, km por unidad, horas por trabajador, indicadores de calidad, costes operativos) y la vista de un informe con filtros, gráficos y una tabla exportable a PDF/Excel. |
| 19 | Mi perfil | …el perfil del usuario: datos personales, cambio de contraseña, preferencias (tema, idioma, columnas de tablas) y las empresas a las que tiene acceso. |
| 20 | Estados | …una hoja con los estados vacío, cargando (skeleton de la rejilla de gestión), error de conexión, 404 y sin permisos, con el mismo estilo. |

---

## 3. Estructura de carpetas para los exports

```
apps/web/docs/design/stitch/
├── PROMPTS.md                 # este archivo
├── 00_design_system/DESIGN.md
├── 00_dashboard/
├── 01_login/
├── 02_planificar_servicios/
├── 03_trafico_diario/
├── …
└── 20_estados/
```
