# Cangjie Programming Language Norms and Conventions

## 1. Package and Module Structure

- Package declarations must be at the top of each file: `package std.core`, `package umi.cli`
- Use dotted notation for hierarchical package names: `std.core`, `stdx.net.http`

## 2. Class and Interface Definitions

- Use `public`, `private` access modifiers explicitly
- Class definitions use `class` keyword with optional inheritance: `public open class Object <: Any`
- Interface definitions use the `interface` keyword: `public interface Collection<T> <: Iterable<T>`
- Enum definitions use the `enum` keyword: `public enum Option<T> { Some(T) | None }`
- Struct definitions use the `struct` keyword

## 3. Function Definitions

- Use `func` keyword for functions
- Explicit return types: `func isEmpty(): Bool`
- Use `public`, `private` access modifiers
- Use `static` for static functions: `public static func fromUtf8(utf8Data: Array<UInt8>): String`
- Use `const` for constant functions: `public const init() {}`
- Use `operator` for operator overloading: `public operator const func +(right: String): String`

## 4. Property Definitions

- Use `prop` keyword for properties
- Properties can have getters: `prop size: Int64 { get() { Int64(length) } }`
- Use `let` for immutable variables: `let server = ServerBuilder()`
- Use `var` for mutable variables: `var i: Int64 = 0`

## 5. Variable and Constant Naming

- Use camelCase for variables and functions: `isEmpty`, `getOrDefault`
- Use UPPER_SNAKE_CASE for constants: `const UNICODE_TO_UTF8_MAX_LEN: Int64 = 4`
- Use `val_` prefix for variable parameters when needed: `val` in lambda expressions

## 6. Type System and Generics

- Generic types use angle brackets: `Array<T>`, `Option<T>`
- Use proper type annotations: `value: Array<Rune>`
- Type constraints with `where` clause: `extend<T> Option<T> <: Equatable<Option<T>> where T <: Equatable<T>`

## 7. Control Flow

- Use `match` for pattern matching: `match (this) { case Some(v) => v case None => other() }`
- Use `if-else` for conditional logic
- Use for loops: `for (i in 0..size)`, `for (item in collection)`
- Use ranges with `..` operator: `0..size`, `size - 1..=0 : -1`

## 8. Null Safety

- Use `Option<T>` type for nullable values instead of null pointers
- Use pattern matching to handle Option types: `match (this) { case Some(v) => v case None => default }`
- Use short-circuit evaluation: `let v = this ?? return None`

## 9. Error Handling

- Use exceptions for error cases
- Common exceptions: `IllegalArgumentException`, `IndexOutOfBoundsException`, `OutOfMemoryError`
- Use `try-catch-finally` blocks when needed

## 10. Operators

- Use `==`, `!=` for equality
- Use `<`, `<=`, `>`, `>=` for comparisons
- Use `+`, `-`, `*`, `/` for arithmetic operations
- Use `+` for string concatenation

## 11. Annotations

- Use `@Frozen` for immutable objects
- Use `@Intrinsic` for compiler intrinsic functions
- Use `@ConstSafe` for compile-time safe functions
- Use `@When[backend == "cjnative"]` for conditional compilation

## 12. Extension Functions

- Use `extend` keyword to add functionality to existing types
- Example: `extend<T> Option<T> <: Equatable<Option<T>> where T <: Equatable<T>`

## 13. Enums and Pattern Matching

- Define enums using `enum` keyword with pipe-separated values
- Use `match` expressions for pattern matching with exhaustive cases
- Include wildcards `_` for catch-all cases

## 14. Memory and Safety

- Use `unsafe` blocks for unsafe operations
- Use `CPointer<UInt8>` for C interop
- Use `RawArray<T>` for low-level array operations
- Use proper memory management with acquire/release functions

## 15. File Organization

- Each class/interface/enum should typically have its own file
- File names should match the main class name
- Use descriptive names for files and directories
- Group related functionality in directories/packages