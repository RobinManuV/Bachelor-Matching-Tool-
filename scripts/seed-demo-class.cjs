const fs = require('node:fs');
const path = require('node:path');
const postgres = require('postgres');
const { DEMO_CLASS, demoClassRows } = require('./demo-class-data.cjs');

async function seedDemoClass(sql) {
  const rows = demoClassRows();
  await sql.begin(async (tx) => {
    const [school] = await tx`select id from public.schools where normalized_name = 'colegio demo'`;
    if (!school) throw new Error('No se ha encontrado Colegio Demo');
    const [demoClass] = await tx`
      insert into public.school_classes (id, school_id, name, academic_year, total_students, access_code)
      values (${DEMO_CLASS.id}, ${school.id}, ${DEMO_CLASS.name}, ${DEMO_CLASS.academic_year}, ${DEMO_CLASS.total_students}, ${DEMO_CLASS.access_code})
      on conflict (access_code) do update set
        name = excluded.name,
        academic_year = excluded.academic_year,
        total_students = excluded.total_students,
        school_id = excluded.school_id
      returning id
    `;
    for (const row of rows) {
      await tx`
        insert into public.matching_sessions (
          id, consented_at, first_name, last_name, email, phone, school,
          origin_city, origin_country, selected_area, academic_system, academic_subjects,
          questionnaire, recommendation_source, recommendation_model, recommendations,
          school_id, class_id, is_demo
        ) values (
          ${row.id}, now(), ${row.first_name}, ${row.last_name}, ${row.email}, ${row.phone}, ${row.school},
          ${row.origin_city}, ${row.origin_country}, ${row.selected_area}, ${row.academic_system}, ${JSON.stringify(row.academic_subjects)}::jsonb,
          ${JSON.stringify(row.questionnaire)}::jsonb, ${row.recommendation_source}, ${row.recommendation_model}, ${JSON.stringify(row.recommendations)}::jsonb,
          ${school.id}, ${demoClass.id}, true
        )
        on conflict (id) do nothing
      `;
      for (const feedback of row.feedback) {
        await tx`
          insert into public.recommendation_feedback (matching_session_id, program_code, decision)
          values (${row.id}, ${feedback.program_code}, ${feedback.decision})
          on conflict (matching_session_id, program_code) do nothing
        `;
      }
    }
  });
  console.log('Clase de ejemplo de Colegio Demo preparada con ocho expedientes ficticios.');
}

async function main() {
  const databaseUrl = process.env.SUPABASE_DB_URL;
  if (!databaseUrl) throw new Error('SUPABASE_DB_URL no configurada');
  const sql = postgres(databaseUrl, { max: 1, prepare: false, ssl: databaseUrl.includes('localhost') ? false : 'require' });
  try {
    await sql.unsafe(fs.readFileSync(path.join(__dirname, '../supabase/migrations/20261201_school_classes.sql'), 'utf8'));
    await seedDemoClass(sql);
  } finally {
    await sql.end({ timeout: 5 });
  }
}

if (require.main === module) main().catch((error) => {
  console.error(`Clase de demostración: ${error.message}`);
  process.exitCode = 1;
});

module.exports = { seedDemoClass };
