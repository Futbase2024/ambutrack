-- Claves en texto plano retiradas: el acceso se gestiona con cuentas de Supabase Auth (admin-users)
alter table public.tpersonal drop column if exists pwd, drop column if exists pwd_web;
