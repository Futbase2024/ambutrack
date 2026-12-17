// =====================================================
// EDGE FUNCTION: cima-medicamento
// Consulta el nomenclátor público de la AEMPS (CIMA) para el catálogo de
// productos: por Código Nacional (autocompletar) o por nombre (buscar el CN).
//
// Solo lee de CIMA; no escribe nada en la base de datos. Devuelve el CN con
// su dígito de control (7 cifras), que CIMA no incluye.
//
// Entrada (POST JSON): { "cn": "652437" | "652437.4" }  o  { "nombre": "acetilcisteina" }
// Salida: { "presentaciones": [ { cn, nombre, principio_activo, laboratorio, receta, comercializado } ] }
//
// Quién puede usarla: cualquier usuario autenticado (JWT verificado por Supabase).
// Deploy: supabase functions deploy cima-medicamento
// =====================================================

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const CIMA = 'https://cima.aemps.es/cima/rest';
const MAX_RESULTADOS = 50;

interface PresentacionCima {
  cn?: string;
  nombre?: string;
  pactivos?: string;
  labtitular?: string;
  receta?: boolean;
  comerc?: boolean;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

/** Dígito de control del CN: el del EAN-13 '847000' + 6 cifras */
function digitoControl(seis: string): number {
  const ean = `847000${seis}`;
  let suma = 0;
  for (let i = 0; i < 12; i++) {
    suma += Number(ean[i]) * (i % 2 === 1 ? 3 : 1);
  }
  return (10 - (suma % 10)) % 10;
}

function mapear(p: PresentacionCima) {
  const seis = (p.cn ?? '').replace(/\D/g, '');
  return {
    cn: seis.length === 6 ? `${seis}${digitoControl(seis)}` : null,
    nombre: p.nombre ?? '',
    principio_activo: p.pactivos ?? null,
    laboratorio: p.labtitular ?? null,
    receta: p.receta ?? false,
    comercializado: p.comerc ?? false,
  };
}

async function consultar(url: string): Promise<PresentacionCima[]> {
  const res = await fetch(url, { headers: { Accept: 'application/json' } });
  if (res.status === 204 || res.status === 404) {
    return [];
  }
  if (!res.ok) {
    throw new Error(`CIMA respondió ${res.status}`);
  }
  const texto = await res.text();
  if (!texto.trim()) {
    return [];
  }
  const data = JSON.parse(texto) as { resultados?: PresentacionCima[] };
  return data.resultados ?? [];
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return json({ error: 'Método no permitido' }, 405);
  }

  let body: { cn?: string; nombre?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: 'Cuerpo JSON no válido' }, 400);
  }

  const cifras = (body.cn ?? '').replace(/\D/g, '');
  const nombre = (body.nombre ?? '').trim();

  try {
    let presentaciones: PresentacionCima[];
    if (cifras) {
      if (cifras.length !== 6 && cifras.length !== 7) {
        return json({ error: 'El código nacional tiene 7 cifras (ej.: 652437.4)' }, 400);
      }
      const seis = cifras.slice(0, 6);
      if (cifras.length === 7 && digitoControl(seis) !== Number(cifras[6])) {
        return json({ error: 'El dígito de control no cuadra: revisa el número' }, 400);
      }
      presentaciones = await consultar(`${CIMA}/presentaciones?cn=${seis}`);
    } else if (nombre.length >= 3) {
      const q = encodeURIComponent(nombre);
      presentaciones = await consultar(`${CIMA}/presentaciones?nombre=${q}&comerc=1`);
    } else {
      return json({ error: 'Indica un código nacional o al menos 3 letras del nombre' }, 400);
    }
    return json({ presentaciones: presentaciones.slice(0, MAX_RESULTADOS).map(mapear) });
  } catch (e) {
    console.error('cima-medicamento:', e);
    return json({ error: 'No se pudo consultar CIMA (AEMPS). Inténtalo de nuevo en unos minutos.' }, 502);
  }
});
