const MAX_TEXT_LENGTH = 500;

function cleanText(value, field, minLength = 2) {
  const text = String(value || '').trim();
  if (text.length < minLength || text.length > MAX_TEXT_LENGTH) {
    throw new Error(`Revisa el campo ${field}`);
  }
  return text;
}

function normalizeLead(value) {
  if (!value || typeof value !== 'object') throw new Error('Faltan los datos del billete');
  if (value.consent !== true) throw new Error('Debes aceptar el tratamiento de datos');

  const email = String(value.email || '').trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email) || email.length > 320) {
    throw new Error('Introduce un correo válido');
  }

  const phone = cleanText(value.telefono, 'teléfono');
  if (phone.replace(/\D/g, '').length < 9) throw new Error('Introduce un teléfono válido');

  return {
    first_name: cleanText(value.nombre, 'nombre'),
    last_name: cleanText(value.apellidos, 'apellidos'),
    email,
    phone,
    school: cleanText(value.colegio, 'colegio'),
    course: value.curso ? cleanText(value.curso, 'curso') : '',
    origin_city: cleanText(value.ciudad, 'ciudad'),
    origin_country: cleanText(value.pais, 'país'),
  };
}

function buildSessionRow({ lead, user, suggestions }) {
  const person = normalizeLead(lead);
  const { course, ...contact } = person;
  if (!user || !Array.isArray(user.intereses) || user.intereses.length !== 1) {
    throw new Error('Falta el área de interés');
  }
  if (!suggestions || !Array.isArray(suggestions.items) || !suggestions.items.length) {
    throw new Error('No hay recomendaciones que guardar');
  }

  return {
    ...contact,
    consented_at: new Date().toISOString(),
    selected_area: user.intereses[0],
    academic_system: user.academic_system,
    academic_subjects: user.academic_subjects || [],
    questionnaire: { ...(user.questionnaire || {}), ...(course ? { course } : {}) },
    recommendation_source: suggestions.source,
    recommendation_model: suggestions.model || null,
    recommendations: suggestions.items,
  };
}

async function resolveSchoolId(url, secret, code) {
  const value = String(code || '').trim();
  if (!value) return null;
  if (!/^[a-z0-9-]{3,80}$/.test(value)) throw new Error('El enlace del colegio no es válido');
  const endpoint = `${url}/rest/v1/schools?select=id&access_code=eq.${encodeURIComponent(value)}&status=eq.approved&limit=1`;
  const response = await fetch(endpoint, { headers: { apikey: secret } });
  const rows = await response.json().catch(() => []);
  if (!response.ok || !Array.isArray(rows) || !rows[0]?.id) throw new Error('El enlace del colegio no es válido');
  return rows[0].id;
}

async function resolveClassId(url, secret, schoolId, code) {
  const value = String(code || '').trim();
  if (!value) return null;
  if (!schoolId || !/^[a-z0-9-]{3,80}$/.test(value)) throw new Error('El enlace de la clase no es válido');
  const endpoint = `${url}/rest/v1/school_classes?select=id&access_code=eq.${encodeURIComponent(value)}&school_id=eq.${schoolId}&limit=1`;
  const response = await fetch(endpoint, { headers: { apikey: secret } });
  const rows = await response.json().catch(() => []);
  if (!response.ok || !Array.isArray(rows) || !rows[0]?.id) throw new Error('El enlace de la clase no es válido');
  return rows[0].id;
}

async function saveMatchSession(input) {
  const url = String(process.env.SUPABASE_URL || '').replace(/\/$/, '');
  const secret = String(process.env.SUPABASE_SECRET_KEY || '');
  const isNetlify = process.env.NETLIFY === 'true' || Boolean(process.env.CONTEXT);

  if (!url && !secret && !isNetlify) return { saved: false, reason: 'database_not_configured' };
  if (!url || !secret) throw new Error('La base de datos no está configurada correctamente');

  const row = buildSessionRow(input);
  row.school_id = await resolveSchoolId(url, secret, input.schoolCode);
  row.class_id = await resolveClassId(url, secret, row.school_id, input.classCode);
  const response = await fetch(`${url}/rest/v1/matching_sessions?select=id`, {
    method: 'POST',
    headers: {
      apikey: secret,
      'content-type': 'application/json',
      prefer: 'return=representation',
    },
    body: JSON.stringify(row),
  });

  if (!response.ok) {
    console.error(`Supabase matching_sessions: HTTP ${response.status}`);
    throw new Error('No se ha podido guardar el formulario');
  }
  const rows = await response.json().catch(() => []);
  if (!Array.isArray(rows) || !rows[0]?.id) throw new Error('No se ha podido identificar la sesión guardada');
  return { saved: true, id: rows[0].id };
}

module.exports = { normalizeLead, buildSessionRow, resolveSchoolId, resolveClassId, saveMatchSession };
