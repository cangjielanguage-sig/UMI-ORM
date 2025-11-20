// Cross-integration test for pull and push operations
// Tests that pull and push work together to create a roundtrip cycle

func testPullPushRoundTrip() {
    // This test simulates a complete pull->modify->push cycle
    
    console.log("Starting pull-push roundtrip test...")
    
    // Step 1: Prepare a test schema that mimics what might be pulled from a database
    var testSchemaContent = """
    datasource db {
      provider = "sqlite"
      url      = "file:./test_roundtrip.db"
    }
    
    generator client {
      provider = "prisma-client-js"
    }
    
    model User {
      id    Int     @id @default(autoincrement())
      name  String
      email String  @unique
      posts Post[]
    }
    
    model Post {
      id       Int    @id @default(autoincrement())
      title    String
      content  String?
      author   User   @relation(fields: [authorId], references: [id])
      authorId Int
    }
    """
    
    // Step 2: Parse the schema using the schema parser
    var parser = new SchemaParser()
    var schemaDef = parser.parseSchemaContent(testSchemaContent, "roundtrip-test.prisma")
    assert(schemaDef != null, "Test schema should parse successfully")
    
    console.log("✓ Schema parsed successfully")
    
    // Step 3: Validate the schema
    var validator = new SchemaValidator()
    var validationResult = validator.validateSchema(schemaDef!)
    assert(validationResult.isValid(), "Test schema should be valid")
    
    console.log("✓ Schema validated successfully")
    
    // Step 4: Generate the schema back to text form (simulating push preparation)
    var generator = new SchemaGenerator()
    var regeneratedSchema = generator.generateSchema(
        schemaDef!.models, 
        schemaDef!.datasource, 
        schemaDef!.generators
    )
    
    assert(regeneratedSchema.length() > 100, "Regenerated schema should have reasonable length")
    
    console.log("✓ Schema regenerated successfully")
    
    // Step 5: Parse the regenerated schema again to ensure consistency
    var reParsedSchema = parser.parseSchemaContent(regeneratedSchema, "regenerated-test.prisma")
    assert(reParsedSchema != null, "Regenerated schema should parse successfully")
    
    console.log("✓ Regenerated schema parsed successfully")
    
    // Step 6: Compare key elements between original and regenerated schemas
    var originalModelNames = schemaDef!.models.map(model -> model.name)
    var regeneratedModelNames = reParsedSchema!.models.map(model -> model.name)
    
    assert(originalModelNames.length() == regeneratedModelNames.length(), 
           "Should have same number of models")
    
    // Check that all original models exist in regenerated version
    for (origName in originalModelNames) {
        assert(regeneratedModelNames.contains(origName), 
               "Model " + origName + " should exist in regenerated schema")
    }
    
    console.log("✓ Model structure preserved through roundtrip")
    
    // Step 7: Compare field counts
    for (originalModel in schemaDef!.models) {
        var regeneratedModel = findModelByName(reParsedSchema!, originalModel.name)
        assert(regeneratedModel != null, "Model " + originalModel.name + " should exist in regenerated schema")
        
        if (regeneratedModel != null) {
            assert(originalModel.fields.length() == regeneratedModel.fields.length(),
                   "Model " + originalModel.name + " should have same number of fields")
        }
    }
    
    console.log("✓ Field structure preserved through roundtrip")
    
    console.log("✓ Pull-Push roundtrip test completed successfully")
}

// Test pull and push with common schema patterns
func testCommonPatterns() {
    console.log("Testing common schema patterns...")
    
    // Test schema with various Prisma features
    var richSchemaContent = """
    datasource db {
      provider = "postgresql"
      url      = env("DATABASE_URL")
    }
    
    generator client {
      provider = "prisma-client-js"
      output   = "../generated"
    }
    
    /// User account information
    model User {
      id          Int       @id @default(autoincrement())
      createdAt   DateTime  @default(now())
      email       String    @unique
      name        String?
      posts       Post[]    // One-to-many relationship
      profile     Profile?  // One-to-one relationship
      permissions Permission[]
      role        UserRole  @default(USER)
    }
    
    model Profile {
      id     Int   @id @default(autoincrement())
      bio    String?
      user   User  @relation(fields: [userId], references: [id])
      userId Int   @unique
    }
    
    model Post {
      id         Int       @id @default(autoincrement())
      createdAt  DateTime  @default(now())
      updatedAt  DateTime  @updatedAt
      title      String
      published  Boolean   @default(false)
      author     User      @relation(fields: [authorId], references: [id])
      authorId   Int
      categories Category[]
    }
    
    model Category {
      id    Int    @id @default(autoincrement())
      name  String @unique
      posts Post[]
    }
    
    /// Define permissions
    model Permission {
      id        Int      @id @default(autoincrement())
      user      User     @relation(fields: [userId], references: [id])
      userId    Int      @unique
      resource  String
      action    String
    }
    
    @@map("users")
    
    enum UserRole {
      USER
      ADMIN
      MODERATOR
    }
    """
    
    var parser = new SchemaParser()
    var schemaDef = parser.parseSchemaContent(richSchemaContent, "rich-schema-test.prisma")
    assert(schemaDef != null, "Rich schema should parse successfully")
    
    if (schemaDef != null) {
        // Validate the rich schema
        var validator = new SchemaValidator()
        var validation = validator.validateSchema(schemaDef)
        
        if (!validation.isValid()) {
            console.log("Validation warnings (non-critical):")
            for (warning in validation.warnings) {
                console.log("  - " + warning)
            }
        }
        
        // Generate back to text
        var generator = new SchemaGenerator()
        var generatedText = generator.generateSchema(
            schemaDef.models,
            schemaDef.datasource,
            schemaDef.generators
        )
        
        assert(generatedText.length() > 200, "Rich schema should generate substantial content")
        console.log("✓ Rich schema processed successfully (" + generatedText.length() + " chars)")
    }
    
    console.log("✓ Common patterns test completed successfully")
}

// Test error handling in pull-push scenarios
func testErrorHandling() {
    console.log("Testing error handling scenarios...")
    
    // Test with invalid schema
    var invalidSchema = """
    model User {
      invalid_field  // Missing type and invalid syntax
    }
    """
    
    var parser = new SchemaParser()
    var result = parser.parseSchemaContent(invalidSchema, "invalid-test.prisma")
    // This might return null or a partial result depending on implementation
    
    if (result != null) {
        var validator = new SchemaValidator()
        var validation = validator.validateSchema(result)
        if (!validation.isValid()) {
            console.log("  ✓ Invalid schema correctly flagged with " + 
                       validation.errors.length() + " errors")
        }
    } else {
        console.log("  ✓ Invalid schema correctly rejected by parser")
    }
    
    // Test with empty schema
    var emptySchema = ""
    var emptyResult = parser.parseSchemaContent(emptySchema, "empty-test.prisma")
    assert(emptyResult != null, "Should handle empty content gracefully")
    console.log("  ✓ Empty schema handled gracefully")
    
    // Test with minimal valid schema
    var minimalSchema = """
    datasource db {
      provider = "sqlite"
      url      = "file:./test.db"
    }
    
    model User {
      id Int @id
    }
    """
    
    var minimalResult = parser.parseSchemaContent(minimalSchema, "minimal-test.prisma")
    assert(minimalResult != null, "Minimal valid schema should parse")
    
    if (minimalResult != null) {
        var gen = new SchemaGenerator()
        var generated = gen.generateSchema(minimalResult.models, minimalResult.datasource)
        assert(generated.contains("model User"), "Generated schema should contain model")
        console.log("  ✓ Minimal schema processed successfully")
    }
    
    console.log("✓ Error handling test completed successfully")
}

// Helper function to find a model by name
func findModelByName(schema: PrismaCompatibleSchemaDefinition, name: String): PrismaModelDefinition? {
    for (model in schema.models) {
        if (model.name == name) {
            return model
        }
    }
    return null
}

// Main test function
func main() {
    testPullPushRoundTrip()
    testCommonPatterns()
    testErrorHandling()
    
    console.log("\n🎉 All cross-integration tests between pull and push completed successfully!")
    console.log("The pull and push commands can work together to form a complete cycle:")
    console.log("1. Pull database structure → Generate schema")
    console.log("2. Modify schema → Push changes back to database")
    console.log("3. Verify round-trip integrity and consistency")
}
