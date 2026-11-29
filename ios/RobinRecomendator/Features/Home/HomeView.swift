import SwiftUI

struct HomeView: View {
    var onStart: () -> Void
    @State private var showQuiz = false
    @State private var recent: [StudentSession] = []
    @EnvironmentObject private var auth: AuthSessionStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            FlightEyebrow(text: "Robin Recomendator · Tu espacio")
                            Text("Bienvenido a bordo").font(.system(size: 25, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
                        }
                        Spacer()
                        Image(systemName: "airplane.circle.fill").font(.system(size: 37)).foregroundStyle(Color.robinNavy)
                    }
                    hero
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .bottom) {
                            RobinSectionHeading(eyebrow: "Tus vuelos", title: "Tu recorrido")
                            Spacer()
                            Text("\(recent.count) realizados").font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(Color.robinMuted)
                        }
                        if recent.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: "ticket").font(.title2).foregroundStyle(Color.robinAmber)
                                Text("Tu primer billete te espera").font(.headline)
                                Text("Completa el test y guarda aquí tus recomendaciones.").font(.subheadline).foregroundStyle(Color.robinMuted)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                                .background(Color.robinPaper).clipShape(RoundedRectangle(cornerRadius: 18))
                        } else {
                            ForEach(recent.prefix(3)) { session in
                                NavigationLink { HistoryDetailView(session: session) } label: { SessionCard(session: session) }.buttonStyle(.plain)
                            }
                        }
                    }
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "sparkles").foregroundStyle(Color.robinAmber)
                        Text("Cada opinión afina tus próximas rutas. El aprendizaje comunitario usa estadísticas agregadas sin compartir perfiles ni comentarios.")
                            .font(.footnote).foregroundStyle(Color.robinMuted)
                    }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.robinPaper).clipShape(RoundedRectangle(cornerRadius: 16))
                }.padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 32)
            }
            .background(Color.robinCream.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .task { await load() }
            .refreshable { await load() }
            .sheet(isPresented: $showQuiz) { QuestionnaireView { await load(); showQuiz = false } }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                FlightEyebrow(text: "Vuelo RBMT 001", color: .robinAmber)
                Spacer()
                Text("DESTINO · TU FUTURO").font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1).foregroundStyle(.white.opacity(0.72))
            }
            Text("TU FUTURO\nESTÁ EN EL AIRE")
                .font(.system(size: 36, weight: .black, design: .rounded).width(.condensed))
                .lineSpacing(-4).foregroundStyle(.white).padding(.top, 15)
            Text("Un viaje de preguntas, un mapa de posibilidades y carreras que encajan contigo.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.84)).padding(.top, 7)
            RobinSkyScene(height: 174).padding(.top, 18)
            HStack {
                Label("TEST PERSONALIZADO", systemImage: "checkmark.seal.fill")
                Spacer()
                Text("10 DESTINOS")
            }.font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(0.8)
                .foregroundStyle(.white.opacity(0.77)).padding(.vertical, 14)
            Button { showQuiz = true } label: {
                HStack { Text("Empezar mi viaje"); Spacer(); Image(systemName: "arrow.up.right") }
            }.buttonStyle(RobinPrimaryButtonStyle())
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 26).fill(
            LinearGradient(colors: [.robinNight, .robinNavy], startPoint: .topLeading, endPoint: .bottomTrailing)))
    }

    private func load() async {
        guard let token = auth.session?.accessToken else { return }
        if let data: HistoryResponse = try? await APIClient.shared.decode(HistoryResponse.self, path: "/api/student/history", token: token) {
            recent = data.sessions
        }
    }
}

struct SessionCard: View {
    var session: StudentSession
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack { FlightEyebrow(text: "Tarjeta de embarque"); Spacer(); Image(systemName: "airplane").foregroundStyle(Color.robinAmber) }
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.selected_areas?.joined(separator: " · ").capitalized ?? "Recomendación")
                        .font(.system(size: 21, weight: .bold, design: .rounded)).foregroundStyle(Color.robinNavy)
                    Text("\(session.recommendations?.count ?? 0) carreras a explorar").font(.subheadline).foregroundStyle(Color.robinMuted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(Color.robinNavy)
            }
            Rectangle().fill(Color.robinNavy.opacity(0.15)).frame(height: 1)
            HStack { Text("RBMT · HISTORIAL"); Spacer(); Text(session.created_at.map { String($0.prefix(10)) } ?? "GUARDADO") }
                .font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(Color.robinMuted)
        }
        .padding(18).background(Color.robinPaper).clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.robinNavy.opacity(0.12)))
    }
}
