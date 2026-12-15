// =====================================================
// EDGE FUNCTION: leer-listado-personal
// Lee con Claude el listado de personal del programa de nóminas (PDF o foto)
// y devuelve una fila por trabajador con nombre y apellidos separados.
//
// El PDF se parte en páginas que se leen en paralelo (así no se pasa del
// tiempo máximo de la función con listados largos).
//
// No escribe nada en la base de datos: la web enseña la revisión, el usuario
// elige a quién importa y la grabación va por la RPC fn_importar_personal.
//
// Quién puede usarla: admin, jefe_personal.
// Secreto necesario: ANTHROPIC_API_KEY
//
// Deploy: supabase functions deploy leer-listado-personal
// =====================================================

import Anthropic from 'npm:@anthropic-ai/sdk';
import { PDFDocument } from 'npm:pdf-lib@1.17.1';
import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const ROLES = ['admin', 'jefe_personal'];
const TIPOS_IMAGEN = ['image/jpeg', 'image/png', 'image/webp'];
const TIPO_PDF = 'application/pdf';
const MAX_PAGINAS = 30;
const PARALELO = 6;
// 20 MB de PDF / 5 MB por imagen (en base64 ocupa ~4/3)
const MAX_BASE64_PDF = Math.floor((20 * 1024 * 1024 * 4) / 3);
const MAX_BASE64_IMAGEN = Math.floor((5 * 1024 * 1024 * 4) / 3);

/** Orden de los campos de cada fila (la salida va como lista para ahorrar tokens) */
const CAMPOS = [
  'codigo',
  'nombre',
  'apellidos',
  'dni',
  'direccion',
  'codigo_postal',
  'poblacion',
  'telefono_1',
  'telefono_2',
  'email',
  'nass',
] as const;

interface DocumentoEntrada {
  media_type: string;
  data: string;
}

interface LecturaPagina {
  filas: string[][];
  filas_dudosas: number[];
  avisos: string[];
}

class ErrorHttp extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

function respuesta(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

const ESQUEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['filas', 'filas_dudosas', 'avisos'],
  properties: {
    filas: {
      type: 'array',
      description: `Una lista por trabajador con ${CAMPOS.length} textos en este orden: ${CAMPOS.join(', ')}.`,
      items: { type: 'array', items: { type: 'string' } },
    },
    filas_dudosas: {
      type: 'array',
      items: { type: 'integer' },
      description: 'Posiciones (desde 0) en "filas" de los trabajadores con algún dato de lectura dudosa.',
    },
    avisos: {
      type: 'array',
      items: { type: 'string' },
      description: 'Problemas generales (página cortada, borrosa, no es un listado...). En español.',
    },
  },
} as const;

const INSTRUCCIONES = `Eres un asistente que transcribe listados de personal de una empresa de ambulancias española.

El documento es una tabla con columnas: Código, Nombre, DNI, Dirección, C.P., Población, Teléfono 1, Teléfono 2, E-mail, NASS.

Devuelve una lista por trabajador con exactamente ${CAMPOS.length} textos en este orden:
${CAMPOS.join(', ')}

Reglas:
- Transcribe cada celda tal cual (DNI, NASS, teléfonos y e-mail sin corregir). Celda vacía = "".
- La columna Nombre mezcla formatos. Sepáralo en nombre de pila y apellidos:
  · "ABUIN CAMACHO, SERGIO" → nombre "SERGIO", apellidos "ABUIN CAMACHO".
  · "AGUILAR BENITEZ ISABEL MARIA" (apellidos primero, sin coma) → nombre "ISABEL MARIA", apellidos "AGUILAR BENITEZ".
  · "AIDA ORTEGA PEREZ" (nombre primero) → nombre "AIDA", apellidos "ORTEGA PEREZ".
  · "GALAN CRUZ,CRISTIAN" → nombre "CRISTIAN", apellidos "GALAN CRUZ".
  Usa tu conocimiento de nombres y apellidos españoles para decidir el orden. Respeta partículas ("DE LA ROSA", "DEL POZO").
  Si no está claro, elige lo más probable y marca la fila como dudosa.
- Nombre y apellidos en MAYÚSCULAS, sin comas sobrantes.
- Una dirección partida en dos líneas es una sola celda.
- Ignora la cabecera, los pies de página y las filas sin nombre (solo código).
- Si el documento no es un listado de personal, devuelve filas vacías y explícalo en avisos.`;

function validarEntrada(body: unknown): DocumentoEntrada {
  const { media_type, data } = ((body as { documento?: unknown })?.documento ?? {}) as Partial<DocumentoEntrada>;
  if (typeof media_type !== 'string' || (media_type !== TIPO_PDF && !TIPOS_IMAGEN.includes(media_type))) {
    throw new ErrorHttp(400, 'Formato no admitido: usa PDF, JPG, PNG o WEBP');
  }
  if (typeof data !== 'string' || data.length === 0) {
    throw new ErrorHttp(400, 'Archivo vacío');
  }
  const max = media_type === TIPO_PDF ? MAX_BASE64_PDF : MAX_BASE64_IMAGEN;
  if (data.length > max) {
    throw new ErrorHttp(413, media_type === TIPO_PDF ? 'El PDF pasa de 20 MB' : 'La imagen pasa de 5 MB');
  }
  return { media_type, data };
}

async function comprobarPermiso(token: string): Promise<void> {
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: token } },
  });
  const { data: permitido, error } = await supabase.rpc('fn_rol_en', { p_roles: ROLES });
  if (error || permitido !== true) {
    throw new ErrorHttp(403, 'No tienes permiso para importar personal');
  }
}

/** Parte el PDF en documentos de una página (base64) */
async function paginasPdf(base64: string): Promise<string[]> {
  let pdf: PDFDocument;
  try {
    pdf = await PDFDocument.load(Uint8Array.from(atob(base64), (c) => c.charCodeAt(0)), { ignoreEncryption: true });
  } catch (_) {
    throw new ErrorHttp(422, 'No se pudo abrir el PDF: comprueba que no está dañado ni protegido');
  }
  const total = pdf.getPageCount();
  if (total === 0) {
    throw new ErrorHttp(422, 'El PDF no tiene páginas');
  }
  if (total > MAX_PAGINAS) {
    throw new ErrorHttp(413, `El PDF tiene ${total} páginas: el máximo es ${MAX_PAGINAS}`);
  }
  const paginas: string[] = [];
  for (let i = 0; i < total; i++) {
    const una = await PDFDocument.create();
    const [copia] = await una.copyPages(pdf, [i]);
    una.addPage(copia);
    paginas.push(await una.saveAsBase64());
  }
  return paginas;
}

async function leerParte(client: Anthropic, bloque: Anthropic.Beta.BetaContentBlockParam) {
  const stream = client.beta.messages.stream({
    model: 'claude-opus-5-5',
    max_tokens: 32000,
    betas: ['server-side-fallback-2026-07-01'],
    fallbacks: 'default',
    output_config: { effort: 'low', format: { type: 'json_schema', schema: ESQUEMA } },
    system: INSTRUCCIONES,
    messages: [{ role: 'user', content: [bloque, { type: 'text', text: 'Transcribe el listado.' }] }],
  });
  const mensaje = await stream.finalMessage();
  if (mensaje.stop_reason === 'refusal') {
    throw new ErrorHttp(422, 'No se pudo leer el documento.');
  }
  if (mensaje.stop_reason === 'max_tokens') {
    throw new ErrorHttp(422, 'Una página tiene demasiadas filas para leerla de una vez.');
  }
  const texto = mensaje.content.find((b) => b.type === 'text');
  if (!texto || texto.type !== 'text') {
    throw new ErrorHttp(502, 'La lectura vino vacía');
  }
  const lectura = JSON.parse(texto.text) as LecturaPagina;
  if (!Array.isArray(lectura?.filas) || !Array.isArray(lectura?.avisos)) {
    throw new ErrorHttp(502, 'La lectura no tiene el formato esperado');
  }
  return { lectura, mensaje };
}

/** Ejecuta las tareas con un máximo de PARALELO a la vez, conservando el orden */
async function enParalelo<T>(tareas: (() => Promise<T>)[]): Promise<T[]> {
  const resultados: T[] = new Array(tareas.length);
  let siguiente = 0;
  const trabajador = async () => {
    while (siguiente < tareas.length) {
      const i = siguiente++;
      resultados[i] = await tareas[i]();
    }
  };
  await Promise.all(Array.from({ length: Math.min(PARALELO, tareas.length) }, trabajador));
  return resultados;
}

function aObjeto(fila: string[], pagina: number, dudosa: boolean): Record<string, unknown> {
  const obj: Record<string, unknown> = { pagina, dudosa };
  CAMPOS.forEach((campo, i) => {
    obj[campo] = typeof fila[i] === 'string' ? fila[i].trim() : '';
  });
  return obj;
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  try {
    const token = req.headers.get('Authorization');
    if (!token) {
      throw new ErrorHttp(401, 'Sesión no válida');
    }
    if (!Deno.env.get('ANTHROPIC_API_KEY')) {
      throw new ErrorHttp(503, 'La lectura con IA no está configurada (falta ANTHROPIC_API_KEY)');
    }
    const documento = validarEntrada(await req.json());
    await comprobarPermiso(token);

    const bloques: Anthropic.Beta.BetaContentBlockParam[] =
      documento.media_type === TIPO_PDF
        ? (await paginasPdf(documento.data)).map((data) => ({
            type: 'document' as const,
            source: { type: 'base64' as const, media_type: TIPO_PDF, data },
          }))
        : [
            {
              type: 'image' as const,
              source: { type: 'base64' as const, media_type: documento.media_type as 'image/png', data: documento.data },
            },
          ];

    const client = new Anthropic({ apiKey: Deno.env.get('ANTHROPIC_API_KEY'), maxRetries: 1 });
    const partes = await enParalelo(bloques.map((b) => () => leerParte(client, b)));

    const filas: Record<string, unknown>[] = [];
    const avisos: string[] = [];
    let entrada = 0;
    let salida = 0;
    partes.forEach(({ lectura, mensaje }, p) => {
      const dudosas = new Set(lectura.filas_dudosas ?? []);
      lectura.filas.forEach((f, i) => {
        if (Array.isArray(f)) {
          filas.push(aObjeto(f, p + 1, dudosas.has(i)));
        }
      });
      const prefijo = partes.length > 1 ? `Página ${p + 1}: ` : '';
      avisos.push(...lectura.avisos.map((a) => prefijo + a));
      entrada += mensaje.usage.input_tokens;
      salida += mensaje.usage.output_tokens;
    });
    console.log(`📄 leer-listado-personal: ${bloques.length} parte(s), ${filas.length} filas, in=${entrada} out=${salida}`);
    return respuesta(200, { filas, avisos, paginas: bloques.length, modelo: partes[0]?.mensaje.model ?? '' });
  } catch (e) {
    if (e instanceof ErrorHttp) {
      return respuesta(e.status, { error: e.message });
    }
    if (e instanceof Anthropic.RateLimitError) {
      return respuesta(429, { error: 'Servicio de lectura saturado: inténtalo en un minuto' });
    }
    if (e instanceof Anthropic.AuthenticationError) {
      console.error('❌ leer-listado-personal: ANTHROPIC_API_KEY no válida');
      return respuesta(503, { error: 'La lectura con IA no está bien configurada' });
    }
    if (e instanceof Anthropic.APIError) {
      console.error(`❌ leer-listado-personal: API ${e.status}: ${e.message}`);
      return respuesta(502, { error: 'No se pudo leer el documento ahora mismo' });
    }
    console.error('❌ leer-listado-personal:', e);
    return respuesta(500, { error: 'Error inesperado leyendo el documento' });
  }
});
