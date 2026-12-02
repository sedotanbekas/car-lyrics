import XCTest
@testable import LyricsCore

final class AppGroupCandidatesTests: XCTestCase {
    private let configured = "group.dev.carlyrics.app"
    private let base = "dev.carlyrics.app"
    private let suffixes = [".LyricsWidget"]

    private func candidates(actual: String?, declared: [String] = []) -> [String] {
        AppGroupCandidates.make(
            configuredGroupID: configured,
            baseBundleID: base,
            actualBundleID: actual,
            extensionSuffixes: suffixes,
            declaredGroups: declared
        )
    }

    func testUnchangedBundleIdOnlyNeedsConfiguredGroup() {
        XCTAssertEqual(candidates(actual: base), [configured])
    }

    func testAppBundleWithTeamSuffixAddsSuffixedGroup() {
        XCTAssertEqual(
            candidates(actual: "dev.carlyrics.app.ABCDE12345"),
            [configured, "group.dev.carlyrics.app.ABCDE12345"]
        )
    }

    func testWidgetBundleResolvesToSameGroupsAsApp() {
        XCTAssertEqual(
            candidates(actual: "dev.carlyrics.app.ABCDE12345.LyricsWidget"),
            candidates(actual: "dev.carlyrics.app.ABCDE12345")
        )
    }

    func testDeclaredGroupsComeFirst() {
        let result = candidates(actual: base, declared: ["group.from.signer"])

        XCTAssertEqual(result, ["group.from.signer", configured])
    }

    func testCompletelyRenamedBundleAddsGroupForNewBundle() {
        XCTAssertEqual(
            candidates(actual: "com.other.thing.LyricsWidget"),
            [configured, "group.com.other.thing"]
        )
    }

    func testMissingBundleIdUsesConfiguredOnly() {
        XCTAssertEqual(candidates(actual: nil), [configured])
        XCTAssertEqual(candidates(actual: ""), [configured])
    }

    func testEmptyConfiguredGroupDoesNotProduceBrokenIds() {
        let result = AppGroupCandidates.make(
            configuredGroupID: "",
            baseBundleID: base,
            actualBundleID: "dev.carlyrics.app.TEAM",
            extensionSuffixes: suffixes,
            declaredGroups: [" ", ""]
        )

        XCTAssertEqual(result, ["group.dev.carlyrics.app.TEAM"])
    }

    func testSuffixIsNotStrippedWhenItIsTheWholeId() {
        XCTAssertEqual(AppGroupCandidates.stripExtensionSuffix(".LyricsWidget", suffixes: suffixes), ".LyricsWidget")
    }
}
