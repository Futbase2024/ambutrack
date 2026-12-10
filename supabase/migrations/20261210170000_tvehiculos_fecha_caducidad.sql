-- Fecha de caducidad (fin de vida útil) del vehículo.
-- Carga inicial (10/12/2026) desde el listado de flota: fecha_adquisicion = caducidad - 10 años.
alter table public.tvehiculos add column if not exists fecha_caducidad date;
comment on column public.tvehiculos.fecha_caducidad is 'Fecha de fin de vida útil del vehículo (caducidad como ambulancia). Por defecto adquisición + 10 años.';
