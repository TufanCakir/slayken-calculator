import SwiftUI
import StoreKit

struct CalculatorView: View {
    @Environment(\.requestReview) private var requestReview
    @EnvironmentObject var viewModel: CalculatorViewModel
    @EnvironmentObject var themeManager: ThemeManager
    
    @AppStorage("launchCount") private var launchCount = 0
    @AppStorage("isScientificMode") private var isScientificMode = false

    @State private var pressedButton: String? = nil
    @State private var baseSymbols: [[String]] = []
    @State private var scientificSymbols: [[String]] = []
    @State private var showMenu = false

    private var currentTheme: SlaykenTheme? { themeManager.currentTheme }

    // MARK: - Body
    var body: some View {
        ZStack {
            // MARK: Hintergrund
            if let theme = currentTheme {
                theme.fullBackgroundView(blur: 8, opacity: 0.9)
                    .overlay(Color.black.opacity(0.08))
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 0.4), value: theme.id)
            } else {
                Color(.systemBackground).ignoresSafeArea()
            }

            VStack(spacing: 20) {
                // MARK: - Display
                if let theme = currentTheme {
                    headerMenu(theme: theme)
                        .padding(.horizontal)
                        .padding(.top, 10)

                    calculatorDisplay(theme: theme)
                        .padding(.top, 6)

                    Spacer(minLength: 10)

                    // MARK: Scientific Grid
                    if isScientificMode {
                        buttonGrid(theme: theme, symbols: scientificSymbols)
                            .transition(.opacity.combined(with: .slide))
                            .animation(.easeInOut(duration: 0.35), value: isScientificMode)
                    }

                    // MARK: Standard Grid
                    buttonGrid(theme: theme, symbols: baseSymbols)
                } else {
                    ProgressView("Theme wird geladen…").tint(.gray)
                }
            }
            .padding(.bottom, 30)
        }
        .onAppear {
            setupLayouts()
            handleAppLaunch()
        }
    }

    // MARK: - Header mit Menü
    private func headerMenu(theme: SlaykenTheme) -> some View {
        HStack {
            Text(isScientificMode ? "Wissenschaftlicher Rechner" : "Standard Rechner")
                .font(.headline.weight(.semibold))
                .foregroundColor(theme.text)
                .transition(.opacity)

            Spacer()

            Menu {
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        isScientificMode.toggle()
                        Haptic.selection()
                    }
                }) {
                    Label(
                        isScientificMode ? "Standard-Modus aktivieren" : "Wissenschaftlichen Modus aktivieren",
                        systemImage: "function"
                    )
                }

                Divider()

                Button(role: .destructive) {
                    viewModel.clear()
                    Haptic.selection()
                } label: {
                    Label("Zurücksetzen", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.system(size: 26))
                    .foregroundColor(theme.accent)
                    .symbolRenderingMode(.hierarchical)
                    .contentShape(Rectangle())
            }
        }
    }

    // MARK: - Display
    private func calculatorDisplay(theme: SlaykenTheme) -> some View {
        Text(viewModel.display)
            .font(.system(size: 64, weight: .thin, design: .rounded))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .foregroundColor(theme.text)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 4)
            )
            .padding(.horizontal, 20)
            .transition(.opacity)
    }

    // MARK: - Button Grid
    private func buttonGrid(theme: SlaykenTheme, symbols: [[String]]) -> some View {
        VStack(spacing: 12) {
            ForEach(symbols, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { symbol in
                        CalculatorButton(
                            symbol: symbol,
                            theme: theme,
                            isPressed: pressedButton == symbol,
                            size: isScientificMode ? 55 : 70
                        ) {
                            buttonPressed(symbol)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Button Action
    private func buttonPressed(_ symbol: String) {
        Haptic.selection()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            pressedButton = symbol
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation { pressedButton = nil }
        }
        viewModel.tap(symbol)
    }

    // MARK: - Setup Layouts
    private func setupLayouts() {
        baseSymbols = [
            ["AC", "+/-", "%", "÷"],
            ["7", "8", "9", "×"],
            ["4", "5", "6", "−"],
            ["1", "2", "3", "+"],
            ["0", ".", "="]
        ]

        scientificSymbols = [
            ["sin", "cos", "tan", "√"],
            ["x²", "x³", "^", "!"],
            ["log", "ln", "π", "e"]
        ]
    }

    private func handleAppLaunch() {
        launchCount += 1
        if launchCount % 5 == 0 && viewModel.hasDoneSomethingUseful {
            requestReview()
        }
    }
}

// MARK: - Calculator Button
struct CalculatorButton: View {
    let symbol: String
    let theme: SlaykenTheme
    let isPressed: Bool
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(symbol)
                .font(.system(size: 22, weight: .medium, design: .rounded))
                .foregroundColor(theme.buttonText)
                .frame(maxWidth: .infinity, minHeight: size)
                .background(
                    RoundedRectangle(cornerRadius: size / 2)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: size / 2)
                                .stroke(theme.accent.opacity(0.9), lineWidth: 2)
                        )
                        .shadow(color: .black.opacity(0.25), radius: 3, x: 0, y: 2)
                )
                .scaleEffect(isPressed ? 0.93 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isPressed)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview
#Preview {
    CalculatorView()
        .environmentObject(CalculatorViewModel())
        .environmentObject(ThemeManager())
        .preferredColorScheme(.dark)
}
