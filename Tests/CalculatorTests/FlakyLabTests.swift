import XCTest
@testable import Calculator

// Opt-in flaky test for the stretch lab. It is SKIPPED by default and only runs
// when the env var RUN_FLAKY_LAB is set (e.g. RUN_FLAKY_LAB=true swift test).
// When enabled, it fails ~30% of the time on purpose so Test Engine can build up
// mixed pass/fail history and flag it as flaky.
final class FlakyLabTests: XCTestCase {
  func testSometimesPassesSometimesFails() throws {
    // XCTSkipUnless bails out (marked "skipped", not "failed") unless the env
    // var is present — so this test is invisible during normal green runs.
    let enabled = ProcessInfo.processInfo.environment["RUN_FLAKY_LAB"] != nil
    try XCTSkipUnless(enabled, "Set RUN_FLAKY_LAB to run the flaky-lab test")

    // ~30% failure rate.
    XCTAssertGreaterThanOrEqual(Int.random(in: 0..<10), 3,
                                "flaky: this fails roughly 30% of the time")
  }
}
