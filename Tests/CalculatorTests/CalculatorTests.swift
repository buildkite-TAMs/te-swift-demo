import XCTest
// Importing BuildkiteTestCollector links the collector's XCTobserver into the
// test bundle. Once linked, it automatically observes every XCTestCase run and
// uploads results to Test Engine using the BUILDKITE_ANALYTICS_TOKEN env var.
// There is no per-test wiring to add — the import is the hook.
import BuildkiteTestCollector
@testable import Calculator

final class CalculatorTests: XCTestCase {
  private let calc = Calculator()

  func testAdd() {
    XCTAssertEqual(calc.add(2, 3), 5)
  }

  func testSubtract() {
    XCTAssertEqual(calc.subtract(10, 4), 6)
  }

  func testMultiply() {
    XCTAssertEqual(calc.multiply(6, 7), 42)
  }

  func testDivide() throws {
    XCTAssertEqual(try calc.divide(20, 4), 5)
  }

  func testDivideByZeroThrows() {
    XCTAssertThrowsError(try calc.divide(1, 0)) { error in
      XCTAssertEqual(error as? CalculatorError, .divideByZero)
    }
  }

  func testAddIsCommutative() {
    XCTAssertEqual(calc.add(8, 1), calc.add(1, 8))
  }
}
