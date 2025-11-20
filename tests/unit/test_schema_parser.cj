// Unit test for Prisma-compatible schema parsing
// Tests that the schema parser correctly handles Prisma-compatible schema files

func testPrismaSchemaParser() {
    // Test that the parser can handle the basic Prisma schema structure
    var prismaSchema = """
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
    
    var parser = new SchemaParser()
    var schemaDef = parser.parseSchemaContent(prismaSchema, "test_schema.prisma")
    
    assert(schemaDef != null, "Schema parser should handle valid Prisma schema")
    
    if (schemaDef != null) {
        // Check that the schema has expected components
        assert(schemaDef.datasource.name == "db", "Datasource should be named 'db'")
        assert(schemaDef.datasource.provider == "postgresql", "Datasource provider should be 'postgresql'")
        
        // Check for models
        assert(schemaDef.models.length() == 2, "Schema should contain 2 models")
        
        // Find the User model
        var userModel = findModelByName(schemaDef, "User")
        assert(userModel != null, "User model should be found")
        
        if (userModel != null) {
            // Check fields
            assert(userModel.fields.length() >= 3, "User model should have at least 3 fields")
            
            var idField = findFieldByName(userModel, "id")
            assert(idField != null, "id field should be found")
            
            var emailField = findFieldByName(userModel, "email")
            assert(emailField != null, "email field should be found")
            assert(emailField!.isUnique, "email field should have unique attribute")
            
            var nameField = findFieldByName(userModel, "name")
            assert(nameField != null, "name field should be found")
            assert(nameField!.isOptional, "name field should be optional")
        }
        
        // Find the Post model
        var postModel = findModelByName(schemaDef, "Post")
        assert(postModel != null, "Post model should be found")
        
        if (postModel != null) {
            var authorField = findFieldByName(postModel, "author")
            assert(authorField != null, "author field should be found")
        }
    }
    
    console.log("✓ Prisma-compatible schema parsing tests passed")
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

// Helper function to find a field by name
func findFieldByName(model: PrismaModelDefinition, name: String): PrismaFieldDefinition? {
    for (field in model.fields) {
        if (field.name == name) {
            return field
        }
    }
    return null
}

// Test edge cases
func testEdgeCases() {
    // Test empty schema
    var emptySchema = ""
    var parser = new SchemaParser()
    var result = parser.parseSchemaContent(emptySchema, "empty_schema.prisma")
    // Result might be null for empty content, which is acceptable
    
    // Test schema with only comments
    var commentSchema = """
    /// This is a comment
    // Another comment
    """
    var commentResult = parser.parseSchemaContent(commentSchema, "comment_schema.prisma")
    // Should handle gracefully
    
    // Test minimal schema
    var minimalSchema = """
    model User {
      id Int @id
    }
    """
    var minimalResult = parser.parseSchemaContent(minimalSchema, "minimal_schema.prisma")
    assert(minimalResult != null, "Parser should handle minimal valid schema")
    
    if (minimalResult != null) {
        assert(minimalResult.models.length() == 1, "Minimal schema should have 1 model")
        var minimalUserModel = findModelByName(minimalResult, "User")
        assert(minimalUserModel != null, "User model should be found in minimal schema")
    }
    
    console.log("✓ Edge case tests passed")
}

func main() {
    testPrismaSchemaParser()
    testEdgeCases()
    console.log("All unit tests for Prisma-compatible schema parsing completed successfully")
}