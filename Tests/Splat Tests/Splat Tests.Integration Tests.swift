import Splat_Test_Support
import Standard_Library_Extensions_Test_Support
import Testing

extension `Splat Tests`.Integration {

    @Test
    func `typed throws propagates across modules`() {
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

    @Test(.hang)
    func `regular callable style`() {
        let result = Fixture.Condition(satisfied: true)
        #expect(result.output == .valid)
    }

    @Test(.hang)
    func `regular explicit init`() {
        let result = Fixture.Condition(satisfied: true)
        #expect(result.output == .valid)
    }

}
