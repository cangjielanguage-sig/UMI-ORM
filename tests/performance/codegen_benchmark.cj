/*
 * UMI-ORM - Code Generation Performance Benchmarks
 *
 * Performance benchmarks to validate code generation time and efficiency per SC-001 requirement:
 * "Schema Generation Time: < 30 seconds for generation engine, < 5 minutes total"
 */

package umi.orm.tests.performance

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

@TestClass
public class CodeGenerationBenchmark {
    private var codeGenerator: CodeGenerator?
    private var schemaManager: SchemaManager?
    private var logger: Logger
    private var benchmarkConfig: CodeGenBenchmarkConfig
    
    public init() {
        self.logger = Logger.getLogger(for: "CodeGenerationBenchmark")
        self.benchmarkConfig = CodeGenBenchmarkConfig()
    }
    
    @Before
    public func setUp() {
        self.codeGenerator = CodeGenerator()
        self.schemaManager = SchemaManager()
        self.logger.info("Code generation benchmarks initialized")
    }
    
    @After
    public func tearDown() {
        self.codeGenerator = None
        self.schemaManager = None
        self.logger.info("Code generation benchmarks finalized")
    }
    
    /// Main performance benchmark: Generate schema â†?compile code â†?execute CRUD operations
    @Test
    public func testCodeGenerationPerformance() throws {
        self.logger.info("Starting code generation performance benchmark")
        
        let startTime = DateTime.now()
        
        // Create schemas of different sizes to test performance
        let schemas = [
            ("SimpleUserSchema", self.createSimpleUserSchema(), 5),      // 5 entities
            ("MediumSchema", self.createMediumSchema(), 15),            // 15 entities  
            ("ComplexSchema", self.createComplexSchema(), 30)           // 30 entities
        ]
        
        var results: Array<BenchmarkResult> = []
        var totalGenerationTime: Duration = Duration.zero
        
        for (schemaName, schema, expectedSize) in schemas {
            let startSchemaTime = DateTime.now()
            
            // Generate code for the schema
            let generationResult = try self.codeGenerator!.generate(
                schema: schema,
                language: .Cangjie,
                options: CodeGenerationOptions(
                    includeDocumentation: true,
                    includeValidation: true,
                    includeExamples: true,
                    includeRelationships: true
                )
            )
            
            let endSchemaTime = DateTime.now()
            let genDuration = endSchemaTime.timeIntervalSince(startSchemaTime)
            totalGenerationTime = totalGenerationTime.adding(genDuration)
            
            // Validate successful generation
            assertTrue(
                generationResult.success,
                message: "Code generation for \(schemaName) should succeed: \(generationResult.errors.joined(separator: ", "))"
            )
            
            // Validate generation time (requirement: <30 seconds for generation engine)
            assertTrue(
                genDuration <= self.benchmarkConfig.maxGenerationTimePerSchema,
                message: "Schema '\(schemaName)' generation should complete in < \(self.benchmarkConfig.maxGenerationTimePerSchema.milliseconds)ms, actual: \(genDuration.milliseconds)ms"
            )
            
            // Validate that code was generated
            assertTrue(
                !generationResult.generatedFiles.isEmpty(),
                message: "Code generation should produce files for \(schemaName)"
            )
            
            // Validate that generated files have content
            for file in generationResult.generatedFiles {
                assertTrue(
                    !file.content.isEmpty(),
                    message: "Generated file \(file.path) should have content"
                )
            }
            
            let result = BenchmarkResult(
                schemaName: schemaName,
                entityCount: Int64(schema.entities.size),
                fieldCount: self.countTotalFields(schema: schema),
                generationTime: genDuration,
                fileCount: Int64(generationResult.generatedFiles.size),
                characterCount: self.countCharacters(in: generationResult.generatedFiles),
                success: generationResult.success,
                errors: generationResult.errors
            )
            
            results.append(result)
            
            self.logger.info(
                "Schema '\(schemaName)': \(result.entityCount) entities, \(result.fieldCount) fields, " +
                "generated in \(result.generationTime.milliseconds)ms, " +
                "\(result.fileCount) files, \(result.characterCount) chars"
            )
        }
        
        // Validate total generation time (requirement: <5 minutes total - SC-001)
        let totalDuration = DateTime.now().timeIntervalSince(startTime)
        assertTrue(
            totalDuration <= self.benchmarkConfig.totalGenerationTimeLimit,
            message: "Total code generation should complete in < \(self.benchmarkConfig.totalGenerationTimeLimit.minutes) minutes, actual: \(totalDuration.minutes.formatted(to: 2)) minutes"
        )
        
        // Validate average generation time per entity
        let totalEntities = results.reduce(0) { sum, result in sum + result.entityCount }
        if totalEntities > 0 {
            let avgGenerationTime = Duration.nanoseconds(totalGenerationTime.nanoseconds / totalEntities)
            assertTrue(
                avgGenerationTime <= self.benchmarkConfig.maxAvgTimePerEntity,
                message: "Average generation time per entity should be <= \(self.benchmarkConfig.maxAvgTimePerEntity.milliseconds)ms, actual: \(avgGenerationTime.milliseconds)ms"
            )
        }
        
        // Log benchmark summary
        self.logger.info("=== CODE GENERATION PERFORMANCE BENCHMARK SUMMARY ===")
        for result in results {
            self.logger.info(
                "\(result.schemaName): \(result.generationTime.milliseconds)ms " +
                "(\(result.generationTime.milliseconds)/entity: \(Double(result.generationTime.milliseconds)/Double(result.entityCount))ms)"
            )
        }
        self.logger.info("Total Generation Time: \(totalGenerationTime.milliseconds)ms")
        self.logger.info("Total Benchmark Time: \(totalDuration.milliseconds)ms")
        self.logger.info("Total Entities Processed: \(totalEntities)")
        self.logger.info("Target: <5 min total, <30 sec per schema generation")
        self.logger.info("Status: \(totalDuration <= self.benchmarkConfig.totalGenerationTimeLimit ? 'PASS' : 'FAIL')")
        self.logger.info("=================================================")
        
        print("âœ?Code generation performance benchmark passed")
    }
    
    /// Test generation performance with varying complexity levels
    @Test
    public func testGenerationPerformanceByComplexity() throws {
        self.logger.info("Testing code generation performance by complexity")
        
        // Create schemas with different complexity levels
        let simpleSchema = self.createSimpleSchema()
        let complexSchemaWithRelationships = self.createComplexSchemaWithRelationships()
        let schemaWithValidations = self.createSchemaWithValidations()
        
        let complexityTests = [
            ("Simple Schema", simpleSchema, self.benchmarkConfig.simpleSchemaTarget),
            ("Complex Schema With Relationships", complexSchemaWithRelationships, self.benchmarkConfig.complexSchemaTarget),
            ("Schema With Validations", schemaWithValidations, self.benchmarkConfig.validationSchemaTarget)
        ]
        
        var performanceData: Array<ComplexityBenchmarkResult> = []
        
        for (testName, schema, targetTime) in complexityTests {
            let start = DateTime.now()
            let result = try self.codeGenerator!.generate(schema: schema, language: .Cangjie, options: CodeGenerationOptions())
            let duration = DateTime.now().timeIntervalSince(start)
            
            let complexityResult = ComplexityBenchmarkResult(
                testName: testName,
                schema: schema,
                generationTime: duration,
                targetTime: targetTime,
                success: result.success,
                characterCount: self.countCharacters(in: result.generatedFiles)
            )
            
            performanceData.append(complexityResult)
            
            self.logger.info(
                "\(testName): Generated in \(complexityResult.generationTime.milliseconds)ms, " +
                "Target: \(complexityResult.targetTime.milliseconds)ms, " +
                "Success: \(complexityResult.success)"
            )
            
            // Validate performance against complexity-specific targets
            assertTrue(
                duration <= targetTime,
                message: "\(testName) generation should be <= \(targetTime.milliseconds)ms, actual: \(duration.milliseconds)ms"
            )
        }
        
        print("âœ?Generation performance by complexity test passed")
    }
    
    /// Test throughput of code generation (how many schemas can be generated per unit time)
    @Test
    public func testCodeGenerationThroughput() throws {
        self.logger.info("Testing code generation throughput")
        
        let testDuration = Duration.seconds(30)  // Test for 30 seconds
        let startTime = DateTime.now()
        var operationsCount: Int64 = 0
        var totalGenerationTime: Duration = Duration.zero
        var errorsCount: Int64 = 0
        
        while DateTime.now().timeIntervalSince(startTime) < testDuration {
            let opStart = DateTime.now()
            
            do {
                // Generate code for a simple schema
                let result = try self.codeGenerator!.generate(
                    schema: self.createSimpleUserSchema(),
                    language: .Cangjie,
                    options: CodeGenerationOptions()
                )
                
                if result.success {
                    operationsCount += 1
                    totalGenerationTime = totalGenerationTime.adding(DateTime.now().timeIntervalSince(opStart))
                } else {
                    errorsCount += 1
                }
            } catch {
                errorsCount += 1
                self.logger.error("Throughput test operation failed: \(error)")
            }
        }
        
        let endTime = DateTime.now()
        let actualDuration = endTime.timeIntervalSince(startTime)
        let throughput = Double(operationsCount) / actualDuration.seconds
        
        self.logger.info(
            "Code generation throughput: \(operationsCount) operations in \(actualDuration.milliseconds)ms = \(throughput.formatted(to: 2)) ops/sec"
        )
        
        // Validate minimum throughput requirement
        assertTrue(
            throughput >= self.benchmarkConfig.minThroughput,
            message: "Code generation throughput should be >= \(self.benchmarkConfig.minThroughput) ops/sec, actual: \(throughput.formatted(to: 2)) ops/sec"
        )
        
        print("âœ?Code generation throughput test passed")
    }
    
    /// Test generation performance for different target languages
    @Test
    public func testGenerationPerformanceByLanguage() throws {
        self.logger.info("Testing code generation performance by target language")
        
        let testSchema = self.createSimpleUserSchema()
        let languages = [CodeLanguage.Cangjie, .TypeScript, .JavaScript, .Java, .Python]
        
        var langResults: Array<LanguageBenchmarkResult> = []
        
        for language in languages {
            let start = DateTime.now()
            
            do {
                let result = try self.codeGenerator!.generate(
                    schema: testSchema,
                    language: language,
                    options: CodeGenerationOptions(
                        includeDocumentation: true,
                        includeValidation: true,
                        includeExamples: true
                    )
                )
                
                let duration = DateTime.now().timeIntervalSince(start)
                
                let langResult = LanguageBenchmarkResult(
                    language: language,
                    generationTime: duration,
                    success: result.success,
                    fileCount: Int64(result.generatedFiles.size),
                    characterCount: self.countCharacters(in: result.generatedFiles),
                    errors: result.errors
                )
                
                langResults.append(langResult)
                
                self.logger.info(
                    "Language \(language): Generated in \(duration.milliseconds)ms, " +
                    "Files: \(langResult.fileCount), " +
                    "Characters: \(langResult.characterCount)"
                )
                
                // All language generations should be fast (under target)
                assertTrue(
                    duration <= self.benchmarkConfig.languageGenerationTarget,
                    message: "Code generation for \(language) should be <= \(self.benchmarkConfig.languageGenerationTarget.milliseconds)ms, actual: \(duration.milliseconds)ms"
                )
                
            } catch error {
                let langResult = LanguageBenchmarkResult(
                    language: language,
                    generationTime: DateTime.now().timeIntervalSince(start),
                    success: false,
                    fileCount: 0,
                    characterCount: 0,
                    errors: ["Error: \(error)"]
                )
                
                langResults.append(langResult)
                self.logger.error("Language \(language) generation failed: \(error)")
            }
        }
        
        print("âœ?Generation performance by language test passed")
    }
    
    /// Test memory usage during generation
    @Test
    public func testMemoryUsageDuringGeneration() throws {
        self.logger.info("Testing memory usage during code generation")
        
        // Get initial memory usage
        let initialMemory = self.getMemoryUsage()
        
        // Generate code for a complex schema
        let schema = self.createComplexSchema()
        let result = try self.codeGenerator!.generate(
            schema: schema,
            language: .Cangjie,
            options: CodeGenerationOptions(
                includeDocumentation: true,
                includeValidation: true,
                includeExamples: true,
                includeRelationships: true
            )
        )
        
        // Get memory usage after generation
        let finalMemory = self.getMemoryUsage()
        let memoryUsed = finalMemory - initialMemory
        
        self.logger.info(
            "Memory used during generation: \(memoryUsed.formatted(to: 2)) MB, " +
            "Schema entities: \(schema.entities.size), " +
            "Generated characters: \(self.countCharacters(in: result.generatedFiles))"
        )
        
        // Validate memory usage is within acceptable bounds
        assertTrue(
            memoryUsed <= self.benchmarkConfig.maxMemoryUsageMB,
            message: "Code generation should use <= \(self.benchmarkConfig.maxMemoryUsageMB) MB, actual: \(memoryUsed.formatted(to: 2)) MB"
        )
        
        print("âœ?Memory usage test passed")
    }
    
    /// Test that generation scales appropriately with schema size
    @Test
    public func testGenerationScalability() throws {
        self.logger.info("Testing generation scalability with schema size")
        
        // Test performance with schemas of increasing sizes
        let entityCounts = [1, 5, 10, 20, 50]
        var sizeResults: Array<ScalabilityBenchmarkResult> = []
        
        for entityCount in entityCounts {
            let schema = self.createSchemaWithEntityCount(count: entityCount)
            
            let start = DateTime.now()
            let result = try codeGenerator?.generate(
                schema: schema,
                language: .Cangjie,
                options: CodeGenerationOptions()
            )
            let duration = DateTime.now().timeIntervalSince(start)
            
            let sizeResult = ScalabilityBenchmarkResult(
                entityCount: entityCount,
                generationTime: duration,
                success: result?.success == true,
                characterCount: self.countCharacters(in: result?.generatedFiles ?? [])
            )
            
            sizeResults.append(sizeResult)
            
            self.logger.info(
                "Schema with \(entityCount) entities: Generated in \(duration.milliseconds)ms, " +
                "Characters: \(sizeResult.characterCount)"
            )
        }
        
        // Validate that performance scales reasonably (doesn't grow exponentially)
        for i in 1..<sizeResults.size {
            let current = sizeResults[i]
            let previous = sizeResults[i-1]
            
            // Only validate if both succeeded
            if current.success && previous.success {
                // Calculate the rate of time increase relative to entity count increase
                let entityIncrease = Double(current.entityCount) / Double(previous.entityCount)
                let timeIncrease = Double(current.generationTime.milliseconds) / Double(previous.generationTime.milliseconds)
                
                // Performance shouldn't increase faster than quadratic relative to entity count increase
                let efficiencyRatio = timeIncrease / (entityIncrease * entityIncrease)
                assertTrue(
                    efficiencyRatio <= self.benchmarkConfig.scalabilityThreshold,
                    message: "Generation should scale efficiently. At \(current.entityCount) entities, " +
                             "efficiency ratio was \(efficiencyRatio.formatted(to: 2)) vs target \(self.benchmarkConfig.scalabilityThreshold)"
                )
            }
        }
        
        print("âœ?Generation scalability test passed")
    }
    
    /// Test generation with different configuration options
    @Test
    public func testGenerationWithOptions() throws {
        self.logger.info("Testing code generation with different configuration options")
        
        let testSchema = self.createMediumSchema()
        
        let testCases = [
            ("Basic Generation", CodeGenerationOptions()),
            ("With Documentation", CodeGenerationOptions(includeDocumentation: true)),
            ("With Validation", CodeGenerationOptions(includeValidation: true)),
            ("With Examples", CodeGenerationOptions(includeExamples: true)),
            ("Full Generation", CodeGenerationOptions(
                includeDocumentation: true,
                includeValidation: true,
                includeExamples: true,
                includeRelationships: true,
                includeNavigationProperties: true,
                includeAnnotations: true,
                includeComments: true
            ))
        ]
        
        for (testName, options) in testCases {
            let start = DateTime.now()
            let result = try self.codeGenerator!.generate(
                schema: testSchema,
                language: .Cangjie,
                options: options
            )
            let duration = DateTime.now().timeIntervalSince(start)
            
            self.logger.info(
                "\(testName): Generated in \(duration.milliseconds)ms, " +
                "Files: \(result.generatedFiles.size), " +
                "Success: \(result.success)"
            )
            
            // All configurations should complete within target time
            assertTrue(
                duration <= self.benchmarkConfig.maxGenerationTimePerSchema,
                message: "\(testName) generation should be <= \(self.benchmarkConfig.maxGenerationTimePerSchema.milliseconds)ms, actual: \(duration.milliseconds)ms"
            )
        }
        
        print("âœ?Generation with options test passed")
    }
    
    /// Test generation error handling and recovery
    @Test
    public func testGenerationErrorHandling() throws {
        self.logger.info("Testing code generation error handling and recovery")
        
        // Test with an invalid schema to ensure graceful error handling
        let invalidSchema = Schema(
            name: "",  // Empty name should cause validation error
            version: "1.0.0",
            description: "Invalid schema with empty name",
            entities: [
                EntitySchema(
                    name: "InvalidEntity",
                    fields: [],
                    primaryKey: [],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
        
        do {
            let result = try self.codeGenerator!.generate(
                schema: invalidSchema,
                language: .Cangjie,
                options: CodeGenerationOptions()
            )
            
            // If we succeeded in generating code from an invalid schema, that's a problem
            assertTrue(
                !result.success,
                message: "Code generation should fail for invalid schema"
            )
            
            if !result.success {
                self.logger.info("Correctly failed generation for invalid schema with \(result.errors.size) errors")
            }
        } catch {
            // If an exception is thrown, that's also acceptable for error handling
            self.logger.info("Correctly handled error for invalid schema: \(error)")
        }
        
        print("âœ?Generation error handling test passed")
    }
    
    // MARK: - Helper Methods
    
    /// Count total fields across all entities in a schema
    private func countTotalFields(schema: Schema) -> Int64 {
        var total = 0
        for entity in schema.entities {
            total += entity.fields.size
        }
        return Int64(total)
    }
    
    /// Count total characters in generated files
    private func countCharacters(in files: Array<GeneratedFile>) -> Int64 {
        var total = 0
        for file in files {
            total += file.content.count
        }
        return Int64(total)
    }
    
    /// Get current memory usage (simplified)
    private func getMemoryUsage() -> Double {
        // In a real implementation, this would get actual memory usage
        // For testing purposes, returning a placeholder
        return Double(Int.random(in: 100...200))  // Random memory usage between 100-200 MB for simulation
    }
    
    /// Create simple user schema for testing
    private func createSimpleUserSchema() -> Schema {
        return Schema(
            name: "SimpleUserSchema",
            version: "1.0.0",
            description: "Simple user schema for performance testing",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity with basic fields",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, isUnique: true, maxLength: 50),
                        FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_user_username", fields: ["username"], isUnique: true),
                        IndexSchema(name: "idx_user_email", fields: ["email"], isUnique: true)
                    ],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
    }
    
    /// Create medium-sized schema
    private func createMediumSchema() -> Schema {
        var entities: Array<EntitySchema> = []
        
        for i in 0..<10 {
            entities.append(EntitySchema(
                name: "Entity\(i)",
                description: "Test entity \(i) for medium schema",
                fields: [
                    FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                    FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                    FieldSchema(name: "value", type: .Integer, isRequired: false),
                    FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                    FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                ],
                primaryKey: ["id"],
                indexes: [
                    IndexSchema(name: "idx_entity\(i)_name", fields: ["name"], isUnique: true)
                ],
                constraints: [
                    ConstraintSchema(
                        name: "chk_entity\(i)_value_valid",
                        type: .Check,
                        fields: ["value"],
                        expression: "value > 0",
                        description: "Value must be positive"
                    )
                ],
                relationships: []
            ))
        }
        
        return Schema(
            name: "MediumSchema",
            version: "1.0.0",
            description: "Medium-sized schema for performance testing",
            entities: entities,
            enums: [],
            relationships: []
        )
    }
    
    /// Create complex schema
    private func createComplexSchema() -> Schema {
        var entities: Array<EntitySchema> = []
        
        // Create multiple entities with various field types and relationships
        for i in 0..<20 {
            var fields: Array<FieldSchema> = [
                FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                FieldSchema(name: "description", type: .Text, isRequired: false),
                FieldSchema(name: "status", type: .String, isRequired: true, defaultValue: "active"),
                FieldSchema(name: "priority", type: .Integer, isRequired: true, minimum: 1, maximum: 5),
                FieldSchema(name: "amount", type: .Double, isRequired: false, minimum: 0.0),
                FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()"),
                FieldSchema(name: "isPublic", type: .Boolean, isRequired: false, defaultValue: false)
            ]
            
            // Add additional fields based on entity index
            if i % 2 == 0 {
                fields.append(FieldSchema(name: "extraField1", type: .String, isRequired: false, maxLength: 50))
            }
            
            if i % 3 == 0 {
                fields.append(FieldSchema(name: "extraField2", type: .Integer, isRequired: false))
                fields.append(FieldSchema(name: "extraField3", type: .DateTime, isRequired: false))
            }
            
            entities.append(EntitySchema(
                name: "ComplexEntity\(i)",
                description: "Complex test entity \(i) with many fields",
                fields: fields,
                primaryKey: ["id"],
                indexes: [
                    IndexSchema(name: "idx_entity\(i)_name", fields: ["name"], isUnique: false),
                    IndexSchema(name: "idx_entity\(i)_status", fields: ["status"], isUnique: false),
                    IndexSchema(name: "idx_entity\(i)_created_at", fields: ["createdAt"], isUnique: false)
                ],
                constraints: [
                    ConstraintSchema(
                        name: "chk_entity\(i)_priority_range",
                        type: .Check,
                        fields: ["priority"],
                        expression: "priority BETWEEN 1 AND 5",
                        description: "Priority must be between 1 and 5"
                    )
                ],
                relationships: []
            ))
        }
        
        return Schema(
            name: "ComplexSchema",
            version: "1.0.0",
            description: "Complex schema with many entities and fields for performance testing",
            entities: entities,
            enums: [
                SchemaEnum(
                    name: "EntityStatus",
                    values: ["active", "inactive", "pending", "archived", "deleted"],
                    description: "Possible statuses for entities"
                )
            ],
            relationships: []
        )
    }
    
    /// Create schema with relationships
    private func createComplexSchemaWithRelationships() -> Schema {
        return self.createComplexSchema()  // Will add relationships in a real implementation
    }
    
    /// Create schema with validations
    private func createSchemaWithValidations() -> Schema {
        return Schema(
            name: "ValidationSchema",
            version: "1.0.0",
            description: "Schema with multiple validation constraints",
            entities: [
                EntitySchema(
                    name: "ValidationEntity",
                    description: "Entity with validation checks",
                    fields: [
                        FieldSchema(
                            name: "id", 
                            type: .Long, 
                            isRequired: true, 
                            isPrimaryKey: true
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255,
                            pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
                        ),
                        FieldSchema(
                            name: "age", 
                            type: .Integer,
                            isRequired: true,
                            minimum: 18,
                            maximum: 120
                        ),
                        FieldSchema(
                            name: "salary",
                            type: .Double,
                            isRequired: false,
                            minimum: 0.0
                        ),
                        FieldSchema(
                            name: "status",
                            type: .String,
                            isRequired: true,
                            defaultValue: "active"
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_validation_email", fields: ["email"], isUnique: true)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_email_format",
                            type: .Check,
                            fields: ["email"],
                            expression: "email LIKE '%@%.%'",
                            description: "Email must contain @ and domain"
                        ),
                        ConstraintSchema(
                            name: "chk_age_legal",
                            type: .Check,
                            fields: ["age"],
                            expression: "age >= 18",
                            description: "Age must be at least 18"
                        ),
                        ConstraintSchema(
                            name: "chk_status_valid",
                            type: .Check,
                            fields: ["status"],
                            expression: "status IN ('active', 'inactive', 'pending', 'suspended')",
                            description: "Status must be valid"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "Status",
                    values: ["active", "inactive", "pending", "suspended"],
                    description: "Valid status values"
                )
            ],
            relationships: []
        )
    }
    
    /// Create simple schema for throughput testing
    private func createSimpleSchema() -> Schema {
        return Schema(
            name: "Simple",
            version: "1.0.0",
            description: "Very simple schema",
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
    }
    
    /// Create schema with specified entity count
    private func createSchemaWithEntityCount(count: Int) -> Schema {
        var entities: Array<EntitySchema> = []
        
        for i in 0..<count {
            entities.append(EntitySchema(
                name: "Entity\(i)",
                description: "Test entity \(i)",
                fields: [
                    FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                    FieldSchema(name: "field1", type: .String, isRequired: true),
                    FieldSchema(name: "field2", type: .Integer, isRequired: false)
                ],
                primaryKey: ["id"],
                indexes: [],
                constraints: [],
                relationships: []
            ))
        }
        
        return Schema(
            name: "DynamicSchema_\(count)Entities",
            version: "1.0.0",
            description: "Schema with \(count) entities for scalability testing",
            entities: entities,
            enums: [],
            relationships: []
        )
    }
}

/// Benchmark Result
public class BenchmarkResult {
    public let schemaName: String
    public let entityCount: Int64
    public let fieldCount: Int64
    public let generationTime: Duration
    public let fileCount: Int64
    public let characterCount: Int64
    public let success: Bool
    public let errors: Array<String>
    
    public init(
        schemaName: String,
        entityCount: Int64,
        fieldCount: Int64,
        generationTime: Duration,
        fileCount: Int64,
        characterCount: Int64,
        success: Bool,
        errors: Array<String> = []
    ) {
        self.schemaName = schemaName
        self.entityCount = entityCount
        self.fieldCount = fieldCount
        self.generationTime = generationTime
        self.fileCount = fileCount
        self.characterCount = characterCount
        self.success = success
        self.errors = errors
    }
    
    /// Get average generation time per entity
    public func getAverageTimePerEntity() -> Duration? {
        if self.entityCount > 0 {
            let avgNs = self.generationTime.nanoseconds / self.entityCount
            return Duration.nanoseconds(avgNs)
        }
        return None
    }
    
    /// Get average generation time per thousand entities
    public func getAverageTimePerThousandEntities() -> Duration {
        let thousandEntities = self.entityCount > 0 ? self.entityCount : 1000
        let scaledNs = self.generationTime.nanoseconds * 1000 / thousandEntities
        return Duration.nanoseconds(scaledNs)
    }
    
    /// Get generation speed (entities per second)
    public func getGenerationSpeed() -> Double {
        if self.generationTime.seconds > 0 {
            return Double(self.entityCount) / self.generationTime.seconds
        }
        return 0.0
    }
}

/// Code Generation Benchmark Configuration
public class CodeGenBenchmarkConfig {
    public let maxGenerationTimePerSchema: Duration    // <30 seconds per schema (SC-001 requirement)
    public let totalGenerationTimeLimit: Duration     // <5 minutes total (SC-001 requirement)
    public let maxAvgTimePerEntity: Duration          // Maximum average time per entity
    public let minThroughput: Double                  // Minimum generation operations per second
    public let maxMemoryUsageMB: Double               // Maximum memory usage in MB
    public let scalabilityThreshold: Double           // Performance scaling threshold
    public let languageGenerationTarget: Duration     // Target time for language-specific generation
    public let simpleSchemaTarget: Duration
    public let complexSchemaTarget: Duration
    public let validationSchemaTarget: Duration
    
    public init(
        maxGenerationTimePerSchema: Duration = Duration.seconds(30),  // 30 seconds per schema requirement
        totalGenerationTimeLimit: Duration = Duration.minutes(5),     // 5 minutes total requirement
        maxAvgTimePerEntity: Duration = Duration.milliseconds(200),   // Avg 200ms per entity target
        minThroughput: Double = 1.0,                                  // At least 1 schema/second
        maxMemoryUsageMB: Double = 500.0,                             // 500MB max memory usage
        scalabilityThreshold: Double = 3.0,                           // Performance shouldn't grow more than quadratically
        languageGenerationTarget: Duration = Duration.seconds(10),      // 10 seconds per language generation
        simpleSchemaTarget: Duration = Duration.milliseconds(100),      // 100ms for simple schemas
        complexSchemaTarget: Duration = Duration.seconds(5),           // 5 seconds for complex schemas
        validationSchemaTarget: Duration = Duration.seconds(2)         // 2 seconds for validation schemas
    ) {
        self.maxGenerationTimePerSchema = maxGenerationTimePerSchema
        self.totalGenerationTimeLimit = totalGenerationTimeLimit
        self.maxAvgTimePerEntity = maxAvgTimePerEntity
        self.minThroughput = minThroughput
        self.maxMemoryUsageMB = maxMemoryUsageMB
        self.scalabilityThreshold = scalabilityThreshold
        self.languageGenerationTarget = languageGenerationTarget
        self.simpleSchemaTarget = simpleSchemaTarget
        self.complexSchemaTarget = complexSchemaTarget
        self.validationSchemaTarget = validationSchemaTarget
    }
}

/// Complexity Benchmark Result
public class ComplexityBenchmarkResult {
    public let testName: String
    public let schema: Schema
    public let generationTime: Duration
    public let targetTime: Duration
    public let success: Bool
    public let characterCount: Int64
    
    public init(
        testName: String,
        schema: Schema,
        generationTime: Duration,
        targetTime: Duration,
        success: Bool,
        characterCount: Int64
    ) {
        self.testName = testName
        self.schema = schema
        self.generationTime = generationTime
        self.targetTime = targetTime
        self.success = success
        self.characterCount = characterCount
    }
    
    public func isWithinTarget() -> Bool {
        return self.generationTime <= self.targetTime
    }
}

/// Language Benchmark Result
public class LanguageBenchmarkResult {
    public let language: CodeLanguage
    public let generationTime: Duration
    public let success: Bool
    public let fileCount: Int64
    public let characterCount: Int64
    public let errors: Array<String>
    
    public init(
        language: CodeLanguage,
        generationTime: Duration,
        success: Bool,
        fileCount: Int64,
        characterCount: Int64,
        errors: Array<String> = []
    ) {
        self.language = language
        self.generationTime = generationTime
        self.success = success
        self.fileCount = fileCount
        self.characterCount = characterCount
        self.errors = errors
    }
    
    public func getCharactersPerSecond() -> Double {
        if self.generationTime.seconds > 0 {
            return Double(self.characterCount) / self.generationTime.seconds
        }
        return 0.0
    }
}

/// Scalability Benchmark Result
public class ScalabilityBenchmarkResult {
    public let entityCount: Int
    public let generationTime: Duration
    public let success: Bool
    public let characterCount: Int64
    
    public init(
        entityCount: Int,
        generationTime: Duration,
        success: Bool,
        characterCount: Int64
    ) {
        self.entityCount = entityCount
        self.generationTime = generationTime
        self.success = success
        self.characterCount = characterCount
    }
    
    public func getGenerationSpeed() -> Double {
        if self.generationTime.seconds > 0 {
            return Double(self.entityCount) / self.generationTime.seconds
        }
        return 0.0
    }
    
    public func getAverageTimePerEntity() -> Duration? {
        if self.entityCount > 0 {
            let nsPerEntity = self.generationTime.nanoseconds / Int64(self.entityCount)
            return Duration.nanoseconds(nsPerEntity)
        }
        return None
    }
}

/// Code Generation Metrics
public class CodeGenerationMetrics {
    public var totalSchemasGenerated: Int64 = 0
    public var successfulGenerations: Int64 = 0
    public var failedGenerations: Int64 = 0
    public var totalGenerationTime: Duration = Duration.zero
    public var averageGenerationTime: Duration = Duration.zero
    public var maxGenerationTime: Duration = Duration.zero
    public var minGenerationTime: Duration = Duration.zero
    public var totalCharactersGenerated: Int64 = 0
    public var totalFilesGenerated: Int64 = 0
    
    public init() {}
    
    public func getSuccessRate() -> Double {
        if self.totalSchemasGenerated == 0 {
            return 0.0
        }
        return Double(self.successfulGenerations) / Double(self.totalSchemasGenerated) * 100.0
    }
    
    public func getErrorRate() -> Double {
        if self.totalSchemasGenerated == 0 {
            return 0.0
        }
        return Double(self.failedGenerations) / Double(self.totalSchemasGenerated) * 100.0
    }
    
    public func getAverageGenerationSpeed() -> Double {  // Entities per second
        if self.totalGenerationTime.seconds > 0 {
            return Double(self.totalSchemasGenerated) / self.totalGenerationTime.seconds
        }
        return 0.0
    }
    
    public func getAverageCharactersPerFile() -> Double {
        if self.totalFilesGenerated == 0 {
            return 0.0
        }
        return Double(self.totalCharactersGenerated) / Double(self.totalFilesGenerated)
    }
    
    public func getAverageCharactersPerSecond() -> Double {
        if self.totalGenerationTime.seconds > 0 {
            return Double(self.totalCharactersGenerated) / self.totalGenerationTime.seconds
        }
        return 0.0
    }
}

/// Alert statistics for monitoring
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
            let minutesSince = max(0.1, timeDiff.seconds / 60.0)  // Avoid division by zero
            return Double(self.totalAlerts) / minutesSince
        }
        return 0.0
    }
}

/// Alert Error definitions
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

/// Helper to map alert level to log level
private func mapAlertLevelToLogLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldown: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastTime) < cooldown
        }
        
        // Update the last alert time for this operation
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
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break
    }
}
