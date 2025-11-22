# Data Model: Cangjie Refactor

## Key Entities

### UMI Library
- **Description**: The core third-party library being refactored, originally named UMI-ORM
- **Attributes**: 
  - Name: String (should be "umi" after refactoring)
  - Version: String (should be compatible with Cangjie 1.0.4)
  - Functionality: ORM capabilities for database operations
- **Relationships**: Used by applications that require ORM functionality

### Cangjie Runtime
- **Description**: The Cangjie standard library components located in cangjie_runtime directory
- **Attributes**: 
  - Path: String (cangjie_runtime directory)
  - Components: Set of standard library functions and methods
- **Relationships**: The UMI Library must comply with these standards

### Cangjie Standard Extended Library
- **Description**: The extended library components located in cangjie_stdx directory
- **Attributes**: 
  - Path: String (cangjie_stdx directory)
  - Components: Set of extended library functions and methods
- **Relationships**: The UMI Library must comply with these standards

### Code Files
- **Description**: The source code in src, examples, and tests directories that need refactoring
- **Attributes**: 
  - Path: String (relative to project root)
  - Type: Enum (source, example, test)
  - Compliance Status: Boolean (whether it follows Cangjie standards)
- **Relationships**: Contained within the UMI Library project

### Documentation
- **Description**: All documentation that references the old naming convention and needs updating
- **Attributes**: 
  - Path: String (relative to project root)
  - Type: Enum (README, API docs, guides, etc.)
  - Naming Status: Boolean (whether it uses correct "umi" naming)
- **Relationships**: References the UMI Library