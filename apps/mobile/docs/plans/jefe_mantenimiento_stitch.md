# Jefe de Mantenimiento — adaptación a Stitch (16/12/2026)

Fuente: `docs/design/stitch/Jefe Mantenimiento/*/code.html`. Base: trabajo del 15/12 (sin commit).

## Decisiones del usuario
- **Inicio**: rejilla 2×2 de Stitch (Operativos, En taller, De baja, Incidencias abiertas). Se quita la
  tarjeta degradada y los 3 accesos. Las tarjetas son pulsables (Flota filtrada / Incidencias).
- **Almacén**: barra inferior con 4 pestañas (el almacén vive en el modo Farmacia y Material). En el
  Inicio se añade la sección **Material** (stock bajo + caducidades) en modo consulta; si el usuario
  también tiene el modo Farmacia, al pulsarla va al almacén.
- **Ficha de vehículo**: una sola pantalla con scroll, con las secciones de Stitch en su orden (Datos,
  Último checklist, ITV y documentación, Equipamiento, Historial) y debajo los extras actuales
  (vencimientos, ficha técnica, identificación, documentos, ITV, ITS, incidencias).

## Pasos
1. Widgets comunes Stitch: `core/widgets/jefatura/jefatura_stitch.dart` (estilos, bloque con título
   fuera de la tarjeta, indicador 2×2, fila con divisores).
2. Inicio: indicadores 2×2, Urgente, Próximos vencimientos (barras), Material, ITS.
3. Incidencias: tarjeta Stitch (mono, badge, miniaturas, "Ver detalle").
4. Detalle de incidencia: cabecera con nº y prioridad, fotos 2 columnas, resto con estilo Stitch.
5. Flota: tarjeta "AMB-01 1234-ABC / SVA · km" + badge.
6. Ficha de vehículo: scroll único.
7. Planificar: retoques visuales.
8. `flutter analyze` (con autorización) → 0 avisos.
