import DevMonitorCore
@testable import DevMonitorUI
import XCTest

@MainActor
final class SignInPanelsTests: XCTestCase {
    func testTheNotesNameTheAccountThatStillWaits() {
        XCTAssertTrue(UsageStrings.otherFollowed(insteadOf: "Perso").contains("Perso"))
        XCTAssertTrue(UsageStrings.newInstead(of: "Perso").contains("Perso"))
    }

    func testFollowingAnAccountAlreadyFollowedKeepsItsPlaceAndName() {
        let store = SampleUsage.store(confirming: false)
        let before = store.accounts
        let first = before.first { $0.name != nil }!
        store.follow(signIn(first.account), name: nil)
        XCTAssertEqual(store.accounts.map(\.id), before.map(\.id))
        XCTAssertEqual(store.accounts.first { $0.id == first.id }?.name, first.name)
    }

    func testAnAnswerWithoutAnEmailKeepsTheEmailKnown() {
        let store = SampleUsage.store(confirming: false)
        let first = store.accounts[0]
        let blank = AccountID(provider: first.account.provider, account: first.account.account, organization: first.account.organization, email: "")
        store.follow(signIn(blank), name: nil)
        XCTAssertEqual(store.accounts[0].account.email, first.account.email)
    }

    func testTryAgainClosesTheNoticeOnceTheAccountWaitingIsNoLongerFollowed() {
        let store = SampleUsage.store(confirming: false)
        let returned = store.accounts[0]
        store.signInStep = .alreadyFollowed(signIn(returned.account), insteadOf: "no-longer-followed")
        store.retrySignIn()
        XCTAssertEqual(store.signInStep, .idle)
    }

    func testTitlesAreReadFromTheAccountsFollowed() {
        let store = SampleUsage.store(confirming: false)
        XCTAssertEqual(store.title(ofKey: store.accounts[0].id), store.accounts[0].title)
        XCTAssertNil(store.title(ofKey: "no-longer-followed"))
    }

    /// Returns a sample sign-in for this account.
    /// @example signIn(account.account).account.key // account.id
    private func signIn(_ account: AccountID) -> SignIn {
        SignIn(accessToken: "sample", refreshToken: "sample", accessExpiresAt: Date(), expiresAt: nil, account: account)
    }
}
