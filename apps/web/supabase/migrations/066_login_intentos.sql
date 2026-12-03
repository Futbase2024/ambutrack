-- =============================================
-- SEGURIDAD (auditoría 2026-12, punto 1.7): login por DNI en servidor
--
-- La Edge Function `login-dni` resuelve DNI → email y hace el login en el
-- servidor, así el email nunca sale hacia el cliente. Esta tabla registra los
-- intentos para limitar la fuerza bruta (por DNI y por IP).
--
-- - El DNI se guarda como hash SHA-256 (nunca en claro).
-- - Solo la usa service_role (la Edge Function): RLS activado y sin políticas.
-- - Los registros de más de 1 día se borran desde la propia función.
-- =============================================
CREATE TABLE IF NOT EXISTS public.login_intentos (
  id BIGSERIAL PRIMARY KEY,
  dni_hash TEXT NOT NULL,
  ip TEXT,
  exito BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.login_intentos IS
  'Intentos de login por DNI (Edge Function login-dni). Solo service_role. DNI en SHA-256.';

CREATE INDEX IF NOT EXISTS idx_login_intentos_dni_fecha ON public.login_intentos (dni_hash, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_login_intentos_ip_fecha ON public.login_intentos (ip, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_login_intentos_fecha ON public.login_intentos (created_at);

ALTER TABLE public.login_intentos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.login_intentos FROM PUBLIC, anon, authenticated;
REVOKE ALL ON SEQUENCE public.login_intentos_id_seq FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.login_intentos TO service_role;
GRANT USAGE, SELECT ON SEQUENCE public.login_intentos_id_seq TO service_role;
