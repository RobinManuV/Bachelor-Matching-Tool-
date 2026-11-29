import SwiftUI

struct ResultsView: View {
    var result: MatchResponse; var onFeedback: (String, String, String) async -> Bool
    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                FlightEyebrow(text: "Tu vuelo está listo", color: .robinAmber)
                Text("DESTINOS PARA TI").font(.system(size: 30, weight: .black, design: .rounded).width(.condensed)).foregroundStyle(.white)
                Text("\(result.suggestions.items.count) carreras seleccionadas según tu perfil y tus respuestas.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                Image("RobinPlane").resizable().scaledToFit().frame(height: 120).frame(maxWidth: .infinity)
                FlightRouteLine()
            }.padding(20).background(Color.robinNight).clipShape(RoundedRectangle(cornerRadius: 22))
            RobinSectionHeading(eyebrow: "Panel de salidas", title: "Tus recomendaciones")
            ForEach(Array(result.suggestions.items.enumerated()), id: \.element.id) { index, career in
                NavigationLink { CareerDetailView(career: career, position: index + 1) { program, decision, comment in await onFeedback(program, decision, comment) } }
                label: { CareerCard(career: career, index: index + 1) }.buttonStyle(.plain)
            }
            Text("Valora las opciones que te interesan. Tus próximas recomendaciones tendrán en cuenta esas opiniones.")
                .font(.footnote).foregroundStyle(Color.robinMuted).padding(.top, 5)
        }.padding(18) }.background(Color.robinCream).navigationTitle("Resultados").navigationBarTitleDisplayMode(.inline)
    }
}
struct CareerCard: View {
    var career: Career; var index: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                FlightEyebrow(text: "Destino \(String(format: "%02d", index))")
                Spacer()
                if let pct = career.compatibility ?? career.score {
                    Text("\(Int(pct.rounded()))%").font(.system(size: 13, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Color.robinAmber.opacity(0.28)).clipShape(Capsule())
                }
            }
            Text(career.title).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundStyle(Color.robinNavy)
            HStack {
                Image(systemName: "mappin.and.ellipse")
                Text([career.university, career.city].compactMap { $0 }.joined(separator: " · "))
                Spacer()
                Image(systemName: "arrow.up.right").foregroundStyle(Color.robinNavy)
            }.font(.subheadline).foregroundStyle(Color.robinMuted)
        }.padding(18).background(Color.robinPaper).clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.robinNavy.opacity(0.12)))
    }
}
struct CareerDetailView: View {
    var career: Career; var position: Int; var onFeedback: ((String, String, String) async -> Bool)? = nil
    @State private var comment = ""; @State private var saved: String?; @State private var saving = false; @State private var failed = false
    var body: some View { Form {
        Section { Text(career.title).font(.title2.bold()); Text([career.university, career.city].compactMap { $0 }.joined(separator: " · ")); if let reason = career.reason ?? career.explanation { Text(reason) }; if let strengths = career.strengths?.values, !strengths.isEmpty { Label(strengths.joined(separator: " · "), systemImage: "sparkles") } }
        Section("¿Qué te parece esta opción?") { TextField("Tu opinión (opcional, máx. 500 caracteres)", text: $comment, axis: .vertical).lineLimit(3...6).onChange(of: comment) { _, value in if value.count > 500 { comment = String(value.prefix(500)) } }; HStack { Button("Me interesa") { Task { await submit("approved") } }; Button("No es para mí") { Task { await submit("rejected") } }.tint(.secondary); if saving { ProgressView() } }.disabled(saving) }
        if let saved { Text(saved == "approved" ? "Opinión guardada. ¡Gracias!" : "Preferencia guardada. La tendremos en cuenta.").foregroundStyle(.green) }
        if failed { Text("No se pudo guardar la opinión. Inténtalo de nuevo.").foregroundStyle(.red) }
        if let url = career.website_url, let link = URL(string: url) { Section { Link("Web oficial", destination: link) } }
    }.scrollContentBackground(.hidden).background(Color.robinCream).navigationTitle("Carrera \(position)") }
    private func submit(_ decision: String) async {
        guard let code = career.program_code, let onFeedback else { failed = true; return }
        saving = true; defer { saving = false }
        if await onFeedback(code, decision, comment) { saved = decision; failed = false }
        else { failed = true }
    }
}
