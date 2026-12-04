@attached(member, names: arbitrary)
public macro Splat(
    propertyName: String = "arguments",
    structName: String = "Arguments"
) = #externalMacro(module: "Splat_Macros", type: "Splat")
