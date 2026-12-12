import XCTest

@testable import GaitFit

final class StepInputValidatorTests: XCTestCase {
    func testParseValidIntegersAndFormattedNumbers() {
        XCTAssertEqual(StepInputValidator.parseStepCount("1000"), .success(1_000))
        XCTAssertEqual(StepInputValidator.parseStepCount(" 2,500 "), .success(2_500))
        XCTAssertEqual(StepInputValidator.parseStepCount("10_000"), .success(10_000))
    }

    func testParseRejectsInvalidAndNonPositiveInputs() {
        XCTAssertEqual(StepInputValidator.parseStepCount(""), .failure(.invalidNumber))
        XCTAssertEqual(StepInputValidator.parseStepCount("abc"), .failure(.invalidNumber))
        XCTAssertEqual(StepInputValidator.parseStepCount("NaN"), .failure(.invalidNumber))
        XCTAssertEqual(StepInputValidator.parseStepCount("inf"), .failure(.invalidNumber))
        XCTAssertEqual(StepInputValidator.parseStepCount("0"), .failure(.nonPositive))
        XCTAssertEqual(StepInputValidator.parseStepCount("-500"), .failure(.nonPositive))
    }

    func testParseRespectsSingleInjectionCap() {
        XCTAssertEqual(StepInputValidator.parseStepCount("99999", clampToCap: true), .success(50_000))
        XCTAssertEqual(
            StepInputValidator.parseStepCount("99999", clampToCap: false),
            .failure(.exceedsSingleInjectionCap(max: 50_000))
        )
        XCTAssertEqual(
            StepInputValidator.parseStepCount("80000", maxCap: 100_000, clampToCap: false),
            .success(80_000)
        )
        XCTAssertEqual(
            StepInputValidator.parseStepCount("100001", maxCap: 100_000, clampToCap: false),
            .failure(.exceedsSingleInjectionCap(max: 100_000))
        )
    }

    func testValidateStepCountForIntents() {
        XCTAssertEqual(StepInputValidator.validateStepCount(5_000), .success(5_000))
        XCTAssertEqual(StepInputValidator.validateStepCount(0), .failure(.nonPositive))
        XCTAssertEqual(StepInputValidator.validateStepCount(-10), .failure(.nonPositive))
        XCTAssertEqual(
            StepInputValidator.validateStepCount(50_001),
            .failure(.exceedsSingleInjectionCap(max: 50_000))
        )
    }

    func testProjectedWalkStepsPreventsOverflowAndInvalidInputs() {
        XCTAssertEqual(StepInputValidator.projectedWalkSteps(minutesText: "30", paceText: "100"), 3_000)
        XCTAssertEqual(StepInputValidator.projectedWalkSteps(minutesText: "60", paceText: "110"), 6_600)
        XCTAssertEqual(StepInputValidator.projectedWalkSteps(minutesText: "0", paceText: "100"), 0)
        XCTAssertEqual(StepInputValidator.projectedWalkSteps(minutesText: "-5", paceText: "100"), 0)
        XCTAssertEqual(StepInputValidator.projectedWalkSteps(minutesText: "abc", paceText: "100"), 0)
        XCTAssertEqual(
            StepInputValidator.projectedWalkSteps(minutesText: "999999999", paceText: "999999999"),
            50_000
        )
    }
}
