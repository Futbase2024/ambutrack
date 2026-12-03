// =====================================================
// EDGE FUNCTION: login-dni
// Login con DNI + contraseña resuelto en el servidor (auditoría 2026-12, punto 1.7).
//
// Sustituye al flujo antiguo `rpc('get_email_by_dni')` + login en el cliente, que
// permitía a cualquiera (sin sesión) averiguar el email asociado a un DNI.
//
// - El email nunca sale del servidor.
// - Respuesta única para DNI inexistente y clave incorrecta ("invalid_credentials").
// - Tiempo mínimo de respuesta en los fallos: no se puede distinguir por tiempo.
// - Límite de intentos fallidos por DNI y por IP (tabla public.login_intentos).
//
// Entrada:  POST { dni: string, password: string }
// Salida OK: 200 { access_token, refresh_token, expires_in, expires_at, token_type }
// Errores:  400 invalid_request · 401 invalid_credentials · 429 too_many_attempts · 500 server_error
//
// Deploy: supabase functions deploy login-dni --no-verify-jwt
// (sin JWT: se llama antes de tener sesión)
// =====================================================

import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const VENTANA_MINUTOS = 15;
const MAX_FALLOS_DNI = 5;
const MAX_FALLOS_IP = 30;
const RESPUESTA_MINIMA_MS = 900;
const DNI_VALIDO = /^[A-Z0-9-]{3,20}$/;

function respuesta(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function sha256(texto: string): Promise<string> {
  const datos = new TextEncoder().encode(texto);
  const hash = await crypto.subtle.digest('SHA-256', datos);
  return Array.from(new Uint8Array(hash)).map((b) => b.toString(16).padStart(2, '0')).join('');
}

function ipCliente(req: Request): string | null {
  const reenviada = req.headers.get('x-forwarded-for');
  if (reenviada) return reenviada.split(',')[0].trim();
  return req.headers.get('cf-connecting-ip') ?? req.headers.get('x-real-ip');
}

async function esperarHasta(inicio: number): Promise<void> {
  const restante = RESPUESTA_MINIMA_MS - (Date.now() - inicio);
  if (restante > 0) await new Promise((r) => setTimeout(r, restante));
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return respuesta(405, { error: 'method_not_allowed', message: 'Método no permitido' });
  }

  const inicio = Date.now();
  const fallo = async (status: number, error: string, message: string) => {
    await esperarHasta(inicio);
    return respuesta(status, { error, message });
  };

  // 1. Datos de entrada
  let dni: string;
  let password: string;
  try {
    const body = await req.json();
    dni = String(body?.dni ?? '').trim().toUpperCase();
    password = String(body?.password ?? '');
  } catch {
    return respuesta(400, { error: 'invalid_request', message: 'Petición no válida' });
  }
  if (!DNI_VALIDO.test(dni) || password.length === 0 || password.length > 72) {
    return fallo(401, 'invalid_credentials', 'DNI o contraseña incorrectos');
  }

  const url = Deno.env.get('SUPABASE_URL')!;
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const admin = createClient(url, serviceKey, { auth: { autoRefreshToken: false, persistSession: false } });

  const dniHash = await sha256(dni);
  const ip = ipCliente(req);
  const registrar = (exito: boolean) =>
    admin.from('login_intentos').insert({ dni_hash: dniHash, ip, exito });

  try {
    // 2. Límite de intentos fallidos
    const desde = new Date(Date.now() - VENTANA_MINUTOS * 60_000).toISOString();
    const { count: fallosDni } = await admin
      .from('login_intentos')
      .select('id', { count: 'exact', head: true })
      .eq('dni_hash', dniHash)
      .eq('exito', false)
      .gte('created_at', desde);
    let fallosIp = 0;
    if (ip) {
      const { count } = await admin
        .from('login_intentos')
        .select('id', { count: 'exact', head: true })
        .eq('ip', ip)
        .eq('exito', false)
        .gte('created_at', desde);
      fallosIp = count ?? 0;
    }
    if ((fallosDni ?? 0) >= MAX_FALLOS_DNI || fallosIp >= MAX_FALLOS_IP) {
      return fallo(429, 'too_many_attempts',
        `Demasiados intentos fallidos. Espera ${VENTANA_MINUTOS} minutos e inténtalo de nuevo.`);
    }

    // 3. DNI → email (solo usuarios activos). ilike = sin distinguir mayúsculas; el DNI
    //    ya está validado y no puede contener comodines (% _).
    const { data: usuario } = await admin
      .from('usuarios')
      .select('email')
      .ilike('dni', dni)
      .eq('activo', true)
      .limit(1)
      .maybeSingle();

    if (!usuario?.email) {
      await registrar(false);
      return fallo(401, 'invalid_credentials', 'DNI o contraseña incorrectos');
    }

    // 4. Login real contra Supabase Auth
    const publico = createClient(url, anonKey, { auth: { autoRefreshToken: false, persistSession: false } });
    const { data, error } = await publico.auth.signInWithPassword({ email: usuario.email, password });

    if (error || !data.session) {
      if (error?.status === 429) {
        return fallo(429, 'too_many_attempts', 'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.');
      }
      await registrar(false);
      return fallo(401, 'invalid_credentials', 'DNI o contraseña incorrectos');
    }

    await registrar(true);

    // Limpieza ocasional de registros antiguos (≈1 de cada 50 logins correctos)
    if (Math.random() < 0.02) {
      const ayer = new Date(Date.now() - 24 * 60 * 60_000).toISOString();
      await admin.from('login_intentos').delete().lt('created_at', ayer);
    }

    const s = data.session;
    return respuesta(200, {
      access_token: s.access_token,
      refresh_token: s.refresh_token,
      expires_in: s.expires_in,
      expires_at: s.expires_at,
      token_type: s.token_type,
    });
  } catch (e) {
    console.error('login-dni: error inesperado', e instanceof Error ? e.message : e);
    return fallo(500, 'server_error', 'No se pudo iniciar sesión. Inténtalo de nuevo.');
  }
});
