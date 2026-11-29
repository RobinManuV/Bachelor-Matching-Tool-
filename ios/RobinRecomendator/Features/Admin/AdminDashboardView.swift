import SwiftUI

private struct AdminActivityResponse: Decodable { let students: [AdminStudent] }
private struct AdminSessionsResponse: Decodable { let sessions: [AdminWebSession] }
private struct AdminApplicationsResponse: Decodable { let applications: [AdminSchoolApplication] }

private struct AdminStudent: Decodable, Identifiable {
    let user_id: String
    let name: String
    let email: String
    let country_code: String
    let consent_status: String
    let account_created_at: String?
    let last_activity_at: String?
    let session_count: Int
    let feedback_count: Int
    let sessions: [StudentSession]
    let community_contribution_count: Int?
    let community_contributions: [AdminContribution]?
    var id: String { user_id }
    var title: String { name.isEmpty ? (email.isEmpty ? "Sin nombre" : email) : name }
}

private struct AdminContribution: Decodable, Identifiable {
    let area: String?
    let program_code: String?
    let decision: String?
    let updated_at: String?
    var id: String { "\(program_code ?? "")-\(area ?? "")-\(updated_at ?? "")" }
}

private struct AdminWebSession: Decodable, Identifiable {
    let id: String
    let created_at: String?
    let first_name: String?
    let last_name: String?
    let email: String?
    let phone: String?
    let school: String?
    let origin_city: String?
    let origin_country: String?
    let selected_area: String?
    let academic_system: String?
    let academic_subjects: [AcademicSubject]?
    let questionnaire: JSONValue?
    let recommendations: [Career]?
    let recommendation_source: String?
    let recommendation_feedback: [AdminWebFeedback]?
    var title: String { [first_name, last_name].compactMap { $0 }.joined(separator: " ").trimmingCharacters(in: .whitespaces).isEmpty ? (email ?? "Alumno") : [first_name, last_name].compactMap { $0 }.joined(separator: " ") }
}

private struct AdminWebFeedback: Decodable {
    let program_code: String
    let decision: String
}

private struct AdminSchoolApplication: Decodable, Identifiable {
    let id: String
    let school_name: String
    let contact_name: String
    let job_title: String
    let corporate_email: String
    let status: String
    let created_at: String?
    let reviewed_at: String?
}

private enum AdminPage: String, CaseIterable {
    case overview = "Resumen"
    case web = "Web"
    case app = "App"
    case schools = "Colegios"
    var icon: String {
        switch self { case .overview: "square.grid.2x2.fill"; case .web: "globe.europe.africa.fill"; case .app: "iphone.gen3"; case .schools: "building.2.fill" }
    }
}

struct AdminDashboardView: View {
    @EnvironmentObject private var auth: AuthSessionStore
    @State private var students: [AdminStudent] = []
    @State private var webSessions: [AdminWebSession] = []
    @State private var applications: [AdminSchoolApplication] = []
    @State private var page: AdminPage = .overview
    @State private var search = ""
    @State private var loading = true
    @State private var error: String?

    private var filteredStudents: [AdminStudent] {
        students.filter { search.isEmpty || "\($0.name) \($0.email)".localizedCaseInsensitiveContains(search) }
    }
    private var filteredSessions: [AdminWebSession] {
        webSessions.filter { search.isEmpty || "\($0.title) \($0.email ?? "") \($0.school ?? "")".localizedCaseInsensitiveContains(search) }
    }
    private var filteredApplications: [AdminSchoolApplication] {
        applications.filter { search.isEmpty || "\($0.school_name) \($0.contact_name) \($0.corporate_email)".localizedCaseInsensitiveContains(search) }
    }
    private var appAttempts: Int { students.reduce(0) { $0 + $1.session_count } }
    private var appOpinions: Int { students.reduce(0) { $0 + $1.feedback_count } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    hero
                    pagePicker
                    if loading && students.isEmpty && webSessions.isEmpty { ProgressView("Cargando la torre de control…").frame(maxWidth: .infinity).padding(45) }
                    else {
                        if let error { Label(error, systemImage: "wifi.exclamationmark").font(.footnote).foregroundStyle(.red).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: RoundedRectangle(cornerRadius: 14)) }
                        switch page {
                        case .overview: overview
                        case .web: webSection
                        case .app: appSection
                        case .schools: schoolsSection
                        }
                    }
                }.padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 35)
            }
            .background(Color.robinCream.ignoresSafeArea())
            .navigationTitle("Torre Robin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel("Actualizar panel") }
                ToolbarItem(placement: .topBarTrailing) { Button("Salir") { auth.signOut() } }
            }
            .task { await load() }
            .refreshable { await load() }
        }
    }

    private var hero: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28).fill(LinearGradient(colors: [.robinNight, .robinNavy], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(.white.opacity(0.13), lineWidth: 1).frame(width: 250).offset(x: 185, y: -105)
            VStack(alignment: .leading, spacing: 10) {
                FlightEyebrow(text: "Robin Airlines · Control central", color: .robinAmber)
                Text("TODAS LAS\nRUTAS, EN UNA\nSOLA TORRE")
                    .font(.system(size: 34, weight: .black, design: .rounded).width(.condensed)).lineSpacing(-4).foregroundStyle(.white)
                Text("Recomendador web, usuarios de la app y colegios.").font(.subheadline).foregroundStyle(.white.opacity(0.78))
                Image("RobinPlaneThree").resizable().scaledToFit().frame(maxWidth: .infinity).frame(height: 150)
                    .padding(.top, -18).padding(.bottom, -8)
                FlightRouteLine()
            }.padding(22)
        }.fixedSize(horizontal: false, vertical: true).clipShape(RoundedRectangle(cornerRadius: 28))
    }

    private var pagePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AdminPage.allCases, id: \.self) { option in
                    Button { withAnimation(.easeInOut(duration: 0.2)) { page = option; search = "" } } label: {
                        Label(option.rawValue, systemImage: option.icon).font(.subheadline.bold())
                            .padding(.horizontal, 14).padding(.vertical, 11)
                            .foregroundStyle(page == option ? Color.white : Color.robinNavy)
                            .background(page == option ? Color.robinNavy : Color.white, in: Capsule())
                    }.buttonStyle(.plain)
                }
            }.padding(.vertical, 2)
        }
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 16) {
            RobinSectionHeading(eyebrow: "Operaciones en directo", title: "Vista general")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 11) {
                metric(webSessions.count, "Tests web", "globe.europe.africa", .robinAmber)
                metric(students.count, "Usuarios app", "person.2", .robinNavy)
                metric(appAttempts, "Tests app", "airplane", .robinNavy)
                metric(appOpinions, "Opiniones app", "heart.text.square", .robinAmber)
            }
            Button { page = .web } label: { sectionLink("Recomendador web", detail: "\(webSessions.count) expedientes · formulario y resultados", icon: "globe.europe.africa.fill") }
            Button { page = .app } label: { sectionLink("Usuarios de la app", detail: "\(students.count) perfiles · \(appAttempts) intentos", icon: "iphone.gen3") }
            Button { page = .schools } label: { sectionLink("Colegios", detail: "\(applications.filter { $0.status == "pending" }.count) solicitudes pendientes", icon: "building.2.fill") }
        }.buttonStyle(.plain)
    }

    private func metric(_ number: Int, _ title: String, _ icon: String, _ accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).foregroundStyle(accent).font(.title3)
            Text(number.formatted()).font(.system(size: 31, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
            Text(title).font(.caption.bold()).foregroundStyle(Color.robinMuted)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(17)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.robinNavy.opacity(0.08)))
    }

    private func sectionLink(_ title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).frame(width: 42, height: 42).foregroundStyle(Color.robinNavy)
                .background(Color.robinAmber.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(Color.robinNavy)
                Text(detail).font(.caption).foregroundStyle(Color.robinMuted)
            }
            Spacer(minLength: 0)
            Image(systemName: "arrow.up.right").foregroundStyle(Color.robinNavy)
        }.padding(15).background(.white, in: RoundedRectangle(cornerRadius: 17))
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.robinMuted)
            TextField("Buscar nombre, correo o colegio", text: $search).textInputAutocapitalization(.never)
            if !search.isEmpty { Button { search = "" } label: { Image(systemName: "xmark.circle.fill") }.foregroundStyle(Color.robinMuted) }
        }.padding(14).background(.white, in: RoundedRectangle(cornerRadius: 14))
    }

    private var webSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            RobinSectionHeading(eyebrow: "Recomendador web", title: "Alumnos y resultados")
            Text("\(webSessions.count) tests completados. Abre un expediente para ver respuestas, carreras y valoraciones.").font(.subheadline).foregroundStyle(Color.robinMuted)
            searchField
            if filteredSessions.isEmpty { emptyState("No hay tests web", icon: "globe.europe.africa") }
            LazyVStack(spacing: 12) {
                ForEach(filteredSessions) { session in
                    NavigationLink { AdminWebSessionDetailView(session: session) } label: {
                        dossierRow(title: session.title, subtitle: [session.email, session.school].compactMap { $0 }.joined(separator: " · "), footer: "\(session.selected_area?.capitalized ?? "Área") · \(session.recommendations?.count ?? 0) carreras", date: session.created_at, icon: "person.crop.rectangle")
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var appSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            RobinSectionHeading(eyebrow: "RobinRecomendator", title: "Usuarios de la app")
            Text("\(students.count) perfiles · \(appAttempts) intentos · \(appOpinions) opiniones").font(.subheadline).foregroundStyle(Color.robinMuted)
            searchField
            if filteredStudents.isEmpty { emptyState("No hay usuarios", icon: "person.2") }
            LazyVStack(spacing: 12) {
                ForEach(filteredStudents) { student in
                    NavigationLink { AdminStudentDetailView(student: student) } label: {
                        dossierRow(title: student.title, subtitle: student.email, footer: "\(student.session_count) intentos · \(student.feedback_count) opiniones", date: student.last_activity_at, icon: "person.crop.circle")
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var schoolsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            RobinSectionHeading(eyebrow: "Acceso de colegios", title: "Solicitudes")
            Text("\(applications.filter { $0.status == "pending" }.count) pendientes de revisar").font(.subheadline).foregroundStyle(Color.robinMuted)
            searchField
            if filteredApplications.isEmpty { emptyState("No hay solicitudes", icon: "building.2") }
            ForEach(filteredApplications) { application in
                NavigationLink { AdminApplicationDetailView(application: application, onDecision: decideApplication) } label: {
                    dossierRow(title: application.school_name, subtitle: "\(application.contact_name) · \(application.corporate_email)", footer: statusName(application.status), date: application.created_at, icon: "building.2")
                }.buttonStyle(.plain)
            }
        }
    }

    private func dossierRow(title: String, subtitle: String, footer: String, date: String?, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon).font(.title3).frame(width: 42, height: 42)
                    .foregroundStyle(Color.robinNavy).background(Color.robinAmber.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundStyle(Color.robinNavy)
                    Text(subtitle).font(.caption).foregroundStyle(Color.robinMuted).lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(Color.robinMuted)
            }
            Rectangle().fill(Color.robinNavy.opacity(0.1)).frame(height: 1)
            HStack { Text(footer); Spacer(); Text(displayDate(date)) }
                .font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(Color.robinMuted)
        }.padding(16).background(.white, in: RoundedRectangle(cornerRadius: 18))
    }

    private func emptyState(_ title: String, icon: String) -> some View {
        ContentUnavailableView(title, systemImage: icon).frame(maxWidth: .infinity).padding(.vertical, 22)
    }

    private func load() async {
        guard let token = auth.session?.accessToken else { return }
        loading = true; defer { loading = false }
        let paths = ["student-activity", "sessions", "applications"]
        async let activity: AdminActivityResponse = APIClient.shared.decode(AdminActivityResponse.self, path: "/.netlify/functions/admin?route=\(paths[0])", token: token)
        async let sessions: AdminSessionsResponse = APIClient.shared.decode(AdminSessionsResponse.self, path: "/.netlify/functions/admin?route=\(paths[1])", token: token)
        async let schools: AdminApplicationsResponse = APIClient.shared.decode(AdminApplicationsResponse.self, path: "/.netlify/functions/admin?route=\(paths[2])", token: token)
        var issues: [String] = []
        do { students = try await activity.students } catch { issues.append("App: \(error.localizedDescription)") }
        do { webSessions = try await sessions.sessions } catch { issues.append("Web: \(error.localizedDescription)") }
        do { applications = try await schools.applications } catch { issues.append("Colegios: \(error.localizedDescription)") }
        error = issues.isEmpty ? nil : issues.joined(separator: " · ")
    }

    private func decideApplication(_ id: String, _ action: String, _ language: String) async throws {
        guard let token = auth.session?.accessToken else { return }
        let body = try JSONSerialization.data(withJSONObject: ["id": id, "action": action, "language": language])
        try await APIClient.shared.request(path: "/.netlify/functions/admin?route=applications/decision", method: "POST", token: token, body: body)
        await load()
    }
}

private struct AdminStudentDetailView: View {
    let student: AdminStudent
    var body: some View {
        List {
            Section {
                HStack { Image("RobinPlaneThree").resizable().scaledToFit().frame(width: 100, height: 70); VStack(alignment: .leading) { FlightEyebrow(text: "Pasaporte Robin"); Text(student.title).font(.title2.bold()).foregroundStyle(Color.robinNavy) } }
                LabeledContent("Correo", value: student.email)
                LabeledContent("País", value: student.country_code.isEmpty ? "Pendiente" : student.country_code)
                LabeledContent("Estado", value: student.consent_status == "active" ? "Activo" : "Pendiente")
                LabeledContent("Registro", value: displayDate(student.account_created_at))
                LabeledContent("Última actividad", value: displayDate(student.last_activity_at))
            } header: { Text("Perfil") }
            Section("Historial · \(student.session_count) intentos") {
                if student.sessions.isEmpty { Text("Todavía no ha completado ningún test.").foregroundStyle(.secondary) }
                ForEach(Array(student.sessions.enumerated()), id: \.element.id) { index, session in
                    NavigationLink { AdminAttemptDetailView(session: session, number: student.session_count - index) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Intento \(student.session_count - index)").font(.headline)
                            Text(displayDate(session.created_at)).font(.caption).foregroundStyle(.secondary)
                            Text("\(session.recommendations?.count ?? 0) carreras · \(session.feedback?.count ?? 0) opiniones")
                                .font(.subheadline).foregroundStyle(Color.robinNavy)
                        }.padding(.vertical, 4)
                    }
                }
            }
            if let contributions = student.community_contributions, !contributions.isEmpty {
                Section("Señales comunitarias · \(student.community_contribution_count ?? contributions.count)") {
                    ForEach(contributions) { item in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.program_code ?? "Carrera").font(.headline)
                            Text("\(item.area ?? "Área") · \(item.decision == "approved" ? "Le interesa" : "No le interesa")").font(.subheadline).foregroundStyle(Color.robinMuted)
                        }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle(student.title)
    }
}

private struct AdminAttemptDetailView: View {
    let session: StudentSession
    let number: Int
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 9) {
                    FlightEyebrow(text: "Expediente de vuelo · App", color: .robinAmber)
                    Text("INTENTO \(number)").font(.system(size: 29, weight: .black, design: .rounded).width(.condensed)).foregroundStyle(.white)
                    RobinSkyScene(plane: "RobinPlaneAway", height: 140)
                }.padding(.vertical, 7)
            }.listRowBackground(Color.robinNight)
            Section("Intento \(number)") {
                LabeledContent("Fecha", value: displayDate(session.created_at))
                LabeledContent("Áreas", value: session.selected_areas?.joined(separator: ", ") ?? "—")
                LabeledContent("Sistema", value: session.academic_system ?? "—")
                LabeledContent("Asignaturas", value: session.academic_subjects?.map(\.name).joined(separator: ", ") ?? "—")
            }
            questionnaireSection(session.questionnaire)
            Section("Resultados · \(session.recommendations?.count ?? 0)") {
                ForEach(Array((session.recommendations ?? []).enumerated()), id: \.offset) { index, career in
                    resultRow(career, number: index + 1, decision: session.feedback?.first(where: { $0.program_code == career.program_code })?.decision)
                }
            }
            if let feedback = session.feedback, !feedback.isEmpty {
                Section("Opiniones") {
                    ForEach(feedback, id: \.stableId) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.program_code).font(.headline)
                            Text(item.decision == "approved" ? "Le interesa" : "No es para esta persona").foregroundStyle(item.decision == "approved" ? Color.green : Color.robinMuted)
                            if let comment = item.comment, !comment.isEmpty { Text(comment).font(.subheadline) }
                        }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle("Intento \(number)")
    }
}

private struct AdminWebSessionDetailView: View {
    let session: AdminWebSession
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 9) {
                    FlightEyebrow(text: "Expediente de vuelo · Web", color: .robinAmber)
                    Text(session.title.uppercased()).font(.system(size: 28, weight: .black, design: .rounded).width(.condensed)).foregroundStyle(.white)
                    RobinSkyScene(plane: "RobinPlaneThree", height: 140)
                }.padding(.vertical, 7)
            }.listRowBackground(Color.robinNight)
            Section("Expediente web") {
                LabeledContent("Alumno", value: session.title)
                LabeledContent("Correo", value: session.email ?? "—")
                LabeledContent("Teléfono", value: session.phone ?? "—")
                LabeledContent("Colegio", value: session.school ?? "—")
                LabeledContent("Origen", value: [session.origin_city, session.origin_country].compactMap { $0 }.joined(separator: ", "))
                LabeledContent("Área", value: session.selected_area?.capitalized ?? "—")
                LabeledContent("Fecha", value: displayDate(session.created_at))
            }
            Section("Perfil académico") {
                LabeledContent("Sistema", value: session.academic_system ?? "—")
                LabeledContent("Asignaturas", value: session.academic_subjects?.map(\.name).joined(separator: ", ") ?? "—")
                LabeledContent("Motor", value: session.recommendation_source ?? "—")
            }
            questionnaireSection(session.questionnaire)
            Section("Recomendaciones · \(session.recommendations?.count ?? 0)") {
                ForEach(Array((session.recommendations ?? []).enumerated()), id: \.offset) { index, career in
                    resultRow(career, number: index + 1, decision: session.recommendation_feedback?.first(where: { $0.program_code == career.program_code })?.decision)
                }
            }
        }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle(session.title)
    }
}

private struct AdminApplicationDetailView: View {
    let application: AdminSchoolApplication
    let onDecision: (String, String, String) async throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var language = "es"
    @State private var pendingAction: String?
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        List {
            Section("Colegio") {
                LabeledContent("Nombre", value: application.school_name)
                LabeledContent("Contacto", value: application.contact_name)
                LabeledContent("Puesto", value: application.job_title)
                LabeledContent("Correo", value: application.corporate_email)
                LabeledContent("Solicitud", value: displayDate(application.created_at))
                LabeledContent("Estado", value: statusName(application.status))
                if let reviewed = application.reviewed_at { LabeledContent("Revisada", value: displayDate(reviewed)) }
            }
            if application.status == "pending" {
                Section("Resolver solicitud") {
                    Picker("Idioma del correo", selection: $language) {
                        Text("Español").tag("es"); Text("English").tag("en"); Text("Português").tag("pt-PT")
                    }
                    Button("Aprobar y enviar acceso") { pendingAction = "approve" }.disabled(busy)
                    Button("Denegar solicitud", role: .destructive) { pendingAction = "deny" }.disabled(busy)
                    if busy { ProgressView("Guardando decisión…") }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
            }
        }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle(application.school_name)
            .confirmationDialog(pendingAction == "approve" ? "¿Aprobar colegio y enviar credenciales?" : "¿Denegar solicitud?", isPresented: Binding(get: { pendingAction != nil }, set: { if !$0 { pendingAction = nil } })) {
                if let pendingAction {
                    Button(pendingAction == "approve" ? "Aprobar y enviar" : "Denegar", role: pendingAction == "deny" ? .destructive : nil) {
                        Task { await decide(pendingAction) }
                    }
                }
            }
    }
    private func decide(_ action: String) async {
        busy = true; defer { busy = false }
        do { try await onDecision(application.id, action, language); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}

private func questionnaireSection(_ questionnaire: JSONValue?) -> some View {
    let blocks = questionnaire?.objectValue?["blocks"]?.arrayValue ?? []
    return Section("Formulario") {
        if blocks.isEmpty { Text("Sin respuestas guardadas.").foregroundStyle(.secondary) }
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            let content = block.objectValue ?? [:]
            Text(content["title"]?.displayText ?? "Preguntas").font(.headline).foregroundStyle(Color.robinNavy)
            ForEach(Array((content["items"]?.arrayValue ?? []).enumerated()), id: \.offset) { _, item in
                let answer = item.objectValue ?? [:]
                VStack(alignment: .leading, spacing: 4) {
                    Text(answer["q"]?.displayText ?? "Pregunta").font(.caption).foregroundStyle(Color.robinMuted)
                    Text(answer["a"]?.displayText ?? "—").font(.subheadline)
                }.padding(.vertical, 3)
            }
        }
    }
}

private func resultRow(_ career: Career, number: Int, decision: String?) -> some View {
    VStack(alignment: .leading, spacing: 5) {
        HStack { Text("\(number). \(career.title)").font(.headline); Spacer(); if let score = career.compatibility ?? career.score { Text("\(Int(score.rounded()))%").font(.caption.bold()).foregroundStyle(Color.robinNavy) } }
        Text([career.university, career.city].compactMap { $0 }.joined(separator: " · ")).font(.subheadline).foregroundStyle(Color.robinMuted)
        if let reason = career.reason ?? career.explanation { Text(reason).font(.subheadline) }
        if let decision { Label(decision == "approved" ? "Le interesa" : "No le interesa", systemImage: decision == "approved" ? "hand.thumbsup.fill" : "hand.thumbsdown.fill").font(.caption.bold()).foregroundStyle(decision == "approved" ? Color.green : Color.robinMuted) }
    }.padding(.vertical, 5)
}

private func statusName(_ status: String) -> String {
    switch status { case "pending": "Pendiente"; case "approved": "Aprobada"; case "denied": "Denegada"; default: status }
}

private func displayDate(_ raw: String?) -> String {
    guard let raw else { return "—" }
    let parser = ISO8601DateFormatter()
    parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let date = parser.date(from: raw) ?? ISO8601DateFormatter().date(from: raw)
    return date?.formatted(date: .abbreviated, time: .shortened) ?? String(raw.prefix(10))
}
