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
                RobinSkyScene(plane: "RobinPlaneSide", height: 155).padding(.vertical, 4)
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
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack { FlightEyebrow(text: "Destino \(String(format: "%02d", position))", color: .robinAmber); Spacer(); if let score = career.compatibility ?? career.score { Text("\(Int(score.rounded()))% MATCH").font(.system(size: 12, weight: .black, design: .monospaced)).foregroundStyle(Color.robinNight).padding(8).background(Color.robinAmber, in: Capsule()) } }
                    Text(career.title).font(.system(size: 32, weight: .black, design: .rounded).width(.condensed)).foregroundStyle(.white)
                    Label([career.university, career.city].compactMap { $0 }.joined(separator: " · "), systemImage: "mappin.and.ellipse").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    RobinSkyScene(plane: "RobinPlaneSide", height: 160)
                }.padding(20).background(Color.robinNight, in: RoundedRectangle(cornerRadius: 24))
                VStack(alignment: .leading, spacing: 12) {
                    FlightEyebrow(text: "Por qué encaja contigo")
                    if let reason = career.reason ?? career.explanation { Text(reason).font(.body).foregroundStyle(Color.robinNavy) }
                    if let strengths = career.strengths?.values, !strengths.isEmpty {
                        RobinTicketDivider()
                        ForEach(strengths, id: \.self) { strength in Label(strength, systemImage: "sparkle").font(.subheadline).foregroundStyle(Color.robinNavy) }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(20).background(.white, in: RoundedRectangle(cornerRadius: 20))
                VStack(alignment: .leading, spacing: 14) {
                    RobinSectionHeading(eyebrow: "Tu opinión mejora la ruta", title: "¿Qué te parece?")
                    TextField("Cuéntanos qué te gusta o qué cambiarías…", text: $comment, axis: .vertical).lineLimit(3...6)
                        .onChange(of: comment) { _, value in if value.count > 500 { comment = String(value.prefix(500)) } }
                        .padding(14).background(.white, in: RoundedRectangle(cornerRadius: 15))
                    Button { Task { await submit("approved") } } label: { Label("Me interesa", systemImage: "hand.thumbsup.fill").frame(maxWidth: .infinity) }.buttonStyle(RobinPrimaryButtonStyle()).disabled(saving)
                    Button { Task { await submit("rejected") } } label: { Label("No es para mí", systemImage: "hand.thumbsdown.fill").frame(maxWidth: .infinity).padding(15) }
                        .foregroundStyle(Color.robinNavy).background(.white, in: RoundedRectangle(cornerRadius: 15)).disabled(saving)
                    if saving { ProgressView("Guardando tu opinión…") }
                    if let saved { Text(saved == "approved" ? "Opinión guardada. ¡Gracias!" : "Preferencia guardada. La tendremos en cuenta.").foregroundStyle(.green) }
                    if failed { Text("No se pudo guardar la opinión. Inténtalo de nuevo.").foregroundStyle(.red) }
                }
                if let url = career.website_url, let link = URL(string: url) {
                    Link(destination: link) { HStack { Text("Web oficial de la carrera"); Spacer(); Image(systemName: "arrow.up.right") }.font(.headline).padding(17).foregroundStyle(Color.robinNavy).background(.white, in: RoundedRectangle(cornerRadius: 16)) }
                }
            }.padding(18)
        }.background(Color.robinCream.ignoresSafeArea()).navigationTitle("Carrera \(position)").navigationBarTitleDisplayMode(.inline)
    }
    private func submit(_ decision: String) async {
        guard let code = career.program_code, let onFeedback else { failed = true; return }
        saving = true; defer { saving = false }
        if await onFeedback(code, decision, comment) { saved = decision; failed = false }
        else { failed = true }
    }
}
