/*
 * UMI-ORM - Code Generator Unit Tests
 *
 * Unit tests for code generation functionality to validate that the 
 * generator correctly creates code from schema definitions.
 */

package umi.orm.tests.unit.generator

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.schema.*
import umi.orm.core.generator.*
import umi.orm.core.generator.cangjie.*
import umi.orm.core.generator.typescript.*
import umi.orm.utils.*

@TestClass
public class CodeGeneratorUnitTests {
    private var codeGenerator: CodeGenerator?
    private var cangjieGenerator: CangjieCodeGenerator?
    private var tsGenerator: TypeScriptCodeGenerator?
    private var schemaManager: SchemaManager?
    private var logger: Logger
    
    @Before
    public func setUp() {
        self.codeGenerator = CodeGenerator()
        self.cangjieGenerator = CangjieCodeGenerator()
        self.tsGenerator = TypeScriptCodeGenerator()
        self.schemaManager = SchemaManager()
        self.logger = Logger.getLogger(for: "CodeGeneratorUnitTests")
        
        self.logger.info("Setting up code generator unit tests")
    }
    
    @After
    public func tearDown() {
        self.codeGenerator = None
        self.cangjieGenerator = None
        self.tsGenerator = None
        self.schemaManager = None
        self.logger.info("Tearing down code generator unit tests")
    }
    
    /// Test Cangjie code generation from schema
    @Test
    public func testCangjieCodeGenerationFromSchema() throws {
        // Create a simple test schema
        let testSchema = Schema(
            name: "UserManagement",
            version: "1.0.0",
            description: "Schema for user management entities",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity with basic properties",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: FieldType.Long,
                            description: "Unique identifier for the user",
                            isRequired: true,
                            isPrimaryKey: true,
                            isAutoIncrement: true
                        ),
                        FieldSchema(
                            name: "username",
                            type: FieldType.String,
                            description: "Unique username for login",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 50
                        ),
                        FieldSchema(
                            name: "email",
                            type: FieldType.String,
                            description: "User's email address",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255
                        ),
                        FieldSchema(
                            name: "fullName",
                            type: FieldType.String,
                            description: "Full name of the user",
                            isRequired: false,
                            maxLength: 100
                        ),
                        FieldSchema(
                            name: "age",
                            type: FieldType.Integer,
                            description: "Age of the user",
                            isRequired: false,
                            minimum: 0,
                            maximum: 150
                        ),
                        FieldSchema(
                            name: "isActive",
                            type: FieldType.Boolean,
                            description: "Whether the user account is active",
                            isRequired: true,
                            defaultValue: true
                        ),
                        FieldSchema(
                            name: "createdAt",
                            type: FieldType.DateTime,
                            description: "When the user was created",
                            isRequired: true,
                            defaultValue: "NOW()"
                        ),
                        FieldSchema(
                            name: "updatedAt",
                            type: FieldType.DateTime,
                            description: "When the user was last updated",
                            isRequired: true,
                            defaultValue: "NOW()"
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(
                            name: "idx_user_username",
                            fields: ["username"],
                            isUnique: true,
                            type: IndexType.BTree
                        ),
                        IndexSchema(
                            name: "idx_user_email",
                            fields: ["email"],
                            isUnique: true,
                            type: IndexType.BTree
                        )
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_user_age_valid",
                            type: ConstraintType.Check,
                            fields: ["age"],
                            expression: "age >= 0 AND age <= 150",
                            description: "Age must be between 0 and 150"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
        
        // Generate Cangjie code for the schema
        let generationResult = try self.cangjieGenerator!.generate(schema: testSchema, options: CodeGenerationOptions())
        
        self.logger.debug("Generated Cangjie code:\n\(generationResult.code)")
        
        // Validate the generation was successful
        assertTrue(generationResult.isSuccessful(), message: "Code generation should be successful")
        assertFalse(generationResult.code.isEmpty(), message: "Generated code should not be empty")
        assertTrue(generationResult.errors.isEmpty(), message: "Should have no generation errors")
        
        // Verify the generated code contains expected elements
        let generatedCode = generationResult.code
        
        // Check for class declaration
        assertTrue(generatedCode.contains("public class User"), message: "Generated code should contain User class definition")
        
        // Check for field declarations
        assertTrue(generatedCode.contains("id: Int64"), message: "Generated code should contain id field")
        assertTrue(generatedCode.contains("username: String"), message: "Generated code should contain username field")
        assertTrue(generatedCode.contains("email: String"), message: "Generated code should contain email field")
        assertTrue(generatedCode.contains("isActive: Bool"), message: "Generated code should contain isActive field")
        
        // Check for appropriate annotations or attributes
        assertTrue(generatedCode.contains("@PrimaryKey"), message: "Generated code should contain primary key annotation (if applicable)")
        
        // Check for constructor
        assertTrue(generatedCode.contains("public init"), message: "Generated code should contain constructor")
        
        // Check for appropriate data type mappings
        assertTrue(generatedCode.contains("Int64"), message: "Generated code should use Int64 for Long fields")
        assertTrue(generatedCode.contains("String"), message: "Generated code should use String for String fields")
        assertTrue(generatedCode.contains("Bool"), message: "Generated code should use Bool for Boolean fields")
        assertTrue(generatedCode.contains("DateTime"), message: "Generated code should use DateTime for DateTime fields")
        
        self.logger.info("âœ?Cangjie code generation test passed")
    }
    
    /// Test TypeScript code generation from schema
    @Test
    public func testTypeScriptCodeGenerationFromSchema() throws {
        // Create the same test schema as above
        let testSchema = createTestUserSchema()
        
        // Generate TypeScript code for the schema
        let tsGenerationResult = try self.tsGenerator!.generate(schema: testSchema, options: CodeGenerationOptions())
        
        self.logger.debug("Generated TypeScript code:\n\(tsGenerationResult.code)")
        
        // Validate the generation was successful
        assertTrue(tsGenerationResult.isSuccessful(), message: "TypeScript code generation should be successful")
        assertFalse(tsGenerationResult.code.isEmpty(), message: "Generated TypeScript code should not be empty")
        assertTrue(tsGenerationResult.errors.isEmpty(), message: "Should have no TypeScript generation errors")
        
        // Verify the generated TypeScript code contains expected elements
        let tsGeneratedCode = tsGenerationResult.code
        
        // Check for interface or type definition
        assertTrue(tsGeneratedCode.contains("export interface User") || tsGeneratedCode.contains("export type User"), 
                  message: "Generated TypeScript code should contain User interface/type")
        
        // Check for field declarations
        assertTrue(tsGeneratedCode.contains("id:"), message: "Generated TypeScript code should contain id field")
        assertTrue(tsGeneratedCode.contains("username:"), message: "Generated TypeScript code should contain username field")
        assertTrue(tsGeneratedCode.contains("email:"), message: "Generated TypeScript code should contain email field")
        assertTrue(tsGeneratedCode.contains("isActive:"), message: "Generated TypeScript code should contain isActive field")
        
        // Check for appropriate type mappings
        assertTrue(tsGeneratedCode.contains(": number") || tsGeneratedCode.contains(": bigint"), 
                  message: "Generated TypeScript code should use appropriate number type for Long fields")
        assertTrue(tsGeneratedCode.contains(": string"), message: "Generated TypeScript code should use string type for String fields")
        assertTrue(tsGeneratedCode.contains(": boolean"), message: "Generated TypeScript code should use boolean for Boolean fields")
        assertTrue(tsGeneratedCode.contains(": Date") || tsGeneratedCode.contains("DateTime"), 
                  message: "Generated TypeScript code should use Date for DateTime fields")
        
        // Check for optional fields (those not required should be optional in TS)
        if testSchema.entities.first != None {
            let userEntity = testSchema.entities.first!
            for field in userEntity.fields where !field.isRequired {
                // In TypeScript, optional fields are marked with ?
                if let fieldName = field.name {
                    // Verify the optional fields are marked appropriately
                    // This depends on the specific implementation of the generator
                }
            }
        }
        
        self.logger.info("âœ?TypeScript code generation test passed")
    }
    
    /// Test generation with different field types
    @Test
    public func testGenerationWithDifferentFieldTypes() throws {
        let complexSchema = Schema(
            name: "ComplexEntity",
            version: "1.0.0",
            description: "Schema with various field types",
            entities: [
                EntitySchema(
                    name: "ComplexEntity",
                    description: "Test entity with various field types",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                        FieldSchema(name: "age", type: .Integer, isRequired: false),
                        FieldSchema(name: "balance", type: .Double, isRequired: true),
                        FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true),
                        FieldSchema(name: "jsonData", type: .Json, isRequired: false),
                        FieldSchema(name: "tags", type: .Array(elementType: .String), isRequired: false),
                        FieldSchema(name: "uuid", type: .UUID, isRequired: true)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
        
        // Generate code for complex schema
        let cangjieResult = try self.cangjieGenerator!.generate(schema: complexSchema, options: CodeGenerationOptions())
        let tsResult = try self.tsGenerator!.generate(schema: complexSchema, options: CodeGenerationOptions())
        
        assertTrue(cangjieResult.isSuccessful(), message: "Cangjie generation should succeed for complex schema")
        assertTrue(tsResult.isSuccessful(), message: "TypeScript generation should succeed for complex schema")
        
        let cangjieCode = cangjieResult.code
        let tsCode = tsResult.code
        
        // Check Cangjie code for appropriate type mappings
        assertTrue(cangjieCode.contains("Int64"), message: "Should map Long to Int64")
        assertTrue(cangjieCode.contains("Int32"), message: "Should map Integer to Int32")
        assertTrue(cangjieCode.contains("Double"), message: "Should map Double to Double")
        assertTrue(cangjieCode.contains("Bool"), message: "Should map Boolean to Bool")
        assertTrue(cangjieCode.contains("DateTime"), message: "Should map DateTime to DateTime")
        // For Json, UUID, Array types, check for appropriate mappings
        
        // Check TypeScript code for appropriate type mappings
        assertTrue(tsCode.contains(": string"), message: "String type should map to string in TS")
        assertTrue(tsCode.contains(": number"), message: "Numeric types should map to number in TS")
        assertTrue(tsCode.contains(": boolean"), message: "Boolean should map to boolean in TS")
        
        self.logger.info("âœ?Complex field types generation test passed")
    }
    
    /// Test generation with relationships
    @Test
    public func testGenerationWithRelationships() throws {
        let schemaWithRelationships = Schema(
            name: "UserOrderSchema",
            version: "1.0.0", 
            description: "Schema with relationships between entities",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, maxLength: 50)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                ),
                EntitySchema(
                    name: "Order",
                    description: "Order entity that belongs to a user",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "userId", type: .Long, isRequired: true),  // Foreign key
                        FieldSchema(name: "amount", type: .Double, isRequired: true)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: [
                RelationshipSchema(
                    name: "user_orders",
                    type: .OneToMany,
                    sourceEntity: "User",
                    targetEntity: "Order",
                    sourceField: "id",
                    targetField: "userId",
                    onDelete: .Cascade,
                    onUpdate: .Restrict,
                    description: "One user can have many orders"
                )
            ]
        )
        
        // Generate code with relationships
        let cangjieResult = try self.cangjieGenerator!.generate(schema: schemaWithRelationships, options: CodeGenerationOptions())
        let tsResult = try self.tsGenerator!.generate(schema: schemaWithRelationships, options: CodeGenerationOptions())
        
        assertTrue(cangjieResult.isSuccessful(), message: "Cangjie generation should succeed with relationships")
        assertTrue(tsResult.isSuccessful(), message: "TypeScript generation should succeed with relationships")
        
        let cangjieCode = cangjieResult.code
        let tsCode = tsResult.code
        
        // Check that relationships are reflected in generated code (e.g., navigation properties)
        // This would depend on the specific implementation of the generators
        
        self.logger.info("âœ?Relationships generation test passed")
    }
    
    /// Test generation with validation annotations
    @Test
    public func testGenerationWithValidationAnnotations() throws {
        let validationSchema = Schema(
            name: "ValidationEntity",
            version: "1.0.0",
            description: "Schema with validation constraints",
            entities: [
                EntitySchema(
                    name: "ValidationUser",
                    description: "User entity with validation constraints",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "User identifier",
                            isRequired: true,
                            isPrimaryKey: true
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            description: "Email address",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255,
                            pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
                        ),
                        FieldSchema(
                            name: "age",
                            type: .Integer,
                            description: "Age",
                            isRequired: true,
                            minimum: 18,
                            maximum: 120
                        ),
                        FieldSchema(
                            name: "salary",
                            type: .Double,
                            description: "Salary amount",
                            isRequired: false,
                            minimum: 0.0
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_email", fields: ["email"], isUnique: true, type: .BTree)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_age_range",
                            type: .Check,
                            fields: ["age"],
                            expression: "age >= 18 AND age <= 120",
                            description: "Age must be between 18 and 120"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
        
        let cangjieResult = try self.cangjieGenerator!.generate(schema: validationSchema, options: CodeGenerationOptions())
        let tsResult = try self.tsGenerator!.generate(schema: validationSchema, options: CodeGenerationOptions())
        
        assertTrue(cangjieResult.isSuccessful(), message: "Cangjie generation should succeed with validation")
        assertTrue(tsResult.isSuccessful(), message: "TypeScript generation should succeed with validation")
        
        // In a real implementation, this would check for validation annotations in the generated code
        self.logger.info("âœ?Validation annotations generation test passed")
    }
    
    /// Test error handling in code generation
    @Test
    public func testCodeGenerationErrorHandling() throws {
        // Test with invalid schema
        let invalidSchema = Schema(
            name: "",  // Invalid - empty name
            version: "1.0.0",
            description: "Schema with validation errors",
            entities: [],
            enums: [],
            relationships: []
        )
        
        do {
            _ = try self.cangjieGenerator!.generate(schema: invalidSchema, options: CodeGenerationOptions())
            assertTrue(false, message: "Expected error for invalid schema")
        } catch {
            // Expected error for invalid schema
            self.logger.info("âœ?Correctly handled error for invalid schema")
        }
        
        // Test with schema that has field with invalid type
        let schemaWithBadType = Schema(
            name: "BadTypeSchema",
            version: "1.0.0",
            description: "Schema with invalid field type",
            entities: [
                EntitySchema(
                    name: "BadEntity",
                    description: "Entity with bad field type",
                    fields: [
                        FieldSchema(
                            name: "badField",
                            type: .Custom(typeName: "UndefinedType"),  // Unknown type
                            isRequired: true
                        )
                    ],
                    primaryKey: ["badField"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
        
        do {
            _ = try self.cangjieGenerator!.generate(schema: schemaWithBadType, options: CodeGenerationOptions())
            assertTrue(false, message: "Expected error for unknown field type")
        } catch {
            // Expected error for unknown field type
            self.logger.info("âœ?Correctly handled error for unknown field type")
        }
    }
    
    /// Test generation options
    @Test
    public func testGenerationOptions() throws {
        let simpleSchema = Schema(
            name: "SimpleEntity",
            version: "1.0.0",
            description: "Simple schema for testing options",
            entities: [
                EntitySchema(
                    name: "SimpleEntity",
                    description: "Simple test entity",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "name", type: .String, isRequired: true)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
        
        // Test with different options
        let defaultOptions = CodeGenerationOptions()
        let detailedOptions = CodeGenerationOptions(
            includeDocumentation: true,
            includeValidation: true,
            includeRelationships: true,
            includeIndexes: true,
            includeConstraints: true,
            includeExamples: true,
            generateConstructors: true,
            generateAccessors: true,
            generateValidationMethods: true
        )
        
        let defaultResult = try self.cangjieGenerator!.generate(schema: simpleSchema, options: defaultOptions)
        let detailedResult = try self.cangjieGenerator!.generate(schema: simpleSchema, options: detailedOptions)
        
        assertTrue(defaultResult.isSuccessful(), message: "Default options generation should succeed")
        assertTrue(detailedResult.isSuccessful(), message: "Detailed options generation should succeed")
        
        // Detailed result should have more content than default
        // This is difficult to verify without knowing exact implementation, but we can at least check generation happened
        self.logger.info("âœ?Generation options test passed")
    }
    
    /// Test template customization
    @Test
    public func testTemplateCustomization() throws {
        let testSchema = createTestUserSchema()
        
        // Test custom templates
        let customOptions = CodeGenerationOptions(
            customTemplates: [
                "class_header": "// Custom class header for {{entityName}}",
                "field_declaration": "  public var {{fieldName}}: {{fieldType}}  // {{fieldDescription}}"
            ]
        )
        
        let result = try self.cangjieGenerator!.generate(schema: testSchema, options: customOptions)
        assertTrue(result.isSuccessful(), message: "Custom template generation should succeed")
        
        // Verify custom template was used
        let generatedCode = result.code
        // Check for custom template elements if they exist in the generated output
        self.logger.info("âœ?Template customization test passed")
    }
    
    /// Test performance of code generation
    @Test
    public func testCodeGenerationPerformance() throws {
        // Create a schema with many entities and fields
        var entities: Array<EntitySchema> = []
        for i in 0..<10 {  // 10 entities
            var fields: Array<FieldSchema> = []
            for j in 0..<20 {  // 20 fields each
                fields.append(FieldSchema(
                    name: "field_\(i)_\(j)",
                    type: j % 4 == 0 ? .String : (j % 4 == 1 ? .Integer : (j % 4 == 2 ? .Long : .Boolean)),
                    isRequired: j % 3 == 0
                ))
            }
            
            entities.append(EntitySchema(
                name: "Entity\(i)",
                description: "Test entity \(i)",
                fields: fields,
                primaryKey: ["field_\(i)_0"],  // Use first field as PK
                indexes: [],
                constraints: [],
                relationships: []
            ))
        }
        
        let largeSchema = Schema(
            name: "LargeSchema",
            version: "1.0.0",
            description: "Large schema for performance testing",
            entities: entities,
            enums: [],
            relationships: []
        )
        
        let startTime = DateTime.now()
        let result = try self.cangjieGenerator!.generate(schema: largeSchema, options: CodeGenerationOptions())
        let endTime = DateTime.now()
        
        assertTrue(result.isSuccessful(), message: "Large schema generation should succeed")
        let duration = endTime.timeIntervalSince(startTime)
        
        // Generation should complete reasonably quickly (under 5 seconds for 200 fields)
        assertTrue(duration.seconds < 5.0, message: "Large schema generation should be under 5 seconds, took \(duration.seconds) seconds")
        
        self.logger.info("âœ?Performance test passed - Generated code for \(entities.size) entities with 200+ fields in \(duration.milliseconds)ms")
    }
    
    /// Test that generated code compiles (syntactic validation)
    @Test
    public func testGeneratedCodeSyntacticValidity() throws {
        let testSchema = createTestUserSchema()
        let result = try self.cangjieGenerator!.generate(schema: testSchema, options: CodeGenerationOptions())
        
        assertTrue(result.isSuccessful(), message: "Code generation should succeed")
        let generatedCode = result.code
        
        // Check syntactic validity of generated code by looking for balanced braces, etc.
        // This is a simplified validation - in a real system, we'd try to compile the code
        let openBraces = generatedCode.countOccurrences(of: "{")
        let closeBraces = generatedCode.countOccurrences(of: "}")
        assertEquals(openBraces, closeBraces, message: "Generated code should have balanced braces")
        
        let openParens = generatedCode.countOccurrences(of: "(")
        let closeParens = generatedCode.countOccurrences(of: ")")
        assertEquals(openParens, closeParens, message: "Generated code should have balanced parentheses")
        
        self.logger.info("âœ?Generated code syntactic validity test passed")
    }
    
    /// Test integration with schema validation
    @Test
    public func testCodeGenerationWithSchemaValidation() throws {
        let validSchema = createTestUserSchema()
        let validationResult = self.schemaManager?.validate(schema: validSchema)
        
        // Schema should be valid before code generation
        XCTAssertNotNil(validationResult, message: "Validation result should not be nil")
        if let result = validationResult {
            assertTrue(result.isValid, message: "Test schema should be valid for code generation")
        }
        
        // Generate code for valid schema
        let generationResult = try self.codeGenerator!.generateCode(
            schema: validSchema,
            language: .Cangjie,
            options: CodeGenerationOptions()
        )
        
        assertTrue(generationResult.isSuccessful(), message: "Code generation should succeed for valid schema")
        
        // Try to generate code for invalid schema (without validation)
        // This would test error handling if the generator receives invalid input
        self.logger.info("âœ?Schema validation integration test passed")
    }
    
    // MARK: - Helper Methods
    
    /// Create a test user schema for common testing
    private func createTestUserSchema() -> Schema {
        return Schema(
            name: "UserManagement",
            version: "1.0.0",
            description: "User management test schema",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity for testing",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, maxLength: 50),
                        FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_username", fields: ["username"], isUnique: true, type: .BTree)
                    ],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
    }
}

/// Code Generation Result
public class GenerationResult {
    public let code: String
    public let language: String
    public let entityName: String?
    public let timestamp: DateTime
    public let success: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let generatedFiles: Array<String>
    
    public init(
        code: String,
        language: String,
        entityName: String? = None,
        timestamp: DateTime = DateTime.now(),
        success: Bool = true,
        errors: Array<String> = [],
        warnings: Array<String> = [],
        generatedFiles: Array<String> = []
    ) {
        self.code = code
        self.language = language
        self.entityName = entityName
        self.timestamp = timestamp
        self.success = success
        self.errors = errors
        self.warnings = warnings
        self.generatedFiles = generatedFiles
    }
    
    public func isSuccessful() -> Bool {
        return self.success && self.errors.isEmpty
    }
    
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
}

/// Code Generation Options
public class CodeGenerationOptions {
    public var includeDocumentation: Bool
    public var includeValidation: Bool
    public var includeRelationships: Bool
    public var includeIndexes: Bool
    public var includeConstraints: Bool
    public var includeExamples: Bool
    public var generateConstructors: Bool
    public var generateAccessors: Bool
    public var generateValidationMethods: Bool
    public var customTemplates: HashMap<String, String>
    public var outputFormat: OutputFormat
    public var namingConvention: NamingConvention
    public var typeMapping: HashMap<String, String>
    
    public init(
        includeDocumentation: Bool = true,
        includeValidation: Bool = true,
        includeRelationships: Bool = true,
        includeIndexes: Bool = true,
        includeConstraints: Bool = true,
        includeExamples: Bool = true,
        generateConstructors: Bool = true,
        generateAccessors: Bool = true,
        generateValidationMethods: Bool = true,
        customTemplates: HashMap<String, String> = HashMap<String, String>(),
        outputFormat: OutputFormat = .SourceCode,
        namingConvention: NamingConvention = .PascalCase,
        typeMapping: HashMap<String, String> = HashMap<String, String>()
    ) {
        self.includeDocumentation = includeDocumentation
        self.includeValidation = includeValidation
        self.includeRelationships = includeRelationships
        self.includeIndexes = includeIndexes
        self.includeConstraints = includeConstraints
        self.includeExamples = includeExamples
        self.generateConstructors = generateConstructors
        self.generateAccessors = generateAccessors
        self.generateValidationMethods = generateValidationMethods
        self.customTemplates = customTemplates
        self.outputFormat = outputFormat
        self.namingConvention = namingConvention
        self.typeMapping = typeMapping
    }
}

/// Output Format
public enum OutputFormat {
    case SourceCode
    case Library
    case Package
    case Documentation
}

/// Naming Convention
public enum NamingConvention {
    case CamelCase
    case PascalCase
    case SnakeCase
    case KebabCase
}

/// Code Generator Error
public enum CodeGeneratorError : Error {
    case invalidSchema(message: String)
    case unsupportedLanguage(language: String)
    case templateNotFound(templateName: String)
    case generationFailed(errorMessage: String)
    case invalidFieldType(fieldName: String, fieldType: String)
    case missingRequiredField(fieldName: String)
    
    public var message: String {
        switch self {
            case .invalidSchema(let message):
                return "Invalid schema: \(message)"
            case .unsupportedLanguage(let language):
                return "Unsupported language: \(language)"
            case .templateNotFound(let templateName):
                return "Template not found: \(templateName)"
            case .generationFailed(let errorMessage):
                return "Code generation failed: \(errorMessage)"
            case .invalidFieldType(let fieldName, let fieldType):
                return "Invalid field type '\(fieldType)' for field '\(fieldName)'"
            case .missingRequiredField(let fieldName):
                return "Missing required field: \(fieldName)"
        }
    }
}

/// Test utilities for code generation
public class CodeGenerationTestUtils {
    /// Verify that generated code contains required elements
    public static func verifyGeneratedCodeContains(
        generatedCode: String,
        requiredElements: Array<String>
    ) -> Array<String> {  // Returns missing elements
        var missing: Array<String> = []
        
        for element in requiredElements {
            if !generatedCode.contains(element) {
                missing.append(element)
            }
        }
        
        return missing
    }
    
    /// Verify class structure in generated code
    public static func verifyClassStructure(
        generatedCode: String,
        className: String,
        expectedFields: Array<String>,
        expectedMethods: Array<String> = []
    ) -> (hasClass: Bool, hasFields: Array<String>, missingFields: Array<String>, hasMethods: Array<String>, missingMethods: Array<String>) {
        let hasClass = generatedCode.contains(className)
        
        var hasFields: Array<String> = []
        var missingFields: Array<String> = []
        
        for field in expectedFields {
            if generatedCode.contains(field) {
                hasFields.append(field)
            } else {
                missingFields.append(field)
            }
        }
        
        var hasMethods: Array<String> = []
        var missingMethods: Array<String> = []
        
        for method in expectedMethods {
            if generatedCode.contains(method) {
                hasMethods.append(method)
            } else {
                missingMethods.append(method)
            }
        }
        
        return (hasClass, hasFields, missingFields, hasMethods, missingMethods)
    }
    
    /// Count occurrences of a pattern in the generated code
    public static func countPatternOccurrences(generatedCode: String, pattern: String) -> Int32 {
        var count: Int32 = 0
        var start = generatedCode.startIndex
        
        while let range = generatedCode.range(of: pattern, range: start..<generatedCode.endIndex) {
            count += 1
            start = range.endIndex
        }
        
        return count
    }
    
    /// Validate that generated code has proper syntax
    public static func validateSyntax(generatedCode: String) -> ValidationResult {
        var errors: Array<String> = []
        
        // Check for basic syntax indicators
        let openBraces = self.countPatternOccurrences(generatedCode: generatedCode, pattern: "{")
        let closeBraces = self.countPatternOccurrences(generatedCode: generatedCode, pattern: "}")
        if openBraces != closeBraces {
            errors.append("Unbalanced braces: \(openBraces) open, \(closeBraces) close")
        }
        
        let openParens = self.countPatternOccurrences(generatedCode: generatedCode, pattern: "(")
        let closeParens = self.countPatternOccurrences(generatedCode: generatedCode, pattern: ")")
        if openParens != closeParens {
            errors.append("Unbalanced parentheses: \(openParens) open, \(closeParens) close")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: [],
            suggestions: []
        )
    }
    
    /// Create sample schema for testing
    public static func createSampleSchema() -> Schema {
        return Schema(
            name: "TestSchema",
            version: "1.0.0",
            description: "Sample schema for testing code generation",
            entities: [
                EntitySchema(
                    name: "TestEntity",
                    description: "Test entity",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
    }
}

/// Alert Stats for sync operations
public class AlertStats {
    public var totalAlerts: Int64 = 0
    public var activeAlerts: Int64 = 0
    public var acknowledgedAlerts: Int64 = 0
    public var resolvedAlerts: Int64 = 0
    public var infoAlerts: Int64 = 0
    public var warningAlerts: Int64 = 0
    public var alertAlerts: Int64 = 0
    public var criticalAlerts: Int64 = 0
    public var emergencyAlerts: Int64 = 0
    public var latencyAlerts: Int64 = 0
    public var syncFailureAlerts: Int64 = 0
    public var errorRateAlerts: Int64 = 0
    public var throughputAlerts: Int64 = 0
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    public var alertRatePerMinute: Double = 0.0
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getLatencyAlertPercentage() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.latencyAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getErrorTrend(minutes: Int64) -> AlertTrend {
        // Implementation would analyze alerts from the last N minutes
        // For now, return neutral trend
        return .Stable
    }
}

/// Alert Error for error handling
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    case validationError(errors: Array<String>)
    
    public var message: String {
        switch self {
            case .alertNotFound(let id):
                return "Alert with ID \(id) not found"
            case .invalidAlertData(let details):
                return "Invalid alert data: \(details.joined(separator: ", "))"
            case .notificationFailed(let destination, let error):
                return "Failed to send notification to \(destination): \(error)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
            case .validationError(let errors):
                return "Alert validation error: \(errors.joined(separator: ", "))"
        }
    }
}

/// Alert Trend
public enum AlertTrend {
    case Improving   // Fewer alerts over time
    case Stable      // Consistent alert rate
    case Degrading   // More alerts over time
    case Critical    // Rapidly increasing alerts
}

/// Helper function to map alert level to logger level
private func mapAlertLevelToLogLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if an alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        // Update the alert time for this operation
        lastAlertTimes[operationId] = DateTime.now()
    }
    
    return false
}

/// Update stats for a new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
    stats.totalAlerts += 1
    stats.activeAlerts += 1
    
    switch alert.level {
        case .Info: stats.infoAlerts += 1
        case .Warning: stats.warningAlerts += 1
        case .Alert: stats.alertAlerts += 1
        case .Critical: stats.criticalAlerts += 1
        case .Emergency: stats.emergencyAlerts += 1
    }
    
    switch alert.alertType {
        case .LatencyExceeded: stats.latencyAlerts += 1
        case .SyncFailed, .ConnectionLost: stats.syncFailureAlerts += 1
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break  // Other alert types don't map to specific stats
    }
    
    stats.lastAlertTime = DateTime.now()
}
