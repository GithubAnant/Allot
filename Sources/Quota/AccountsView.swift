import Combine
import Sparkle
import SwiftUI

struct AccountsView: View {
    @Bindable var store: T3Store
    var updaterController: SPUStandardUpdaterController? = nil
    let back: () -> Void
    let close: () -> Void
    @State private var provider = T3Provider.codex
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
                    ForEach(store.accounts) { account in
                        HStack(spacing: 8) {
                            ProviderLogo(provider: account.provider).frame(width: 14, height: 14)
                            Text(account.name).lineLimit(1).help(account.name)
                            if account.provider == .opencode, let error = store.errors[account.id] {
                                Image(systemName: "info.circle").foregroundStyle(Color.muted).help(error)
                            }
                            Spacer()
                            if [.claude, .codex].contains(account.provider) || account.configuration["localDatabase"] != nil {
                                Button(L.text("Sign in")) { login(account) }.disabled(signingIn)
                            }
                            Button(L.text("Remove")) {
                                do { try store.removeAccount(account) } catch { message = error.localizedDescription }
                            }.disabled(signingIn)
                        }
                    }
                    if store.accounts.isEmpty { Text(L.text("No accounts connected.")).foregroundStyle(Color.muted) }
                }
            }
            Divider()
            HStack {
                Button(L.text("Restore discovered accounts")) {
                    do { try store.restoreAccounts() } catch { message = error.localizedDescription }
                }.disabled(signingIn)
                if let updaterController {
                    Button(L.text("Check for Updates")) { updaterController.checkForUpdates(nil) }
                        .disabled(!canCheckForUpdates)
                        .onReceive(updaterController.updater.publisher(for: \.canCheckForUpdates)) {
                            canCheckForUpdates = $0
                        }
                }
            }
            Text(L.text("Removing an account stops tracking it. Saved sign-ins and history stay on this Mac.")).font(.quota(9)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
        }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity)
            .focusEffectDisabled()
            .background(Color.panel).foregroundStyle(Color(white: 0.8)).font(.quota(11)).preferredColorScheme(.dark)
    }
    private var suggestedName: String {
        let accounts = store.accounts.filter { $0.provider == provider }
        var number = accounts.count + 1
        while accounts.contains(where: { $0.name == "\(provider.label) \(number)" }) { number += 1 }
        return "\(provider.label) \(number)"
    }

    private var addForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L.text("Add account")).font(.quota(12, .medium))
                Spacer()
                if provider == .codex {
                    Link(L.text("Install Codex CLI"), destination: URL(string: "https://developers.openai.com/codex/cli/")!)
                } else {
                    Link(L.text("Install Claude Code"), destination: URL(string: "https://code.claude.com/docs/en/setup")!)
                }
            }
            HStack(spacing: 4) {
                ForEach([T3Provider.codex, .claude], id: \.self) { option in
                    let selected = option == provider
                    Button { provider = option } label: {
                        HStack(spacing: 7) {
                            ProviderLogo(provider: option).frame(width: 15, height: 15)
                            Text(option.label).font(.quota(12, .medium))
                        }
                        .foregroundStyle(selected ? Color.white : Color(white: 0.68))
                        .frame(maxWidth: .infinity).frame(height: 32)
                        .background(selected ? Color(white: 0.17) : .clear, in: RoundedRectangle(cornerRadius: 5))
                    }.accessibilityAddTraits(selected ? .isSelected : [])
                }
            }.padding(3).background(Color(white: 0.075), in: RoundedRectangle(cornerRadius: 7))
            HStack(spacing: 8) {
                TextField(L.text("Account name"), text: $name, prompt: Text(suggestedName))
                    .textFieldStyle(.plain).padding(.horizontal, 10).frame(height: 32)
                    .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 6))
                    .onSubmit(addAccount)
                Button(action: addAccount) {
                    HStack(spacing: 6) {
                        if signingIn { ProgressView().controlSize(.small) }
                        Text(L.text(signingIn ? "Signing in…" : "Sign in"))
                        if !signingIn { Image(systemName: "arrow.up.right").font(.system(size: 10)) }
                    }.fixedSize().padding(.horizontal, 13).frame(height: 32)
                        .foregroundStyle(Color.black).background(Color(white: 0.91), in: RoundedRectangle(cornerRadius: 6))
                }
            }
            Text(message ?? L.text("Each extra account has a separate sign-in."))
                .font(.quota(10)).foregroundStyle(Color(white: 0.62)).fixedSize(horizontal: false, vertical: true)
        }.buttonStyle(QuotaButtonStyle()).disabled(signingIn)
    }

    private func addAccount() {
        guard !signingIn else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let account = try store.addAccount(provider: provider, name: trimmed.isEmpty ? suggestedName : trimmed)
            name = ""
            login(account)
        } catch { message = error.localizedDescription }
    }

    private func login(_ account: T3Account) {
        signingIn = true; message = L.text("Finish sign-in in your browser, then refresh.")
        Task {
            do { try await LocalAccounts.signIn(account); message = nil }
            catch { message = L.text("Usage unavailable. Check the account sign-in.") + " " + error.localizedDescription }
            signingIn = false
            await store.refresh()
        }
    }
}
