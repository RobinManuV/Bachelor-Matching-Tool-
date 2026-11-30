import SwiftUI

struct QuestionnaireView: View {
    var onComplete: () async -> Void
    @EnvironmentObject private var auth: AuthSessionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var config: RecommenderConfig?
    @State private var areas = Set<String>()
    @State private var answers: [String: Any] = [:]
    @State private var step = -1
    @State private var system = ""
    @State private var subjectLevel = ""
    @State private var subjects = ""
    @State private var busy = false
    @State private var message: String?
    @State private var result: MatchResponse?

    private struct FlightQuestion: Identifiable {
        let block: String
        let question: Question
        var id: String { question.id }
    }

    private var questions: [FlightQuestion] {
        guard let config else { return [] }
        let blocks = [config.Q_GENERAL] + areas.sorted().compactMap { config.Q_AREAS[$0] } + [config.Q_VOCACIONAL]
        return blocks.flatMap { block in
            block.questions.filter { $0.id != "g_colegio" && $0.id != "g_sistema" }.map { FlightQuestion(block: block.title, question: $0) }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let result { ResultsView(result: result, onFeedback: saveFeedback) }
                else if let config {
                    GeometryReader { geometry in
                        VStack(spacing: 10) {
                            FlightWindow(questionID: currentQuestionID, progress: progress, sceneHeight: min(145, max(100, geometry.size.height * 0.18)))
                            Group {
                                if step < 0 { areaStep(config) }
                                else if step < questions.count { questionStep(questions[step]) }
                                else { subjectStep(config) }
                            }.frame(maxWidth: .infinity, maxHeight: .infinity)
                            if let message { Text(message).font(.footnote).foregroundStyle(.red).frame(maxWidth: .infinity, alignment: .leading) }
                            controls
                        }.padding(.horizontal, 16).padding(.top, 5).padding(.bottom, 8)
                            .background(Color.robinCream)
                    }
                } else if let message {
                    ContentUnavailableView { Label("No pudimos cargar el test", systemImage: "wifi.exclamationmark") }
                    description: { Text(message) }
                    actions: { Button("Reintentar") { self.message = nil; Task { await loadConfig() } } }
                } else { ProgressView("Cargando cuestionario…").task { await loadConfig() } }
            }
            .navigationTitle("Tu vuelo Robin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cerrar") { Task { await onComplete(); dismiss() } } } }
        }
    }

    private var currentQuestionID: String {
        if step < 0 { return "" }
        if step < questions.count { return questions[step].question.id }
        return "asignaturas"
    }

    private var progress: Double {
        guard !questions.isEmpty else { return 0 }
        return step < 0 ? 0 : min(1, Double(step + 1) / Double(questions.count + 1))
    }

    private func areaStep(_ config: RecommenderConfig) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            FlightEyebrow(text: "Embarque · Elige tus destinos")
            Text("¿Qué áreas te interesan?").font(.system(size: 25, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
            Text("Elige una o varias para trazar tu ruta.").font(.subheadline).foregroundStyle(Color.robinMuted)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(config.areaLabels.keys.sorted(), id: \.self) { key in
                        let selected = areas.contains(key)
                        Button {
                            if selected { areas.remove(key) } else { areas.insert(key) }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selected ? Color.robinAmber : Color.robinMuted)
                                Text(config.areaLabels[key] ?? key.capitalized).foregroundStyle(Color.robinNavy)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded)).lineLimit(3)
                                Spacer(minLength: 0)
                            }.frame(maxWidth: .infinity, minHeight: 54, alignment: .leading).padding(.horizontal, 10)
                                .background(selected ? Color.robinAmber.opacity(0.17) : Color.robinPaper, in: RoundedRectangle(cornerRadius: 13))
                                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(selected ? Color.robinAmber : Color.robinNavy.opacity(0.1), lineWidth: selected ? 2 : 1))
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(15).background(.white, in: RoundedRectangle(cornerRadius: 20))
    }

    private func questionStep(_ item: FlightQuestion) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                FlightEyebrow(text: item.block)
                Spacer()
                Text("\(step + 1)/\(questions.count)").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(Color.robinMuted)
            }
            Text(item.question.q).font(.system(size: 23, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy).fixedSize(horizontal: false, vertical: true)
            Text(hint(for: item.question)).font(.caption).foregroundStyle(Color.robinMuted)
            ScrollView { QuestionView(question: item.question, value: valueBinding(item.question)) }
                .scrollIndicators(.hidden)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(15).background(Color.white, in: RoundedRectangle(cornerRadius: 20))
            .id(item.id)
    }

    private func subjectStep(_ config: RecommenderConfig) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            FlightEyebrow(text: "Última escala · Asignaturas")
            Text("Antes de aterrizar").font(.system(size: 25, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
            Text("¿Qué asignaturas cursas este año?").font(.subheadline).foregroundStyle(Color.robinMuted)
            ScrollView { VStack(alignment: .leading, spacing: 12) {
            Picker("Sistema académico", selection: $system) {
                Text("Elige tu sistema").tag("")
                ForEach(config.academicSystems ?? []) { Text($0.label).tag($0.value) }
            }.tint(.robinNavy)
            if let levels = config.academicSystems?.first(where: { $0.value == system })?.levels, !levels.isEmpty {
                Picker("Nivel", selection: $subjectLevel) {
                    Text("Elige tu nivel").tag("")
                    ForEach(levels) { Text($0.label).tag($0.value) }
                }.tint(.robinNavy)
            }
            TextField("Asignaturas separadas por comas", text: $subjects, axis: .vertical).lineLimit(2...4)
                .padding(14).background(Color.robinPaper, in: RoundedRectangle(cornerRadius: 15))
            } }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(15).background(.white, in: RoundedRectangle(cornerRadius: 20))
    }

    private var controls: some View {
        HStack(spacing: 12) {
            if step >= 0 {
                Button { message = nil; withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { step -= 1 } } label: {
                    Image(systemName: "arrow.left").font(.headline).frame(width: 54, height: 54)
                }.foregroundStyle(Color.robinNavy).background(Color.robinWall, in: RoundedRectangle(cornerRadius: 16))
            }
            Button {
                if step >= questions.count { Task { await submit() } }
                else { advance() }
            } label: {
                RobinActionLabel(title: step < 0 ? "Despegar" : step >= questions.count ? "Ver recomendaciones" : "Continuar", busy: busy)
            }.buttonStyle(RobinPrimaryButtonStyle()).disabled(busy)
        }
    }

    private func hint(for q: Question) -> String {
        let prefix = q.optional == true ? "Opcional. " : ""
        switch q.type {
        case "single": return prefix + "Elige una opción."
        case "multi": return prefix + (q.max.map { "Elige hasta \(Int($0))." } ?? "Puedes elegir varias.")
        case "slider": return "Desliza para responder."
        default: return prefix + "Con un par de frases basta."
        }
    }

    private func advance() {
        message = nil
        if step < 0 {
            guard !areas.isEmpty else { message = "Selecciona al menos un área."; return }
        } else {
            let q = questions[step].question
            let answer = answers[q.id] ?? defaultValue(q)
            if q.optional != true {
                if q.type == "single" || q.type == "text" || q.type == "textarea" {
                    guard !(answer as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { message = "Responde antes de continuar."; return }
                } else if q.type == "multi" {
                    guard !(answer as? [String] ?? []).isEmpty else { message = "Elige al menos una opción."; return }
                }
            }
            answers[q.id] = answer
        }
        withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.8)) { step += 1 }
    }

    private func valueBinding(_ q: Question) -> Binding<Any> {
        Binding(get: { answers[q.id] ?? defaultValue(q) }, set: { answers[q.id] = $0 })
    }
    private func defaultValue(_ q: Question) -> Any {
        if q.type == "multi" { return [String]() }
        if q.type == "slider" { return q.def ?? q.min ?? 0 }
        return ""
    }
    private func loadConfig() async {
        do { config = try await APIClient.shared.decode(RecommenderConfig.self, path: "/api/student/config"); message = nil }
        catch { message = error.localizedDescription }
    }
    private func submit() async {
        guard !areas.isEmpty, let token = auth.session?.accessToken else { message = "Selecciona al menos un área."; return }
        let systemName = config?.academicSystems?.first(where: { $0.value == system })?.label ?? ""
        let levels = config?.academicSystems?.first(where: { $0.value == system })?.levels ?? []
        let names = subjects.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !system.isEmpty, !names.isEmpty else { message = "Indica tu sistema académico y al menos una asignatura."; return }
        guard levels.isEmpty || !subjectLevel.isEmpty else { message = "Selecciona el nivel de tus asignaturas."; return }
        answers["g_sistema"] = systemName
        busy = true; defer { busy = false }
        let payload: [String: Any] = ["email": auth.session?.email ?? "", "answers": answers, "intereses": Array(areas), "academic_system": system, "academic_subjects": names.map { ["name": $0, "level": levels.isEmpty ? "" : subjectLevel] }]
        do {
            let body = try JSONSerialization.data(withJSONObject: payload)
            result = try await APIClient.shared.decode(MatchResponse.self, path: "/api/student/match", method: "POST", token: token, body: body)
        } catch { message = error.localizedDescription }
    }
    private func saveFeedback(program: String, decision: String, comment: String) async -> Bool {
        guard let token = auth.session?.accessToken, let sessionId = result?.session.id else { return false }
        do {
            let data = try JSONEncoder().encode(FeedbackPayload(session_id: sessionId, program_code: program, decision: decision, comment: String(comment.prefix(500))))
            try await APIClient.shared.request(path: "/api/student/feedback", method: "PUT", token: token, body: data)
            return true
        } catch { message = error.localizedDescription; return false }
    }
}
