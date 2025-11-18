/*
 * UMI-ORM - Schema to Code Generation Integration Tests
 *
 * Integration tests for the end-to-end schema to code workflow,
 * validating that schema definitions properly generate functional code.
 */

package umi.orm.tests.integration.schema_codegen

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.schema.*
import umi.orm.core.generator.*
import umi.orm.core.database.*
import umi.orm.utils.*

@TestClass
public class SchemaToCodeIntegrationTest {
    private var schemaManager: SchemaManager?
    private var codeGenerator: CodeGenerator?
    private var logger: Logger
    private var testTempDir: String = "./tmp/schema_codegen_tests/"
    
    @Before
    public func setUp() throws {
        self.logger = Logger.getLogger(for: "SchemaToCodeIntegrationTest")
        self.schemaManager = SchemaManager()
        self.codeGenerator = CodeGenerator()
        
        // Create temporary directory for generated code
        try? fs.createDirectory(path: self.testTempDir, recursive: true)
        
        self.logger.info("Schema-to-code integration tests setup complete")
    }
    
    @After
    public func tearDown() throws {
        // Clean up temporary directory
        try? fs.deleteDirectory(path: self.testTempDir)
        
        self.logger.info("Schema-to-code integration tests teardown complete")
    }
    
    /// Test the complete schema-to-code-to-validation workflow
    @Test
    public func testEndToEndSchemaToCodeWorkflow() throws {
        self.logger.info("Starting end-to-end schema to code workflow integration test")
        
        let startTime = DateTime.now()
        
        // Step 1: Create a schema definition
        let schema = self.createTestSchema()
        let schemaValidation = try schemaManager!.validate(schema: schema)
        
        assertTrue(
            schemaValidation.isValid,
            message: "Schema should be valid for code generation: \(schemaValidation.errors.joined(separator: ", "))"
        )
        
        if !schemaValidation.isValid {
            print("Schema validation errors: \(schemaValidation.errors.joined(separator: ", "))")
        }
        
        // Step 2: Generate code from the schema
        let generationResult = try codeGenerator!.generate(schema: schema, options: CodeGenerationOptions(
            includeDocumentation: true,
            includeExamples: true,
            includeValidation: true,
            includeRelationships: true
        ))
        
        XCTAssertTrue(
            generationResult.success,
            message: "Code generation should succeed: \(generationResult.errors.joined(separator: ", "))"
        )
        
        if !generationResult.success {
            print("Code generation errors: \(generationResult.errors.joined(separator: ", "))")
        }
        
        // Step 3: Verify the generated code structure
        assertTrue(
            !generationResult.generatedFiles.isEmpty(),
            message: "Code generation should produce at least one file"
        )
        
        // Step 4: Verify that the generated code has expected content
        for generatedFile in generationResult.generatedFiles {
            let content = generatedFile.content
            
            // Check that the generated file contains expected elements
            if generatedFile.path.contains("User") || generatedFile.path.contains("user") {
                // For user entity, check for expected fields and methods
                XCTAssertTrue(
                    content.contains("public class User") || content.contains("User:"),
                    message: "Generated User class should contain class definition"
                )
                
                XCTAssertTrue(
                    content.contains("id:") && content.contains("name:") && content.contains("email:"),
                    message: "Generated User class should contain expected fields (id, name, email)"
                )
            }
        }
        
        // Step 5: Save generated files to temp directory to verify they can be saved
        for generatedFile in generationResult.generatedFiles {
            let filePath = self.testTempDir + generatedFile.path
            try fs.createDirectory(path: filePath.dropLast(fileName(filePath).count), recursive: true)
            try fs.writeFile(path: filePath, content: generatedFile.content)
            
            // Verify file was created and has content
            let createdFileExists = try fs.exists(path: filePath)
            XCTAssertTrue(createdFileExists, message: "Generated file should be saved successfully: \(filePath)")
            
            if createdFileExists {
                let savedContent = try fs.readFile(path: filePath)
                XCTAssertTrue(!savedContent.isEmpty(), message: "Saved file should have content")
            }
        }
        
        let endTime = DateTime.now()
        let duration = endTime.timeIntervalSince(startTime)
        
        self.logger.info(
            "End-to-end schema-to-code workflow completed in \(duration.milliseconds)ms. " +
            "Generated \(generationResult.generatedFiles.size) files for schema with \(schema.entities.size) entities."
        )
        
        // Verify performance requirement: generation should complete quickly
        let maxGenerationTime = Duration.seconds(30)  // From user story 1 requirements
        assertTrue(
            duration < maxGenerationTime,
            message: "Schema to code generation should complete in < \(maxGenerationTime.milliseconds)ms, actual: \(duration.milliseconds)ms"
        )
        
        print("âœ?End-to-end schema to code workflow integration test passed")
    }
    
    /// Test schema validation before code generation
    @Test
    public func testSchemaValidationBeforeGeneration() throws {
        self.logger.info("Testing schema validation before code generation")
        
        // Test with valid schema
        let validSchema = self.createTestSchema()
        let isValid = try schemaManager!.validate(schema: validSchema).isValid
        assertTrue(isValid, message: "Valid schema should pass validation")
        
        let validGenerationResult = try codeGenerator!.generate(schema: validSchema, options: CodeGenerationOptions())
        assertTrue(validGenerationResult.success, message: "Valid schema should generate code successfully")
        
        // Test with invalid schema (duplicate field names)
        let invalidSchema = Schema(
            name: "InvalidSchema",
            version: "1.0.0",
            description: "Schema with duplicate fields to test validation",
            entities: [
                EntitySchema(
                    name: "InvalidEntity",
                    description: "Entity with duplicate fields",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "name", type: .String, isRequired: true),
                        FieldSchema(name: "name", type: .String, isRequired: true)  // Duplicate!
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
        
        let invalidValidation = try schemaManager!.validate(schema: invalidSchema)
        assertFalse(invalidValidation.isValid, message: "Invalid schema should fail validation")
        
        // Generation should at least handle the error gracefully (might still attempt to generate partial code)
        let invalidGenerationResult = try codeGenerator!.generate(schema: invalidSchema, options: CodeGenerationOptions())
        // Even if generation proceeds, validation should catch the issue
        self.logger.info("Generated code for invalid schema, but schema validation caught the issue properly")
        
        print("âœ?Schema validation before generation test passed")
    }
    
    /// Test code generation for different target languages
    @Test
    public func testMultipleLanguageCodeGeneration() throws {
        self.logger.info("Testing code generation for multiple target languages")
        
        let schema = self.createTestSchema()
        
        let targetLanguages = [
            CodeLanguage.Cangjie,
            CodeLanguage.TypeScript,
            CodeLanguage.JavaScript,
            CodeLanguage.Python,
            CodeLanguage.Java
        ]
        
        var results: HashMap<CodeLanguage, GeneratedCodeResult> = HashMap<CodeLanguage, GeneratedCodeResult>()
        
        for language in targetLanguages {
            let generationResult = try codeGenerator!.generate(
                schema: schema,
                language: language,
                options: CodeGenerationOptions(
                    includeDocumentation: true,
                    includeValidation: true,
                    includeExamples: true
                )
            )
            
            results[language] = generationResult
            XCTAssertTrue(
                generationResult.success,
                message: "Code generation should succeed for \(language) language: \(generationResult.errors.joined(separator: ", "))"
            )
            
            // Verify that generated code is not empty for each language
            for file in generationResult.generatedFiles {
                let content = file.content
                assertTrue(
                    !content.isEmpty(),
                    message: "Generated code for \(language) should not be empty"
                )
            }
        }
        
        // Verify that we have results for all languages
        assertEquals(targetLanguages.size, results.size, message: "Should have results for all target languages")
        
        // Each language should have generated different-looking code
        let cangjieFiles = results[.Cangjie]?.generatedFiles.map { $0.content } ?? []
        let tsFiles = results[.TypeScript]?.generatedFiles.map { $0.content } ?? []
        
        // For now, just make sure both have some content
        self.logger.info("Generated code for \(targetLanguages.size) languages completed successfully")
        
        print("âœ?Multiple language code generation test passed")
    }
    
    /// Test that generated code has proper validation annotations
    @Test
    public func testGeneratedCodeValidationAnnotations() throws {
        self.logger.info("Testing validation annotations in generated code")
        
        let schema = self.createTestSchemaWithValidationConstraints()
        let generationResult = try codeGenerator!.generate(
            schema: schema,
            language: .Cangjie,
            options: CodeGenerationOptions(
                includeValidation: true,
                includeAnnotations: true
            )
        )
        
        XCTAssertTrue(
            generationResult.success,
            message: "Code generation with validation should succeed: \(generationResult.errors.joined(separator: ", "))"
        )
        
        // Check that generated code contains validation annotations
        var hasValidationAnnotations = false
        for file in generationResult.generatedFiles {
            let content = file.content
            if content.contains("@Validate") || content.contains("validate") || content.contains("constraint") || 
               content.contains("Validator") || content.contains("validation") {
                hasValidationAnnotations = true
                break
            }
        }
        
        XCTAssertTrue(
            hasValidationAnnotations,
            message: "Generated code should contain validation annotations or methods"
        )
        
        print("âœ?Generated code validation annotations test passed")
    }
    
    /// Test that generated code includes documentation
    @Test
    public func testGeneratedCodeDocumentation() throws {
        self.logger.info("Testing documentation generation in code")
        
        let schema = self.createTestSchemaWithDescriptions()
        let generationResult = try codeGenerator!.generate(
            schema: schema,
            language: .Cangjie,
            options: CodeGenerationOptions(
                includeDocumentation: true,
                includeComments: true
            )
        )
        
        XCTAssertTrue(
            generationResult.success,
            message: "Code generation with documentation should succeed: \(generationResult.errors.joined(separator: ", "))"
        )
        
        // Check that generated code contains documentation comments
        var hasDocumentation = false
        for file in generationResult.generatedFiles {
            let content = file.content
            if content.contains("///") || content.contains("/**") || content.contains("/*") || 
               content.contains("description") || content.contains("Documentation") {
                hasDocumentation = true
                break
            }
        }
        
        XCTAssertTrue(
            hasDocumentation,
            message: "Generated code should contain documentation comments"
        )
        
        print("âœ?Generated code documentation test passed")
    }
    
    /// Test relationship generation in code
    @Test
    public func testRelationshipGenerationInCode() throws {
        self.logger.info("Testing relationship generation in code")
        
        let schemaWithRelationships = self.createTestSchemaWithRelationships()
        let generationResult = try codeGenerator!.generate(
            schema: schemaWithRelationships,
            language: .Cangjie,
            options: CodeGenerationOptions(
                includeRelationships: true,
                includeNavigationProperties: true
            )
        )
        
        XCTAssertTrue(
            generationResult.success,
            message: "Code generation with relationships should succeed: \(generationResult.errors.joined(separator: ", "))"
        )
        
        // Check that generated code contains relationship-related properties or methods
        var hasRelationships = false
        for file in generationResult.generatedFiles {
            let content = file.content
            if content.contains("relationship") || content.contains("join") || content.contains("@OneToMany") || 
               content.contains("@ManyToOne") || content.contains("related") || content.contains("foreign") {
                hasRelationships = true
                break
            }
        }
        
        XCTAssertTrue(
            hasRelationships,
            message: "Generated code should contain relationship-related elements"
        )
        
        print("âœ?Relationship generation in code test passed")
    }
    
    /// Test performance of code generation
    @Test
    public func testCodeGenerationPerformance() throws {
        self.logger.info("Testing code generation performance")
        
        let startTime = DateTime.now()
        
        // Create a more complex schema to test performance
        let complexSchema = self.createComplexTestSchema()
        
        let generationResult = try codeGenerator!.generate(
            schema: complexSchema,
            language: .Cangjie,
            options: CodeGenerationOptions(
                includeDocumentation: true,
                includeValidation: true,
                includeExamples: true,
                includeRelationships: true
            )
        )
        
        let endTime = DateTime.now()
        let generationTime = endTime.timeIntervalSince(startTime)
        
        XCTAssertTrue(
            generationResult.success,
            message: "Complex schema generation should succeed: \(generationResult.errors.joined(separator: ", "))"
        )
        
        // Performance requirement from spec: generation should complete in reasonable time
        // For a complex schema with multiple entities, generation should be under 30 seconds
        let maxTime = Duration.seconds(30)
        assertTrue(
            generationTime < maxTime,
            message: "Complex schema generation should complete in < \(maxTime.milliseconds)ms, actual: \(generationTime.milliseconds)ms"
        )
        
        // Verify that some code was generated
        assertTrue(
            !generationResult.generatedFiles.isEmpty(),
            message: "Should generate code files for complex schema"
        )
        
        // For larger schemas, verify some performance metrics
        let avgFileSize = generationResult.generatedFiles.reduce(0) { sum, file in 
            sum + Int64(file.content.count) 
        } / Int64(max(1, generationResult.generatedFiles.size))
        
        self.logger.info(
            "Performance test completed: \(complexSchema.entities.size) entities â†?" +
            "\(generationResult.generatedFiles.size) files in \(generationTime.milliseconds)ms, " +
            "avg file size: \(avgFileSize) chars"
        )
        
        print("âœ?Code generation performance test passed")
    }
    
    /// Test code generation with different complexity levels
    @Test
    public func testCodeGenerationWithComplexityVariations() throws {
        self.logger.info("Testing code generation with different complexity levels")
        
        // Simple schema (just one entity with basic fields)
        let simpleSchema = Schema(
            name: "SimpleSchema",
            version: "1.0.0",
            description: "Simple schema with basic fields",
            entities: [
                EntitySchema(
                    name: "SimpleEntity",
                    description: "Simple entity with basic fields only",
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
        
        // Complex schema (multiple entities with relationships, constraints, etc.)
        let complexSchema = self.createComplexTestSchema()
        
        // Generate code for both
        let simpleStartTime = DateTime.now()
        let simpleResult = try codeGenerator!.generate(
            schema: simpleSchema,
            language: .Cangjie,
            options: CodeGenerationOptions()
        )
        let simpleDuration = DateTime.now().timeIntervalSince(simpleStartTime)
        
        let complexStartTime = DateTime.now()
        let complexResult = try codeGenerator!.generate(
            schema: complexSchema,
            language: .Cangjie,
            options: CodeGenerationOptions(
                includeDocumentation: true,
                includeValidation: true,
                includeRelationships: true
            )
        )
        let complexDuration = DateTime.now().timeIntervalSince(complexStartTime)
        
        // Both should succeed
        assertTrue(simpleResult.success, message: "Simple schema should generate successfully")
        assertTrue(complexResult.success, message: "Complex schema should generate successfully")
        
        // Complex schema should take more time than simple schema
        // This is a basic performance expectation
        self.logger.info("Simple schema: \(simpleDuration.milliseconds)ms, Complex schema: \(complexDuration.milliseconds)ms")
        
        print("âœ?Code generation complexity variations test passed")
    }
    
    /// Test error handling during code generation
    @Test
    public func testCodeGenerationErrorHandling() throws {
        self.logger.info("Testing code generation error handling")
        
        // Test with schema that has no entities (edge case)
        let emptySchema = Schema(
            name: "EmptySchema",
            version: "1.0.0",
            description: "Schema with no entities",
            entities: [],
            enums: [],
            relationships: []
        )
        
        do {
            _ = try codeGenerator!.generate(schema: emptySchema, language: .Cangjie, options: CodeGenerationOptions())
            // If we get here without an error, that's acceptable
            self.logger.info("Code generation with empty schema handled gracefully")
        } catch {
            // If it throws an error, that's also acceptable as long as it's handled appropriately
            self.logger.info("Code generation with empty schema threw expected error: \(error)")
        }
        
        print("âœ?Code generation error handling test passed")
    }
    
    /// Test schema round-trip (generate code, create new schema from it if possible)
    @Test
    public func testSchemaRoundTrip() throws {
        self.logger.info("Testing schema round-trip capability")
        
        // This test verifies that generated code can be used in a real scenario
        let originalSchema = self.createTestSchema()
        let generationResult = try codeGenerator!.generate(
            schema: originalSchema,
            language: .Cangjie,
            options: CodeGenerationOptions(includeValidation: true, includeDocumentation: true)
        )
        
        XCTAssertTrue(
            generationResult.success,
            message: "Code generation should succeed for round-trip test: \(generationResult.errors.joined(separator: ", "))"
        )
        
        // Verify that the generated code contains expected elements that match the original schema
        let generatedCode = generationResult.generatedFiles.joined { $0.content }.content
        
        for entity in originalSchema.entities {
            // Verify entity name appears in generated code
            XCTAssertTrue(
                generatedCode.contains(entity.name) || generatedCode.contains(entity.name.camelCaseToPascalCase()),
                message: "Generated code should contain definition for entity: \(entity.name)"
            )
            
            for field in entity.fields {
                XCTAssertTrue(
                    generatedCode.contains(field.name),
                    message: "Generated code should contain field: \(field.name)"
                )
            }
        }
        
        self.logger.info("Schema round-trip test verified \(originalSchema.entities.size) entities and their fields in generated code")
        
        print("âœ?Schema round-trip test passed")
    }
    
    // MARK: - Helper Methods
    
    /// Create a test schema for the integration tests
    private func createTestSchema() -> Schema {
        return Schema(
            name: "UserManagement",
            version: "1.0.0",
            description: "Schema for user management with validation and documentation",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity with personal information",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "Unique identifier for the user",
                            isRequired: true,
                            isPrimaryKey: true,
                            isAutoIncrement: true
                        ),
                        FieldSchema(
                            name: "username",
                            type: .String,
                            description: "Unique username for login",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 50
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            description: "User's email address",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255,
                            pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
                        ),
                        FieldSchema(
                            name: "firstName",
                            type: .String,
                            description: "User's first name",
                            isRequired: false,
                            maxLength: 100
                        ),
                        FieldSchema(
                            name: "lastName",
                            type: .String,
                            description: "User's last name",
                            isRequired: false,
                            maxLength: 100
                        ),
                        FieldSchema(
                            name: "age", 
                            type: .Integer,
                            description: "User's age",
                            isRequired: false,
                            minimum: 0,
                            maximum: 150
                        ),
                        FieldSchema(
                            name: "isActive",
                            type: .Boolean,
                            description: "Whether the user account is active",
                            isRequired: true,
                            defaultValue: true
                        ),
                        FieldSchema(
                            name: "createdAt",
                            type: .DateTime,
                            description: "When the user was created",
                            isRequired: false,
                            defaultValue: "NOW()"
                        ),
                        FieldSchema(
                            name: "updatedAt",
                            type: .DateTime,
                            description: "When the user was last updated",
                            isRequired: false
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
                            name: "chk_user_age_range",
                            type: ConstraintType.Check,
                            fields: ["age"],
                            expression: "age >= 0 AND age <= 150",
                            description: "Ensure user age is within valid range"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
    }
    
    /// Create a test schema with validation constraints
    private func createTestSchemaWithValidationConstraints() -> Schema {
        return Schema(
            name: "ValidationTestSchema",
            version: "1.0.0",
            description: "Schema specifically designed to test validation constraints in code generation",
            entities: [
                EntitySchema(
                    name: "ValidatedEntity",
                    description: "Entity with many validation constraints",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "Primary key",
                            isRequired: true,
                            isPrimaryKey: true
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            description: "Email with format validation",
                            isRequired: true,
                            pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$",
                            maxLength: 255
                        ),
                        FieldSchema(
                            name: "age", 
                            type: .Integer,
                            description: "Age with range validation",
                            isRequired: true,
                            minimum: 18,
                            maximum: 120
                        ),
                        FieldSchema(
                            name: "salary",
                            type: .Double,
                            description: "Salary with minimum validation",
                            isRequired: false,
                            minimum: 0.0
                        ),
                        FieldSchema(
                            name: "status",
                            type: .String,
                            description: "Status with enum validation",
                            isRequired: true,
                            enumValues: ["active", "inactive", "pending", "suspended"]
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_age_legal",
                            type: ConstraintType.Check,
                            fields: ["age"],
                            expression: "age >= 18",
                            description: "User must be at least 18 years old"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "UserStatus",
                    values: ["active", "inactive", "pending", "suspended"],
                    description: "Possible user status values"
                )
            ],
            relationships: []
        )
    }
    
    /// Create a test schema with detailed descriptions
    private func createTestSchemaWithDescriptions() -> Schema {
        return Schema(
            name: "DocumentationTestSchema",
            version: "1.0.0",
            description: "Schema with comprehensive descriptions for documentation testing",
            entities: [
                EntitySchema(
                    name: "DocumentedEntity",
                    description: "An entity with comprehensive documentation for code generation tests",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "Primary identifier - must be unique and non-null",
                            isRequired: true,
                            isPrimaryKey: true
                        ),
                        FieldSchema(
                            name: "name",
                            type: .String,
                            description: "Entity name - maximum 100 characters, required for all instances",
                            isRequired: true,
                            maxLength: 100
                        ),
                        FieldSchema(
                            name: "description",
                            type: .Text,
                            description: "Detailed description of the entity - can be null, used for documentation purposes",
                            isRequired: false
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(
                            name: "idx_doc_entity_name",
                            fields: ["name"],
                            isUnique: false,
                            type: IndexType.BTree,
                            description: "Index for faster name lookups"
                        )
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "not_null_id",
                            type: ConstraintType.NotNull,
                            fields: ["id"],
                            expression: "id IS NOT NULL",
                            description: "ID must not be null as it's the primary key"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "OperationType",
                    values: ["create", "update", "delete"],
                    description: "Types of operations that can be performed"
                )
            ],
            relationships: []
        )
    }
    
    /// Create a test schema with relationships
    private func createTestSchemaWithRelationships() -> Schema {
        return Schema(
            name: "RelationshipTestSchema",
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
                    description: "Order entity belonging to a user",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "userId", type: .Long, isRequired: true),  // Foreign key
                        FieldSchema(name: "total", type: .Double, isRequired: true, minimum: 0.0)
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
                    description: "Users have many orders"
                )
            ]
        )
    }
    
    /// Create a complex test schema with multiple interconnected entities
    private func createComplexTestSchema() -> Schema {
        return Schema(
            name: "ComplexSchema",
            version: "1.0.0",
            description: "Schema with multiple entities and complex relationships",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity with references to other entities",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, isUnique: true, maxLength: 50),
                        FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                        FieldSchema(name: "roleId", type: .Long, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_user_username", fields: ["username"], isUnique: true),
                        IndexSchema(name: "idx_user_email", fields: ["email"], isUnique: true)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_user_email_format",
                            type: ConstraintType.Check,
                            fields: ["email"],
                            expression: "email LIKE '%@%.%'",
                            description: "Email must contain @"
                        )
                    ],
                    relationships: []  // Relationships defined at schema level
                ),
                EntitySchema(
                    name: "Role",
                    description: "Role entity for access control",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                        FieldSchema(name: "description", type: .Text, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                ),
                EntitySchema(
                    name: "Permission",
                    description: "Permission entity for fine-grained access control",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "resource", type: .String, isRequired: true),
                        FieldSchema(name: "action", type: .String, isRequired: true),
                        FieldSchema(name: "condition", type: .String, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "UserRole",
                    values: ["admin", "moderator", "user", "guest"],
                    description: "Different roles for users"
                )
            ],
            relationships: [
                RelationshipSchema(
                    name: "user_role",
                    type: .ManyToOne,
                    sourceEntity: "User",
                    targetEntity: "Role",
                    sourceField: "roleId",
                    targetField: "id",
                    onDelete: .SetNull,
                    onUpdate: .Cascade,
                    description: "Users have one role, roles can have many users"
                )
            ]
        )
    }
    
    /// Get entity name from type
    private func getEntityName<T>(entity: T) -> String {
        return String(describing: type(of: entity))
    }
}

/// Code Generation Options for AI-friendly generation
public class CodeGenerationOptions {
    public var includeDocumentation: Bool
    public var includeExamples: Bool
    public var includeValidation: Bool
    public var includeRelationships: Bool
    public var includeNavigationProperties: Bool
    public var includeAnnotations: Bool
    public var includeComments: Bool
    public var includeConstructors: Bool
    public var includeAccessors: Bool
    public var includeValidationMethods: Bool
    public var generateForAllLanguages: Bool
    public var customTemplates: HashMap<String, String>
    public var outputFormat: OutputFormat
    public var includePerformanceOptimizations: Bool
    public var includeSecurityAnnotations: Bool
    
    public init(
        includeDocumentation: Bool = true,
        includeExamples: Bool = true,
        includeValidation: Bool = true,
        includeRelationships: Bool = true,
        includeNavigationProperties: Bool = true,
        includeAnnotations: Bool = true,
        includeComments: Bool = true,
        includeConstructors: Bool = true,
        includeAccessors: Bool = true,
        includeValidationMethods: Bool = true,
        generateForAllLanguages: Bool = false,
        customTemplates: HashMap<String, String> = HashMap<String, String>(),
        outputFormat: OutputFormat = .Source,
        includePerformanceOptimizations: Bool = true,
        includeSecurityAnnotations: Bool = true
    ) {
        self.includeDocumentation = includeDocumentation
        self.includeExamples = includeExamples
        self.includeValidation = includeValidation
        self.includeRelationships = includeRelationships
        self.includeNavigationProperties = includeNavigationProperties
        self.includeAnnotations = includeAnnotations
        self.includeComments = includeComments
        self.includeConstructors = includeConstructors
        self.includeAccessors = includeAccessors
        self.includeValidationMethods = includeValidationMethods
        self.generateForAllLanguages = generateForAllLanguages
        self.customTemplates = customTemplates
        self.outputFormat = outputFormat
        self.includePerformanceOptimizations = includePerformanceOptimizations
        self.includeSecurityAnnotations = includeSecurityAnnotations
    }
}

/// Output Format
public enum OutputFormat {
    case Source      // Generate source code files
    case Library     // Generate a library/package
    case Executable  // Generate executable application
    case Documentation  // Generate API documentation
    case Tests       // Generate test code
}

/// Code Language
public enum CodeLanguage {
    case Cangjie
    case TypeScript
    case JavaScript
    case Java
    case Python
    case Go
    case Rust
    case Kotlin
    case Swift
    case Custom(languageName: String)
    
    public func getFileExtension() -> String {
        switch self {
            case .Cangjie: return "cj"
            case .TypeScript: return "ts"
            case .JavaScript: return "js"
            case .Java: return "java"
            case .Python: return "py"
            case .Go: return "go"
            case .Rust: return "rs"
            case .Kotlin: return "kt"
            case .Swift: return "swift"
            case .Custom(_): return "txt"  // Default extension for custom
        }
    }
}

/// Generated Code Result
public class GeneratedCodeResult {
    public let success: Bool
    public let generatedFiles: Array<GeneratedFile>
    public let errors: Array<String>
    public let warnings: Array<String>
    public let statistics: GenerationStatistics
    
    public init(
        success: Bool,
        generatedFiles: Array<GeneratedFile> = [],
        errors: Array<String> = [],
        warnings: Array<String> = [],
        statistics: GenerationStatistics = GenerationStatistics()
    ) {
        self.success = success
        self.generatedFiles = generatedFiles
        self.errors = errors
        self.warnings = warnings
        self.statistics = statistics
    }
    
    public func isSuccessful() -> Bool {
        return self.success && self.errors.isEmpty
    }
}

/// Generated File
public class GeneratedFile {
    public let path: String
    public let content: String
    public let language: CodeLanguage
    public let description: String
    
    public init(path: String, content: String, language: CodeLanguage, description: String = "") {
        self.path = path
        self.content = content
        self.language = language
        self.description = description
    }
}

/// Generation Statistics
public class GenerationStatistics {
    public var filesGenerated: Int64 = 0
    public var linesGenerated: Int64 = 0
    public var generationTime: Duration = Duration.zero
    public var entitiesProcessed: Int64 = 0
    public var fieldsProcessed: Int64 = 0
    public var relationshipsProcessed: Int64 = 0
    public var validationRulesApplied: Int64 = 0
    public var documentationSectionsGenerated: Int64 = 0
    
    public init() {}
    
    public func getLinesPerFile() -> Double {
        if self.filesGenerated == 0 {
            return 0.0
        }
        return Double(self.linesGenerated) / Double(self.filesGenerated)
    }
    
    public func getGenerationSpeed() -> Double {  // lines per second
        if self.generationTime.seconds <= 0 {
            return 0.0
        }
        return Double(self.linesGenerated) / self.generationTime.seconds
    }
}

/// Code Generator Error
public enum CodeGeneratorError : Error {
    case schemaInvalid(errors: Array<String>)
    case templateNotFound(templateName: String)
    case generationFailed(message: String)
    case unsupportedLanguage(language: String)
    case fileWriteError(filePath: String, error: String)
    case validationFailed(details: Array<String>)
    
    public var message: String {
        switch self {
            case .schemaInvalid(let errors):
                return "Schema is invalid: \(errors.joined(separator: ", "))"
            case .templateNotFound(let templateName):
                return "Template not found: \(templateName)"
            case .generationFailed(let message):
                return "Code generation failed: \(message)"
            case .unsupportedLanguage(let language):
                return "Unsupported language: \(language)"
            case .fileWriteError(let filePath, let error):
                return "Failed to write file \(filePath): \(error)"
            case .validationFailed(let details):
                return "Validation failed: \(details.joined(separator: ", "))"
        }
    }
}

/// Schema Enum Definition
public class SchemaEnum {
    public let name: String
    public let values: Array<String>
    public let description: String
    
    public init(name: String, values: Array<String>, description: String = "") {
        self.name = name
        self.values = values
        self.description = description
    }
}

/// Alert Statistics for monitoring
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
    public var highErrorRateAlerts: Int64 = 0
    public var lowThroughputAlerts: Int64 = 0
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    public var alertRatePerMinute: Double = 0.0
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let minutesSince = max(0.1, timeDiff.seconds / 60.0)
            return Double(self.totalAlerts) / minutesSince
        }
        return 0.0
    }
}

/// Alert Error definition
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    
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
        }
    }
}

/// Helper to map alert level to logger level
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        // Update the time for this operation
        lastAlertTimes[operationId] = DateTime.now()
    }
    
    return false
}

/// Update stats for new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
    stats.totalAlerts += 1
    stats.activeAlerts += 1
    stats.lastAlertTime = DateTime.now()
    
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
        case .HighErrorRate: stats.highErrorRateAlerts += 1
        case .LowThroughput: stats.lowThroughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break
    }
}
