// =====================================================
// EDGE FUNCTION: leer-cuadrante-imagen
// Lee la foto o captura del cuadrante mensual con Claude (visión) y devuelve
// la misma estructura que el lector de Excel: mes, año y, por fila, el nombre
// y el código de cada día. Marca los días en que la lectura es dudosa.
//
// No escribe nada en la base de datos: la web enseña la vista previa, el
// usuario corrige y la importación va por la RPC fn_importar_cuadrante.
//
// Quién puede usarla: admin, jefe_personal, jefe_trafico, coordinador.
// Secreto necesario: ANTHROPIC_API_KEY
//
// Deploy: supabase functions deploy leer-cuadrante-imagen
// =====================================================

import Anthropic from 'npm:@anthropic-ai/sdk';
import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const ROLES = ['admin', 'jefe_personal', 'jefe_trafico', 'coordinador'];
const TIPOS_IMAGEN = ['image/jpeg', 'image/png', 'image/webp'];
const MAX_IMAGENES = 2;
// Límite de la API por imagen: 5 MB (en base64 ocupa ~4/3)
const MAX_BASE64 = Math.floor((5 * 1024 * 1024 * 4) / 3);

interface ImagenEntrada {
  media_type: string;
  data: string;
}

interface FilaLeida {
  numero: number;
  nombre: string;
  codigos: string[];
  dias_dudosos: number[];
}

interface Lectura {
  mes: number;
  anio: number;
  numero_dias: number;
  filas: FilaLeida[];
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

/** Esquema de la salida estructurada (sin nulos: 0 = no se pudo leer) */
const ESQUEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['mes', 'anio', 'numero_dias', 'filas', 'avisos'],
  properties: {
    mes: { type: 'integer', description: 'Mes del título (1-12). 0 si no se ve.' },
    anio: { type: 'integer', description: 'Año del título (ej. 2027). 0 si no se ve.' },
    numero_dias: { type: 'integer', description: 'Número de columnas de día del mes (28-31).' },
    filas: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['numero', 'nombre', 'codigos', 'dias_dudosos'],
        properties: {
          numero: { type: 'integer', description: 'Número de la fila en la hoja (columna de la izquierda). 0 si no hay.' },
          nombre: { type: 'string', description: 'Nombre tal cual aparece, en mayúsculas.' },
          codigos: {
            type: 'array',
            items: { type: 'string' },
            description: 'Un elemento por día, en orden desde el día 1. Cadena vacía si la celda está vacía.',
          },
          dias_dudosos: {
            type: 'array',
            items: { type: 'integer' },
            description: 'Días (1-31) cuya lectura no es segura.',
          },
        },
      },
    },
    avisos: {
      type: 'array',
      items: { type: 'string' },
      description: 'Problemas generales de la imagen (cortada, borrosa, filas que faltan...). En español.',
    },
  },
} as const;

function instrucciones(codigos: string[]): string {
  return `Eres un asistente que transcribe cuadrantes mensuales de turnos de una empresa de ambulancias.

La imagen (o imágenes, si el mes está partido en dos) muestra una hoja de cálculo:
- Un título con el mes y el año, por ejemplo "ENERO 2027".
- Una fila con las letras de los días de la semana (L M X J V S D) y otra con los números de día 1..31.
- Una fila por trabajador: número, nombre y un código por día.

Códigos válidos en esta empresa: ${codigos.join(', ')}.
Además pueden aparecer "APx" (asuntos propios, con un número o letra), y años como "2026" o "2027" (vacaciones de ese año).

Reglas:
- Transcribe exactamente lo que pone cada celda. No inventes ni completes patrones.
- Celda vacía o solo coloreada = "". Los colores no importan, solo el texto.
- Ignora filas totalmente en negro o sin ningún código.
- Usa la fila de números de día para alinear cada celda con su columna; cuida no desplazar códigos una columna.
- Si dudas entre dos lecturas (por ejemplo "8" y "6", "M" y "N"), elige la más probable y añade el día a dias_dudosos.
- Si hay dos imágenes, son partes del mismo mes: junta las filas sin repetirlas.
- Si la imagen no es un cuadrante, devuelve filas vacías y explícalo en avisos.`;
}

function validarEntrada(body: unknown): ImagenEntrada[] {
  const imagenes = (body as { imagenes?: unknown })?.imagenes;
  if (!Array.isArray(imagenes) || imagenes.length === 0 || imagenes.length > MAX_IMAGENES) {
    throw new ErrorHttp(400, `Envía entre 1 y ${MAX_IMAGENES} imágenes`);
  }
  return imagenes.map((img: unknown) => {
    const { media_type, data } = (img ?? {}) as Partial<ImagenEntrada>;
    if (typeof media_type !== 'string' || !TIPOS_IMAGEN.includes(media_type)) {
      throw new ErrorHttp(400, 'Formato de imagen no admitido: usa JPG, PNG o WEBP');
    }
    if (typeof data !== 'string' || data.length === 0) {
      throw new ErrorHttp(400, 'Imagen vacía');
    }
    if (data.length > MAX_BASE64) {
      throw new ErrorHttp(413, 'La imagen pasa de 5 MB: usa una captura de pantalla o reduce la foto');
    }
    return { media_type, data };
  });
}

function validarLectura(json: unknown): Lectura {
  const l = json as Lectura;
  if (!l || !Array.isArray(l.filas) || !Array.isArray(l.avisos)) {
    throw new ErrorHttp(502, 'La lectura de la imagen no tiene el formato esperado');
  }
  return l;
}

async function codigosEmpresa(token: string): Promise<string[]> {
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: token } },
  });
  const { data: permitido, error: errRol } = await supabase.rpc('fn_rol_en', { p_roles: ROLES });
  if (errRol || permitido !== true) {
    throw new ErrorHttp(403, 'No tienes permiso para importar el cuadrante');
  }
  const [turnos, ausencias] = await Promise.all([
    supabase.from('plantillas_turnos').select('codigo').eq('activo', true).not('codigo', 'is', null),
    supabase.from('tipos_ausencia').select('codigo').eq('activo', true).not('codigo', 'is', null),
  ]);
  if (turnos.error || ausencias.error) {
    throw new ErrorHttp(500, 'No se pudieron leer los códigos del cuadrante');
  }
  return [...(turnos.data ?? []), ...(ausencias.data ?? [])].map((f: { codigo: string }) => f.codigo);
}

async function leerConClaude(imagenes: ImagenEntrada[], codigos: string[]) {
  const client = new Anthropic({ apiKey: Deno.env.get('ANTHROPIC_API_KEY'), maxRetries: 1 });
  const stream = client.beta.messages.stream({
    model: 'claude-opus-5-5',
    max_tokens: 32000,
    betas: ['server-side-fallback-2026-07-01'],
    fallbacks: 'default',
    output_config: { effort: 'medium', format: { type: 'json_schema', schema: ESQUEMA } },
    system: instrucciones(codigos),
    messages: [
      {
        role: 'user',
        content: [
          ...imagenes.map((img) => ({
            type: 'image' as const,
            source: { type: 'base64' as const, media_type: img.media_type as 'image/png', data: img.data },
          })),
          { type: 'text' as const, text: 'Transcribe el cuadrante de la imagen.' },
        ],
      },
    ],
  });
  const mensaje = await stream.finalMessage();

  if (mensaje.stop_reason === 'refusal') {
    throw new ErrorHttp(422, 'No se pudo leer la imagen. Prueba con una captura de pantalla de la hoja.');
  }
  if (mensaje.stop_reason === 'max_tokens') {
    throw new ErrorHttp(422, 'El cuadrante es demasiado grande para una imagen: divídelo en dos.');
  }
  const texto = mensaje.content.find((b) => b.type === 'text');
  if (!texto || texto.type !== 'text') {
    throw new ErrorHttp(502, 'La lectura de la imagen vino vacía');
  }
  return { lectura: validarLectura(JSON.parse(texto.text)), mensaje };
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
      throw new ErrorHttp(503, 'La lectura por foto no está configurada (falta ANTHROPIC_API_KEY)');
    }
    const imagenes = validarEntrada(await req.json());
    const codigos = await codigosEmpresa(token);
    const { lectura, mensaje } = await leerConClaude(imagenes, codigos);
    console.log(
      `📷 leer-cuadrante-imagen: ${lectura.filas.length} filas, ${mensaje.model}, ` +
        `in=${mensaje.usage.input_tokens} out=${mensaje.usage.output_tokens}`,
    );
    return respuesta(200, { ...lectura, modelo: mensaje.model });
  } catch (e) {
    if (e instanceof ErrorHttp) {
      return respuesta(e.status, { error: e.message });
    }
    if (e instanceof Anthropic.RateLimitError) {
      return respuesta(429, { error: 'Servicio de lectura saturado: inténtalo en un minuto' });
    }
    if (e instanceof Anthropic.AuthenticationError) {
      console.error('❌ leer-cuadrante-imagen: ANTHROPIC_API_KEY no válida');
      return respuesta(503, { error: 'La lectura por foto no está bien configurada' });
    }
    if (e instanceof Anthropic.APIError) {
      console.error(`❌ leer-cuadrante-imagen: API ${e.status}: ${e.message}`);
      return respuesta(502, { error: 'No se pudo leer la imagen ahora mismo' });
    }
    console.error('❌ leer-cuadrante-imagen:', e);
    return respuesta(500, { error: 'Error inesperado leyendo la imagen' });
  }
});
