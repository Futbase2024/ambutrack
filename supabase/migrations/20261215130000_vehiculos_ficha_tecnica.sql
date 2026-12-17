-- =====================================================
-- Ficha técnica del vehículo (tarjeta ITV)
--
-- La mayoría de datos técnicos ya tenían columna en tvehiculos (version,
-- color, potencia_cv, cilindrada, tipo_combustible, medida_neumaticos,
-- fecha_primera_matriculacion, tarjeta_itv, ficha_tecnica_url).
-- Se añaden los que faltaban para guardar lo que trae la tarjeta ITV.
-- =====================================================

alter table public.tvehiculos
  add column if not exists mma_kg integer check (mma_kg is null or mma_kg > 0),
  add column if not exists longitud_mm integer check (longitud_mm is null or longitud_mm > 0),
  add column if not exists anchura_mm integer check (anchura_mm is null or anchura_mm > 0),
  add column if not exists altura_mm integer check (altura_mm is null or altura_mm > 0),
  add column if not exists nivel_emisiones text,
  add column if not exists contrasena_homologacion text;

comment on column public.tvehiculos.mma_kg is 'Masa máxima autorizada (F.2 de la tarjeta ITV), en kg';
comment on column public.tvehiculos.longitud_mm is 'Longitud total (F.6 de la tarjeta ITV), en mm';
comment on column public.tvehiculos.anchura_mm is 'Anchura total (F.5 de la tarjeta ITV), en mm';
comment on column public.tvehiculos.altura_mm is 'Altura total (F.4 de la tarjeta ITV), en mm';
comment on column public.tvehiculos.nivel_emisiones is 'Nivel de emisiones (V.9 de la tarjeta ITV), p. ej. EURO 6EA';
comment on column public.tvehiculos.contrasena_homologacion is 'Contraseña de homologación del vehículo completado (K.1)';
comment on column public.tvehiculos.tarjeta_itv is 'Nº de serie de la tarjeta ITV';
comment on column public.tvehiculos.ficha_tecnica_url is 'PDF/imagen de la tarjeta ITV en el bucket documentos (carpeta itv/{empresa}/fichas_tecnicas)';
