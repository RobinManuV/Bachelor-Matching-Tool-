import SwiftUI

struct QuestionView: View {
    var question: Question
    @Binding var value: Any

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch question.type {
            case "single":
                let options = question.options ?? []
                LazyVGrid(columns: columns(for: options.count), spacing: 8) {
                    ForEach(options, id: \.value) { option in
                        choice(option.label, selected: (value as? String ?? "") == option.value, compact: options.count > 4) { value = option.value }
                    }
                }
            case "multi":
                let options = question.options ?? []
                LazyVGrid(columns: columns(for: options.count), spacing: 8) {
                    ForEach(options, id: \.value) { option in
                        choice(option.label, selected: (value as? [String] ?? []).contains(option.value), compact: options.count > 4) {
                            var selected = value as? [String] ?? []
                            if selected.contains(option.value) { selected.removeAll { $0 == option.value } }
                            else if question.max == nil || selected.count < Int(question.max!) { selected.append(option.value) }
                            value = selected
                        }
                    }
                }
            case "slider":
                let low = question.min ?? 0
                let high = question.max ?? 10
                let current = value as? Double ?? question.def ?? low
                Text(current.formatted()).font(.system(size: 38, weight: .black, design: .rounded)).foregroundStyle(Color.robinNavy)
                Slider(value: Binding(get: { value as? Double ?? question.def ?? low }, set: { value = $0 }), in: low...high, step: question.step ?? 1).tint(.robinAmber)
                HStack { Text(low.formatted()); Spacer(); Text(high.formatted()) }.font(.caption).foregroundStyle(Color.robinMuted)
            case "textarea":
                TextField("Escribe aquí…", text: Binding(get: { value as? String ?? "" }, set: { value = $0 }), axis: .vertical)
                    .lineLimit(4...8).padding(15).background(Color.robinPaper, in: RoundedRectangle(cornerRadius: 16))
            default:
                TextField("Escribe aquí…", text: Binding(get: { value as? String ?? "" }, set: { value = $0 }))
                    .padding(15).background(Color.robinPaper, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private func columns(for count: Int) -> [GridItem] {
        count > 4 ? [GridItem(.flexible()), GridItem(.flexible())] : [GridItem(.flexible())]
    }

    private func choice(_ label: String, selected: Bool, compact: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: compact ? 7 : 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(compact ? .body : .title3).foregroundStyle(selected ? Color.robinAmber : Color.robinMuted)
                Text(label).font(.system(size: compact ? 13 : 16, weight: selected ? .bold : .medium, design: .rounded))
                    .multilineTextAlignment(.leading).foregroundStyle(Color.robinNavy)
                Spacer(minLength: 0)
            }.padding(compact ? 10 : 15).frame(maxWidth: .infinity, minHeight: compact ? 53 : 58, alignment: .leading)
                .background(selected ? Color.robinAmber.opacity(0.16) : Color.robinPaper, in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(selected ? Color.robinAmber : Color.robinNavy.opacity(0.1), lineWidth: selected ? 2 : 1))
        }.buttonStyle(.plain)
    }
}
