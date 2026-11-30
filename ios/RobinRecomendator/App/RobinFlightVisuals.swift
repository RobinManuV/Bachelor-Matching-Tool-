import SwiftUI

extension Color {
    static let robinPaper = Color(red: 1, green: 253/255, blue: 248/255)
    static let robinNight = Color(red: 20/255, green: 38/255, blue: 75/255)
    static let robinMuted = Color(red: 82/255, green: 97/255, blue: 138/255)
    static let robinWall = Color(red: 239/255, green: 233/255, blue: 218/255)
}

struct FlightEyebrow: View {
    let text: String
    var color: Color = .robinMuted
    var body: some View {
        Text(text.uppercased()).font(.system(size: 11, weight: .bold, design: .monospaced))
            .tracking(2).foregroundStyle(color)
    }
}

struct FlightRouteLine: View {
    var color: Color = .robinAmber
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 7, height: 7)
            Rectangle().fill(color.opacity(0.5)).frame(height: 1)
            Image(systemName: "airplane").font(.caption.bold()).foregroundStyle(color)
            Rectangle().fill(color.opacity(0.5)).frame(height: 1)
            Circle().stroke(color, lineWidth: 1.5).frame(width: 8, height: 8)
        }.accessibilityHidden(true)
    }
}

struct RobinPrimaryButtonStyle: ButtonStyle {
    var dark = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 16, weight: .bold, design: .rounded))
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(dark ? Color.white : Color.robinNight)
            .background(dark ? Color.robinNavy : Color.robinAmber)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct RobinActionLabel: View {
    let title: String
    var icon = "arrow.right"
    var busy = false

    var body: some View {
        ZStack {
            Text(title).frame(maxWidth: .infinity).multilineTextAlignment(.center)
            HStack {
                if busy { ProgressView().tint(.robinNight) }
                Spacer()
                Image(systemName: icon)
            }
        }.padding(.horizontal, 18).frame(height: 54)
    }
}

struct RobinSectionHeading: View {
    let eyebrow: String
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            FlightEyebrow(text: eyebrow)
            Text(title).font(.system(size: 26, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
        }
    }
}

struct RobinSkyScene: View {
    var plane = "RobinPlaneThree"
    var height: CGFloat = 172
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.34, green: 0.60, blue: 0.87), Color(red: 0.78, green: 0.88, blue: 0.97)], startPoint: .top, endPoint: .bottom)
            Circle().fill(Color.robinCream.opacity(0.72)).frame(width: 90).blur(radius: 10).offset(x: 115, y: -65)
            cloud(90).offset(x: -118, y: -42)
            cloud(125).offset(x: 115, y: 58)
            Image(plane).resizable().scaledToFit()
                .frame(maxWidth: 270).frame(height: height * 0.78)
                .offset(x: floating ? 7 : -7, y: floating ? -5 : 4)
            HStack { Text("RBMT"); Spacer(); Text("EN RUTA · 001") }
                .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1.5)
                .foregroundStyle(Color.robinNight.opacity(0.75))
                .frame(maxHeight: .infinity, alignment: .bottom).padding(13)
        }.frame(height: height).frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.45), lineWidth: 1))
            .onAppear { if !reduceMotion { withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) { floating = true } } }
            .accessibilityLabel("Robin vuela en su avioneta")
    }

    private func cloud(_ width: CGFloat) -> some View {
        Capsule().fill(Color.white.opacity(0.68)).frame(width: width, height: width * 0.23)
            .overlay(Circle().fill(.white.opacity(0.6)).frame(width: width * 0.5).offset(x: -width * 0.13, y: -width * 0.1))
    }
}

struct RobinTicketDivider: View {
    var body: some View {
        HStack(spacing: 7) {
            Circle().fill(Color.robinAmber).frame(width: 7, height: 7)
            Rectangle().fill(Color.robinNavy.opacity(0.15)).frame(height: 1)
            Image(systemName: "airplane").font(.caption.bold()).foregroundStyle(Color.robinAmber)
            Rectangle().fill(Color.robinNavy.opacity(0.15)).frame(height: 1)
            Circle().stroke(Color.robinAmber, lineWidth: 1.5).frame(width: 8, height: 8)
        }.accessibilityHidden(true)
    }
}
