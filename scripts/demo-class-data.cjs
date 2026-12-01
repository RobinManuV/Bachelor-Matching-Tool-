const catalog = require('../lib/careers-data.json');

const DEMO_SCHOOL_ID = '00000000-0000-4000-8000-000000000001';
const DEMO_CLASS = {
  id: '00000000-0000-4000-8000-000000000101',
  school_id: DEMO_SCHOOL_ID,
  name: 'Clase de demostración · datos ficticios',
  academic_year: '2026-27',
  total_students: 25,
  access_code: 'colegio-demo-clase-ejemplo-2027',
};

const students = [
  { first: 'Lucía', last: 'Santos', city: 'Lisboa', country: 'Portugal', area: 'ciencias', catalogArea: 'Sciences', system: 'ib', grade: '5,8/7', subjects: ['Biología HL', 'Matemáticas AA SL', 'Química HL'], favourite: 'Biología y Matemáticas', future: 'Investigar tratamientos médicos en un laboratorio.', decision: 'comparing', top: ['wur-biotechnology', 'uva-biomedical-sciences', 'tud-nanobiology'], feedback: ['approved', 'approved', 'rejected'] },
  { first: 'Mateo', last: 'Costa', city: 'Porto', country: 'Portugal', area: 'artes', catalogArea: 'Arts & Liberal Arts', system: 'ensino_secundario_portugues', grade: '17/20', subjects: ['Desenho A', 'Matemática A', 'Geometria Descritiva A'], favourite: 'Arte y Tecnología', future: 'Diseñar productos digitales que la gente use cada día.', decision: 'exploring', top: ['utw-creative-technology', 'tue-industrial-design', 'uva-media-and-information'], feedback: ['approved', 'rejected', 'approved'] },
  { first: 'Sara', last: 'López', city: 'Madrid', country: 'España', area: 'tecnologia_y_programacion', catalogArea: 'Technology & Computer Science', system: 'bachillerato_espanol', grade: '8,7/10', subjects: ['Matemáticas II', 'Física', 'Tecnología e Ingeniería II'], favourite: 'Matemáticas y Tecnología', future: 'Crear aplicaciones para mejorar la educación.', decision: 'clear', top: ['tud-computer-science-and-engineering', 'utw-creative-technology', 'tue-data-science'], feedback: ['approved', 'approved', 'approved'] },
  { first: 'Hugo', last: 'Martín', city: 'Sevilla', country: 'España', area: 'ciencias', catalogArea: 'Sciences', system: 'bachillerato_espanol', grade: '9,1/10', subjects: ['Biología', 'Química', 'Matemáticas II'], favourite: 'Biología y Química', future: 'Investigar el medio ambiente y soluciones al cambio climático.', decision: 'comparing', top: ['wur-biotechnology', 'tud-earth-climate-and-technology', 'wur-molecular-life-sciences'], feedback: ['approved', 'approved', null] },
  { first: 'Nora', last: 'Vidal', city: 'Barcelona', country: 'España', area: 'ciencias_de_la_salud', catalogArea: 'Health Sciences', system: 'ib', grade: '6,2/7', subjects: ['Biología HL', 'Química HL', 'Matemáticas AI SL'], favourite: 'Biología y Química', future: 'Trabajar con pacientes y comprender cómo funciona el cuerpo.', decision: 'starting', top: ['uva-biomedical-sciences', 'maa-biomedical-sciences', 'lei-bio-pharmaceutical-sciences'], feedback: ['approved', 'rejected', 'approved'] },
  { first: 'Daniel', last: 'Ferreira', city: 'Coimbra', country: 'Portugal', area: 'business', catalogArea: 'Business & Economics', system: 'ensino_secundario_portugues', grade: '16/20', subjects: ['Economia A', 'Matemática A', 'Geografia A'], favourite: 'Economía y Matemáticas', future: 'Montar una empresa de tecnología sostenible.', decision: 'clear', top: ['utw-international-business-administration', 'uva-business-administration', 'uva-economics-and-business-economics'], feedback: ['approved', 'approved', null] },
  { first: 'Irene', last: 'Ramos', city: 'Valencia', country: 'España', area: 'ciencias_sociales', catalogArea: 'Social Sciences', system: 'a_levels', grade: 'Psychology A, History B, English A', subjects: ['Psychology A-Level', 'History A-Level', 'English Literature A-Level'], favourite: 'Psicología e Historia', future: 'Entender el comportamiento de las personas y ayudarles.', decision: 'exploring', top: ['utw-psychology', 'uva-psychology', 'utw-communication-science'], feedback: ['rejected', 'rejected', 'rejected'] },
  { first: 'Alex', last: 'Ortega', city: 'Bilbao', country: 'España', area: 'tecnologia_y_programacion', catalogArea: 'Technology & Computer Science', system: 'bachillerato_espanol', grade: '8,2/10', subjects: ['Matemáticas II', 'Física', 'Tecnología e Ingeniería II'], favourite: 'Informática y Matemáticas', future: 'Trabajar en ciberseguridad y resolver problemas técnicos.', decision: 'starting', top: ['utw-technical-computer-science', 'tue-computer-science-and-engineering', 'utw-business-information-technology'], feedback: [null, null, null] },
];

function demoClassRows() {
  const byCode = new Map(catalog.map((program) => [program.program_code, program]));
  return students.map((student, index) => {
    const top = student.top.map((code) => byCode.get(code));
    if (top.some((program) => !program)) throw new Error('El catálogo no contiene todas las carreras del ejemplo');
    const used = new Set(student.top);
    const remaining = catalog.filter((program) => program.area === student.catalogArea && !used.has(program.program_code));
    const recommendations = [...top, ...remaining].slice(0, 10).map((program, rank) => ({
      program_code: program.program_code,
      career_name: program.career_name,
      university: program.university,
      university_code: program.university_code,
      city: program.city,
      area: program.area,
      subarea: program.subarea,
      degree_type: program.degree_type,
      duration_years: program.duration_years,
      numerus_fixus: Boolean(program.numerus_fixus),
      numerus_fixus_seats: program.numerus_fixus_seats || null,
      website_url: program.website_url || null,
      compatibility: Math.max(55, 94 - rank * 3 - index),
      reason: 'Ejemplo ficticio para mostrar el panel; este resultado no se ha calculado para una persona real.',
      strengths: (program.career_keywords || []).slice(0, 3).join(', '),
    }));
    if (recommendations.length !== 10) throw new Error('Cada alumno de ejemplo necesita diez carreras reales');
    const id = `00000000-0000-4000-8000-${String(201 + index).padStart(12, '0')}`;
    return {
      id,
      school_id: DEMO_SCHOOL_ID,
      class_id: DEMO_CLASS.id,
      first_name: student.first,
      last_name: student.last,
      email: `ejemplo.${index + 1}@students.example.invalid`,
      phone: '+00 000 000 000',
      school: 'Colegio Demo · datos ficticios',
      origin_city: student.city,
      origin_country: student.country,
      selected_area: student.area,
      academic_system: student.system,
      academic_subjects: student.subjects.map((name) => ({ name })),
      questionnaire: {
        version: 1,
        locale: 'es',
        guidance_decision: student.decision,
        blocks: [
          { title: 'Bloque 1 · Información general', items: [
            { q: '¿Qué asignaturas te gustan MÁS?', a: student.favourite },
            { q: '¿Cuál es tu resultado académico más reciente?', a: student.grade },
            { q: '¿Cómo prefieres aprender?', a: 'Con proyectos y ejemplos prácticos' },
          ] },
          { title: 'Bloque 3 · Perfil vocacional', items: [
            { q: '¿Qué tipo de trabajo te imaginas teniendo en 10 años?', a: student.future },
            { q: '¿Qué países te interesaría considerar para estudiar?', a: ['Países Bajos'] },
          ] },
        ],
        signals: { areas: [student.area] },
      },
      recommendation_source: 'demo',
      recommendation_model: null,
      recommendations,
      feedback: student.feedback.map((decision, rank) => decision && ({ program_code: recommendations[rank].program_code, decision })).filter(Boolean),
    };
  });
}

module.exports = { DEMO_CLASS, demoClassRows };
