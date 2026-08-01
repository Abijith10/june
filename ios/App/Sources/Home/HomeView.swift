import SwiftUI
import DesignSystem
import GlassesKit
import Inject

/// Dead-simple home: brand, Live AI, Hermes, glasses connect.
struct HomeView: View {
    @EnvironmentObject private var glasses: GlassesService
    @EnvironmentObject private var hermes: HermesService
    @State private var showSettings = false
    @State private var showConnect = false
    @State private var connectShownOnce = false
    @ObserveInjection var inject

    private func maybeShowConnect() {
        if ProcessInfo.processInfo.environment["UI_PREVIEW"] != nil { return }
        guard glasses.isAvailable, glasses.registration == .notRegistered, !connectShownOnce else { return }
        connectShownOnce = true
        showConnect = true
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    header

                    NavigationLink { LiveAIView() } label: { heroCard }
                        .buttonStyle(.plain)

                    Text("Double-tap skip on the glasses to talk to Hermes. Or say “Hey Siri, talk to June”.")
                        .font(Theme.Font.readout(12))
                        .foregroundStyle(Theme.Palette.textMuted)
                        .fixedSize(horizontal: false, vertical: true)

                    NavigationLink { HermesView() } label: {
                        hermesCard
                    }
                    .buttonStyle(.plain)
                }
                .padding(Theme.Spacing.lg)
            }
            .background(Theme.Palette.canvas.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showConnect) {
                ConnectGlassesView().environmentObject(glasses)
            }
            .onAppear { maybeShowConnect() }
            .onChange(of: glasses.registration) { _, _ in maybeShowConnect() }
        }
        .preferredColorScheme(.light)
        .enableInjection()
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: Theme.Spacing.sm) {
                    Image("Logomark")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 26)
                    Text("June")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                }
                connectionChip
            }
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Theme.Palette.surface))
                    .overlay(Circle().strokeBorder(Theme.Palette.border, lineWidth: 1))
                    .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
            }
        }
    }

    private var connectionChip: some View {
        HStack(spacing: 6) {
            Circle().fill(dotColor).frame(width: 6, height: 6)
            Text(connectionText).font(.system(size: 12)).foregroundStyle(Theme.Palette.textSecondary)
            if glasses.isAvailable && glasses.registration != .registered {
                Button(glasses.registration == .registering ? "Connecting…" : "Connect") {
                    showConnect = true
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Palette.textPrimary)
                .disabled(glasses.registration == .registering)
            }
        }
    }

    private var dotColor: Color {
        if glasses.hasActiveDevice { return Theme.Palette.positive }
        if glasses.registration == .registered { return Theme.Palette.accent }
        return Theme.Palette.textMuted
    }

    private var connectionText: String {
        if !glasses.isAvailable { return "No glasses · phone mic" }
        switch glasses.registration {
        case .registered:
            return glasses.hasActiveDevice ? "Glasses connected" : "Linked · turn on glasses"
        case .registering:
            return "Connecting…"
        default:
            return "Glasses not linked"
        }
    }

    private var heroCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                HStack(alignment: .top) {
                    StatusBadge(glasses.hasActiveDevice ? "Live" : "Standby", color: dotColor)
                    Spacer()
                    Image(systemName: "mic.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(Theme.Palette.surfaceHigh))
                }
                Spacer(minLength: Theme.Spacing.md)
                Text("Talk to Hermes")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text("Voice through your glasses. Hermes on your server does the work.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Theme.Spacing.sm) {
                    Text("Start")
                        .font(.system(size: 15, weight: .semibold))
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
                .background(Capsule().fill(Theme.Palette.ink))
                .padding(.top, Theme.Spacing.xs)
            }
            .frame(maxWidth: .infinity, minHeight: 180, alignment: .topLeading)
        }
    }

    private var hermesCard: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: "command")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.white)
                .frame(width: 38, height: 38)
                .background(Circle().fill(Theme.Palette.ink))
            VStack(alignment: .leading, spacing: 3) {
                Text("Hermes").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.Palette.textPrimary)
                Text(hermesSubtitle).font(.system(size: 13)).foregroundStyle(Theme.Palette.textSecondary)
            }
            Spacer()
            Circle().fill(hermesDot).frame(width: 8, height: 8)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.Palette.textMuted)
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Theme.Palette.surface)
                .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(Theme.Palette.border, lineWidth: 1)
        )
    }

    private var hermesSubtitle: String {
        switch hermes.state {
        case .connected: return "Connected · \(hermes.host)"
        case .connecting: return "Connecting…"
        case .disconnected: return hermes.isConfigured ? "Offline · tap to reconnect" : "Pair your server"
        case .error(let msg): return msg
        case .waitingForPairing: return "Awaiting pairing"
        }
    }

    private var hermesDot: Color {
        switch hermes.state {
        case .connected: return Theme.Palette.positive
        case .connecting, .waitingForPairing: return Theme.Palette.accent
        case .disconnected, .error: return Theme.Palette.textMuted
        }
    }
}
