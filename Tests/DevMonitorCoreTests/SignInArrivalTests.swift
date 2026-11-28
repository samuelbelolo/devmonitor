import DevMonitorCore
import XCTest

final class SignInArrivalTests: XCTestCase {
    func testAnAccountNotFollowedIsNew() {
        XCTAssertEqual(SignInArrival.of("c", followed: ["a", "b"], signingInAgain: nil), .new)
        XCTAssertEqual(SignInArrival.of("a", followed: [], signingInAgain: nil), .new)
    }

    func testAnAccountAlreadyFollowedIsNeverAdded() {
        XCTAssertEqual(SignInArrival.of("b", followed: ["a", "b"], signingInAgain: nil), .followed)
    }

    func testTheAccountSignedInToAgainIsFollowed() {
        XCTAssertEqual(SignInArrival.of("a", followed: ["a", "b"], signingInAgain: "a"), .followed)
    }

    func testAnotherFollowedAccountThanTheOneSignedInToAgainIsNotTheOneAsked() {
        XCTAssertEqual(SignInArrival.of("b", followed: ["a", "b"], signingInAgain: "a"), .otherFollowed)
    }

    func testAnAccountNotFollowedWhileSigningInAgainToAnotherIsNewAndSaysSo() {
        XCTAssertEqual(SignInArrival.of("c", followed: ["a", "b"], signingInAgain: "a"), .newInstead)
    }

    func testSigningInAgainToAnAccountNoLongerFollowedCountsAsNone() {
        XCTAssertEqual(SignInArrival.of("b", followed: ["b"], signingInAgain: "a"), .followed)
        XCTAssertEqual(SignInArrival.of("c", followed: ["b"], signingInAgain: "a"), .new)
    }

    func testOnlyAnAccountToAddAsksForConfirmation() {
        XCTAssertTrue(SignInArrival.new.asksConfirmation)
        XCTAssertTrue(SignInArrival.newInstead.asksConfirmation)
        XCTAssertFalse(SignInArrival.followed.asksConfirmation)
        XCTAssertFalse(SignInArrival.otherFollowed.asksConfirmation)
    }
}
