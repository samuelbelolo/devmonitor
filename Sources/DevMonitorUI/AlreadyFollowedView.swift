import DevMonitorCore
import SwiftUI

/// The notice shown once the browser came back with an account already followed, whose access was renewed: from « + »
/// it says nothing was added; while another account was signed in to again, it says that one still waits and offers
/// to try again.
struct AlreadyFollowedView: View {
    let signIn: SignIn
    /// The key of the account signed in to again, which still waits; nil when the sign-in came from « + ».
    let insteadOf: String?
    @EnvironmentObject private var usage: UsageStore

    var body: some View {
        let waiting = insteadOf.flatMap(usage.title(ofKey:))
        VStack(alignment: .leading, spacing: 8) {
            Text(UsageStrings.signedIn(usage.title(ofKey: signIn.account.key) ?? signIn.account.email))
                .fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
            Text(waiting.map(UsageStrings.otherFollowed(insteadOf:)) ?? UsageStrings.alreadyFollowed)
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                if waiting != nil {
                    Button(UsageStrings.close) { usage.cancelSignIn() }.buttonStyle(.pill)
                    Button(UsageStrings.retry) { usage.retrySignIn() }.buttonStyle(.prominentPill).keyboardShortcut(.defaultAction)
                } else {
                    Button(UsageStrings.close) { usage.cancelSignIn() }.buttonStyle(.prominentPill).keyboardShortcut(.defaultAction)
                }
            }
        }
    }
}
