import Foundation

/// What the account a sign-in came back with is to the accounts followed, and to the one being signed in to again.
public enum SignInArrival: Equatable, Sendable {
    /// An account not followed yet: it can be added.
    case new
    /// An account already followed, the one being signed in to again when there is one.
    case followed
    /// An account already followed, but not the one being signed in to again: the browser was on another account.
    case otherFollowed
    /// An account not followed yet, obtained while signing in again to another one, which still waits.
    case newInstead

    /// Whether its owner confirms before the sign-in is kept: only an account to add is asked about; the sign-in of an
    /// account followed already is kept at once.
    /// @example SignInArrival.followed.asksConfirmation // false
    public var asksConfirmation: Bool {
        self == .new || self == .newInstead
    }

    /// Returns what the account with this key is, among the keys followed, while `signingInAgain` is signed in to
    /// again. Signing in again to an account no longer followed counts as none.
    /// @example SignInArrival.of("b", followed: ["a", "b"], signingInAgain: "a") // .otherFollowed
    public static func of(_ key: String, followed: [String], signingInAgain: String?) -> SignInArrival {
        let expected = signingInAgain.flatMap { followed.contains($0) ? $0 : nil }
        let isFollowed = followed.contains(key)
        guard let expected, expected != key else { return isFollowed ? .followed : .new }
        return isFollowed ? .otherFollowed : .newInstead
    }
}
