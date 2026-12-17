-- Ubicación (coordenadas) de domicilios de pacientes y centros hospitalarios
--
-- * *_geo_fuente: de dónde sale el punto
--     'auto'   = buscador de direcciones (Nominatim) → "sin revisar"
--     'manual' = colocado o confirmado por una persona en el minimapa
--   Un punto 'manual' nunca lo sobrescribe la búsqueda automática (lo controla la app).
-- * Si cambia la dirección o la localidad y en la misma operación no se envía
--   un punto nuevo, el punto se borra: así nunca se usa el de la dirección antigua.

alter table public.pacientes
  add column if not exists domicilio_geo_fuente text
  check (domicilio_geo_fuente in ('auto', 'manual'));

comment on column public.pacientes.domicilio_geo_fuente is
  'Origen de domicilio_latitud/longitud: auto (buscador, sin revisar) o manual (revisado en el mapa)';

alter table public.tcentros_hospitalarios
  add column if not exists coordenadas_geo_fuente text
  check (coordenadas_geo_fuente in ('auto', 'manual'));

comment on column public.tcentros_hospitalarios.coordenadas_geo_fuente is
  'Origen de coordenadas_gps: auto (buscador, sin revisar) o manual (revisado en el mapa)';

-- Los puntos que ya existen se dan por buenos
update public.pacientes
   set domicilio_geo_fuente = 'manual'
 where domicilio_latitud is not null
   and domicilio_longitud is not null
   and domicilio_geo_fuente is null;

update public.tcentros_hospitalarios
   set coordenadas_geo_fuente = 'manual'
 where coordenadas_gps is not null
   and coordenadas_geo_fuente is null;

-- Pacientes: cambia la dirección sin punto nuevo → se borra el punto
create or replace function public.fn_pacientes_invalidar_ubicacion()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if (new.domicilio_direccion is distinct from old.domicilio_direccion
      or new.localidad_id is distinct from old.localidad_id)
     and new.domicilio_latitud is not distinct from old.domicilio_latitud
     and new.domicilio_longitud is not distinct from old.domicilio_longitud then
    new.domicilio_latitud := null;
    new.domicilio_longitud := null;
  end if;
  if new.domicilio_latitud is null or new.domicilio_longitud is null then
    new.domicilio_geo_fuente := null;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_pacientes_invalidar_ubicacion on public.pacientes;
create trigger trg_pacientes_invalidar_ubicacion
  before update on public.pacientes
  for each row execute function public.fn_pacientes_invalidar_ubicacion();

-- Centros: igual (point no tiene "=", se compara como texto)
create or replace function public.fn_centros_invalidar_ubicacion()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if (new.direccion is distinct from old.direccion
      or new.localidad_id is distinct from old.localidad_id)
     and new.coordenadas_gps::text is not distinct from old.coordenadas_gps::text then
    new.coordenadas_gps := null;
  end if;
  if new.coordenadas_gps is null then
    new.coordenadas_geo_fuente := null;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_centros_invalidar_ubicacion on public.tcentros_hospitalarios;
create trigger trg_centros_invalidar_ubicacion
  before update on public.tcentros_hospitalarios
  for each row execute function public.fn_centros_invalidar_ubicacion();
