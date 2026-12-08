# Avisos de fin y exceso de jornada

Estado: implementado el 08/12/2026 (BD aplicada en Supabase; código sin commitear).

## Objetivo

Avisar al trabajador cuando llega su hora de salida y cada X minutos si sigue con la jornada
abierta, registrar el exceso con su motivo y avisar a coordinación si la jornada no se cierra.

## Flujo

```
07:00 Iniciar turno ─────────────── 14:50 ── 15:00 ── 15:15 ── … ── 16:30 ── (90 min) ──▶
       fin_previsto = turno.finReal  previo    fin     +15          +90     servidor → trabajador
       (cuadrante o plantilla,                                              + coordinación
        salida editable en caso C)
```

1. **Inicio de turno** (`RegistradorInicioTurno`): guarda `inicios_turno.fin_previsto` y programa
   los avisos locales (`AvisosJornadaService` + `CalculadorAvisosJornada`).
2. **Avisos locales** (`flutter_local_notifications.zonedSchedule`, IDs 471000-471025): funcionan con la
   app cerrada y sin cobertura. Se reprograman al entrar en sesión (`sincronizar`) y se cancelan al
   fichar la salida o cerrar sesión. Al tocarlos se abre `/registro-horario`.
3. **Registro horario**: la tarjeta muestra la salida prevista, la barra de progreso y el estado
   "Fuera de horario" (naranja).
4. **Finalizar jornada**: si el exceso supera `tolerancia_min` se pide el motivo
   (servicio en curso, relevo con retraso, olvidé fichar + hora real, otro + explicación).
   `fn_registrar_fin_turno` calcula `minutos_exceso` (entero).
5. **Servidor** (`pg_cron` `vigilar-jornadas-excedidas`, cada 5 min → `fn_vigilar_jornadas_excedidas`):
   jornada abierta pasados `aviso_coordinacion_min` → una notificación al trabajador y a
   admin/jefaturas/coordinación de la empresa (tipo `alerta`, `metadata.origen` =
   `jornada_excedida` / `jornada_sin_cerrar`). Solo una vez (`aviso_exceso_at`). Si tiene un
   traslado en curso no avisa (prolongación esperada).
6. **Web** (Personal → Horarios → Inicios de turno): columna "Jornada" (En curso / Abierta +X /
   En hora / +X), sección "Jornada" en la ficha y botón "Avisos jornada" para configurar.

## Configuración (por empresa)

`empresas.configuracion->'jornada'` (RPC `fn_config_jornada` / `fn_guardar_config_jornada`):

| Clave | Defecto | Rango |
|-------|---------|-------|
| `aviso_previo_min` | 10 | 0-120 (0 = sin previo) |
| `intervalo_min` | 15 | 5-120 |
| `max_avisos` | 6 | 0-24 |
| `tolerancia_min` | 10 | 0-120 |
| `aviso_coordinacion_min` | 90 | 15-720 |

## Migraciones

- `supabase/migrations/20261208120000_avisos_exceso_jornada.sql`
- `supabase/migrations/20261208130000_config_jornada_editable.sql`

## Pendiente / a vigilar

- Probar en dispositivo real (Android: receivers añadidos al manifiesto; iOS: avisos `active`).
- Con la app abierta los avisos locales salen como banner del sistema (no diálogo in-app).
- Las jornadas iniciadas con versiones antiguas de la app no tienen `fin_previsto` → sin avisos.
