const test = require('node:test');
const assert = require('node:assert/strict');
const catalog = require('../lib/careers-data.json');
const { DEMO_CLASS, demoClassRows } = require('../scripts/demo-class-data.cjs');

test('la clase de muestra contiene ocho alumnos ficticios, diez carreras reales cada uno y señales útiles', () => {
  const rows = demoClassRows();
  const codes = new Set(catalog.map((program) => program.program_code));
  assert.equal(DEMO_CLASS.total_students, 25);
  assert.equal(rows.length, 8);
  assert.equal(new Set(rows.map((row) => row.id)).size, 8);
  assert.ok(rows.every((row) => row.email.endsWith('.invalid')));
  assert.ok(rows.every((row) => row.recommendations.length === 10 && row.recommendations.every((item) => codes.has(item.program_code))));
  assert.ok(rows.every((row) => ['clear', 'comparing', 'exploring', 'starting'].includes(row.questionnaire.guidance_decision)));
  assert.equal(rows.reduce((count, row) => count + row.feedback.length, 0), 19);
  assert.equal(rows.flatMap((row) => row.feedback).filter((feedback) => feedback.decision === 'approved').length, 13);
});
