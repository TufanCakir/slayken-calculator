import SwiftUI

struct CalculatorHistoryView: View {
    @EnvironmentObject var themeManager: ThemeManager       // 👈 Globaler ThemeManager
    @EnvironmentObject var viewModel: CalculatorViewModel    // 👈 Globales ViewModel
    
    // Haptisches Feedback
    private let impact = UIImpactFeedbackGenerator(style: .light)

    var body: some View {
        // aktuelles Theme aus dem Manager
        guard let theme = themeManager.currentTheme else {
            return AnyView(ProgressView("Theme wird geladen…").tint(.gray))
        }

        return AnyView(
            ZStack {
                // MARK: - Hintergrund
                theme.background.view()
                    .ignoresSafeArea()
                    .overlay(Color.black.opacity(0.15))

                VStack(spacing: 0) {
                    // MARK: - Header
                    VStack(spacing: 8) {
                        Capsule()
                            .fill(Color.white.opacity(0.3))
                            .frame(width: 40, height: 5)
                            .padding(.top, 10)

                        Text("Rechenverlauf")
                            .font(.system(size: 28, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                            .padding(.bottom, 12)
                            .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 2)
                    }
                    .padding(.top, 40)

                    // MARK: - Verlaufsliste
                    if viewModel.history.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "clock.badge.exclamationmark")
                                .font(.system(size: 42, weight: .light))
                                .foregroundColor(theme.text.opacity(0.7))

                            Text("Noch keine Berechnungen")
                                .foregroundColor(theme.text.opacity(0.7))
                                .font(.system(size: 18, weight: .regular, design: .rounded))
                        }
                        Spacer()
                    } else {
                        ScrollViewReader { proxy in
                            ScrollView {
                                LazyVStack(spacing: 14) {
                                    ForEach(viewModel.history.indices, id: \.self) { index in
                                        HistoryRowView(entry: viewModel.history[index], theme: theme)
                                            .id(index)
                                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                                Button(role: .destructive) {
                                                    deleteEntry(at: index)
                                                } label: {
                                                    Label("Löschen", systemImage: "trash")
                                                }
                                            }
                                            .transition(.asymmetric(
                                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                                removal: .opacity
                                            ))
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 30)
                            }
                            .onChange(of: viewModel.history.count) { _, newValue in
                                guard newValue > 0 else { return }
                                withAnimation(.easeOut(duration: 0.35)) {
                                    proxy.scrollTo(newValue - 1, anchor: .bottom)
                                }
                            }
                        }
                    }

                    // MARK: - Clear Button
                    if !viewModel.history.isEmpty {
                        Button(action: clearHistory) {
                            Label("Verlauf löschen", systemImage: "trash")
                                .font(.system(size: 18, weight: .medium, design: .rounded))
                                .foregroundColor(theme.buttonText)
                                .padding(.horizontal, 28)
                                .padding(.vertical, 14)
                                .background(
                                    Capsule()
                                        .fill(theme.accent)
                                        .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 4)
                                )
                        }
                        .padding(.bottom, 30)
                        .padding(.top, 10)
                        .transition(.opacity.combined(with: .scale))
                    }
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.history)
        )
    }
    
    // MARK: - Aktionen
    private func clearHistory() {
        impact.impactOccurred()
        withAnimation(.spring()) {
            viewModel.history.removeAll()
        }
        viewModel.saveHistory()
    }

    private func deleteEntry(at index: Int) {
        impact.impactOccurred()
        _ = withAnimation(.easeOut) {
            viewModel.history.remove(at: index)
        }
        viewModel.saveHistory()
    }
}

// MARK: - Einzelne Zeile
struct HistoryRowView: View {
    let entry: String
    let theme: SlaykenTheme

    var body: some View {
        HStack {
            Text(entry)
                .font(.system(size: 22, weight: .regular, design: .rounded))
                .foregroundColor(theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(theme.accent.opacity(0.8), lineWidth: 1.5)
                        )
                        .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 3)
                )
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }
}

// MARK: - Preview
#Preview {
    CalculatorHistoryView()
        .environmentObject(CalculatorViewModel())
        .environmentObject(ThemeManager())
}
