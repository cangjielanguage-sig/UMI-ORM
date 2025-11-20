// Contract test for schema validation
// Tests that the schema validation functionality meets contract requirements

func testSchemaValidationContract() {
    // Test that schema validator can validate a basic Prisma-compatible schema
    var basicSchema = """
    datasource db {
      provider = "postgresql"
      url      = env("DATABASE_URL")
    }

    generator client {
      provider = "prisma-client-js"
    }

    model User {
      id    Int     @id @default(autoincrement())
      email String  @unique
      name  String?
    }
    """
    
    // Create a schema definition from the content
    var parser = new SchemaParser()
    var schemaDef = parser.parseSchemaContent(basicSchema, "test_schema.prisma")
    
    assert(schemaDef != null, "Schema parser should be able to parse basic Prisma schema")
    
    // Validate the schema
    var validator = new SchemaValidator()
    var result = validator.validateSchema(schemaDef!)
    
    // Check that validation passes for valid schema
    assert(result.isValid(), "Valid Prisma schema should pass validation")
    
    // Test with an invalid schema
    var invalidSchema = """
    model User {
      id    Int     @invalidAttribute
    }
    """
    
    var invalidSchemaDef = parser.parseSchemaContent(invalidSchema, "invalid_schema.prisma")
    if (invalidSchemaDef != null) {
        var invalidResult = validator.validateSchema(invalidSchemaDef)
        // Schema with invalid attributes should fail validation
        assert(!invalidResult.isValid(), "Invalid schema should not pass validation")
    }
    
    console.log("✓ Schema validation contract tests passed")
}

func main() {
    testSchemaValidationContract()
    console.log("All contract tests for schema validation completed successfully")
}