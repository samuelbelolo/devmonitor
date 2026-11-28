import AppKit
import DevMonitorCore
import Foundation

extension UsageStore {
    /// Returns how a provider's accounts sign in.
    /// @example UsageStore.signInMethod(for: .codex).ports // [1455, 1457]
    static func signInMethod(for provider: Provider) -> SignInMethod {
        switch provider {
        case .claude: ClaudeSignInMethod()
        case .codex: CodexSignInMethod()
        }
    }

    /// Whether a sign-in waits for the browser.
    var isSigningIn: Bool {
        if case .waiting = signInStep { true } else { false }
    }

    /// Returns the title of the followed account with this key; nil when it is no longer followed.
    /// @example store.title(ofKey: account.id) // "Perso"
    func title(ofKey key: String) -> String? {
        accounts.first { $0.id == key }?.title
    }

    /// Opens the provider's authorization page to add an account, and waits for the browser.
    /// @example store.startSignIn(.codex)
    func startSignIn(_ provider: Provider) {
        begin(provider, signingInAgain: nil)
    }

    /// Opens the provider's authorization page to sign in again to a followed account, and waits for the browser.
    /// @example store.signInAgain(account)
    func signInAgain(_ account: TrackedAccount) {
        begin(account.account.provider, signingInAgain: account.id)
    }

    /// Signs in again to the account still waiting, after the browser came back with another one; closes the notice
    /// when that account is no longer followed.
    /// @example store.retrySignIn()
    func retrySignIn() {
        guard case .alreadyFollowed(_, let key?) = signInStep, let account = accounts.first(where: { $0.id == key }) else {
            return cancelSignIn()
        }
        signInStep = .idle
        signInAgain(account)
    }

    /// Drops the sign-in under way, or the panel of the last one.
    /// @example store.cancelSignIn()
    func cancelSignIn() {
        signInTask?.cancel()
        signInTask = nil
        signInStep = .idle
    }

    /// Keeps the sign-in shown for confirmation and follows its account under the name given; an empty name calls it
    /// by its email.
    /// @example store.confirmSignIn(name: "Perso")
    func confirmSignIn(name: String) {
        guard case .confirm(let signIn, _) = signInStep else { return }
        let step = signInStep
        Task {
            let kept = await keepSignIn(signIn, name: name.trimmingCharacters(in: .whitespaces), adding: true)
            // A cancel, or another sign-in started meanwhile, owns the panel now.
            guard signInStep == step else { return }
            signInStep = kept ? .idle : .failed(UsageStrings.notKept)
        }
    }

    /// Opens the authorization page and waits for the browser; `signingInAgain` is the key of the followed account
    /// signed in to again, nil when adding one. The account that comes back is shown for confirmation when it is new;
    /// a followed one has its sign-in kept at once, never taken for another.
    /// @example begin(.claude, signingInAgain: account.id)
    private func begin(_ provider: Provider, signingInAgain: String?) {
        guard reader != nil, !isSigningIn else { return }
        let attempt = UUID()
        signInStep = .waiting(attempt: attempt, signingInAgain: signingInAgain)
        // The window closes when the browser comes forward; it opens again with the account to confirm.
        weak var origin = MenuBarButton.open()
        signInTask = Task { [weak self] in
            do {
                let signIn = try await SignInFlow.run(Self.signInMethod(for: provider), open: { url in DispatchQueue.main.async { NSWorkspace.shared.open(url) } }, transport: URLSessionTransport())
                guard let self, self.owns(attempt) else { return }
                await self.take(signIn, attempt: attempt, signingInAgain: signingInAgain)
            } catch {
                guard let self, self.owns(attempt) else { return }
                self.signInStep = .failed(UsageStrings.failure(error, provider: provider))
            }
            if let origin { MenuBarButton.reopen(origin) }
        }
    }

    /// Whether this attempt still owns the panel: not cancelled, and not replaced by another sign-in.
    /// @example owns(attempt) // true
    private func owns(_ attempt: UUID) -> Bool {
        guard !Task.isCancelled, case .waiting(let current, _) = signInStep else { return false }
        return current == attempt
    }

    /// Takes the account the browser came back with: asks before adding a new one, keeps a followed one's sign-in at
    /// once, silently when it is the one signed in to again, with a notice otherwise.
    /// @example await take(signIn, attempt: attempt, signingInAgain: nil)
    private func take(_ signIn: SignIn, attempt: UUID, signingInAgain: String?) async {
        let arrival = SignInArrival.of(signIn.account.key, followed: accounts.map(\.id), signingInAgain: signingInAgain)
        guard !arrival.asksConfirmation else {
            signInStep = .confirm(signIn, insteadOf: arrival == .newInstead ? signingInAgain : nil)
            return
        }
        let kept = await keepSignIn(signIn, name: nil, adding: false)
        guard owns(attempt) else { return }
        if !kept {
            signInStep = .failed(UsageStrings.notKept)
        } else if arrival == .followed, signingInAgain != nil {
            signInStep = .idle
        } else {
            signInStep = .alreadyFollowed(signIn, insteadOf: arrival == .otherFollowed ? signingInAgain : nil)
        }
    }

    /// Keeps a sign-in, follows its account under this name (nil keeps the one it has) and reads it. Without `adding`,
    /// only an account still followed is updated: one removed while its sign-in was being kept is forgotten again.
    /// Returns whether the sign-in was kept.
    /// @example await keepSignIn(signIn, name: nil, adding: false) // true
    private func keepSignIn(_ signIn: SignIn, name: String?, adding: Bool) async -> Bool {
        guard let reader, (try? await reader.keep(signIn)) != nil else { return false }
        let key = signIn.account.key
        guard adding || accounts.contains(where: { $0.id == key }) else {
            try? await reader.forget(key)
            return true
        }
        follow(signIn, name: name)
        Task { await read(key, withResets: true) }
        return true
    }
}
