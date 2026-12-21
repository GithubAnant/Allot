import Combine
import Sparkle
import SwiftUI

struct AccountsView: View {
    @Bindable var store: T3Store
    var updaterController: SPUStandardUpdaterController? = nil
    let back: () -> Void
    let close: () -> Void
    @State private var provider = T3Provider.codex
    @State private var hidden: [T3Account] = []
    @State private var path = ""
    @State private var name = ""
    @State private var signingIn = false
    @State private var message: String?
    @State private var canCheckForUpdates = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: back) {
                    Label(L.text("Accounts"), systemImage: "chevron.left")
                        .font(.quota(14, .medium)).frame(height: 26)
                }
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark").frame(width: 22, height: 26)
                }.accessibilityLabel(L.text("Close"))
            }.buttonStyle(QuotaButtonStyle())

            addForm
            Divider()
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(hidden) { account in
                        HStack {
                            ProviderLogo(provider: account.provider).frame(width: 14, height: 14)
                            Text(account.name).lineLimit(1)
                            Spacer()
                            Button { perform { try await store.reconnect(account) } } label: {
                                Label("Reconnect", systemImage: "plus").foregroundStyle(.white)
                            }.accessibilityLabel("Reconnect " + account.name)
                        }
                    }
                    ForEach(store.accounts) { account in
                        HStack {
                            ProviderLogo(provider: account.provider).frame(width: 14, height: 14)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(account.name).lineLimit(1).help(account.name)
                                if let error = store.errors[account.id], error != "This account has no subscription limits." {
                                    Text(error).font(.quota(10)).foregroundStyle(Color.muted)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            Spacer()
                            if account.provider == .antigravity, store.errors[account.id] != nil,
                               let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.antigravity-ide")
                                ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.antigravity") {
                                Button("Open IDE") { NSWorkspace.shared.open(app) }
                            } else if [.claude, .codex].contains(account.provider) || account.configuration["localDatabase"] != nil {
                                Button(L.text("Sign in")) {
                                    perform {
                                        if account.provider != .cursor { try await LocalAccounts.signIn(account) }
                                        try await store.updateAccount(account, allowCursorInteraction: account.provider == .cursor)
                                    }
                                }.foregroundStyle(Color(white: 0.7))
                            }
                            Button {
                                do { try store.removeAccount(account); hidden = store.hiddenAccounts() }
                                catch { message = error.localizedDescription }
                            } label: {
                                Image(systemName: "minus.circle").frame(width: 24, height: 24)
                            }.help(L.text("Remove")).accessibilityLabel(L.text("Remove"))
                        }
                    }
                }.buttonStyle(QuotaButtonStyle()).disabled(signingIn)
            }
            Divider()
            if let updaterController {
                Button(L.text("Check for Updates")) { updaterController.checkForUpdates(nil) }
                    .buttonStyle(QuotaButtonStyle()).disabled(!canCheckForUpdates)
                    .onReceive(updaterController.updater.publisher(for: \.canCheckForUpdates)) {
                        canCheckForUpdates = $0
                    }
            }
        }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear { hidden = store.hiddenAccounts() }
            .focusEffectDisabled()
            .background(Color.panel).foregroundStyle(Color(white: 0.8)).font(.quota(11)).preferredColorScheme(.dark)
    }
    private var suggestedName: String {
        let accounts = (store.accounts + hidden).filter { $0.provider == provider }
        var number = accounts.count + 1
        while accounts.contains(where: { $0.name == "\(provider.label) \(number)" }) { number += 1 }
        return "\(provider.label) \(number)"
    }

    private var addForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.text("Add account")).font(.quota(12, .medium))
            HStack(spacing: 4) {
                ForEach([T3Provider.codex, .claude, .cursor, .antigravity, .opencode], id: \.self) { option in
                    let selected = option == provider
                    Button {
                        provider = option
                        message = nil
                        path = ""
                    } label: {
                        HStack(spacing: 6) {
                            ProviderLogo(provider: option).frame(width: 15, height: 15)
                            if selected { Text(option.label).fixedSize() }
                        }.frame(maxWidth: .infinity).frame(height: 32)
                        .background(selected ? Color(white: 0.17) : .clear, in: RoundedRectangle(cornerRadius: 5))
                    }.frame(minWidth: selected ? 130 : 34)
                        .help(option.label).accessibilityLabel(option.label)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }.padding(3).background(Color(white: 0.075), in: RoundedRectangle(cornerRadius: 7))
            if importsProfile {
                TextField("Drop or paste a profile folder", text: $path)
                    .textFieldStyle(.plain).padding(.horizontal, 10).frame(height: 32)
                    .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 6))
                    .dropDestination(for: URL.self) { urls, _ in
                        guard let url = urls.first, url.isFileURL else { return false }
                        path = url.path
                        return true
                    }
            }
            HStack(spacing: 8) {
                TextField(L.text("Account name"), text: $name, prompt: Text(suggestedName))
                    .textFieldStyle(.plain).padding(.horizontal, 10).frame(height: 32)
                    .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 6))
                    .onSubmit(addAccount)
                Button(action: addAccount) {
                    HStack(spacing: 6) {
                        if signingIn { ProgressView().controlSize(.small) }
                        Text(signingIn ? L.text("Signing in…") : importsProfile ? "Connect" : L.text("Sign in"))
                    }.fixedSize().padding(.horizontal, 13).frame(height: 32)
                        .foregroundStyle(Color.white).background(Color(white: 0.19), in: RoundedRectangle(cornerRadius: 6))
                }
            }
            Text(message ?? (importsProfile ? "Limits only · " + (provider == .opencode ? "Folder with auth.json or opencode.db" : "Folder containing User/globalStorage") : L.text("Each extra account has a separate sign-in.")))
                .font(.quota(10)).foregroundStyle(Color(white: 0.62)).fixedSize(horizontal: false, vertical: true)
        }.buttonStyle(QuotaButtonStyle()).disabled(signingIn)
    }

    private var importsProfile: Bool { ![.codex, .claude].contains(provider) }

    private func addAccount() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        perform {
            try await store.connect(provider, name: trimmed.isEmpty ? suggestedName : trimmed, path: path)
            name = ""
            path = ""
        }
    }

    private func perform(_ action: @escaping @MainActor () async throws -> Void) {
        guard !signingIn else { return }
        signingIn = true
        message = nil
        Task {
            do { try await action() }
            catch { message = (error as? UsageFailure)?.message ?? error.localizedDescription }
            hidden = store.hiddenAccounts()
            signingIn = false
        }
    }
}
