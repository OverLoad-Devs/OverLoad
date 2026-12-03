import Foundation

enum WeightUnit: String, CaseIterable, Identifiable {
    case pounds, kilograms
    var id: String { rawValue }
    var symbol: String { self == .pounds ? "lb" : "kg" }
    var title: String { self == .pounds ? "Pounds (lb)" : "Kilograms (kg)" }
    func displayValue(_ pounds: Double) -> Double { self == .pounds ? pounds : pounds / 2.20462262185 }
    func pounds(from value: Double) -> Double { self == .pounds ? value : value * 2.20462262185 }
    func number(_ pounds: Double) -> String {
        displayValue(pounds).formatted(.number.precision(.fractionLength(0...2)))
    }
    func weight(_ pounds: Double) -> String { "\(number(pounds)) \(symbol)" }
    func volume(_ pounds: Double) -> String { "\(weight(pounds))·reps" }

    /// Convert existing engine copy at the presentation boundary; engine rules remain in pounds.
    func coachText(_ text: String) -> String {
        guard self == .kilograms,
              let regex = try? NSRegularExpression(pattern: #"([0-9][0-9,.\u00a0\u202f]*) lb"#) else { return text }
        var result = text
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.numberStyle = .decimal
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let numberRange = Range(match.range(at: 1), in: text),
                  let range = Range(match.range, in: result),
                  let value = formatter.number(from: String(text[numberRange]))?.doubleValue else { continue }
            result.replaceSubrange(range, with: weight(value))
        }
        return result
    }
}
