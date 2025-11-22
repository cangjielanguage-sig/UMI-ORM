# Feature Specification: Cangjie Refactor

**Feature Branch**: `004-cangjie-refactor`
**Created**: 2025-11-22
**Status**: Draft
**Input**: User description: "当前版本的UMI第三方库项目很多库的引用、函数、方法的使用，并不真实存在于仓颉编程语言的标准库和拓展库当中。现在已经将仓颉标准库放到了cangjie_runtime目录，拓展库放到了cangjie_stdx目录，全面详细阅读cangjie_runtime目录、cangjie_stdx目录内容，总结仓颉编程需要遵循的准则，然后将UMI第三方库项目的src目录源码、examples目录示例、tests目录测试中的每一个程序文件都加入任务列表，全面按仓颉编程需要遵循的准则,全面进行代码的重构。在本次全面重构时也同时复核之前将umi-orm库的名字简化成umi的需求，即将程序和文档中的所有umi.orm和umi-orm和umi_orm无论大小写的组合全部简化成umi，在上一次简化成umi的任务时仍有遗漏的地方，本次全面重构时全部完成umi的简化确保无遗漏。由于在最初创建UMI项目时设置的仓颉版本不是最新版本，本次重构也需要遵循仓颉1.0.4版本进行重构。"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Refactor Codebase to Align with Cangjie Standards (Priority: P1)

Developers need to ensure that all code in the UMI library project (including src, examples, and tests) follows Cangjie programming language standards and conventions. This requires reviewing the cangjie_runtime and cangjie_stdx directories to understand the guidelines and then refactoring all code files to comply with these standards.

**Why this priority**: This is the primary goal of the feature and ensures the UMI library properly integrates with the Cangjie ecosystem, preventing future compatibility issues and ensuring maintainability.

**Independent Test**: The refactored codebase must compile and run correctly with Cangjie 1.0.4 without any errors related to non-existent functions or methods that were previously assumed to exist.

**Acceptance Scenarios**:

1. **Given** an existing UMI library codebase with non-compliant code, **When** the refactoring process is completed, **Then** all code files in src, examples, and tests directories comply with Cangjie standards and pass compilation with Cangjie 1.0.4.
2. **Given** code that previously used functions not present in Cangjie's standard or extended libraries, **When** the code is refactored, **Then** it correctly uses available Cangjie functions from cangjie_runtime and cangjie_stdx.

---

### User Story 2 - Complete Rename from UMI-ORM to UMI (Priority: P1)

All instances of "umi-orm", "umi.orm", and "umi_orm" (in any case combination) in program files and documentation must be simplified to "umi" to complete a previously initiated renaming effort.

**Why this priority**: This ensures consistency in naming across the entire project and completes a previously started task that had omissions.

**Independent Test**: After the renaming is completed, code search across the entire project should not return any instances of the old naming patterns (umi-orm, umi.orm, umi_orm) but only the new simplified "umi" naming.

**Acceptance Scenarios**:

1. **Given** code files and documentation containing references to "umi-orm" or similar variations, **When** the renaming is completed, **Then** all these references are replaced with "umi".
2. **Given** the project containing mixed naming (both old and new), **When** the renaming process is completed, **Then** all code compiles and runs correctly with the new naming.

---

### User Story 3 - Update to Cangjie 1.0.4 (Priority: P2)

The project needs to be updated to be compatible with Cangjie version 1.0.4, ensuring all dependencies and configurations work with the newer version.

**Why this priority**: This ensures the UMI library is up-to-date with the latest Cangjie version, providing access to the newest features and improvements, and following best practices for version management.

**Independent Test**: The project should build and run successfully with Cangjie 1.0.4, with all tests passing and examples working as expected.

**Acceptance Scenarios**:

1. **Given** a project configured for an older Cangjie version, **When** it's updated to 1.0.4, **Then** the project compiles and runs correctly with the new version.
2. **Given** dependencies that might not be compatible with 1.0.4, **When** the update is performed, **Then** all dependencies are adjusted or updated to ensure compatibility.

---

### Edge Cases

- What happens when a function in the current code exists in the old version but has been changed or removed in Cangjie 1.0.4?
- How does the system handle dependencies that don't support Cangjie 1.0.4?
- What if renaming creates conflicts with existing code or identifiers?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST refactor all code in src directory to comply with Cangjie programming standards and conventions as defined in cangjie_runtime and cangjie_stdx directories
- **FR-002**: System MUST refactor all code in examples directory to comply with Cangjie programming standards and conventions as defined in cangjie_runtime and cangjie_stdx directories
- **FR-003**: System MUST refactor all code in tests directory to comply with Cangjie programming standards and conventions as defined in cangjie_runtime and cangjie_stdx directories
- **FR-004**: System MUST replace all instances of "umi-orm", "umi.orm", "umi_orm" (in any case combination) with "umi" in all program files
- **FR-005**: System MUST replace all instances of "umi-orm", "umi.orm", "umi_orm" (in any case combination) with "umi" in all documentation files
- **FR-006**: System MUST update project configuration files to ensure compatibility with Cangjie 1.0.4
- **FR-007**: System MUST ensure all tests pass after the refactoring and renaming process
- **FR-008**: System MUST ensure all examples work correctly after the refactoring and renaming process
- **FR-009**: System MUST maintain all existing functionality while refactoring to Cangjie standards
- **FR-010**: System MUST provide clear documentation on the changes made during the refactoring process

### Cangjie Programming Norms and Conventions

The following Cangjie programming standards and conventions must be strictly followed during the refactoring process:

#### 1. Package and Module Structure
- Package declarations must be at the top of each file: `package umi.core` (using the renamed "umi" instead of "umi-orm")
- Use dotted notation for hierarchical package names: `umi.core`, `umi.database`, etc.

#### 2. Class and Interface Definitions
- Use `public`, `private`, `protected` access modifiers explicitly
- Class definitions use `class` keyword with optional inheritance: `public open class Database <: Connection`
- Interface definitions use the `interface` keyword: `public interface Repository<T>`
- Enum definitions use the `enum` keyword: `public enum QueryResult { Success(T) | Error(String) | None }`
- Struct definitions use the `struct` keyword for lightweight data containers

#### 3. Function Definitions
- Use `func` keyword for functions
- Explicit return types: `func executeQuery(sql: String): QueryResult<T>`
- Use `public`, `private`, `protected` access modifiers
- Use `static` for static functions: `public static func fromConfig(config: Config): Database`
- Use `const` for constant functions: `public const init() {}`
- Use `operator` for operator overloading: `public operator const func ==(other: Self): Bool`

#### 4. Property Definitions
- Use `prop` keyword for properties
- Properties can have getters: `prop size: Int64 { get() { this.items.len } }`
- Use `let` for immutable variables: `let db = Database()`
- Use `var` for mutable variables: `var counter: Int64 = 0`

#### 5. Variable and Constant Naming
- Use camelCase for variables and functions: `executeQuery`, `connectionPool`
- Use UPPER_SNAKE_CASE for constants: `const MAX_CONNECTIONS: Int64 = 10`
- Use `val_` prefix for variable parameters when needed

#### 6. Type System and Generics
- Generic types use angle brackets: `Array<T>`, `Option<T>`, `Repository<T, ID>`
- Use proper type annotations: `items: Array<Model>`
- Type constraints with `where` clause: `extend<T> Repository<T> where T <: Model`

#### 7. Control Flow
- Use `match` for pattern matching: `match (result) { case Success(v) => v case Error(e) => throw e }`
- Use `if-else` for conditional logic
- Use for loops: `for (item in items)`, `for (i in 0..size)`
- Use ranges with `..` operator: `0..items.len`, `size - 1..-1 : -1`

#### 8. Null Safety
- Use `Option<T>` type for nullable values instead of null pointers
- Use pattern matching to handle Option types: `match (maybeValue) { case Some(v) => v case None => default }`
- Use short-circuit evaluation: `let value = thisOption ?? return None`

#### 9. Error Handling
- Use exceptions for error cases
- Common exceptions: `IllegalArgumentException`, `IndexOutOfBoundsException`, `QueryException`
- Use `try-catch-finally` blocks when needed for resource management

#### 10. Operators
- Use `==`, `!=` for equality
- Use `<`, `<=`, `>`, `>=` for comparisons
- Use `+`, `-`, `*`, `/` for arithmetic operations
- Use `+` for string concatenation

#### 11. Annotations
- Use `@Frozen` for immutable objects
- Use `@Intrinsic` for compiler intrinsic functions
- Use `@ConstSafe` for compile-time safe functions
- Use `@When[backend == "cjnative"]` for conditional compilation

#### 12. Extension Functions
- Use `extend` keyword to add functionality to existing types
- Example: `extend<T> Array<T> { public func firstOrNone(): Option<T> { ... } }`

#### 13. Enums and Pattern Matching
- Define enums using `enum` keyword with pipe-separated values
- Use `match` expressions for pattern matching with exhaustive cases
- Include wildcards `_` for catch-all cases

#### 14. Memory and Safety
- Use `unsafe` blocks for unsafe operations when interfacing with C libraries
- Use `CPointer<T>` for C interop
- Use `RawArray<T>` for low-level array operations
- Use proper memory management with acquire/release functions

#### 15. File Organization
- Each major class/interface/enum should typically have its own file
- File names should match the main class name
- Use descriptive names for files and directories
- Group related functionality in directories/packages (e.g., `umi/models/`, `umi/database/`)

### Key Entities

- **UMI Library**: The core third-party library being refactored, originally named UMI-ORM
- **Cangjie Runtime**: The Cangjie standard library components located in cangjie_runtime directory
- **Cangjie Standard Extended Library**: The extended library components located in cangjie_stdx directory
- **Code Files**: The source code in src, examples, and tests directories that need refactoring
- **Documentation**: All documentation that references the old naming convention and needs updating

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of code in src, examples, and tests directories complies with Cangjie programming standards as defined in cangjie_runtime and cangjie_stdx directories AND follows all Cangjie programming norms and conventions specified in the requirements section
- **SC-002**: 0 instances of "umi-orm", "umi.orm", or "umi_orm" (in any case combination) remain in program or documentation files after the refactoring
- **SC-003**: The project successfully compiles and runs with Cangjie 1.0.4
- **SC-004**: 100% of existing tests pass after the refactoring and renaming process
- **SC-005**: All examples in the examples directory work correctly after the refactoring and renaming process
- **SC-006**: No functionality is lost during the refactoring process, with all existing features working as expected
- **SC-007**: The refactoring is completed without introducing new bugs or regressions
- **SC-008**: All code follows Cangjie-specific best practices for memory management, error handling, and performance optimization
- **SC-009**: All refactored code properly utilizes Cangjie's type system, generics, and pattern matching features appropriately