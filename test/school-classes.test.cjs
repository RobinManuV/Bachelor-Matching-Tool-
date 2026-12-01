const test = require('node:test');
const assert = require('node:assert/strict');
const { resolveClassId } = require('../lib/match-storage');

const profiles = {
  alice: { user_id: 'alice', role: 'school', school_id: 'school-a', schools: { name: 'Colegio A', access_code: 'school-a-code' } },
  bob: { user_id: 'bob', role: 'school', school_id: 'school-b', schools: { name: 'Colegio B', access_code: 'school-b-code' } },
  robin: { user_id: 'robin', role: 'robin', school_id: null },
};
const classes = [
  { id: 'class-a', school_id: 'school-a', name: 'A', academic_year: '2026-27', total_students: 25, access_code: 'class-a-code' },
  { id: 'class-b', school_id: 'school-b', name: 'B', academic_year: '2026-27', total_students: 30, access_code: 'class-b-code' },
];
const sessions = [
  { id: 'student-a', school_id: 'school-a', class_id: 'class-a', created_at: '2026-12-01T10:00:00Z' },
  { id: 'student-b', school_id: 'school-b', class_id: 'class-b', created_at: '2026-12-01T09:00:00Z' },
];

const adminClient = {
  auth: { getUser: async (token) => ({ data: { user: { id: token } }, error: null }) },
  from(table) {
    const query = {
      filters: [], operation: 'read', values: null,
      select() { return this; },
      order() { return this; },
      eq(column, value) { this.filters.push([column, value]); return this; },
      insert(values) { this.operation = 'insert'; this.values = values; return this; },
      update(values) { this.operation = 'update'; this.values = values; return this; },
      result() {
        const source = table === 'admin_profiles' ? Object.values(profiles)
          : table === 'school_classes' ? classes
          : table === 'matching_sessions' ? sessions : [];
        if (this.operation === 'insert') {
          const row = { id: 'new-class', ...this.values };
          classes.push(row);
          return { data: row, error: null };
        }
        const matching = source.filter((row) => this.filters.every(([column, value]) => row[column] === value));
        if (this.operation === 'update') {
          if (!matching.length) return { data: null, error: null };
          Object.assign(matching[0], this.values);
          return { data: matching[0], error: null };
        }
        return { data: matching, error: null };
      },
      range(start, end) { const result = this.result(); return Promise.resolve({ ...result, data: result.data.slice(start, end + 1) }); },
      single() { const result = this.result(); return Promise.resolve({ ...result, data: Array.isArray(result.data) ? result.data[0] : result.data }); },
      maybeSingle() { return this.single(); },
    };
    return query;
  },
};

const clientsPath = require.resolve('../lib/supabase-clients');
require.cache[clientsPath] = { id: clientsPath, filename: clientsPath, loaded: true,
  exports: { getAdminClient: () => adminClient, getPublicClient: () => ({}) } };
const { handler } = require('../netlify/functions/admin.cjs');
const request = (user, route, body) => handler({
  httpMethod: body ? 'POST' : 'GET', queryStringParameters: { route },
  headers: { authorization: `Bearer ${user}` }, body: body ? JSON.stringify(body) : undefined,
});

test('cada colegio solo recibe sus clases y alumnos; Robin recibe ambos', async () => {
  for (const [user, expectedClass, expectedStudent] of [
    ['alice', 'class-a', 'student-a'], ['bob', 'class-b', 'student-b'],
  ]) {
    const classResponse = await request(user, 'classes');
    const sessionResponse = await request(user, 'sessions');
    assert.deepEqual(JSON.parse(classResponse.body).classes.map((row) => row.id), [expectedClass]);
    assert.deepEqual(JSON.parse(sessionResponse.body).sessions.map((row) => row.id), [expectedStudent]);
  }
  const robinClasses = await request('robin', 'classes');
  assert.deepEqual(JSON.parse(robinClasses.body).classes.map((row) => row.id), ['class-a', 'class-b']);
});

test('el total de alumnos es obligatorio y solo el colegio propietario puede cambiarlo', async () => {
  const invalid = await request('alice', 'classes', { name: 'Nueva', academic_year: '2026-27' });
  assert.equal(invalid.statusCode, 400);
  const created = await request('alice', 'classes', { name: 'Nueva', academic_year: '2026-27', total_students: 28 });
  assert.equal(created.statusCode, 201);
  assert.equal(JSON.parse(created.body).class.total_students, 28);
  assert.equal(JSON.parse(created.body).class.school_id, 'school-a');
  const crossSchool = await request('bob', 'classes/total', { id: 'class-a', total_students: 99 });
  assert.equal(crossSchool.statusCode, 404);
  assert.equal(classes[0].total_students, 25);
  const changed = await request('alice', 'classes/total', { id: 'class-a', total_students: 26 });
  assert.equal(changed.statusCode, 200);
  assert.equal(classes[0].total_students, 26);
});

test('un enlace de clase solo se acepta junto al colegio al que pertenece', async () => {
  const previousFetch = global.fetch;
  global.fetch = async (endpoint) => {
    const url = new URL(endpoint);
    const schoolId = url.searchParams.get('school_id')?.replace(/^eq\./, '');
    const code = url.searchParams.get('access_code')?.replace(/^eq\./, '');
    const match = classes.find((row) => row.school_id === schoolId && row.access_code === code);
    return { ok: true, json: async () => match ? [{ id: match.id }] : [] };
  };
  try {
    assert.equal(await resolveClassId('https://example.supabase.co', 'secret', 'school-a', 'class-a-code'), 'class-a');
    await assert.rejects(resolveClassId('https://example.supabase.co', 'secret', 'school-b', 'class-a-code'), /enlace de la clase/);
  } finally { global.fetch = previousFetch; }
});
