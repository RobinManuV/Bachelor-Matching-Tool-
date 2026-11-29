import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var auth: AuthSessionStore
    @State private var email = ""
    @State private var password = ""
    @State private var isSignup = false
    @State private var busy = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 12) {
                        FlightEyebrow(text: "Robin · Boarding pass", color: .robinAmber)
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("TU FUTURO\nDESPEGA AQUÍ")
                                    .font(.system(size: 38, weight: .black, design: .rounded).width(.condensed))
                                    .foregroundStyle(.white)
                                Text("Una ruta propia hacia la carrera que va contigo.")
                                    .font(.subheadline).foregroundStyle(.white.opacity(0.78))
                            }
                            Spacer(minLength: 0)
                        }
                        RobinSkyScene(height: 184).padding(.top, 6)
                        HStack {
                            Text("ORIGEN · TÚ")
                            Spacer()
                            Text("DESTINO · TU FUTURO")
                        }.font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1)
                            .foregroundStyle(.white.opacity(0.8)).padding(.top, 4)
                    }
                    .padding(24)
                    .background(RoundedRectangle(cornerRadius: 26).fill(
                        LinearGradient(colors: [.robinNight, .robinNavy], startPoint: .top, endPoint: .bottom)))

                    VStack(alignment: .leading, spacing: 16) {
                        FlightEyebrow(text: isSignup ? "Tu primer vuelo" : "Bienvenido de nuevo")
                        Text(isSignup ? "Crea tu cuenta" : "Entra a bordo")
                            .font(.system(size: 28, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
                        RobinTicketDivider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CORREO ELECTRÓNICO").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1)
                            TextField("tu@correo.com", text: $email)
                                .textContentType(.emailAddress).keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .textFieldStyle(.roundedBorder)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CONTRASEÑA").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1)
                            SecureField("Tu contraseña", text: $password)
                                .textContentType(isSignup ? .newPassword : .password).textFieldStyle(.roundedBorder)
                        }
                        Button { Task { await submit() } } label: {
                            HStack { if busy { ProgressView().tint(.robinNight) }; Text(isSignup ? "Crear cuenta" : "Entrar"); Spacer(); Image(systemName: "arrow.right") }
                        }.buttonStyle(RobinPrimaryButtonStyle()).disabled(busy || email.isEmpty || password.isEmpty)
                        Button(isSignup ? "Ya tengo una cuenta" : "Crear una cuenta nueva") { isSignup.toggle(); message = nil }
                            .font(.subheadline.bold()).foregroundStyle(Color.robinNavy)
                        if !isSignup { Button("He olvidado mi contraseña") { Task { await recover() } }.font(.footnote).foregroundStyle(Color.robinMuted) }
                        if let message { Text(message).font(.footnote).foregroundStyle(Color.robinNavy) }
                    }
                    .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.robinPaper).clipShape(RoundedRectangle(cornerRadius: 22))
                    .padding(.top, 16)
                    Text("Tus respuestas y opiniones permanecen en tu perfil. Las señales comunitarias son agregadas.")
                        .font(.caption).multilineTextAlignment(.center).foregroundStyle(Color.robinMuted)
                        .padding(.top, 22).padding(.horizontal, 20)
                }.padding(18)
            }.background(Color.robinCream.ignoresSafeArea())
        }
    }

    private func submit() async {
        busy = true; defer { busy = false }
        do {
            if isSignup { try await auth.signUp(email: email, password: password); message = auth.errorMessage }
            else { try await auth.signIn(email: email, password: password) }
        } catch { message = error.localizedDescription }
    }
    private func recover() async {
        do { try await auth.sendPasswordReset(email: email); message = "Si el correo está registrado, recibirás un enlace para recuperar tu cuenta." }
        catch { message = error.localizedDescription }
    }
}
struct AuthCallbackView: View { var body: some View { ContentUnavailableView("Enlace recibido", systemImage: "envelope.badge", description: Text("Vuelve a Rbmt para continuar.")) } }
struct PasswordResetView: View {
    @EnvironmentObject private var auth: AuthSessionStore
    @State private var password = ""; @State private var repeatPassword = ""; @State private var message: String?
    var body: some View { NavigationStack { Form { Section { SecureField("Nueva contraseña", text: $password); SecureField("Repite la contraseña", text: $repeatPassword); Button("Guardar contraseña") { Task { await save() } }.disabled(password.count < 8 || password != repeatPassword) }; if let message { Text(message) } }.navigationTitle("Recuperar cuenta") } }
    private func save() async { do { try await auth.updatePassword(password); message = "Contraseña actualizada." } catch { message = error.localizedDescription } }
}
