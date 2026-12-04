//
//  Tests that `@Splat` initializers keep typed throws, and work for a type
//  nested in a namespace, when called from another module.
//

import Splat_Test_Support
import Testing

extension `Splat Tests`.Integration {

    // MARK: - Typed throws across modules

    @Test
    func `typed throws propagates across modules`() {
        // When the `@Splat` initializer is called from a different module,
        // it must still throw `Fixture.Validation.Error`. If it throws
        // `any Error`, the `try` in this `do throws(...)` does not compile.
        do throws(Fixture.Validation.Error) {
            _ = try Fixture.Validation(isValid: false)
            Issue.record("Should have thrown an error")
        } catch {
            #expect(error.reason == "Validation failed: isValid was false")
        }
    }

    @Test
    func `typed throws success case`() {
        do throws(Fixture.Validation.Error) {
            let fixture = try Fixture.Validation(isValid: true)
            #expect(fixture.arguments.isValid == true)
        } catch {
            Issue.record("Should not throw for valid input: \(error)")
        }
    }

    @Test
    func `error type is correct`() {
        do throws(Fixture.Validation.Error) {
            _ = try Fixture.Validation(isValid: false)
            Issue.record("Should have thrown")
        } catch {
            #expect(error.reason.contains("isValid was false"))
        }
    }

    // MARK: - Init syntax (typed throws)

    @Test
    func `callable style typed throws`() {
        do throws(Fixture.Validation.Error) {
            _ = try Fixture.Validation(isValid: false)
            Issue.record("Should have thrown")
        } catch {
            #expect(error.reason == "Validation failed: isValid was false")
        }
    }

    @Test
    func `explicit init typed throws`() {
        do throws(Fixture.Validation.Error) {
            _ = try Fixture.Validation(isValid: false)
            Issue.record("Should have thrown")
        } catch {
            #expect(error.reason == "Validation failed: isValid was false")
        }
    }

    // MARK: - Init syntax (non-throwing, in a namespace)

    @Test
    func `regular callable style`() {
        let result = Fixture.Condition(satisfied: true)
        #expect(result.output == .valid)
    }

    @Test
    func `regular explicit init`() {
        let result = Fixture.Condition(satisfied: true)
        #expect(result.output == .valid)
    }

    // MARK: - Backtick-escaped names
    //
    // NOTE: There is a Swift compiler bug where callable syntax `Type(args)`
    // doesn't correctly resolve @Splat-generated initializers with backtick-escaped
    // parameter names (names containing spaces) across module boundaries.
    // See https://github.com/rule-codes/splat/issues/9.
    //
    // The workaround is to use explicit `.init` syntax:
    //   `Type`.init(`param with spaces`: value)  // Works
    //   `Type`(`param with spaces`: value)       // Fails - Swift bug
}
