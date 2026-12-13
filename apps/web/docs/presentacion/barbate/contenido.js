// Fuente única de contenido de la presentación.
// La usan presentacion.html (navegador) y generar_pptx.js (PowerPoint).
// Para cambiar un texto, cámbialo aquí y regenera el .pptx.

const PRESENTACION = {
  marca: 'EmerTrack',
  cliente: 'Ambulancias Barbate S.C.A.',
  fecha: 'Diciembre 2026',
  colores: {
    primario: '1E40AF',
    primarioOscuro: '1E3A8A',
    primarioSuave: 'EFEFFF',
    secundario: '059669',
    secundarioSuave: 'ECFDF5',
    emergencia: 'DC2626',
    aviso: 'A06707',
    texto: '111827',
    textoSuave: '6B7280',
    borde: 'E5E7EB',
    fondo: 'F8FAFC',
  },
  diapositivas: [
    {
      tipo: 'portada',
      titulo: 'EmerTrack',
      subtitulo: 'Gestión integral del transporte sanitario',
      lema: 'Servicios, personal, flota y material en una sola plataforma',
      notas:
        'Presentación breve (unos 10 minutos) y después demo en directo. ' +
        'La idea es enseñar cómo funciona un día normal, no repasar menús.',
    },
    {
      tipo: 'puntos',
      etiqueta: 'El reto',
      titulo: 'El día a día de una empresa de ambulancias',
      intro: 'Muchas piezas que tienen que encajar cada día, a menudo repartidas entre papel, Excel y WhatsApp.',
      puntos: [
        { t: 'Servicios que cambian', d: 'Altas, anulaciones y urgencias que obligan a replanificar sobre la marcha.' },
        { t: 'Personal y turnos', d: 'Cuadrantes, cambios, vacaciones y ausencias que hay que cuadrar con la cobertura.' },
        { t: 'Flota', d: 'ITV, ITS, revisiones y averías: si se escapa una fecha, el vehículo para.' },
        { t: 'Material sanitario', d: 'Caducidades, oxígeno y reposición de cada ambulancia.' },
      ],
      notas: 'Preguntar cómo lo gestionan hoy. Escuchar más que hablar en esta diapositiva.',
    },
    {
      tipo: 'dos',
      etiqueta: 'La solución',
      titulo: 'Una web para coordinar, una app para el equipo',
      intro: 'Las dos conectadas en tiempo real: lo que se decide en oficina llega al móvil al instante, y al revés.',
      columnas: [
        {
          t: 'Web de gestión',
          sub: 'Coordinación, tráfico, jefaturas y administración',
          puntos: [
            'Panel operativo del día',
            'Planificación de servicios y tráfico',
            'Personal, cuadrantes y ausencias',
            'Flota, taller y documentación',
            'Almacén, farmacia y oxígeno',
          ],
        },
        {
          t: 'App del personal',
          sub: 'Técnicos, conductores y jefaturas',
          puntos: [
            'Servicios del día y estados del traslado',
            'Fichaje e inicio de turno',
            'Mi vehículo y checklist',
            'Caducidades y pedidos de material',
            'Mi cuadrante, ausencias y avisos',
          ],
        },
      ],
      notas: 'Insistir en que no son dos sistemas: es la misma información vista desde la oficina y desde la ambulancia.',
    },
    {
      tipo: 'flujo',
      etiqueta: 'Cómo funciona',
      titulo: 'Un servicio, de principio a fin',
      pasos: [
        { t: 'Se planifica', d: 'Tráfico crea o genera el servicio y lo asigna a una dotación.', donde: 'Web' },
        { t: 'Llega al equipo', d: 'El técnico lo recibe en el móvil con aviso.', donde: 'App' },
        { t: 'Arranca el turno', d: 'Fichaje y checklist del vehículo antes de salir.', donde: 'App' },
        { t: 'Se realiza', d: 'Cambia de estado paso a paso; la oficina lo ve en directo.', donde: 'App + Web' },
        { t: 'Se cierra', d: 'Material usado, incidencias y encuesta al paciente.', donde: 'App + Web' },
      ],
      notas: 'Esta es la diapositiva clave. Es exactamente lo que se va a ver en la demo.',
    },
    {
      tipo: 'puntos',
      etiqueta: 'Operaciones',
      titulo: 'Servicios y tráfico diario',
      puntos: [
        { t: 'Planificación de servicios', d: 'Servicios puntuales y programación recurrente (diálisis, rehabilitación…).' },
        { t: 'Generación diaria', d: 'Los traslados del día se generan solos a partir de lo programado.' },
        { t: 'Seguimiento en directo', d: 'Estado de cada traslado y posición de los vehículos en el mapa.' },
        { t: 'Incidencias de servicio', d: 'El equipo las comunica desde la app y coordinación decide qué hacer.' },
        { t: 'Histórico completo', d: 'Cada cambio de estado queda registrado con su hora.' },
      ],
      captura: { archivo: 'capturas/01_planificar_servicios.png', texto: 'Captura: Planificar servicios (web)' },
    },
    {
      tipo: 'puntos',
      etiqueta: 'Personal',
      titulo: 'Turnos, cobertura y ausencias',
      puntos: [
        { t: 'Cuadrante', d: 'Turnos por persona y dotación, con aviso cuando una franja queda sin cubrir.' },
        { t: 'Control horario', d: 'Fichajes con ubicación e inicios de turno desde el móvil.' },
        { t: 'Vacaciones y ausencias', d: 'Solicitud desde la app, aprobación por la jefatura y saldo de días por motivo.' },
        { t: 'Planificación anual', d: 'Vista de calendario de todas las ausencias para evitar solapes.' },
        { t: 'Ficha del trabajador', d: 'Documentación, formación, vestuario y acceso a la app en un mismo sitio.' },
      ],
      captura: { archivo: 'capturas/02_cuadrante.png', texto: 'Captura: Cuadrante o planificación de ausencias (web)' },
    },
    {
      tipo: 'puntos',
      etiqueta: 'Flota',
      titulo: 'Vehículos, taller y documentación',
      puntos: [
        { t: 'Ficha de vehículo', d: 'Datos, documentación, mantenimiento, equipamiento e historial en pestañas.' },
        { t: 'ITV e ITS', d: 'Fechas de inspección controladas con alertas antes de que venzan.' },
        { t: 'Mantenimiento y taller', d: 'Preventivo, órdenes de reparación y catálogo de repuestos con stock.' },
        { t: 'Clasificación y vida útil', d: 'Tipo de ambulancia (A1, A2, C) y fecha de caducidad del vehículo.' },
        { t: 'Oxígeno de la flota', d: 'Nivel de las botellas de cada vehículo con umbral de aviso.' },
      ],
      captura: { archivo: 'capturas/03_ficha_vehiculo.png', texto: 'Captura: Ficha de vehículo (web)' },
    },
    {
      tipo: 'puntos',
      etiqueta: 'Material sanitario',
      titulo: 'Almacén, farmacia y caducidades',
      puntos: [
        { t: 'Caducidades bajo control', d: 'Avisos de producto próximo a caducar en almacén y en cada ambulancia.' },
        { t: 'Reposición desde la app', d: 'El equipo pide material; farmacia lo prepara y lo transfiere con albarán.' },
        { t: 'Recepción de compras', d: 'Entradas de proveedor directamente al stock.' },
        { t: 'Material por servicio', d: 'Qué se ha usado en cada traslado, descontado del vehículo.' },
        { t: 'Checklist conectado', d: 'La revisión de la ambulancia se compara con el material que debe llevar.' },
      ],
    },
    {
      tipo: 'puntos',
      etiqueta: 'App móvil',
      titulo: 'Todo lo que el equipo necesita, en el bolsillo',
      puntos: [
        { t: 'Mis servicios', d: 'Traslados del día con datos del paciente, origen, destino y estados.' },
        { t: 'Turno y fichaje', d: 'Inicio de turno, fichaje y consulta de su cuadrante.' },
        { t: 'Mi vehículo', d: 'Checklist, caducidades, oxígeno y pedido de material.' },
        { t: 'Trámites', d: 'Vacaciones, ausencias y vestuario sin papeles.' },
        { t: 'Perfiles de jefatura', d: 'Jefes de tráfico, personal y mantenimiento aprueban y supervisan desde el móvil.' },
      ],
      captura: { archivo: 'capturas/05_app_inicio.png', texto: 'Captura: Inicio de la app (móvil)', movil: true },
      notas: 'Publicada en el App Store. Mencionar las notificaciones push.',
    },
    {
      tipo: 'puntos',
      etiqueta: 'Seguridad',
      titulo: 'Cada uno ve lo que le corresponde',
      puntos: [
        { t: 'Permisos por rol', d: 'Coordinación, tráfico, jefaturas, farmacia, taller o personal de calle: cada rol ve sus módulos.' },
        { t: 'Datos aislados por empresa', d: 'La información de Ambulancias Barbate solo la ve Ambulancias Barbate.' },
        { t: 'Documentación privada', d: 'Los archivos se guardan con acceso restringido, no son enlaces públicos.' },
        { t: 'Trazabilidad', d: 'Quién hizo cada cambio y cuándo.' },
        { t: 'En la nube', d: 'Sin servidores que instalar ni mantener; accesible desde cualquier navegador.' },
      ],
    },
    {
      tipo: 'separador',
      titulo: 'Demo en directo',
      subtitulo: 'Un servicio real, de la oficina a la ambulancia',
      notas: 'Seguir el guion de guion_demo.md. Tener la web y el móvil ya abiertos y con sesión iniciada.',
    },
    {
      tipo: 'cierre',
      titulo: 'Siguientes pasos',
      puntos: [
        'Resolver dudas y recoger lo que echéis en falta',
        'Cargar vuestros datos: personal, flota, tablas y servicios programados',
        'Formación breve a coordinación y al equipo',
        'Arranque acompañado durante las primeras semanas',
      ],
      contacto: 'emertrack.pages.dev',
      notas: 'No hablar de precio. Si preguntan, se trata en una reunión aparte.',
    },
  ],
};

if (typeof module !== 'undefined') {
  module.exports = PRESENTACION;
}
