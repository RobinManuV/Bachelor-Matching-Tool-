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
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(dark ? Color.white : Color.robinNight)
            .background(dark ? Color.robinNavy : Color.robinAmber)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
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
