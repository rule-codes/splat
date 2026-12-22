# splat

Use this package when a type takes a nested arguments struct in its initializer, for validation or to keep the inputs, and you also want callers to pass those fields as plain parameters.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/splat", branch: "main")`
- `.product(name: "Splat", package: "splat")`

## Products

- `Splat` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Splat

- `Splat(propertyName:structName:)` (macro)

### Splat_Macros

- `Splat` (struct)

### Splat_Test_Support

- `Fixture` (enum)
- `Fixture.Condition` (struct)
- `Fixture.Condition.Arguments` (struct)
- `Fixture.Condition.Output` (enum)
- `Fixture.Validation` (struct)
- `Fixture.Validation.Arguments` (struct)
- `Fixture.Validation.Error` (struct)
