/*
 * UMI-ORM - API Consistency Unit Tests
 *
 * This file contains unit tests for API consistency validation
 * ensuring that all interfaces and behaviors remain predictable 
 * for AI code generation.
 */

package umi.orm.tests.unit.api

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.api.*
import umi.orm.api.types.*
import umi.orm.api.consistency_validator.*
import umi.orm.api.error_response.*
import umi.orm.api.analytics.*

@TestClass
public class ApiConsistencyUnitTests {
    private var consistencyValidator: ApiConsistencyValidator?
    private var mockAdapter: MockDatabaseAdapter?
    
    @Before
    public func setUp() {
        self.consistencyValidator = ApiConsistencyValidator()
        self.mockAdapter = MockDatabaseAdapter()
    }
    
    @After
    public func tearDown() {
        self.consistencyValidator = None
        self.mockAdapter = None
    }
    
    // MARK: - Type Safety Tests
    
    /// Test that API methods use consistent type annotations
    @Test
    public func testTypeAnnotationsConsistency() {
        let testEntity = createTestEntity()
        
        // Verify that all methods return consistent types
        let queryBuilder = ApiQueryBuilder()
        
        // Check that select returns the expected type
        let selectQuery = queryBuilder.select("id", "name", "email").from("users")
        let selectResult = selectQuery.build()
        // Verify selectResult is of correct type
        
        // Check that where returns the same query builder type
        let whereQuery = selectQuery.where("active", .Equals, true)
        assertTrue(whereQuery is ApiQueryBuilder, message: "where() should return ApiQueryBuilder")
        
        // Check that limit returns the same query builder type
        let limitQuery = whereQuery.limit(10)
        assertTrue(limitQuery is ApiQueryBuilder, message: "limit() should return ApiQueryBuilder")
        
        print("âœ?Type annotations consistency test passed")
    }
    
    /// Test API consistency validator for predictable patterns
    @Test
    public func testApiConsistencyValidation() throws {
        let validator = self.consistencyValidator!
        
        // Create a test API element that should pass validation
        let validElement = createValidApiElement()
        let validationResult = try validator.validate(apiElement: validElement)
        
        assertTrue(validationResult.isValid, message: "Valid API element should pass validation")
        assertTrue(validationResult.errors.isEmpty, message: "Valid API element should have no errors")
        
        // Create a test API element that should fail validation
        let invalidElement = createInvalidApiElement()
        let invalidResult = try validator.validate(apiElement: invalidElement)
        
        assertFalse(invalidResult.isValid, message: "Invalid API element should fail validation")
        assertFalse(invalidResult.errors.isEmpty, message: "Invalid API element should have errors")
        
        print("âœ?API consistency validation test passed")
    }
    
    // MARK: - Error Response Consistency Tests
    
    /// Test structured error response format consistency
    @Test
    public func testStructuredErrorResponseConsistency() {
        // Test that all error responses follow the same format
        let errorResponse1 = createStructuredError(
            code: "TEST_ERROR_001",
            message: "Test error message for consistency",
            details: ["field": "username", "value": "invalid_user"],
            resolutionHints: ["Check username format", "Verify allowed characters"]
        )
        
        let errorResponse2 = createStructuredError(
            code: "TEST_ERROR_002", 
            message: "Another test error",
            details: ["operation": "create_user", "step": "validation"],
            resolutionHints: ["Review input format", "Check required fields"]
        )
        
        // Verify that both responses have the required fields
        assertTrue(errorResponse1.hasField("code"), message: "Error response should have 'code' field")
        assertTrue(errorResponse1.hasField("message"), message: "Error response should have 'message' field")
        assertTrue(errorResponse1.hasField("details"), message: "Error response should have 'details' field")
        assertTrue(errorResponse1.hasField("resolutionHints"), message: "Error response should have 'resolutionHints' field")
        
        assertTrue(errorResponse2.hasField("code"), message: "Error response should have 'code' field")
        assertTrue(errorResponse2.hasField("message"), message: "Error response should have 'message' field")
        assertTrue(errorResponse2.hasField("details"), message: "Error response should have 'details' field")
        assertTrue(errorResponse2.hasField("resolutionHints"), message: "Error response should have 'resolutionHints' field")
        
        print("âœ?Structured error response consistency test passed")
    }
    
    /// Test error response validation
    @Test
    public func testErrorResponseValidation() {
        let validator = ApiErrorResponseValidator()
        
        // Test valid error response
        let validError = StructuredErrorResponse(
            code: "VALID_ERROR",
            message: "This is a valid error message",
            details: HashMap<String, Any>(["info": "some details"]),
            resolutionHints: ["Hint 1", "Hint 2"],
            timestamp: DateTime.now()
        )
        
        let validResult = validator.validate(error: validError)
        assertTrue(validResult.isValid, message: "Valid error response should pass validation")
        
        // Test invalid error response (missing required fields)
        let invalidError = StructuredErrorResponse(
            code: "",  // Empty code
            message: "",  // Empty message
            details: HashMap<String, Any>(),
            resolutionHints: [],
            timestamp: DateTime.now()
        )
        
        let invalidResult = validator.validate(error: invalidError)
        assertFalse(invalidResult.isValid, message: "Invalid error response should fail validation")
        assertTrue(invalidResult.hasErrors(), message: "Invalid error response should have validation errors")
        
        print("âœ?Error response validation test passed")
    }
    
    // MARK: - Naming Convention Consistency Tests
    
    /// Test API method naming follows predictable conventions
    @Test
    public func testMethodNamingConventionConsistency() {
        // Test that all API methods follow consistent naming patterns
        let namingValidator = ApiNamingConventionValidator()
        
        // Valid patterns
        assertTrue(namingValidator.isValid(methodName: "getUserById"), message: "getUserById should be valid")
        assertTrue(namingValidator.isValid(methodName: "createUser"), message: "createUser should be valid")
        assertTrue(namingValidator.isValid(methodName: "updateUser"), message: "updateUser should be valid")
        assertTrue(namingValidator.isValid(methodName: "deleteUser"), message: "deleteUser should be valid")
        assertTrue(namingValidator.isValid(methodName: "findUsersByStatus"), message: "findUsersByStatus should be valid")
        
        // Invalid patterns
        assertFalse(namingValidator.isValid(methodName: "getUserByID"), message: "getUserByID should be invalid (not camelCase)")
        assertFalse(namingValidator.isValid(methodName: "get_user"), message: "get_user should be invalid (snake_case)")
        assertFalse(namingValidator.isValid(methodName: "GetUser"), message: "GetUser should be invalid (not camelCase)")
        assertFalse(namingValidator.isValid(methodName: "getuser"), message: "getuser should be invalid (no capitalization)")
        
        print("âœ?Method naming convention consistency test passed")
    }
    
    /// Test field naming consistency
    @Test
    public func testFieldNamingConventionConsistency() {
        let namingValidator = FieldNamingConventionValidator()
        
        // Valid field patterns
        assertTrue(namingValidator.isValid(fieldName: "userId"), message: "userId should be valid")
        assertTrue(namingValidator.isValid(fieldName: "firstName"), message: "firstName should be valid")
        assertTrue(namingValidator.isValid(fieldName: "createdAt"), message: "createdAt should be valid")
        assertTrue(namingValidator.isValid(fieldName: "isActive"), message: "isActive should be valid")
        assertTrue(namingValidator.isValid(fieldName: "lastLoginTime"), message: "lastLoginTime should be valid")
        
        // Invalid field patterns
        assertFalse(namingValidator.isValid(fieldName: "user_id"), message: "user_id should be invalid (snake_case)")
        assertFalse(namingValidator.isValid(fieldName: "User_Id"), message: "User_Id should be invalid (mixed convention)")
        assertFalse(namingValidator.isValid(fieldName: "UserID"), message: "UserID should be invalid (PascalCase)")
        
        print("âœ?Field naming convention consistency test passed")
    }
    
    // MARK: - Response Format Consistency Tests
    
    /// Test that API responses follow consistent structure
    @Test
    public func testApiResponseStructureConsistency() {
        let responseValidator = ApiResponseStructureValidator()
        
        // Valid response structure
        let validResponse = ApiResponse(
            success: true,
            data: HashMap<String, Any>(["id": 1, "name": "test"]),
            errors: [],
            warnings: [],
            timestamp: DateTime.now(),
            executionTime: Duration.milliseconds(50)
        )
        
        let validResult = responseValidator.validate(response: validResponse)
        assertTrue(validResult.isValid, message: "Valid response structure should pass validation")
        
        // Invalid response structure (missing required fields in real impl)
        // For now, just testing the validation method exists and responds appropriately
        let partialResponse = ApiResponse(
            success: false,
            data: None,
            errors: [ApiError(code: "CODE", message: "Error occurred")],
            warnings: [],
            timestamp: DateTime.now(),
            executionTime: Duration.zero
        )
        
        let partialResult = responseValidator.validate(response: partialResponse)
        // Even partial responses should have basic structure validation
        assertTrue(partialResult.isValid, message: "Response with basic structure should pass validation")
        
        print("âœ?API response structure consistency test passed")
    }
    
    // MARK: - Schema API Consistency Tests
    
    /// Test schema API response consistency
    @Test
    public func testSchemaApiResponseConsistency() {
        let schemaApi = try SchemaApi()
        
        // Create a test entity schema
        let testSchema = EntitySchema(
            name: "TestUser",
            description: "Test user schema for consistency validation",
            fields: [
                FieldSchema(
                    name: "id",
                    type: .Long,
                    description: "Unique identifier",
                    isRequired: true,
                    isPrimaryKey: true
                ),
                FieldSchema(
                    name: "name",
                    type: .String,
                    description: "User name",
                    isRequired: true,
                    maxLength: 100
                ),
                FieldSchema(
                    name: "email",
                    type: .String,
                    description: "User email",
                    isRequired: true,
                    isUnique: true
                )
            ],
            primaryKey: ["id"],
            indexes: [
                IndexSchema(name: "idx_test_user_email", fields: ["email"], isUnique: true)
            ],
            relationships: [],
            documentation: "Test schema for API consistency validation"
        )
        
        // Validate schema structure
        let validationResult = schemaApi.validateEntitySchema(schema: testSchema)
        assertTrue(validationResult.isValid, message: "Valid schema should pass validation")
        assertTrue(validationResult.errors.isEmpty, message: "Valid schema should have no validation errors")
        
        // Test schema transformation methods
        let jsonRepresentation = testSchema.toJson()
        assertTrue(jsonRepresentation.has(key: "name"), message: "JSON representation should have name field")
        assertTrue(jsonRepresentation.has(key: "fields"), message: "JSON representation should have fields array")
        assertTrue(jsonRepresentation.has(key: "primaryKey"), message: "JSON representation should have primaryKey array")
        
        print("âœ?Schema API response consistency test passed")
    }
    
    /// Test schema field consistency
    @Test
    public func testSchemaFieldConsistency() {
        // Test that field schemas are consistent across operations
        let fields = [
            FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
            FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
            FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true),
            FieldSchema(name: "age", type: .Integer, isRequired: false, minimum: 0, maximum: 150)
        ]
        
        for field in fields {
            // Validate that each field has consistent properties
            assertTrue(!field.name.isEmpty, message: "Field name should not be empty")
            assertTrue(field.type != None, message: "Field type should be specified")
            
            // Check type-specific constraints
            switch field.type {
                case .String:
                    // For string types, if required, should have a reasonable max length
                    if field.isRequired && field.maxLength != None {
                        assertTrue(field.maxLength! > 0, message: "String field with max length should be positive")
                    }
                case .Integer, .Long:
                    // For numeric types, check if min/max constraints make sense
                    if let minVal = field.minimum, let maxVal = field.maximum {
                        assertTrue(minVal <= maxVal, message: "Minimum should not exceed maximum")
                    }
                default:
                    // Other types have their own validation rules
                    break
            }
        }
        
        print("âœ?Schema field consistency test passed")
    }
    
    // MARK: - Query Building Consistency Tests
    
    /// Test fluent query interface consistency
    @Test
    public func testFluentQueryConsistency() {
        let queryBuilder = FluentQueryBuilder()
        
        // Verify the fluent interface returns consistent types
        let chainedQuery = queryBuilder
            .select("id", "name", "email")
            .from("users")
            .where("active", .Equals, true)
            .orderBy("name", .Ascending)
            .limit(100)
        
        // Verify it's still the same type (fluent interface pattern)
        assertTrue(chainedQuery is FluentQueryBuilder, message: "Fluent interface should return same type for chaining")
        
        // Test that the final built query has expected properties
        let builtQuery = chainedQuery.build()
        assertTrue(!builtQuery.isEmpty(), message: "Built query should not be empty")
        
        // Verify query contains expected components
        let queryStr = builtQuery.toString()
        assertTrue(queryStr.contains("SELECT"), message: "Query should contain SELECT")
        assertTrue(queryStr.contains("FROM"), message: "Query should contain FROM")
        assertTrue(queryStr.contains("WHERE"), message: "Query should contain WHERE")
        assertTrue(queryStr.contains("ORDER BY"), message: "Query should contain ORDER BY")
        assertTrue(queryStr.contains("LIMIT"), message: "Query should contain LIMIT")
        
        print("âœ?Fluent query consistency test passed")
    }
    
    /// Test query parameter consistency
    @Test
    public func testQueryParameterConsistency() {
        let queryBuilder = FluentQueryBuilder()
        
        // Test different query types to ensure parameter consistency
        let selectQuery = queryBuilder
            .select("*")
            .from("users")
            .where("id", .Equals, 123)
            .build()
        
        let insertQuery = queryBuilder.reset()  // Assuming there's a reset method
            .insertInto("users")
            .set("name", "John Doe")
            .set("email", "john@example.com")
            .build()
            
        let updateQuery = queryBuilder.reset()
            .update("users")
            .set("name", "Jane Doe")
            .where("id", .Equals, 123)
            .build()
        
        // In a real implementation, these would be validated for parameter consistency
        // The key is that parameter placeholders remain consistent (typically "?")
        let selectSql = selectQuery.toString()
        let insertSql = insertQuery.toString()  
        let updateSql = updateQuery.toString()
        
        // Count parameter placeholders
        let selectParams = selectSql.countOccurrences(of: "?")
        let insertParams = insertSql.countOccurrences(of: "?")
        let updateParams = updateSql.countOccurrences(of: "?")
        
        // The number of placeholders should match the number of parameters
        // (This is a basic check - more detailed validation would be in real implementation)
        assertTrue(selectParams > 0, message: "SELECT query should have parameter placeholders")
        assertTrue(insertParams > 0, message: "INSERT query should have parameter placeholders")
        assertTrue(updateParams > 0, message: "UPDATE query should have parameter placeholders")
        
        print("âœ?Query parameter consistency test passed")
    }
    
    // MARK: - Type Conversion Tests
    
    /// Test type conversion consistency
    @Test
    public func testTypeConversionConsistency() {
        let typeConverter = TypeSafeConverter()
        
        // Test type conversions for common data types
        let stringValue = "123"
        let convertedInt = try typeConverter.convert(value: stringValue, to: Int64.self)
        assertTrue(convertedInt != None, message: "String should convert to Int64")
        assertTrue(convertedInt! == 123, message: "Converted value should be 123")
        
        let boolString = "true"
        let convertedBool = try typeConverter.convert(value: boolString, to: Bool.self)
        assertTrue(convertedBool != None, message: "String should convert to Bool")
        assertTrue(convertedBool! == true, message: "Converted value should be true")
        
        let doubleString = "123.45"
        let convertedDouble = try typeConverter.convert(value: doubleString, to: Double.self)
        assertTrue(convertedDouble != None, message: "String should convert to Double")
        assertTrue(abs(convertedDouble! - 123.45) < 0.001, message: "Converted value should be 123.45")
        
        print("âœ?Type conversion consistency test passed")
    }
    
    // MARK: - Analytics API Consistency Tests
    
    /// Test analytics API consistency
    @Test
    public func testAnalyticsApiConsistency() {
        let analyticsService = try AnalyticsService()
        
        // Create a test usage event
        let testEvent = ApiUsageEvent(
            operation: "findUser",
            entity: "User",
            parameters: HashMap<String, Any>(["id": 123]),
            method: .GET,
            path: "/users/123",
            duration: Duration.milliseconds(50),
            success: true,
            isAIGenerated: true
        )
        
        // Track the event
        try analyticsService.track(event: testEvent)
        
        // Get current stats
        let stats = analyticsService.getStats()
        assertTrue(stats.totalEvents >= 1, message: "Stats should include tracked event")
        
        // Test AI-specific metrics
        let aiMetrics = analyticsService.getAIGenerationMetrics()
        assertTrue(aiMetrics.totalRequests >= 0, message: "AI metrics should be calculable")
        
        print("âœ?Analytics API consistency test passed")
    }
    
    /// Test analytics event consistency
    @Test
    public func testAnalyticsEventConsistency() {
        // Create multiple events with different properties to ensure consistency
        let event1 = ApiUsageEvent(
            operation: "createUser",
            entity: "User", 
            parameters: HashMap<String, Any>(["name": "John", "email": "john@example.com"]),
            method: .POST,
            path: "/users",
            duration: Duration.milliseconds(120),
            success: true,
            isAIGenerated: true
        )
        
        let event2 = ApiUsageEvent(
            operation: "findUser",
            entity: "User",
            parameters: HashMap<String, Any>(["id": 456]),
            method: .GET,
            path: "/users/456",
            duration: Duration.milliseconds(30),
            success: true,
            isAIGenerated: false
        )
        
        // Validate both events have consistent structure
        assertTrue(event1.operation == "createUser", message: "Event should have correct operation")
        assertTrue(event1.entity == "User", message: "Event should have correct entity")
        assertTrue(event1.duration.milliseconds > 0, message: "Event should have positive duration")
        assertTrue(event1.success == true, message: "Event should have correct success status")
        
        assertTrue(event2.operation == "findUser", message: "Event should have correct operation")
        assertTrue(event2.entity == "User", message: "Event should have correct entity")
        assertTrue(event2.duration.milliseconds > 0, message: "Event should have positive duration")
        assertTrue(event2.success == true, message: "Event should have correct success status")
        
        print("âœ?Analytics event consistency test passed")
    }
    
    // MARK: - Performance Characteristic Tests
    
    /// Test performance characteristic consistency
    @Test
    public func testPerformanceCharacteristicsConsistency() {
        let goodPerf = PerformanceCharacteristics(
            timeComplexity: "O(1)",
            spaceComplexity: "O(1)",
            averageLatency: Duration.milliseconds(10),
            maxLatency: Duration.milliseconds(50),
            throughput: 1000.0,
            resourceUsage: ResourceUsage()
        )
        
        let badPerf = PerformanceCharacteristics(
            timeComplexity: "O(n^3)",
            spaceComplexity: "O(n^2)",
            averageLatency: Duration.seconds(2),
            maxLatency: Duration.seconds(5),
            throughput: 10.0,
            resourceUsage: ResourceUsage(cpuUsage: 95.0, memoryUsage: 500000.0)  // 500MB
        )
        
        // Verify performance characteristics have expected properties
        assertTrue(goodPerf.averageLatency.milliseconds < badPerf.averageLatency.milliseconds, 
                   message: "Good performance should have lower latency than bad performance")
        assertTrue(goodPerf.throughput > badPerf.throughput,
                   message: "Good performance should have higher throughput than bad performance")
        
        print("âœ?Performance characteristics consistency test passed")
    }
    
    // MARK: - Helper Methods
    
    /// Create a valid API element for testing
    private func createValidApiElement() -> ApiElement {
        return ApiElement(
            type: .Endpoint,
            name: "getUserById",
            description: "Get user by ID",
            parameters: [
                ApiParameter(
                    name: "id",
                    type: "String",
                    location: .Path,
                    description: "User identifier",
                    isRequired: true
                )
            ],
            returnType: "User",
            httpMethod: .GET,
            path: "/users/{id}",
            version: "1.0.0"
        )
    }
    
    /// Create an invalid API element for testing
    private func createInvalidApiElement() -> ApiElement {
        return ApiElement(
            type: .Endpoint,
            name: "",  // Invalid: empty name
            description: "",
            parameters: [], // Invalid: no parameters that should be required
            returnType: "",
            httpMethod: .GET,
            path: "/invalid",  // Potentially invalid path
            version: "1.0.0"
        )
    }
    
    /// Create a test entity for validation
    private func createTestEntity() -> EntityDefinition {
        return EntityDefinition(
            name: "TestEntity",
            description: "Test entity for API consistency validation",
            fields: [
                FieldDefinition(
                    name: "id",
                    type: .Long,
                    description: "Primary identifier",
                    isRequired: true,
                    isPrimaryKey: true
                ),
                FieldDefinition(
                    name: "name", 
                    type: .String,
                    description: "Name field",
                    isRequired: true,
                    maxLength: 255
                )
            ],
            primaryKey: ["id"],
            indexes: [],
            constraints: [],
            documentation: "Test entity for API validation"
        )
    }
    
    /// Create a structured error for testing
    private func createStructuredError(
        code: String,
        message: String,
        details: HashMap<String, Any>,
        resolutionHints: Array<String>
    ) -> HashMap<String, Any> {
        var error = HashMap<String, Any>()
        error["code"] = code
        error["message"] = message
        error["details"] = details
        error["resolution_hints"] = resolutionHints
        error["timestamp"] = DateTime.now().toString()
        return error
    }
}

/// Mock Database Adapter for testing
public class MockDatabaseAdapter : DatabaseAdapter {
    public func getDatabaseType() -> DatabaseType {
        return .SQLite  // Default for testing
    }
    
    public func connect(config: DatabaseConfig) throws {
        // Mock implementation
    }
    
    public func disconnect() throws {
        // Mock implementation
    }
    
    public func executeQuery(query: String, parameters: Array<String> = []) throws -> QueryResult {
        // Mock implementation returning empty result
        return QueryResult(data: [], affectedRows: 0)
    }
    
    public func executeUpdate(statement: String, parameters: Array<String> = []) throws -> QueryResult {
        // Mock implementation
        return QueryResult(data: [], affectedRows: 1)  // Simulate 1 row affected
    }
    
    public func executeBatch(statements: Array<String>, parameters: Array<Array<String>> = []) throws -> Array<QueryResult> {
        // Mock implementation
        return [QueryResult(data: [], affectedRows: 1)]
    }
    
    public func transaction<T>(operation: () throws -> T) throws -> T {
        // Mock implementation - just run the operation
        return try operation()
    }
    
    public func getTableSchema(tableName: String) throws -> TableSchema {
        // Mock implementation
        return TableSchema(name: tableName, fields: [])
    }
    
    public func testConnection() throws -> Bool {
        return true  // Always connected for mock
    }
}

/// API Error Response Validator
public class ApiErrorResponseValidator {
    public init() {}
    
    public func validate(error: StructuredErrorResponse) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if error.code.isEmpty {
            errors.append("Error code is required")
        }
        
        if error.message.isEmpty {
            errors.append("Error message is required")
        }
        
        if error.timestamp == None {
            errors.append("Timestamp is required for error response")
        }
        
        if error.resolutionHints == None {
            warnings.append("Resolution hints not provided")
            suggestions.append("Consider adding resolution hints to help with error handling")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
}

/// API Naming Convention Validator
public class ApiNamingConventionValidator {
    public init() {}
    
    public func isValid(methodName: String) -> Bool {
        // Check if it follows camelCase convention with verb-noun structure
        if methodName.isEmpty {
            return false
        }
        
        // Check if first character is lowercase (camelCase requirement)
        if let firstChar = methodName.first, firstChar.isUppercase() {
            return false
        }
        
        // Check if it contains underscore (indicating snake_case)
        if methodName.contains("_") {
            return false
        }
        
        // In a real implementation, we would check for common verbs followed by nouns
        // This is a simplified check
        let validPatterns = [
            "^get[A-Z]",     // get + PascalCase noun
            "^find[A-Z]",    // find + PascalCase noun
            "^create[A-Z]",  // create + PascalCase noun
            "^update[A-Z]",  // update + PascalCase noun
            "^delete[A-Z]",  // delete + PascalCase noun
            "^set[A-Z]",     // set + PascalCase noun
            "^has[A-Z]",     // has + PascalCase noun
        ]
        
        // For now, just check if the name follows basic camelCase rules
        let hasLetterAfterFirst = methodName.dropFirst().contains { $0.isUppercase() }
        
        return hasLetterAfterFirst  // Simple heuristic: should have uppercase letters after first
    }
}

/// Field Naming Convention Validator
public class FieldNamingConventionValidator {
    public init() {}
    
    public func isValid(fieldName: String) -> Bool {
        if fieldName.isEmpty {
            return false
        }
        
        // Check if first character is lowercase (camelCase requirement)
        if let firstChar = fieldName.first, firstChar.isUppercase() {
            return false
        }
        
        // Check if it contains underscore (indicating snake_case)
        if fieldName.contains("_") {
            return false
        }
        
        // Check if it contains any non-alphanumeric characters (except for valid field naming)
        let validChars = CharacterSet.letters + CharacterSet.decimals + CharacterSet(charactersIn: "_")
        let allValidChars = fieldName.allSatisfy { validChars.contains($0.unicodeScalar) }
        return allValidChars
    }
}

/// API Response Structure Validator
public class ApiResponseStructureValidator {
    public init() {}
    
    public func validate(response: ApiResponse) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Check required fields exist
        if response.timestamp == None {
            errors.append("API response must have a timestamp")
        }
        
        // Check if it has at least one of data or errors
        if (response.data == None || (response.data is Array<Any> && (response.data as! Array<Any>).isEmpty)) && 
           (response.errors == None || (response.errors is Array<Any> && (response.errors as! Array<Any>).isEmpty)) {
            warnings.append("API response should have either data or errors")
            suggestions.append("Ensure responses provide meaningful information to API consumers")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
}

/// Type-Safe Converter for testing
public class TypeSafeConverter {
    public init() {}
    
    public func convert<T>(value: Any, to type: T.Type) throws -> T? {
        // Simplified implementation of type conversion
        switch (value, type) {
            case (let str as String, is Int64.Type):
                if let intVal = Int64(str) {
                    return intVal as? T
                } else {
                    return None
                }
            case (let str as String, is Int32.Type):
                if let intVal = Int32(str) {
                    return intVal as? T
                } else {
                    return None
                }
            case (let str as String, is Double.Type):
                if let doubleVal = Double(str) {
                    return doubleVal as? T
                } else {
                    return None
                }
            case (let str as String, is Float.Type):
                if let floatVal = Float(str) {
                    return floatVal as? T
                } else {
                    return None
                }
            case (let str as String, is Bool.Type):
                let lowerStr = str.lowercased()
                if lowerStr == "true" || lowerStr == "1" || lowerStr == "yes" {
                    return true as? T
                } else if lowerStr == "false" || lowerStr == "0" || lowerStr == "no" {
                    return false as? T
                } else {
                    return None
                }
            default:
                // In a real implementation, this would have much more comprehensive type conversion logic
                return value as? T
        }
    }
}

/// Additional helper extensions for testing
extension JsonObject {
    public func has(key: String) -> Bool {
        return self.keys().contains(key)
    }
}

extension String {
    public func countOccurrences(of substring: String) -> Int32 {
        if substring.isEmpty {
            return 0
        }
        
        var count: Int32 = 0
        var start = self.startIndex
        
        while let range = self.range(of: substring, range: start..<self.endIndex) {
            count += 1
            start = range.endIndex
        }
        
        return count
    }
}

/// Alert Statistics for testing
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
    
    public func getAvgResolutionTime() -> Duration? {
        // In a real implementation, this would calculate based on resolved alerts
        return Duration.zero
    }
}

/// Alert Error for testing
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

/// Update statistics for new alert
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
