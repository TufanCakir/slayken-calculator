import SwiftUI
import Combine
import Foundation

@MainActor
final class CalculatorViewModel: ObservableObject {
    // MARK: - Published
    @Published var display: String = "0"
    @Published var lastResult: String? = nil
    @Published var hasDoneSomethingUseful = false
    @Published var history: [String] = []

    private let historyKey = "calcHistory"

    // MARK: - Init
    init() {
        loadHistory()
    }

    // MARK: - Button Handling
    func tap(_ symbol: String) {
        switch symbol {
        case "=": calculate()
        case "AC": clear()
        case "+/-": toggleSign()
        case "%": percent()
        default:
            if !handleScientific(symbol) {
                append(symbol)
            }
        }
    }

    // MARK: - Basic
    func clear() {
        display = "0"
        lastResult = nil
    }

    private func toggleSign() {
        if display.hasPrefix("-") {
            display.removeFirst()
        } else if display != "0" {
            display = "-" + display
        }
        markAsUseful()
    }

    private func percent() {
        guard let val = Double(display) else { return }
        display = format(val / 100)
        markAsUseful()
    }

    private func append(_ symbol: String) {
        let mapped = mapOperator(symbol)

        // doppelte Operatoren verhindern
        if let last = display.last, "+-*/".contains(last), "+-*/".contains(mapped) {
            display.removeLast()
        }

        // Nur einen Punkt pro Zahl
        if symbol == "." {
            let parts = display.split(whereSeparator: { "+-*/".contains($0) })
            if let lastNum = parts.last, lastNum.contains(".") { return }
        }

        if display == "0" {
            display = "+-*/".contains(mapped) ? "0" : mapped
        } else {
            display += mapped
        }

        markAsUseful()
    }

    // MARK: - Calculation
    private func calculate() {
        var expr = display
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "−", with: "-")

        // eigene Operatorlogik
        expr = handleFactorial(expr)
        expr = replacePower(expr)

        // prüfe auf wissenschaftliche Funktionen
        if let sciResult = evaluateScientific(expr) {
            displayResult(value: sciResult)
            return
        }

        // normale Expression
        let expression = NSExpression(format: expr)
        guard let result = expression.expressionValue(with: nil, context: nil) as? NSNumber else {
            display = "Fehler"
            return
        }

        displayResult(value: result.doubleValue)
    }

    private func displayResult(value: Double) {
        let resultText = format(value)
        lastResult = display
        display = resultText

        history.append("\(lastResult ?? "") = \(resultText)")
        saveHistory()
        markAsUseful()
    }

    private func markAsUseful() { hasDoneSomethingUseful = true }

    // MARK: - Helpers
    private func format(_ value: Double) -> String {
        guard value.isFinite else { return "Fehler" }
        let rounded = (value * 1_000_000).rounded() / 1_000_000
        return rounded.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(rounded))
            : String(format: "%.6f", rounded)
                .replacingOccurrences(of: "\\.?0+$", with: "", options: .regularExpression)
    }

    private func mapOperator(_ op: String) -> String {
        switch op {
        case "÷": "/"
        case "×": "*"
        case "−": "-"
        default: op
        }
    }

    // MARK: - Erweiterte Operatoren
    private func handleFactorial(_ input: String) -> String {
        var result = input
        let regex = try! NSRegularExpression(pattern: "(\\d+)!")
        for m in regex.matches(in: input, range: NSRange(input.startIndex..., in: input)).reversed() {
            if let r = Range(m.range(at: 1), in: result),
               let n = Int(result[r]) {
                let f = (1...max(1, n)).reduce(1, *)
                result.replaceSubrange(Range(m.range, in: result)!, with: "\(f)")
            }
        }
        return result
    }

    private func replacePower(_ input: String) -> String {
        var result = input
        let regex = try! NSRegularExpression(pattern: "(\\d+(?:\\.\\d+)?)\\^(\\d+(?:\\.\\d+)?)")
        for m in regex.matches(in: input, range: NSRange(input.startIndex..., in: input)).reversed() {
            if let bR = Range(m.range(at: 1), in: result),
               let eR = Range(m.range(at: 2), in: result),
               let b = Double(result[bR]),
               let e = Double(result[eR]) {
                result.replaceSubrange(Range(m.range, in: result)!, with: "\(pow(b, e))")
            }
        }
        return result
    }

    // MARK: - Wissenschaftliche Berechnung
    @discardableResult
    private func handleScientific(_ symbol: String) -> Bool {
        switch symbol {
        case "π": display += String(Double.pi)
        case "e": display += String(M_E)
        case "sin", "cos", "tan", "log", "ln", "√":
            display = "\(symbol)(\(display))"
        case "x²": display += "^2"
        case "x³": display += "^3"
        case "^": display += "^"
        case "!": display += "!"
        default: return false
        }
        markAsUseful()
        return true
    }

    private func evaluateScientific(_ expr: String) -> Double? {
        // Unterstützt: sin, cos, tan, log10, ln, sqrt
        let regex = try! NSRegularExpression(pattern: "(sin|cos|tan|log|ln|√)\\(([^)]+)\\)")
        guard let match = regex.firstMatch(in: expr, range: NSRange(expr.startIndex..., in: expr)),
              let fnRange = Range(match.range(at: 1), in: expr),
              let valRange = Range(match.range(at: 2), in: expr)
        else { return nil }

        let fn = String(expr[fnRange])
        let valStr = String(expr[valRange])
        guard let val = Double(valStr) else { return nil }

        // Grad -> Radiant
        let rad = val * .pi / 180

        switch fn {
        case "sin": return sin(rad)
        case "cos": return cos(rad)
        case "tan": return tan(rad)
        case "log": return log10(val)
        case "ln": return log(val)
        case "√": return sqrt(val)
        default: return nil
        }
    }
    
    func handleProgrammerOperation(_ symbol: String) -> Bool {
        switch symbol {
        case "AND":
            performBitwiseOperation { $0 & $1 }
        case "OR":
            performBitwiseOperation { $0 | $1 }
        case "XOR":
            performBitwiseOperation { $0 ^ $1 }
        case "NOT":
            if let value = Int(display) {
                display = String(~value)
            }
        case "<<":
            performBitwiseOperation { $0 << $1 }
        case ">>":
            performBitwiseOperation { $0 >> $1 }
        default:
            return false
        }
        return true
    }

    private func performBitwiseOperation(_ op: (Int, Int) -> Int) {
        let parts = display.split(whereSeparator: { "+-*/".contains($0) })
        guard parts.count == 2,
              let a = Int(parts[0]),
              let b = Int(parts[1]) else { return }
        display = String(op(a, b))
    }


    // MARK: - Verlauf
    func saveHistory() {
        UserDefaults.standard.set(history.joined(separator: "|"), forKey: historyKey)
    }

    func loadHistory() {
        if let saved = UserDefaults.standard.string(forKey: historyKey) {
            history = saved.components(separatedBy: "|")
        }
    }
}
