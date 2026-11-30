import SwiftUI

struct FlightWindow: View {
    let questionID: String
    let progress: Double
    var sceneHeight: CGFloat = 210
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifting = false

    private let poses: [String: String] = [
        "g_sistema":"side", "g_nota":"away", "g_fav":"side", "g_menos":"away", "g_estilo":"three", "g_valora":"side", "g_ingles":"three", "g_fuera":"away", "g_rasgos":"front", "g_ciudad_tipo":"bank", "g_social":"side", "g_independencia":"front", "g_presupuesto":"bank", "g_algo":"front",
        "c_parte":"side", "c_lab":"three", "c_enfoque":"side", "c_estadistica":"front",
        "t_rama":"side", "t_motiva":"three", "t_logica":"front", "t_practica":"three",
        "b_rama":"side", "b_lider":"three", "b_negocios":"bank", "b_perfil":"front", "b_salario":"three",
        "s_motiva":"three", "s_hospital":"side", "s_medicina":"three", "s_presion":"front", "s_area":"side",
        "i_problemas":"three", "i_rama":"side", "i_construir":"three", "i_matefis":"front", "i_tecnico":"side",
        "so_rama":"side", "so_debate":"front", "so_personas":"three", "so_problemas":"bank", "so_internacional":"side", "so_enfoque":"three",
        "a_creatividad":"three", "a_portfolio":"away", "a_disciplina":"side", "a_medio":"three", "a_trabajo":"bank", "a_inspira":"front",
        "v_trabajo10":"three", "v_prioridad":"front", "v_paises":"bank", "v_expectativas":"three"
    ]

    private var pose: String { poses[questionID] ?? "front" }
    private var imageName: String {
        switch pose {
        case "side": "RobinPlaneSide"
        case "three": "RobinPlaneThree"
        case "bank": "RobinPlaneBank"
        case "away": "RobinPlaneAway"
        default: "RobinPlane"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [Color(red: 0.37, green: 0.62, blue: 0.88), Color(red: 0.85, green: 0.93, blue: 0.99)], startPoint: .top, endPoint: .bottom)
                Circle().fill(.white.opacity(0.35)).frame(width: 120).blur(radius: 25).offset(x: 130, y: -85)
                cloud(width: 100).offset(x: drifting ? 165 : -160, y: -65)
                cloud(width: 140).opacity(0.8).offset(x: drifting ? 170 : -190, y: 72)
                Image(imageName).resizable().scaledToFit()
                    .frame(maxWidth: 270, maxHeight: sceneHeight * 0.88)
                    .offset(x: drifting ? 7 : -7, y: drifting ? -3 : 4)
                    .rotationEffect(.degrees(pose == "bank" ? -5 : 0))
                    .id(imageName)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.82)), removal: .opacity.combined(with: .scale(scale: 0.9))))
            }
            .frame(height: sceneHeight).frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 64))
            .overlay(RoundedRectangle(cornerRadius: 64).strokeBorder(Color.robinNight.opacity(0.9), lineWidth: 7))
            .accessibilityLabel("Robin vuela a tu lado en su avioneta")
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.48), value: imageName)
            .onAppear { if !reduceMotion { withAnimation(.easeInOut(duration: 3.3).repeatForever(autoreverses: true)) { drifting = true } } }
            route
        }
        .padding(10)
        .background(Color.robinWall, in: RoundedRectangle(cornerRadius: 30))
    }

    private func cloud(width: CGFloat) -> some View {
        Capsule().fill(.white.opacity(0.75)).frame(width: width, height: width * 0.25)
            .overlay(Circle().fill(.white.opacity(0.7)).frame(width: width * 0.48).offset(x: -width * 0.12, y: -width * 0.1))
    }

    private var route: some View {
        GeometryReader { geometry in
            let usable = max(0, geometry.size.width - 34)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.robinNavy.opacity(0.2)).frame(height: 3).padding(.horizontal, 17)
                Capsule().fill(Color.robinAmber).frame(width: usable * progress, height: 3).offset(x: 17)
                Image("RobinPlaneMini").resizable().scaledToFit().frame(width: 34, height: 24)
                    .scaleEffect(x: -1, y: 1)
                    .offset(x: usable * progress)
                    .animation(reduceMotion ? nil : .spring(response: 0.65, dampingFraction: 0.75), value: progress)
            }.frame(maxHeight: .infinity)
        }.frame(height: 36).padding(.horizontal, 6)
    }
}
