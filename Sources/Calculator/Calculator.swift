// Trivial code under test — nothing Test-Engine-specific here.
public struct Calculator {
  public init() {}

  public func add(_ a: Int, _ b: Int) -> Int { a + b }

  public func subtract(_ a: Int, _ b: Int) -> Int { a - b }

  public func multiply(_ a: Int, _ b: Int) -> Int { a * b }

  public func divide(_ a: Int, _ b: Int) throws -> Int {
    guard b != 0 else { throw CalculatorError.divideByZero }
    return a / b
  }
}

public enum CalculatorError: Error, Equatable {
  case divideByZero
}
