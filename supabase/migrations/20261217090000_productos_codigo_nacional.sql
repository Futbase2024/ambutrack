-- =====================================================================================
-- Código Nacional (CN) de los medicamentos (17/12/2026)
--
-- El CN es el código oficial de la AEMPS: 6 cifras + dígito de control. Se guarda sin punto
-- (7 cifras) y se muestra como 123456.7. El dígito de control es el de un EAN-13 de
-- '847000' + las 6 primeras cifras (así va en el código de barras de la caja).
-- `productos.codigo` sigue siendo la referencia interna del catálogo.
-- =====================================================================================

create or replace function public.fn_cn_valido(p_cn text)
returns boolean
language plpgsql
immutable
set search_path to 'public'
as $$
declare
  v_ean  text;
  v_suma integer := 0;
  i      integer;
begin
  if p_cn is null then
    return true;
  end if;
  if p_cn !~ '^[0-9]{7}$' then
    return false;
  end if;
  v_ean := '847000' || substr(p_cn, 1, 6);
  for i in 1..12 loop
    v_suma := v_suma + substr(v_ean, i, 1)::integer * (case when i % 2 = 0 then 3 else 1 end);
  end loop;
  return (10 - v_suma % 10) % 10 = substr(p_cn, 7, 1)::integer;
end;
$$;

alter table public.productos add column if not exists codigo_nacional varchar(7);

comment on column public.productos.codigo_nacional is
  'Código Nacional del medicamento (AEMPS): 7 cifras sin punto, la última es el dígito de control';
comment on column public.productos.codigo is 'Referencia interna del catálogo';

alter table public.productos drop constraint if exists chk_productos_codigo_nacional;
alter table public.productos
  add constraint chk_productos_codigo_nacional check (public.fn_cn_valido(codigo_nacional));

create unique index if not exists uq_productos_codigo_nacional
  on public.productos (codigo_nacional) where codigo_nacional is not null;
