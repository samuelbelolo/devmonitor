import DevMonitorCore
import SwiftUI

/// A new account a sign-in obtained, to add under a name or drop; it says so when another account was being signed in
/// to again and still waits.
struct ConfirmSignInView: View {
    let signIn: SignIn
    /// The key of the account signed in to again, which still waits; nil when adding an account.
    let insteadOf: String?
    @EnvironmentObject private var usage: UsageStore
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(UsageStrings.signedIn(signIn.account.email)).fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
            if let title = insteadOf.flatMap(usage.title(ofKey:)) {
                Text(UsageStrings.newInstead(of: title)).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Text(UsageStrings.name).foregroundStyle(.secondary)
                TextField(signIn.account.email, text: $name).textFieldStyle(.roundedBorder).onSubmit { usage.confirmSignIn(name: name) }
            }
            HStack {
                Spacer()
                Button(UsageStrings.cancel) { usage.cancelSignIn() }.buttonStyle(.pill)
                Button(UsageStrings.add) { usage.confirmSignIn(name: name) }.buttonStyle(.prominentPill).keyboardShortcut(.defaultAction)
            }
        }
    }
}
