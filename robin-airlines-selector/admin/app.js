(() => {
'use strict';

const siteBaseUrl = new URL('../', document.currentScript?.src || location.href);
const adminApiUrl = new URL('.netlify/functions/admin', siteBaseUrl);
const app = document.querySelector('#app');
const toast = document.querySelector('#toast');
const SESSION_KEY = 'robin_matching_admin_session';
const areaNames = { ciencias: 'Ciencias', tecnologia_y_programacion: 'Tecnología', business: 'Business', ciencias_de_la_salud: 'Salud', ingenierias: 'Ingenierías', ciencias_sociales: 'Ciencias sociales', artes: 'Artes' };
const decisionLabels = { clear: 'Lo tengo claro', comparing: 'Estoy comparando opciones', exploring: 'Me interesan varias áreas y no sé priorizar', starting: 'No sé por dónde empezar' };

let state = { profile: null, sessions: [], classes: [], schools: [], applications: [],
  studentActivity: [], activitySelected: null, activityQuery: '', selected: null,
  selectedClass: null, selectedClassSession: null, schoolFilter: '', classFilter: '',
  view: 'students', query: '', session: null };
let tourStep = 0;
let tourDemoSelectedId = 'tutorial-demo-1';
const tourCopy = {
  es: [
    ['Comparte el enlace de tu colegio', 'Envíalo a tus alumnos. Cada respuesta completada desde este enlace se asociará a tu colegio.'],
    ['Sigue sus vuelos', 'Estos dos alumnos son ficticios. Elige uno abajo para ver cómo se abre su expediente.'],
    ['Prepara una conversación mejor', 'Compara sus respuestas y diez recomendaciones ficticias. Los alumnos reales verán sus tres opciones principales.'],
  ],
  en: [
    ['Share your school link', 'Send it to your students. Every completed response from this link will be linked to your school.'],
    ['Follow their journeys', 'These two students are fictional. Choose one below to see how their profile opens.'],
    ['Prepare a better conversation', 'Compare their answers and ten fictional recommendations. Real students see their top three options.'],
  ],
  'pt-PT': [
    ['Partilha o link da tua escola', 'Envia-o aos teus alunos. Cada resposta concluída através deste link ficará associada à tua escola.'],
    ['Acompanha os seus percursos', 'Estes dois alunos são fictícios. Escolhe um abaixo para ver como se abre o seu perfil.'],
    ['Prepara uma conversa melhor', 'Compara as respostas e dez recomendações fictícias. Os alunos reais veem as suas três opções principais.'],
  ],
};
const tourActions = {
  es: { label: 'Primer vuelo por el panel', previous: 'Atrás', next: 'Siguiente', done: 'Terminar', skip: 'Saltar tutorial', examples: 'Explora los expedientes' },
  en: { label: 'Your first dashboard tour', previous: 'Back', next: 'Next', done: 'Finish', skip: 'Skip tour', examples: 'Explore the profiles' },
  'pt-PT': { label: 'Primeiro voo pelo painel', previous: 'Voltar', next: 'Seguinte', done: 'Terminar', skip: 'Saltar tutorial', examples: 'Explora os perfis' },
};
const demoProfiles = [
  { id: 'tutorial-demo-1', first_name: 'Lucía', last_name: 'Santos', origin_city: 'Lisboa', origin_country: 'Portugal', selected_area: 'ciencias' },
  { id: 'tutorial-demo-2', first_name: 'Mateo', last_name: 'Costa', origin_city: 'Porto', origin_country: 'Portugal', selected_area: 'artes' },
];
// These programmes and universities are copied from the recommender's careers-data.json catalogue.
// The student answers, rankings and compatibility scores remain fictional tutorial examples.
const demoPrograms = [
  [
    ['wur-biotechnology', 'Biotechnology', 'Wageningen University & Research', 'Wageningen'],
    ['uva-biomedical-sciences', 'Biomedical Sciences', 'University of Amsterdam', 'Amsterdam'],
    ['tud-nanobiology', 'Nanobiology', 'Delft University of Technology', 'Delft'],
    ['lei-life-science-and-technology', 'Life Science and Technology', 'Leiden University', 'Leiden'],
    ['lei-bio-pharmaceutical-sciences', 'Bio-Pharmaceutical Sciences', 'Leiden University', 'Leiden'],
    ['uu-molecular-and-biophysical-life-sciences', 'Molecular and Biophysical Life Sciences', 'Utrecht University', 'Utrecht'],
    ['wur-molecular-life-sciences', 'Molecular Life Sciences', 'Wageningen University & Research', 'Wageningen'],
    ['rad-molecular-life-sciences', 'Molecular Life Sciences', 'Radboud University', 'Nijmegen'],
    ['wur-nutrition-and-health', 'Nutrition and Health', 'Wageningen University & Research', 'Wageningen'],
    ['maa-biomedical-sciences', 'Biomedical Sciences', 'Maastricht University', 'Maastricht'],
  ],
  [
    ['tue-industrial-design', 'Industrial Design', 'Eindhoven University of Technology', 'Eindhoven'],
    ['utw-creative-technology', 'Creative Technology', 'University of Twente', 'Enschede'],
    ['utw-industrial-design-engineering', 'Industrial Design Engineering', 'University of Twente', 'Enschede'],
    ['uva-media-and-information', 'Media and Information', 'University of Amsterdam', 'Amsterdam'],
    ['tue-architecture-urbanism-and-building-sciences', 'Architecture, Urbanism and Building Sciences', 'Eindhoven University of Technology', 'Eindhoven'],
    ['eur-international-bachelor-communication-and-media', 'International Bachelor Communication and Media', 'Erasmus University Rotterdam', 'Rotterdam'],
    ['til-online-culture-art-media-and-society', 'Online Culture: Art, Media and Society', 'Tilburg University', 'Tilburg'],
    ['rug-arts-culture-and-media', 'Arts, Culture and Media', 'University of Groningen', 'Groningen'],
    ['uva-communication-science', 'Communication Science', 'University of Amsterdam', 'Amsterdam'],
    ['vu-lifestyle-informatics', 'Lifestyle Informatics', 'Vrije Universiteit Amsterdam', 'Amsterdam'],
  ],
];
const demoCopy = {
  es: {
    badge: 'EJEMPLO FICTICIO', count: '2 ejemplos ficticios', banner: 'Alumnos, respuestas, orden y porcentajes ficticios. Las carreras y universidades pertenecen al catálogo del recomendador. Solo aparecen durante el tutorial.',
    block: 'Intereses y futuro',
    students: [
      { area: 'Ciencias', system: 'Bachillerato', subjects: ['Biología', 'Matemáticas'],
        answers: [['¿Qué asignaturas disfrutas más?', 'Biología y Matemáticas'], ['¿Cómo te gusta resolver problemas?', 'Experimentando y analizando datos'], ['¿Qué trabajo imaginas en diez años?', 'Investigar tratamientos médicos'], ['¿Hay algo importante que debamos saber?', 'Me gustaría estudiar fuera y trabajar en un laboratorio.']],
      },
      { area: 'Artes', system: 'Bachillerato', subjects: ['Arte', 'Tecnología', 'Matemáticas'],
        answers: [['¿Qué asignaturas disfrutas más?', 'Arte y Tecnología'], ['¿Qué actividades te interesan?', 'Diseñar aplicaciones y objetos'], ['¿Qué trabajo imaginas en diez años?', 'Diseñar productos digitales'], ['¿Hay algo importante que debamos saber?', 'Quiero combinar creatividad y tecnología.']],
      },
    ],
  },
  en: {
    badge: 'FICTIONAL EXAMPLE', count: '2 fictional examples', banner: 'Fictional students, answers, ranking and scores. The programmes and universities are in the recommender catalogue. Shown only during the tour.',
    block: 'Interests and future',
    students: [
      { area: 'Sciences', system: 'Secondary school', subjects: ['Biology', 'Mathematics'],
        answers: [['Which subjects do you enjoy most?', 'Biology and Mathematics'], ['How do you like to solve problems?', 'By experimenting and analysing data'], ['What job do you imagine having in ten years?', 'Researching medical treatments'], ['Is there anything important we should know?', 'I would like to study abroad and work in a laboratory.']],
      },
      { area: 'Arts', system: 'Secondary school', subjects: ['Art', 'Technology', 'Mathematics'],
        answers: [['Which subjects do you enjoy most?', 'Art and Technology'], ['Which activities interest you?', 'Designing apps and objects'], ['What job do you imagine having in ten years?', 'Designing digital products'], ['Is there anything important we should know?', 'I want to combine creativity and technology.']],
      },
    ],
  },
  'pt-PT': {
    badge: 'EXEMPLO FICTÍCIO', count: '2 exemplos fictícios', banner: 'Alunos, respostas, ordem e percentagens fictícios. Os cursos e as universidades fazem parte do catálogo do recomendador. Aparecem apenas durante o tutorial.',
    block: 'Interesses e futuro',
    students: [
      { area: 'Ciências', system: 'Ensino secundário', subjects: ['Biologia', 'Matemática'],
        answers: [['De que disciplinas gostas mais?', 'Biologia e Matemática'], ['Como gostas de resolver problemas?', 'A experimentar e analisar dados'], ['Que trabalho imaginas ter daqui a dez anos?', 'Investigar tratamentos médicos'], ['Há algo importante que devamos saber?', 'Gostaria de estudar no estrangeiro e trabalhar num laboratório.']],
      },
      { area: 'Artes', system: 'Ensino secundário', subjects: ['Arte', 'Tecnologia', 'Matemática'],
        answers: [['De que disciplinas gostas mais?', 'Arte e Tecnologia'], ['Que atividades te interessam?', 'Desenhar aplicações e objetos'], ['Que trabalho imaginas ter daqui a dez anos?', 'Desenhar produtos digitais'], ['Há algo importante que devamos saber?', 'Quero combinar criatividade e tecnologia.']],
      },
    ],
  },
};

const esc = (value) => String(value ?? '').replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[char]));
const tr = (value) => window.RobinI18n?.t(value) || value;
const initials = (first, last = '') => `${String(first || '').charAt(0)}${String(last || '').charAt(0)}`.toUpperCase();
const formatDate = (value) => new Intl.DateTimeFormat(window.RobinI18n?.getLocale() || 'es', { day: '2-digit', month: 'short', year: 'numeric' }).format(new Date(value));
const schoolOf = (profile) => Array.isArray(profile?.schools) ? profile.schools[0] : profile?.schools;
const schoolNameFor = (id) => state.schools.find((school) => school.id === id)?.name || (id ? schoolOf(state.profile)?.name || 'Colegio' : 'Web / sin colegio');
const classNameFor = (id) => state.classes.find((entry) => entry.id === id)?.name || 'Sin clase asignada';
const tourActive = () => state.profile?.role === 'school' && !state.profile.onboarding_completed_at;

function demoSessions() {
  const copy = demoCopy[window.RobinI18n?.getLocale()] || demoCopy.es;
  const school = schoolOf(state.profile)?.name || '';
  return demoProfiles.map((profile, index) => {
    const student = copy.students[index];
    return {
      ...profile, is_tour_demo: true, area_label: student.area, school,
      email: `${profile.first_name.toLowerCase()}.tutorial@example.invalid`, phone: '', created_at: new Date().toISOString(),
      academic_system: student.system, academic_subjects: student.subjects.map((name) => ({ name })),
      questionnaire: { blocks: [{ title: copy.block, items: student.answers.map(([q, a]) => ({ q, a })) }] },
      recommendations: demoPrograms[index].map(([program_code, career_name, university, city], rank) => ({
        program_code, career_name, university, city, compatibility: 94 - rank * 3 - index * 2,
      })),
    };
  });
}

function showToast(message) {
  toast.textContent = message; toast.classList.add('show');
  clearTimeout(showToast.timer); showToast.timer = setTimeout(() => toast.classList.remove('show'), 3200);
}

async function rawApi(route, options = {}) {
  const headers = { 'content-type': 'application/json', ...(options.headers || {}) };
  if (state.session?.access_token) headers.authorization = `Bearer ${state.session.access_token}`;
  const requestUrl = new URL(adminApiUrl);
  requestUrl.searchParams.set('route', route);
  const response = await fetch(requestUrl, { method: options.method || 'GET', headers, body: options.body ? JSON.stringify(options.body) : undefined });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) { const error = new Error(data.error || 'No se pudo completar la operación'); error.status = response.status; throw error; }
  return data;
}

async function api(route, options) {
  try { return await rawApi(route, options); }
  catch (error) {
    if (error.status !== 401 || !state.session?.refresh_token || route === 'refresh') throw error;
    const fresh = await rawApi('refresh', { method: 'POST', body: { refresh_token: state.session.refresh_token } });
    state.session = { ...state.session, ...fresh }; sessionStorage.setItem(SESSION_KEY, JSON.stringify(state.session));
    return rawApi(route, options);
  }
}

function renderLogin(error = '') {
  app.innerHTML = `<main class="robin-login">
    <img class="robin-login-wordmark" src="../assets/img/logo-robin.png" alt="Robin">
    <div class="robin-postcard">
      <section class="robin-postcard-message" aria-labelledby="robin-login-title">
        <p class="robin-postcard-label">Tu espacio Robin</p>
        <h1 id="robin-login-title">Matching de carreras.</h1>
        <p class="robin-postcard-lead">Respuestas, perfiles y destinos académicos en un único lugar.</p>
        <div class="robin-postcard-feature"><img src="assets/robin-student.svg" alt=""><span><strong>Panel de matching</strong>Accede a tus alumnos y recomendaciones.</span></div>
      </section>
      <section class="robin-postcard-address"><div class="login-language" data-language-switcher></div>
        <div class="robin-postcard-stamp" aria-hidden="true"><img src="assets/robin-student.svg" alt=""><span>52°22′N 4°54′E</span></div>
        <h2>Acceso al panel</h2>
        <form class="form" id="login-form">
          <label class="field"><span>Correo</span><input type="email" name="email" autocomplete="username" required></label>
          <label class="field"><span>Contraseña</span><input type="password" name="password" autocomplete="current-password" required></label>
          <p class="form-error" ${error ? '' : 'hidden'} role="alert">${esc(error)}</p><button class="btn" type="submit">Entrar</button>
        </form>
      </section>
    </div>
  </main>`;
  document.querySelector('#login-form').addEventListener('submit', async (event) => {
    event.preventDefault(); const button = event.currentTarget.querySelector('button'); button.disabled = true;
    try {
      const form = new FormData(event.currentTarget);
      const data = await rawApi('login', { method: 'POST', body: { email: form.get('email'), password: form.get('password') } });
      state.session = { access_token: data.access_token, refresh_token: data.refresh_token };
      state.profile = data.profile; tourStep = 0; tourDemoSelectedId = 'tutorial-demo-1'; state.view = 'students'; sessionStorage.setItem(SESSION_KEY, JSON.stringify(state.session));
      await loadProductionData(); renderShell();
    } catch (loginError) { renderLogin(loginError.message); }
  });
}

async function loadProductionData() {
  const sessions = await api('sessions'); state.sessions = sessions.sessions || [];
  const classes = await api('classes'); state.classes = classes.classes || [];
  if (state.profile.role === 'robin') {
    const schools = await api('schools'); state.schools = schools.schools || [];
  }
  const linkedSession = new URLSearchParams(window.location.search).get('session');
  state.selected = state.sessions.find((entry) => entry.id === linkedSession)?.id || state.sessions[0]?.id || null;
  if (state.profile.role === 'robin') { const applications = await api('applications'); state.applications = applications.applications || []; }
}

function renderShell() {
  const robin = state.profile.role === 'robin'; const school = schoolOf(state.profile);
  app.innerHTML = `<div class="shell">
    <aside class="sidebar"><div class="sidebar-brand"><img src="../assets/img/logo-robin.png" alt="Project Robin"><span>Matching de carreras</span></div>
      <div class="identity"><span class="avatar">${esc(initials(state.profile.full_name))}</span><div><strong>${esc(state.profile.full_name)}</strong><small>${robin ? 'Administración Robin' : esc(school?.name || 'Colegio')}</small></div></div>
      <nav class="nav" aria-label="Panel"><button data-view="students">Alumnos</button><button data-view="classes">Clases</button>${robin ? `<button data-view="student-activity">Usuarios de la app</button><button data-view="applications">Solicitudes <span class="count">${state.applications.filter((x) => x.status === 'pending').length}</span></button>` : ''}</nav>
      <div class="sidebar-foot"><img src="assets/robin-student.svg" alt=""><strong>Tu espacio Robin</strong><span>Matching de carreras</span><button data-logout type="button">Cerrar sesión</button></div>
    </aside>
    <header class="topbar"><span class="topbar-title">Panel de matching</span>
      <div class="topbar-user"><div data-language-switcher></div><span>${esc(state.profile.email)}</span><span class="role-chip">${robin ? 'Robin' : 'Colegio'}</span><button class="logout-mobile" data-logout type="button">Salir</button></div>
    </header><main class="main" id="main"></main></div>`;
  document.querySelector('.nav').addEventListener('click', (event) => { const button = event.target.closest('[data-view]'); if (!button) return; state.view = button.dataset.view; renderView(); });
  document.querySelectorAll('[data-logout]').forEach((button) => button.addEventListener('click', () => {
    sessionStorage.removeItem(SESSION_KEY); state.session = null; state.profile = null; state.view = 'students'; tourStep = 0; tourDemoSelectedId = 'tutorial-demo-1';
    document.querySelector('.tour-backdrop')?.remove(); document.querySelector('.tour-panel')?.remove();
    renderLogin();
  }));
  renderView();
  if (!robin && !state.profile.onboarding_completed_at) requestAnimationFrame(renderTour);
}

function renderView() {
  document.querySelectorAll('[data-view]').forEach((button) => button.classList.toggle('active', button.dataset.view === state.view));
  if (state.view === 'applications' && state.profile.role === 'robin') renderApplications();
  else if (state.view === 'student-activity' && state.profile.role === 'robin') loadStudentActivity();
  else if (state.view === 'classes') renderClasses();
  else renderStudents();
}

async function loadStudentActivity() {
  const main = document.querySelector('#main');
  main.innerHTML = '<div class="empty">Cargando actividad de RobinRecomendator…</div>';
  try {
    const result = await api('student-activity');
    state.studentActivity = result.students || [];
    renderStudentActivity();
  } catch (error) {
    main.innerHTML = `<div class="empty">${esc(error.message)}</div>`;
  }
}

function renderStudentActivity() {
  const main = document.querySelector('#main');
  const students = state.studentActivity;
  const sessions = students.reduce((count, student) => count + student.session_count, 0);
  const feedback = students.reduce((count, student) => count + student.feedback_count, 0);
  if (!students.some((student) => student.user_id === state.activitySelected)) state.activitySelected = students[0]?.user_id || null;
  const selected = students.find((student) => student.user_id === state.activitySelected);
  const visible = students.filter((student) => `${student.name} ${student.email}`.toLowerCase().includes(state.activityQuery.toLowerCase()));
  main.innerHTML = `<header class="page-head"><div><p>RobinRecomendator · solo administradores Robin</p><h1>Usuarios de la app</h1></div><div class="page-tools"><button class="btn" id="refresh-activity" type="button">Actualizar</button></div></header>
    <div class="content"><div class="activity-stats"><span><strong>${students.length}</strong> usuarios registrados</span><span><strong>${sessions}</strong> intentos completados</span><span><strong>${feedback}</strong> opiniones</span></div>
    <section class="activity-workspace"><div class="activity-list"><label class="sr" for="activity-search">Buscar usuario</label><input id="activity-search" class="search" type="search" placeholder="Buscar nombre o correo" value="${esc(state.activityQuery)}"><div class="activity-list-scroll">${visible.length ? visible.map((student) => `<button type="button" class="activity-person ${student.user_id === state.activitySelected ? 'active' : ''}" data-activity-user="${esc(student.user_id)}"><span class="avatar">${esc(initials(student.name || student.email))}</span><span><strong>${esc(student.name || student.email || 'Usuario')}</strong><small>${esc(student.email)}</small><small>${student.session_count} ${student.session_count === 1 ? 'intento' : 'intentos'} · ${student.feedback_count} opiniones</small></span></button>`).join('') : '<div class="empty">No hay usuarios con ese nombre.</div>'}</div></div>
    <article class="activity-profile">${selected ? `<div class="activity-profile-head"><p>Expediente del usuario</p><h2>${esc(selected.name || selected.email || 'Usuario')}</h2><p>${esc(selected.email)}</p></div><div class="facts"><div class="fact"><span>Registrado</span><strong>${esc(formatDate(selected.account_created_at))}</strong></div><div class="fact"><span>País</span><strong>${esc(selected.country_code || 'Pendiente')}</strong></div><div class="fact"><span>Perfil</span><strong>${esc(selected.consent_status === 'active' ? 'Activo' : selected.consent_status === 'pending_guardian' ? 'Pendiente de tutor' : 'Sin completar')}</strong></div><div class="fact"><span>Última actividad</span><strong>${esc(formatDate(selected.last_activity_at))}</strong></div></div>
      <div class="activity-profile-body"><h3>Historial de intentos (${selected.session_count})</h3>${selected.sessions.length ? selected.sessions.map((session, index) => activityAttemptHtml(session, selected.session_count - index)).join('') : '<p>Este usuario aún no ha completado ningún formulario.</p>'}
      ${selected.guardian ? `<p class="activity-note">Tutor: ${esc(selected.guardian.email)} · ${selected.guardian.confirmed_at ? 'Autorizado' : 'Pendiente'}</p>` : ''}</div>` : '<div class="empty">Selecciona un usuario para abrir su expediente.</div>'}</article></section></div>`;
  document.querySelector('#refresh-activity').addEventListener('click', loadStudentActivity);
  document.querySelector('#activity-search').addEventListener('input', (event) => { state.activityQuery = event.target.value; renderStudentActivity(); const search = document.querySelector('#activity-search'); search.focus(); search.setSelectionRange(search.value.length, search.value.length); });
  document.querySelector('.activity-list-scroll').addEventListener('click', (event) => { const button = event.target.closest('[data-activity-user]'); if (!button) return; state.activitySelected = button.dataset.activityUser; renderStudentActivity(); });
}

function activityAttemptHtml(session, number) {
  const recommendations = session.recommendations || [];
  const feedback = session.feedback || [];
  const opinions = new Map(feedback.map((item) => [item.program_code, item]));
  return `<details class="activity-attempt"><summary><span class="activity-attempt-number">${number}</span><span><strong>Intento ${number} · ${esc(formatDate(session.created_at))}</strong><small>${esc((session.selected_areas || []).map((area) => areaNames[area] || area).join(' · '))} · ${recommendations.length} resultados</small></span><span class="activity-open">Ver detalles</span></summary>
    <div class="activity-attempt-body"><h4>Perfil académico</h4><p>Sistema: ${esc(session.academic_system || '—')} · Asignaturas: ${(session.academic_subjects || []).map((item) => esc(item.name || item)).join(', ') || '—'}</p>
    <h4>Respuestas del formulario</h4>${(session.questionnaire?.blocks || []).length ? session.questionnaire.blocks.map((block) => `<h5>${esc(block.title)}</h5><dl>${(block.items || []).map((item) => `<div class="qa"><dt>${esc(item.q)}</dt><dd>${valueHtml(item.a)}</dd></div>`).join('')}</dl>`).join('') : '<p>Sin respuestas guardadas.</p>'}
    <h4>Resultados</h4>${recommendations.length ? `<ol class="activity-results">${recommendations.map((item) => { const opinion = opinions.get(item.program_code); return `<li><strong>${esc(item.career_name || item.name || item.program_code)}</strong><span>${esc(item.university || '')} · ${esc(item.city || '')} · ${esc(item.compatibility ?? item.score ?? '—')}% de compatibilidad</span>${item.reason || item.explanation ? `<p>${esc(item.reason || item.explanation)}</p>` : ''}${opinion ? `<p class="activity-opinion">Opinión: ${opinion.decision === 'approved' ? 'Me interesa' : 'No es para mí'}${opinion.comment ? ` · ${esc(opinion.comment)}` : ''}</p>` : ''}</li>`; }).join('')}</ol>` : '<p>Sin resultados guardados.</p>'}</div></details>`;
}

function filteredSessions() {
  const query = state.query.toLowerCase();
  return state.sessions.filter((session) => {
    if (state.schoolFilter === 'web' && session.school_id) return false;
    if (state.schoolFilter && state.schoolFilter !== 'web' && session.school_id !== state.schoolFilter) return false;
    if (state.classFilter === 'none' && session.class_id) return false;
    if (state.classFilter && state.classFilter !== 'none' && session.class_id !== state.classFilter) return false;
    return !query || `${session.first_name} ${session.last_name} ${session.email} ${session.school}`.toLowerCase().includes(query);
  });
}

function renderStudents() {
  const main = document.querySelector('#main'); const school = schoolOf(state.profile);
  const realSessions = filteredSessions(); const demos = tourActive() ? demoSessions() : [];
  const sessions = [...demos, ...realSessions];
  if (realSessions.length && !realSessions.some((entry) => entry.id === state.selected)) state.selected = realSessions[0].id;
  const selectedId = demos.length ? tourDemoSelectedId : state.selected;
  const selected = sessions.find((entry) => entry.id === selectedId);
  const demoLabels = demoCopy[window.RobinI18n?.getLocale()] || demoCopy.es;
  const robin = state.profile.role === 'robin';
  const classChoices = robin
    ? state.classes.filter((entry) => entry.school_id === state.schoolFilter)
    : state.classes;
  const schoolPicker = robin ? `<label class="panel-filter">${esc(tr('Colegio'))}<select id="school-filter"><option value="">${esc(tr('Todos los colegios'))}</option><option value="web" ${state.schoolFilter === 'web' ? 'selected' : ''}>${esc(tr('Web / sin colegio'))}</option>${state.schools.map((entry) => `<option value="${esc(entry.id)}" ${state.schoolFilter === entry.id ? 'selected' : ''}>${esc(entry.name)}</option>`).join('')}</select></label>` : '';
  const classPicker = (!robin || (state.schoolFilter && state.schoolFilter !== 'web')) ? `<label class="panel-filter">${esc(tr('Clase'))}<select id="class-filter"><option value="">${esc(tr('Todas las clases'))}</option><option value="none" ${state.classFilter === 'none' ? 'selected' : ''}>${esc(tr('Sin clase asignada'))}</option>${classChoices.map((entry) => `<option value="${esc(entry.id)}" ${state.classFilter === entry.id ? 'selected' : ''}>${esc(entry.name)} · ${esc(entry.academic_year)}</option>`).join('')}</select></label>` : '';
  const passenger = (session) => `<button class="passenger ${session.is_demo || session.is_tour_demo ? 'demo' : ''} ${session.id === selectedId ? 'active' : ''}" data-session="${esc(session.id)}" ${session.is_tour_demo ? 'aria-disabled="true" tabindex="-1"' : ''}><span class="avatar">${esc(initials(session.first_name, session.last_name))}</span><span><strong>${esc(session.first_name)} ${esc(session.last_name)}</strong><small>${session.is_tour_demo ? esc(demoLabels.badge) : session.is_demo ? esc(tr('Datos ficticios')) : esc(robin ? `${schoolNameFor(session.school_id)} · ${classNameFor(session.class_id)}` : classNameFor(session.class_id))}</small></span><time>${session.is_tour_demo ? '' : esc(formatDate(session.created_at))}</time></button>`;
  const passengerList = robin && !state.schoolFilter
    ? [...new Set(realSessions.map((session) => session.school_id || 'web'))].map((id) => `<div class="school-group-head">${esc(schoolNameFor(id === 'web' ? null : id))}</div>${realSessions.filter((session) => (session.school_id || 'web') === id).map(passenger).join('')}`).join('')
    : sessions.map(passenger).join('');
  const matchingUrl = school?.access_code ? new URL(`?school=${encodeURIComponent(school.access_code)}`, siteBaseUrl).href : '';
  main.innerHTML = `<header class="page-head"><div><p>${robin ? 'Todos los vuelos' : esc(school?.name || 'Tu colegio')}</p><h1>Manifiesto de alumnos</h1></div><div class="page-tools"><label><span class="sr">Buscar alumno</span><input class="search" id="search" type="search" placeholder="Buscar nombre, correo o colegio" value="${esc(state.query)}"></label></div></header>
    <div class="content">${matchingUrl ? `<section class="share"><h3>Enlace para tus alumnos</h3><p>Las solicitudes completadas desde este enlace quedan asociadas únicamente a tu colegio.</p><div class="share-row"><input id="school-link" readonly value="${esc(matchingUrl)}"><button class="btn" id="copy-link" type="button">Copiar enlace</button></div></section>` : ''}
    ${schoolPicker || classPicker ? `<div class="student-filters">${schoolPicker}${classPicker}</div>` : ''}
    <section class="manifest"><div class="passengers"><div class="manifest-head"><span>${realSessions.length} ${realSessions.length === 1 ? 'alumno' : 'alumnos'}</span><span>${demos.length ? esc(demoLabels.count) : 'Últimos primero'}</span></div>
      <div id="passenger-list">${sessions.length ? passengerList : '<div class="empty">Todavía no hay alumnos asociados.</div>'}</div></div>
      <article class="dossier" id="dossier">${selected ? dossierHtml(selected) : '<div class="empty">Selecciona un alumno para abrir su expediente.</div>'}</article></section></div>`;
  document.querySelector('#search').addEventListener('input', (event) => { state.query = event.target.value; renderStudents(); const search = document.querySelector('#search'); search.focus(); search.setSelectionRange(search.value.length, search.value.length); });
  document.querySelector('#school-filter')?.addEventListener('change', (event) => { state.schoolFilter = event.target.value; state.classFilter = ''; renderStudents(); });
  document.querySelector('#class-filter')?.addEventListener('change', (event) => { state.classFilter = event.target.value; renderStudents(); });
  document.querySelector('#passenger-list').addEventListener('click', (event) => { const button = event.target.closest('[data-session]'); if (!button || button.hasAttribute('aria-disabled')) return; state.selected = button.dataset.session; window.history.replaceState(null, '', `?session=${encodeURIComponent(state.selected)}`); renderStudents(); });
  document.querySelector('#copy-link')?.addEventListener('click', async () => { await navigator.clipboard.writeText(matchingUrl); showToast('Enlace copiado.'); });
}

function uniqueStudents(sessions) {
  const seen = new Set();
  return sessions.filter((session) => {
    const key = String(session.email || session.id).trim().toLowerCase();
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

function classInsights(sessions) {
  const areas = new Map(); const programs = new Map();
  let approved = 0; let rated = 0;
  const followup = []; const unrated = []; const needsGuidance = [];
  sessions.forEach((session) => {
    if (['exploring', 'starting'].includes(session.questionnaire?.guidance_decision)) needsGuidance.push(session);
    areas.set(session.selected_area, (areas.get(session.selected_area) || 0) + 1);
    const topThree = (session.recommendations || []).slice(0, 3);
    const decisions = new Map((session.recommendation_feedback || []).map((item) => [item.program_code, item.decision]));
    topThree.forEach((item) => {
      const current = programs.get(item.program_code) || { name: item.career_name, count: 0 };
      current.count++;
      programs.set(item.program_code, current);
      const decision = decisions.get(item.program_code);
      if (decision) { rated++; if (decision === 'approved') approved++; }
    });
    if (topThree.length === 3 && topThree.every((item) => decisions.get(item.program_code) === 'rejected')) followup.push(session);
    else if (!topThree.some((item) => decisions.has(item.program_code))) unrated.push(session);
  });
  return { areas, programs: [...programs.values()].sort((a, b) => b.count - a.count || a.name.localeCompare(b.name)).slice(0, 3), approved, rated, followup, unrated, needsGuidance };
}

function classStudents(id) {
  return uniqueStudents(state.sessions.filter((session) => session.class_id === id));
}

function renderClasses() {
  const main = document.querySelector('#main');
  const chosen = state.classes.find((entry) => entry.id === state.selectedClass);
  if (chosen) { renderClassDetail(chosen); return; }
  const robin = state.profile.role === 'robin';
  const ownSchool = schoolOf(state.profile);
  const groups = robin ? state.schools : [{ id: state.profile.school_id, name: ownSchool?.name || 'Tu colegio' }];
  const groupHtml = groups.map((school) => {
    const classes = state.classes.filter((entry) => entry.school_id === school.id);
    const unassigned = uniqueStudents(state.sessions.filter((session) => session.school_id === school.id && !session.class_id)).length;
    return `<section class="class-school-group"><div class="class-school-head"><h2>${esc(school.name)}</h2><span>${classes.length} ${esc(tr(classes.length === 1 ? 'clase' : 'clases'))}</span></div>
      <div class="class-card-list">${classes.map((entry) => {
        const completed = classStudents(entry.id).length;
        return `<button type="button" class="class-card" data-open-class="${esc(entry.id)}"><span><strong>${esc(entry.name)}</strong><small>${esc(entry.academic_year)} · ${completed} ${esc(tr('han completado'))} / ${entry.total_students} ${esc(tr('alumnos'))}</small></span><b aria-hidden="true">→</b></button>`;
      }).join('')}${unassigned ? `<button type="button" class="class-card unassigned" data-unassigned="${esc(school.id)}"><span><strong>${esc(tr('Sin clase asignada'))}</strong><small>${unassigned} ${esc(tr('alumnos de enlaces anteriores'))}</small></span><b aria-hidden="true">→</b></button>` : ''}${!classes.length && !unassigned ? `<p class="class-empty">${esc(tr('Todavía no hay resultados asociados a este colegio.'))}</p>` : ''}</div></section>`;
  }).join('');
  const webCount = robin ? uniqueStudents(state.sessions.filter((session) => !session.school_id)).length : 0;
  main.innerHTML = `<header class="page-head"><div><p>${esc(robin ? tr('Colegios') : ownSchool?.name || tr('Tu colegio'))}</p><h1>${esc(tr(robin ? 'Resultados por colegio' : 'Tus clases'))}</h1></div>${robin ? '' : `<button type="button" class="btn" id="new-class">${esc(tr('Crear clase'))}</button>`}</header>
    <div class="content">${robin ? `<p class="class-intro">${esc(tr('Cada colegio aparece por su cuenta verificada. Las respuestas de la web quedan separadas.'))}</p>` : `<p class="class-intro">${esc(tr('Crea un enlace por clase. El enlace general del colegio sigue disponible en Alumnos.'))}</p>
      <form class="class-create" id="class-create" hidden><h2>${esc(tr('Nueva clase'))}</h2><div class="class-create-fields"><label>${esc(tr('Nombre de la clase'))}<input name="name" required minlength="2" maxlength="120" placeholder="${esc(tr('Ej. Orientación 2027 B'))}"></label><label>${esc(tr('Curso académico'))}<input name="academic_year" required minlength="4" maxlength="20" placeholder="2026–27"></label><label>${esc(tr('Alumnos totales'))}<input name="total_students" type="number" required min="1" max="1000" placeholder="25"></label></div><p>${esc(tr('Usaremos el total para calcular cuántos alumnos de esta clase han completado el test.'))}</p><div class="class-create-actions"><button class="btn" type="submit">${esc(tr('Crear y ver enlace'))}</button><button class="btn ghost" type="button" id="cancel-class">${esc(tr('Cancelar'))}</button></div><p class="form-error" id="class-create-error" hidden></p></form>`}
      ${groupHtml || `<p class="class-empty">${esc(tr('Todavía no hay colegios asociados.'))}</p>`}${webCount ? `<section class="class-school-group"><div class="class-school-head"><h2>${esc(tr('Web / sin colegio'))}</h2></div><button type="button" class="class-card" data-web-results><span><strong>${webCount} ${esc(tr('alumnos'))}</strong><small>${esc(tr('Fuera de los enlaces escolares'))}</small></span><b aria-hidden="true">→</b></button></section>` : ''}</div>`;
  main.querySelector('#new-class')?.addEventListener('click', () => { const form = main.querySelector('#class-create'); form.hidden = false; form.querySelector('[name=name]').focus(); });
  main.querySelector('#cancel-class')?.addEventListener('click', () => { main.querySelector('#class-create').hidden = true; });
  main.querySelector('#class-create')?.addEventListener('submit', async (event) => {
    event.preventDefault(); const form = event.currentTarget; const button = form.querySelector('[type=submit]'); button.disabled = true;
    const values = new FormData(form);
    try {
      const result = await api('classes', { method: 'POST', body: { name: values.get('name'), academic_year: values.get('academic_year'), total_students: values.get('total_students') } });
      state.classes.unshift(result.class); state.selectedClass = result.class.id; renderClasses();
      showToast(tr('Clase creada. Ya puedes compartir su enlace.'));
    } catch (error) { const field = form.querySelector('#class-create-error'); field.textContent = tr(error.message); field.hidden = false; button.disabled = false; }
  });
  main.querySelectorAll('[data-open-class]').forEach((button) => button.addEventListener('click', () => { state.selectedClass = button.dataset.openClass; state.selectedClassSession = null; renderClasses(); }));
  main.querySelectorAll('[data-unassigned]').forEach((button) => button.addEventListener('click', () => { state.schoolFilter = robin ? button.dataset.unassigned : ''; state.classFilter = 'none'; state.view = 'students'; renderView(); }));
  main.querySelector('[data-web-results]')?.addEventListener('click', () => { state.schoolFilter = 'web'; state.classFilter = ''; state.view = 'students'; renderView(); });
}

function renderClassDetail(entry) {
  const main = document.querySelector('#main');
  const sessions = classStudents(entry.id);
  const insight = classInsights(sessions);
  const school = state.profile.role === 'school' ? schoolOf(state.profile) : state.schools.find((item) => item.id === entry.school_id);
  const matchingUrl = school?.access_code ? new URL(`?school=${encodeURIComponent(school.access_code)}&class=${encodeURIComponent(entry.access_code)}`, siteBaseUrl).href : '';
  const percent = Math.round(sessions.length / entry.total_students * 100);
  const areas = [...insight.areas.entries()].sort((a, b) => b[1] - a[1]);
  const areaText = areas.length ? areas.map(([key, count]) => `<div class="class-stat-line"><span>${esc(tr(areaNames[key] || key))}</span><b>${count}</b></div>`).join('') : `<p class="class-empty">${esc(tr('Aún no hay respuestas de esta clase.'))}</p>`;
  const programs = insight.programs.length ? insight.programs.map((item) => `<div class="class-stat-line"><span>${esc(item.name)}</span><b>${item.count}</b></div>`).join('') : `<p class="class-empty">${esc(tr('Aún no hay recomendaciones.'))}</p>`;
  const selected = sessions.find((session) => session.id === state.selectedClassSession) || sessions[0];
  state.selectedClassSession = selected?.id || null;
  const roster = sessions.length ? sessions.map((session) => `<button type="button" class="passenger ${session.is_demo ? 'demo' : ''} ${session.id === selected.id ? 'active' : ''}" data-class-session="${esc(session.id)}"><span class="avatar">${esc(initials(session.first_name, session.last_name))}</span><span><strong>${esc(session.first_name)} ${esc(session.last_name)}</strong><small>${session.is_demo ? `${esc(tr('Datos ficticios'))} · ` : ''}${esc(tr(areaNames[session.selected_area] || session.selected_area))}</small></span></button>`).join('') : `<div class="empty">${esc(tr('Ningún alumno ha completado todavía el recomendador desde este enlace.'))}</div>`;
  const followupList = insight.followup.length ? insight.followup.map((session) => `<button type="button" data-jump-session="${esc(session.id)}">${esc(session.first_name)} ${esc(session.last_name)}</button>`).join('') : `<span>${esc(tr('Ningún alumno ha rechazado las tres opciones.'))}</span>`;
  const unratedList = insight.unrated.length ? insight.unrated.map((session) => `<button type="button" data-jump-session="${esc(session.id)}">${esc(session.first_name)} ${esc(session.last_name)}</button>`).join('') : `<span>${esc(tr('Todos los alumnos han valorado al menos una opción.'))}</span>`;
  const guidanceList = insight.needsGuidance.length ? insight.needsGuidance.map((session) => `<button type="button" data-jump-session="${esc(session.id)}">${esc(session.first_name)} ${esc(session.last_name)}</button>`).join('') : `<span>${esc(tr('Ningún alumno ha indicado que necesite empezar o priorizar.'))}</span>`;
  main.innerHTML = `<header class="page-head class-page-head"><div><button type="button" class="class-back" id="back-to-classes">← ${esc(tr('Todas las clases'))}</button><p>${esc(school?.name || 'Colegio')} · ${esc(entry.academic_year)}</p><h1>${esc(entry.name)}</h1></div></header>
    <div class="content"><section class="share"><h3>${esc(tr('Enlace de esta clase'))}</h3><p>${esc(tr('Las respuestas completadas desde este enlace quedarán asociadas a esta clase.'))}</p><div class="share-row"><input id="class-link" readonly value="${esc(matchingUrl)}"><button type="button" class="btn" id="copy-class-link">${esc(tr('Copiar enlace'))}</button></div></section>
      <div class="class-overview"><section class="class-participation"><h2>${esc(tr('Participación'))}</h2><div class="class-participation-count"><strong>${sessions.length}</strong><span>/ ${entry.total_students} ${esc(tr('alumnos'))}</span></div><div class="class-progress" role="img" aria-label="${sessions.length} de ${entry.total_students} ${esc(tr('alumnos'))}"><span style="width:${Math.min(100, percent)}%"></span></div><p>${percent}% ${esc(tr('han completado el test'))}${percent > 100 ? ` · ${esc(tr('Revisa el total de alumnos indicado.'))}` : ''}</p><small>${esc(tr('Se cuenta una respuesta por correo; si un alumno repite, se muestra la más reciente.'))}</small>${state.profile.role === 'school' ? `<button type="button" class="class-edit-toggle" id="edit-class-total">${esc(tr('Editar total'))}</button><form id="class-total-form" class="class-total-form" hidden><label>${esc(tr('Alumnos totales'))}<input name="total_students" type="number" min="1" max="1000" required value="${entry.total_students}"></label><button class="btn" type="submit">${esc(tr('Guardar'))}</button></form>` : ''}</section>
      <section><h2>${esc(tr('Intereses de la clase'))}</h2>${areaText}</section><section><h2>${esc(tr('Recomendaciones más repetidas'))}</h2>${programs}</section><section><h2>${esc(tr('Valoraciones'))}</h2><div class="class-participation-count"><strong>${insight.approved}</strong><span>/ ${insight.rated} «${esc(tr('Sí'))}»</span></div><p>${esc(tr('Respuestas de los alumnos a sus tres opciones visibles.'))}</p></section></div>
      <section class="class-followup"><h2>${esc(tr('Alumnos para seguimiento'))}</h2><div><div><strong>${insight.followup.length} ${esc(tr('rechazaron las tres recomendaciones'))}</strong><p>${followupList}</p></div><div><strong>${insight.unrated.length} ${esc(tr('sin valoración registrada'))}</strong><p>${unratedList}</p><small>${esc(tr('La ausencia de valoración no significa que las opciones no les interesen.'))}</small></div><div><strong>${insight.needsGuidance.length} ${esc(tr('necesitan explorar o priorizar opciones'))}</strong><p>${guidanceList}</p></div></div></section>
      <div class="class-detail-heading"><h2>${esc(tr('Expedientes de la clase'))}</h2><span>${sessions.length} ${esc(tr('alumnos con resultado'))}</span></div><section class="manifest class-manifest"><div class="passengers"><div class="manifest-head"><span>${esc(tr('Alumnos'))}</span><span>${esc(tr('Últimos primero'))}</span></div><div id="class-roster">${roster}</div></div><article class="dossier" id="class-dossier">${selected ? dossierHtml(selected) : `<div class="empty">${esc(tr('Selecciona un alumno para abrir su expediente.'))}</div>`}</article></section></div>`;
  main.querySelector('#back-to-classes').addEventListener('click', () => { state.selectedClass = null; renderClasses(); });
  main.querySelector('#copy-class-link').addEventListener('click', async () => { await navigator.clipboard.writeText(matchingUrl); showToast(tr('Enlace copiado.')); });
  main.querySelector('#edit-class-total')?.addEventListener('click', () => { const form = main.querySelector('#class-total-form'); form.hidden = !form.hidden; if (!form.hidden) form.querySelector('input').focus(); });
  main.querySelector('#class-total-form')?.addEventListener('submit', async (event) => {
    event.preventDefault(); const form = event.currentTarget; const button = form.querySelector('button'); button.disabled = true;
    try {
      const result = await api('classes/total', { method: 'POST', body: { id: entry.id, total_students: form.elements.total_students.value } });
      Object.assign(entry, result.class); renderClassDetail(entry); showToast(tr('Total actualizado.'));
    } catch (error) { showToast(tr(error.message)); button.disabled = false; }
  });
  main.querySelectorAll('[data-class-session], [data-jump-session]').forEach((button) => button.addEventListener('click', () => {
    const id = button.dataset.classSession || button.dataset.jumpSession;
    const session = sessions.find((item) => item.id === id);
    if (!session) return;
    state.selectedClassSession = id;
    main.querySelector('#class-dossier').innerHTML = dossierHtml(session);
    main.querySelectorAll('[data-class-session]').forEach((item) => item.classList.toggle('active', item.dataset.classSession === id));
    if (button.dataset.jumpSession) main.querySelector('#class-dossier').scrollIntoView({ behavior: 'smooth', block: 'start' });
  }));
}

function renderTour() {
  if (!tourActive()) return;
  document.querySelector('.tour-backdrop')?.remove();
  document.querySelector('.tour-panel')?.remove();
  document.querySelectorAll('.tour-focus').forEach((element) => element.classList.remove('tour-focus'));
  const locale = window.RobinI18n?.getLocale() || 'es';
  const copy = tourCopy[locale] || tourCopy.es;
  const actions = tourActions[locale] || tourActions.es;
  const targets = [
    document.querySelector('.share'),
    document.querySelector('.passenger.active') || document.querySelector('.passengers .manifest-head'),
    document.querySelector('.recommendations'),
  ];
  const target = targets[tourStep] || document.querySelector('.dossier');
  target?.classList.add('tour-focus');
  target?.scrollIntoView({ block: tourStep === 2 ? 'start' : 'center', behavior: 'smooth' });
  const backdrop = document.createElement('div');
  backdrop.className = 'tour-backdrop';
  const panel = document.createElement('section');
  panel.className = 'tour-panel';
  panel.dataset.step = String(tourStep);
  panel.setAttribute('role', 'dialog');
  panel.setAttribute('aria-modal', 'true');
  panel.setAttribute('aria-labelledby', 'tour-title');
  panel.innerHTML = `<div class="tour-route"><span>ROBIN AIRLINES</span><span>${tourStep + 1} / 3</span></div>
    <h2 id="tour-title">${esc(copy[tourStep][0])}</h2><p>${esc(copy[tourStep][1])}</p>
    ${tourStep ? `<div class="tour-examples" role="group" aria-label="${esc(actions.examples)}"><span>${esc(actions.examples)}</span><div>${demoProfiles.map((student) => `<button type="button" data-tour-demo="${student.id}" aria-pressed="${student.id === tourDemoSelectedId}">${esc(student.first_name)}</button>`).join('')}</div></div>` : ''}
    <div class="tour-progress" aria-label="${esc(actions.label)}">${copy.map((_, index) => `<span class="${index <= tourStep ? 'done' : ''}"></span>`).join('')}</div>
    <div class="tour-buttons"><button type="button" class="tour-skip">${esc(actions.skip)}</button>
      ${tourStep ? `<button type="button" class="tour-back">${esc(actions.previous)}</button>` : ''}
      <button type="button" class="btn tour-next">${esc(tourStep === 2 ? actions.done : actions.next)}</button></div>`;
  document.body.append(backdrop, panel);
  panel.querySelector('.tour-skip').addEventListener('click', finishTour);
  panel.querySelector('.tour-back')?.addEventListener('click', () => { tourStep--; renderTour(); });
  panel.querySelector('.tour-next').addEventListener('click', () => {
    if (tourStep === 2) finishTour(); else { tourStep++; renderTour(); }
  });
  panel.querySelectorAll('[data-tour-demo]').forEach((button) => button.addEventListener('click', () => {
    tourDemoSelectedId = button.dataset.tourDemo;
    renderStudents(); renderTour();
    [...document.querySelectorAll('[data-tour-demo]')].find((item) => item.dataset.tourDemo === tourDemoSelectedId)?.focus();
  }));
  panel.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') { event.preventDefault(); finishTour(); return; }
    if (event.key !== 'Tab') return;
    const buttons = [...panel.querySelectorAll('button:not(:disabled)')];
    const first = buttons[0]; const last = buttons.at(-1);
    if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
    if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
  });
  panel.querySelector('.tour-next').focus();
}

async function finishTour() {
  const panel = document.querySelector('.tour-panel');
  panel?.querySelectorAll('button').forEach((button) => { button.disabled = true; });
  try {
    const result = await api('onboarding/complete', { method: 'POST' });
    state.profile.onboarding_completed_at = result.onboarding_completed_at;
    document.querySelector('.tour-backdrop')?.remove();
    panel?.remove();
    document.querySelectorAll('.tour-focus').forEach((element) => element.classList.remove('tour-focus'));
    renderStudents();
    const focusTarget = tourStep === 2 ? document.querySelector('.recommendations, #dossier') : document.querySelector('#school-link');
    if (focusTarget) {
      if (tourStep === 2) focusTarget.tabIndex = -1;
      focusTarget.focus({ preventScroll: true });
    }
  } catch (error) {
    showToast(error.message);
    panel?.querySelectorAll('button').forEach((button) => { button.disabled = false; });
  }
}

function valueHtml(value) {
  if (Array.isArray(value)) return value.map((item) => esc(tr(item))).join(', ');
  return esc(tr(value));
}

function dossierHtml(session) {
  const blocks = session.questionnaire?.blocks || []; const recommendations = session.recommendations || [];
  const decision = decisionLabels[session.questionnaire?.guidance_decision];
  const feedback = new Map((session.recommendation_feedback || []).map((item) => [item.program_code, item.decision]));
  const demoLabels = demoCopy[window.RobinI18n?.getLocale()] || demoCopy.es;
  return `${session.is_tour_demo ? `<div class="demo-banner">${esc(demoLabels.banner)}</div>` : session.is_demo ? `<div class="demo-banner">${esc(tr('Ejemplo ficticio: las respuestas, las valoraciones y el orden de las recomendaciones son simulados. Las carreras pertenecen al catálogo real.'))}</div>` : ''}<div class="dossier-top"><div><h2>${esc(session.first_name)} ${esc(session.last_name)}</h2><p>${esc(session.email)}${session.phone ? ` · ${esc(session.phone)}` : ''}</p></div><span class="score-stamp">${esc(session.area_label || areaNames[session.selected_area] || session.selected_area)}</span></div>
    <div class="facts"><div class="fact"><span>Origen</span><strong>${esc(session.origin_city)}, ${esc(tr(session.origin_country))}</strong></div><div class="fact"><span>Colegio</span><strong>${esc(session.school)}</strong></div><div class="fact"><span>Sistema</span><strong>${esc(tr(session.academic_system))}</strong></div><div class="fact"><span>Fecha</span><strong>${esc(formatDate(session.created_at))}</strong></div></div>
    <div class="dossier-body"><section class="answers"><div class="section-title"><h3>Respuestas</h3><span>${blocks.reduce((count, block) => count + (block.items?.length || 0), 0) + (decision ? 1 : 0)} registradas</span></div>
      ${decision ? `<div class="answer-block"><h4>${esc(tr('Punto de partida'))}</h4><dl><div class="qa"><dt>${esc(tr('¿En qué punto estás al elegir qué estudiar?'))}</dt><dd>${esc(tr(decision))}</dd></div></dl></div>` : ''}
      ${blocks.map((block) => `<div class="answer-block"><h4>${esc(block.title)}</h4><dl>${(block.items || []).map((item) => `<div class="qa"><dt>${esc(item.q)}</dt><dd>${valueHtml(item.a)}</dd></div>`).join('')}</dl></div>`).join('')}
      <div class="answer-block"><h4>Asignaturas</h4><dl><div class="qa"><dd>${(session.academic_subjects || []).map((subject) => esc(tr(subject.name))).join(', ') || 'Sin asignaturas registradas'}</dd></div></dl></div></section>
    <section class="recommendations"><div class="section-title"><h3>Recomendaciones</h3><span>${recommendations.length} destinos</span></div><div class="rec-list">
      ${recommendations.map((item, index) => recHtml(item, index + 1, feedback.get(item.program_code))).join('')}
    </div></section></div>`;
}

function recHtml(item, rank, decision) {
  const answer = decision ? `<small class="student-feedback ${esc(decision)}">${tr('El alumno indicó:')} ${tr(decision === 'approved' ? 'Sí' : 'No')}</small>` : '';
  return `<div class="rec"><span class="rec-rank">${rank}</span><span><strong>${esc(item.career_name)}</strong><small>${esc(item.university)} · ${esc(item.city)}</small>${answer}</span><span class="compat">${esc(item.compatibility)}%</span></div>`;
}

function renderApplications() {
  const main = document.querySelector('#main'); const pending = state.applications.filter((entry) => entry.status === 'pending').length;
  main.innerHTML = `<header class="page-head"><div><p>Acceso de colegios</p><h1>Solicitudes</h1></div></header><div class="content"><section class="applications"><div class="manifest-head"><span>${pending} pendientes</span><span>${state.applications.length} solicitudes</span></div>
    <table><thead><tr><th>Colegio</th><th>Contacto</th><th>Solicitud</th><th>Estado</th><th>Acciones</th></tr></thead><tbody>${state.applications.map((item) => `<tr><td><strong>${esc(item.school_name)}</strong></td><td><strong>${esc(item.contact_name)}</strong><small>${esc(item.job_title)} · ${esc(item.corporate_email)}</small></td><td><span class="status ${esc(item.status)}">${item.status === 'pending' ? 'Pendiente' : item.status === 'approved' ? 'Aprobada' : 'Denegada'}</span></td><td>${item.status === 'pending' ? `<div class="actions"><label class="approval-language"><span>Idioma del correo</span><select aria-label="Idioma del correo para ${esc(item.school_name)}"><option value="es">Español</option><option value="en">English</option><option value="pt-PT">Português (Portugal)</option></select></label><button class="btn" data-decision="approve" data-id="${esc(item.id)}">Aprobar</button><button class="btn danger" data-decision="deny" data-id="${esc(item.id)}">Denegar</button></div>` : '—'}</td></tr>`).join('')}</tbody></table></section></div>`;
  main.querySelector('.applications').addEventListener('click', async (event) => {
    const button = event.target.closest('[data-decision]'); if (!button) return;
    const action = button.dataset.decision;
    const language = button.closest('tr').querySelector('.approval-language select')?.value || 'es';
    const languageName = { es: 'español', en: 'inglés', 'pt-PT': 'portugués de Portugal' }[language];
    if (!confirm(action === 'approve' ? `¿Aprobar este colegio y enviar sus credenciales en ${languageName}?` : '¿Denegar esta solicitud?')) return;
    button.disabled = true;
    try {
      await api('applications/decision', { method: 'POST', body: { id: button.dataset.id, action, language } });
      const item = state.applications.find((entry) => entry.id === button.dataset.id);
      if (item) item.status = action === 'approve' ? 'approved' : 'denied';
      showToast(action === 'approve' ? 'Colegio aprobado y credenciales enviadas.' : 'Solicitud denegada.'); renderShell(); state.view = 'applications'; renderView();
    } catch (error) { showToast(error.message); button.disabled = false; }
  });
}

async function boot() {
  try { state.session = JSON.parse(sessionStorage.getItem(SESSION_KEY) || 'null'); } catch (_) { state.session = null; }
  if (!state.session) { renderLogin(); return; }
  try {
    const me = await api('me'); state.profile = me.profile; await loadProductionData(); renderShell();
  } catch (_) { sessionStorage.removeItem(SESSION_KEY); state.session = null; renderLogin('La sesión ha caducado.'); }
}

boot();
window.addEventListener('robin:languagechange', () => {
  if (state.profile) renderShell(); else renderLogin();
});
})();
