import SwiftUI

private struct AdminActivityResponse: Decodable { let students: [AdminStudent] }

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
    var id: String { user_id }
    var title: String { name.isEmpty ? email : name }
}

struct AdminDashboardView: View {
    @EnvironmentObject private var auth: AuthSessionStore
    @State private var students: [AdminStudent] = []
    @State private var search = ""
    @State private var loading = true
    @State private var error: String?

    private var filtered: [AdminStudent] {
        students.filter { search.isEmpty || "\($0.name) \($0.email)".localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.robinCream.ignoresSafeArea()
                if loading && students.isEmpty { ProgressView("Cargando expedientes…") }
                else if let error, students.isEmpty {
                    ContentUnavailableView {
                        Label("No pudimos cargar el panel", systemImage: "wifi.exclamationmark")
                    } description: { Text(error) } actions: {
                        Button("Reintentar") { Task { await load() } }
                    }
                } else {
                    List {
                        Section {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 8) {
                                    FlightEyebrow(text: "Torre de control", color: .robinAmber)
                                    Text("TODOS LOS\nVUELOS ROBIN")
                                        .font(.system(size: 27, weight: .black, design: .rounded).width(.condensed))
                                        .foregroundStyle(.white)
                                    Text("Personas, intentos y destinos en un mismo lugar.")
                                        .font(.caption).foregroundStyle(.white.opacity(0.75))
                                }
                                Spacer(minLength: 0)
                                Image("RobinPlane").resizable().scaledToFit().frame(width: 130, height: 100)
                            }.padding(.vertical, 10)
                        }.listRowBackground(Color.robinNight)
                        Section {
                            HStack(spacing: 24) {
                                metric(students.count, "Usuarios")
                                metric(students.reduce(0) { $0 + $1.session_count }, "Intentos")
                                metric(students.reduce(0) { $0 + $1.feedback_count }, "Opiniones")
                            }.frame(maxWidth: .infinity).padding(.vertical, 8)
                        }.listRowBackground(Color.white)
                        Section("Usuarios registrados") {
                            ForEach(filtered) { student in
                                NavigationLink { AdminStudentDetailView(student: student) } label: {
                                    HStack(spacing: 12) {
                                        Text(String(student.title.prefix(1)).uppercased())
                                            .font(.headline).frame(width: 42, height: 42)
                                            .background(Color.robinAmber.opacity(0.45)).clipShape(Circle())
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(student.title).font(.headline)
                                            Text(student.email).font(.caption).foregroundStyle(.secondary)
                                            Text("\(student.session_count) intentos · \(student.feedback_count) opiniones")
                                                .font(.caption).foregroundStyle(Color.robinNavy)
                                        }
                                    }.padding(.vertical, 4)
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .searchable(text: $search, prompt: "Buscar usuario o correo")
                    .refreshable { await load() }
                }
            }
            .navigationTitle("Panel Robin")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Salir") { auth.signOut() } } }
            .task { await load() }
        }
    }

    private func metric(_ value: Int, _ label: String) -> some View {
        VStack { Text("\(value)").font(.title2.bold()).foregroundStyle(Color.robinNavy); Text(label).font(.caption).foregroundStyle(.secondary) }
    }

    private func load() async {
        guard let token = auth.session?.accessToken else { return }
        loading = true
        defer { loading = false }
        do {
            let response: AdminActivityResponse = try await APIClient.shared.decode(AdminActivityResponse.self, path: "/.netlify/functions/admin?route=student-activity", token: token)
            students = response.students
            error = nil
        } catch { self.error = error.localizedDescription }
    }
}

private struct AdminStudentDetailView: View {
    let student: AdminStudent
    var body: some View {
        List {
            Section("Perfil") {
                LabeledContent("Correo", value: student.email)
                LabeledContent("País", value: student.country_code.isEmpty ? "Pendiente" : student.country_code)
                LabeledContent("Estado", value: student.consent_status == "active" ? "Activo" : "Pendiente")
                LabeledContent("Registro", value: displayDate(student.account_created_at))
                LabeledContent("Última actividad", value: displayDate(student.last_activity_at))
            }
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
        }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle(student.title)
    }
}

private struct AdminAttemptDetailView: View {
    let session: StudentSession
    let number: Int
    private var blocks: [JSONValue] { session.questionnaire?.objectValue?["blocks"]?.arrayValue ?? [] }
    var body: some View {
        List {
            Section("Intento \(number)") {
                LabeledContent("Fecha", value: displayDate(session.created_at))
                LabeledContent("Áreas", value: session.selected_areas?.joined(separator: ", ") ?? "—")
                LabeledContent("Sistema académico", value: session.academic_system ?? "—")
                LabeledContent("Asignaturas", value: session.academic_subjects?.map(\.name).joined(separator: ", ") ?? "—")
            }
            Section("Formulario") {
                if blocks.isEmpty { Text("Sin respuestas guardadas.").foregroundStyle(.secondary) }
                ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                    let content = block.objectValue ?? [:]
                    Text(content["title"]?.displayText ?? "Preguntas").font(.headline)
                    ForEach(Array((content["items"]?.arrayValue ?? []).enumerated()), id: \.offset) { _, item in
                        let answer = item.objectValue ?? [:]
                        VStack(alignment: .leading, spacing: 4) {
                            Text(answer["q"]?.displayText ?? "Pregunta").font(.caption).foregroundStyle(.secondary)
                            Text(answer["a"]?.displayText ?? "—")
                        }.padding(.vertical, 3)
                    }
                }
            }
            Section("Resultados · \(session.recommendations?.count ?? 0)") {
                ForEach(Array((session.recommendations ?? []).enumerated()), id: \.element.id) { index, career in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(index + 1). \(career.title)").font(.headline)
                        Text([career.university, career.city].compactMap { $0 }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
                        if let score = career.compatibility ?? career.score { Text("\(Int(score.rounded()))% de compatibilidad").font(.caption.bold()).foregroundStyle(Color.robinNavy) }
                        if let reason = career.reason ?? career.explanation { Text(reason).font(.subheadline) }
                    }.padding(.vertical, 5)
                }
            }
            if let feedback = session.feedback, !feedback.isEmpty {
                Section("Opiniones") {
                    ForEach(feedback, id: \.stableId) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.program_code).font(.headline)
                            Text(item.decision == "approved" ? "Me interesa" : "No es para mí")
                            if let comment = item.comment, !comment.isEmpty { Text(comment).font(.subheadline) }
                        }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle("Intento \(number)")
    }
}

private func displayDate(_ raw: String?) -> String {
    guard let raw, let date = ISO8601DateFormatter().date(from: raw) else { return raw ?? "—" }
    return date.formatted(date: .abbreviated, time: .shortened)
}
