# Presentación EmerTrack · Ambulancias Barbate S.C.A.

Presentación corta (unos 10 minutos) seguida de una demo en directo (unos 15 minutos). No se habla de precio.

## Archivos

| Archivo | Para qué sirve |
|---------|----------------|
| `contenido.js` | Todos los textos. Se cambian aquí y sirven para el HTML y el PowerPoint |
| `presentacion.html` | Presentación en el navegador. ← → para avanzar, F para pantalla completa y Cmd+P para guardar en PDF |
| `generar_pptx.js` | Genera `EmerTrack_Ambulancias_Barbate.pptx`, con notas del orador en cada diapositiva |
| `capturas/` | Capturas de pantalla. Si falta una, la diapositiva muestra un hueco marcado |

Para generar el PowerPoint, desde esta carpeta:

```bash
npm install pptxgenjs
node generar_pptx.js
```

## Capturas necesarias

Hay que guardarlas en `capturas/` con estos nombres exactos. Las de la web, a 1440 px de ancho o más. La del móvil, en vertical.

| Archivo | Pantalla |
|---------|----------|
| `01_planificar_servicios.png` | Web → Servicios → Planificar servicios, con servicios del día |
| `02_cuadrante.png` | Web → Personal → Cuadrante, o la planificación de ausencias |
| `03_ficha_vehiculo.png` | Web → Vehículos → lista de vehículos |
| `05_app_inicio.png` | App → pantalla de inicio de un técnico con turno activo |

⚠️ En las capturas no deben salir datos reales de pacientes (nombre, DNI, dirección). Usa datos de prueba o recorta la imagen.

## Preparación antes de la reunión

- [ ] Web abierta en el portátil con sesión de coordinación, en el panel operativo
- [ ] Móvil con la app abierta y sesión de técnico o conductor de la **misma empresa** que la web
- [ ] Pantalla del móvil duplicada en el proyector: QuickTime → Nuevo vídeo → elegir el iPhone
- [ ] Un servicio de prueba con un paciente ficticio, preparado para asignarlo en directo
- [ ] Un producto próximo a caducar y una ITV próxima, para que se vean las alertas
- [ ] Notificaciones del móvil activadas y el modo "No molestar" desactivado

## Guion de la demo (unos 15 minutos)

1. **Panel operativo (web, 1 min).** Qué se ve nada más entrar: servicios del día, vehículos y alertas.
2. **Planificar un servicio (web, 3 min).** Crear o abrir el servicio de prueba y asignarlo a una dotación. Enseñar de pasada la programación recurrente.
3. **Llega al móvil (app, 1 min).** Aparece la notificación y el servicio en la lista del técnico.
4. **Inicio de turno (app, 2 min).** Fichaje y checklist del vehículo.
5. **Realizar el traslado (app y web, 3 min).** Cambiar estados en el móvil (en camino, recogido, finalizado…) y enseñar en la web cómo cambian solos.
6. **Cierre (app, 2 min).** Material usado, una incidencia de ejemplo y la encuesta de satisfacción.
7. **Resolver la incidencia (web, 1 min).** Coordinación la recibe y decide.
8. **Vuelta rápida (web, 2 min).** Cuadrante, ficha de vehículo con ITV, y caducidades y oxígeno.

Volver a la presentación, diapositiva "Siguientes pasos" (tecla `End`).

## Preguntas probables

- **¿Hay que instalar algo?** La web va en el navegador y la app se descarga del App Store.
- **¿Podemos traer nuestros datos?** Sí: personal, flota, tablas maestras y servicios programados.
- **¿Quién ve qué?** Permisos por rol, y cada empresa solo ve sus datos.
- **¿Funciona sin cobertura?** Hay que comprobar qué hace la app sin conexión antes de prometer nada.
- **¿Precio?** Se trata en otra reunión.
