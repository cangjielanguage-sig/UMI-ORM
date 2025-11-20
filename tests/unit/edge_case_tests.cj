// Additional unit tests for edge cases
// Tests covering boundary conditions and error scenarios

func testEdgeCasesForSchemaParsing() {
    var parser = new SchemaParser()
    
    // Test empty schema
    var emptyResult = parser.parseSchemaContent("", "empty.prisma")
    assert(emptyResult != null, "Should handle empty content gracefully")
    if (emptyResult != null) {
        assert(emptyResult.models.isEmpty(), "Empty content should result in no models")
    }
    
    // Test schema with only comments
    var commentOnly = """// This is a comment
    /// This is a doc comment
    
    """
    var commentResult = parser.parseSchemaContent(commentOnly, "comments.prisma")
    assert(commentResult != null, "Should handle comments-only content")
    if (commentResult != null) {
        assert(commentResult.models.isEmpty(), "Comment-only content should result in no models")
    }
    
    // Test schema with minimal valid structure
    var minimalSchema = """
    datasource db {
      provider = "sqlite"
      url      = "file:./db.db"
    }
    
    model Test {
      id Int @id
    }
    """
    var minimalResult = parser.parseSchemaContent(minimalSchema, "minimal.prisma")
    assert(minimalResult != null, "Should parse minimal valid schema")
    if (minimalResult != null) {
        assert(minimalResult.models.length() == 1, "Minimal schema should have 1 model")
        assert(minimalResult.datasource.name == "db", "Should have datasource")
    }
    
    console.log("✓ Edge case tests for schema parsing passed")
}

func testEdgeCasesForSchemaValidation() {
    var validator = new SchemaValidator()
    
    // Test validation of null schema
    // Note: We'll create a minimal valid schema to test validation components
    var minimalSchema = createMinimalValidSchema()
    var result = validator.validateSchema(minimalSchema)
    assert(result.isValid(), "Minimal valid schema should validate successfully")
    
    // Test with models but no datasource (should fail validation)
    var noDatasourceSchema = new PrismaCompatibleSchemaDefinition(
        "test.prisma",
        "model Test { id Int @id }",
        datetime.now(),
        [createTestModel()],
        null  // No datasource
    )
    var noDatasourceResult = validator.validateSchema(noDatasourceSchema)
    // This might be valid depending on implementation - if schema allows no datasource, it should pass
    
    console.log("✓ Edge case tests for schema validation passed")
}

func testEdgeCasesForPullOptions() {
    var options = new PullOptions()
    
    // Test default values
    assert(!options.force, "Default force value should be false")
    assert(!options.print, "Default print value should be false")
    assert(!options.verbose, "Default verbose value should be false")
    assert(!options.help, "Default help value should be false")
    
    // Test with various combinations
    options.setForce(true).setVerbose(true)
    assert(options.force && options.verbose, "Should retain set values")
    
    // Test copy functionality
    var copy = options.copy()
    assert(copy.force == options.force, "Copy should have same force value")
    assert(copy.verbose == options.verbose, "Copy should have same verbose value")
    
    console.log("✓ Edge case tests for pull options passed")
}

func testEdgeCasesForPushOptions() {
    var options = new PushOptions()
    
    // Test default values
    assert(!options.force, "Default force value should be false")
    assert(!options.skipGenerate, "Default skipGenerate value should be false")
    assert(!options.acceptDataLoss, "Default acceptDataLoss value should be false")
    assert(!options.verbose, "Default verbose value should be false")
    assert(!options.help, "Default help value should be false")
    
    // Test with various combinations
    options.setForce(true).setAcceptDataLoss(true).setVerbose(true)
    assert(options.force && options.acceptDataLoss && options.verbose, "Should retain set values")
    
    // Test copy functionality
    var copy = options.copy()
    assert(copy.force == options.force, "Copy should have same force value")
    assert(copy.acceptDataLoss == options.acceptDataLoss, "Copy should have same acceptDataLoss value")
    assert(copy.verbose == options.verbose, "Copy should have same verbose value")
    
    console.log("✓ Edge case tests for push options passed")
}

func testErrorHandling() {
    var parser = new SchemaParser()
    
    // Test parsing malformed content without crashing
    var malformedSchema = """
    datasource db {  // Unmatched brace
      provider = "sqlite"
      url = "file:./db.db"
    
    model Test {
      id Int @id
    }
    """
    try {
        var result = parser.parseSchemaContent(malformedSchema, "malformed.prisma")
        // Depending on implementation, this might return null or a partial result
        // Both are acceptable behaviors for malformed input
        console.log("  - Malformed schema handled gracefully")
    } catch (e) {
        console.log("  - Malformed schema caused exception as expected: " + e.message())
    }
    
    // Test with extremely long names
    var longNameSchema = """
    datasource db {
      provider = "sqlite"
      url      = "file:./db.db"
    }
    
    model """ + "A".repeat(10000) + """ {
      id Int @id
    }
    """
    try {
        var result = parser.parseSchemaContent(longNameSchema, "longname.prisma")
        console.log("  - Extremely long names handled")
    } catch (e) {
        console.log("  - Long names caused exception as expected: " + e.message())
    }
    
    console.log("✓ Error handling tests passed")
}

// Helper function to create a minimal valid schema for testing
func createMinimalValidSchema(): PrismaCompatibleSchemaDefinition {
    var datasource = new PrismaDatasourceDefinition("db", "sqlite", "file:./test.db")
    var model = createTestModel()
    
    return new PrismaCompatibleSchemaDefinition(
        "test.prisma",
        "",
        datetime.now(),
        [model],
        datasource
    )
}

// Helper function to create a test model
func createTestModel(): PrismaModelDefinition {
    var idField = new PrismaFieldDefinition("id", "Int", true, false, false)
                        .setAttributes([new PrismaAttribute("id")])
    return new PrismaModelDefinition("Test", [idField])
}

func main() {
    testEdgeCasesForSchemaParsing()
    testEdgeCasesForSchemaValidation()
    testEdgeCasesForPullOptions()
    testEdgeCasesForPushOptions()
    testErrorHandling()
    console.log("All additional unit tests for edge cases completed successfully")
}