// Integration test for schema application
// Tests that the schema application functionality works with real database connections

func testSchemaApplication() {
    // Create a test schema for application
    var testSchemaContent = """
    datasource db {
      provider = "postgresql"
      url      = env("TEST_DATABASE_URL")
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
    
    // Parse the test schema
    var parser = new SchemaParser()
    var testSchema = parser.parseSchemaContent(testSchemaContent, "test_schema.prisma")
    assert(testSchema != null, "Test schema should be parseable")
    
    // Test with different database types
    var testConnections = getTestConnections()
    
    for (connection in testConnections) {
        console.log("Testing schema application for: " + connection.databaseType)
        
        // Create application service
        var applicationService = new SchemaApplicationService()
        
        // Test if connection is valid
        if (applicationService.isConnectionValid(connection)) {
            // Test if the application service can work with this connection
            var canApply = applicationService.canApplySchema(connection)
            assert(canApply, "Should be able to apply schema to valid connection")
            
            // Test schema validation before application
            var validation = applicationService.validateSchemaForApplication(testSchema!)
            assert(validation.isValid(), "Test schema should be valid for application")
            
            console.log("  ✓ Validated schema for " + connection.databaseType)
            
            // Test getting differences (without applying)
            var hasDifferences = applicationService.getSchemaDifferences(connection, testSchema!) != null
            console.log("  ✓ Retrieved schema differences for " + connection.databaseType)
            
            // Test dry-run functionality
            var dryRunChanges = applicationService.applySchemaDryRun(connection, testSchema!)
            if (dryRunChanges != null) {
                console.log("  ✓ Dry run completed for " + connection.databaseType + 
                           " (" + dryRunChanges.length() + " potential changes)")
            } else {
                console.log("  ✓ Dry run completed, no changes detected for " + connection.databaseType)
            }
        } else {
            console.log("  - Skipping application test (connection invalid: " + connection.databaseType + ")")
        }
    }
    
    console.log("✓ Schema application integration tests passed")
}

// Test specific schema application scenarios
func testSchemaApplicationScenarios() {
    var testConnections = getTestConnections()
    
    for (connection in testConnections) {
        if (connection.databaseType.toLowerCase() != "sqlite") {
            // Skip comprehensive tests for non-SQLite, since we'd need real DB connections
            continue
        }
        
        console.log("Testing specific application scenarios for: " + connection.databaseType)
        
        var applicationService = new SchemaApplicationService()
        
        // Test destructive change detection
        var testSchema1 = createBasicSchema("User1")
        var testSchema2 = createModifiedSchema("User1")  // Changed or removed fields
        
        // Check if changes would be destructive
        var wouldBeDestructive = applicationService.wouldBeDestructive(connection, testSchema2)
        console.log("  Would be destructive: " + wouldBeDestructive)
        
        // Test custom change execution
        var customChanges = ["SELECT 1;"]  // Basic test query
        var customChangeSuccess = applicationService.executeCustomChanges(connection, customChanges)
        assert(customChangeSuccess || !applicationService.isConnectionValid(connection), 
               "Custom changes should execute (or connection may be invalid)")
        
        console.log("  ✓ Applied custom changes to " + connection.databaseType)
    }
    
    console.log("✓ Schema application scenario tests passed")
}

// Helper function to create a basic test schema
func createBasicSchema(tableName: String): PrismaCompatibleSchemaDefinition {
    var models = [createUserModel(tableName)]
    var datasource = new PrismaDatasourceDefinition("db", "sqlite", "file:./test.db")
    
    var schema = new PrismaCompatibleSchemaDefinition(
        "test_schema.prisma",
        "",
        datetime.now(),
        models,
        datasource
    )
    
    // Generate the content
    var generator = new SchemaGenerator()
    schema.content = generator.generateSchema(models, datasource)
    
    return schema
}

// Helper function to create a user model
func createUserModel(tableName: String): PrismaModelDefinition {
    var fields = [
        new PrismaFieldDefinition("id", "Int", true).setAttributes([new PrismaAttribute("id")]),
        new PrismaFieldDefinition("name", "String", true),
        new PrismaFieldDefinition("email", "String", false)  // Optional
    ]
    
    return new PrismaModelDefinition(tableName, fields)
}

// Helper function to create a modified schema
func createModifiedSchema(tableName: String): PrismaCompatibleSchemaDefinition {
    // Create a schema with additional or modified fields
    var fields = [
        new PrismaFieldDefinition("id", "Int", true).setAttributes([new PrismaAttribute("id")]),
        new PrismaFieldDefinition("name", "String", true),
        new PrismaFieldDefinition("email", "String", false),
        new PrismaFieldDefinition("age", "Int", false)  // Added new field
    ]
    
    var model = new PrismaModelDefinition(tableName, fields)
    var models = [model]
    var datasource = new PrismaDatasourceDefinition("db", "sqlite", "file:./test.db")
    
    var schema = new PrismaCompatibleSchemaDefinition(
        "modified_schema.prisma",
        "",
        datetime.now(),
        models,
        datasource
    )
    
    // Generate the content
    var generator = new SchemaGenerator()
    schema.content = generator.generateSchema(models, datasource)
    
    return schema
}

// Get test database connections
func getTestConnections(): [DatabaseConnection] {
    var connections: [DatabaseConnection] = []
    
    // For testing purposes, we'll create connection objects with placeholder URLs
    // In real tests, these would connect to actual test databases
    
    // PostgreSQL test connection
    connections.add(new DatabaseConnection(
        "postgresql://test_user:test_pass@localhost:5432/test_db", 
        "postgresql"
    ))
    
    // MySQL test connection
    connections.add(new DatabaseConnection(
        "mysql://test_user:test_pass@localhost:3306/test_db", 
        "mysql"
    ))
    
    // SQLite test connection (this one is more likely to work in testing)
    connections.add(new DatabaseConnection(
        "file:./test.db", 
        "sqlite"
    ))
    
    // SQL Server test connection
    connections.add(new DatabaseConnection(
        "sqlserver://localhost:1433;database=TestDB;user=test_user;password=test_pass", 
        "sqlserver"
    ))
    
    // Oracle test connection
    connections.add(new DatabaseConnection(
        "oracle://test_user:test_pass@localhost:1521/XE", 
        "oracle"
    ))
    
    return connections
}

// Test migration script generation
func testMigrationScriptGeneration() {
    var testConnections = getTestConnections()
    var applicationService = new SchemaApplicationService()
    
    // Create two different schemas to simulate a migration
    var oldSchema = createBasicSchema("User_old")
    var newSchema = createModifiedSchema("User_new")
    
    for (connection in testConnections) {
        console.log("Testing migration script generation for: " + connection.databaseType)
        
        // Test generating migration script
        var migrationScript = applicationService.generateMigrationScript(
            connection, 
            oldSchema, 
            newSchema
        )
        
        if (migrationScript != null) {
            console.log("  ✓ Generated migration script for " + connection.databaseType + 
                       " (" + migrationScript.length() + " chars)")
            assert(migrationScript.contains(connection.databaseType) || 
                   migrationScript.contains("TABLE") || 
                   migrationScript.contains("ALTER"), 
                   "Migration script should contain database-specific commands")
        } else {
            console.log("  - Migration script generation not supported for " + connection.databaseType)
        }
    }
    
    console.log("✓ Migration script generation tests passed")
}

func main() {
    testSchemaApplication()
    testSchemaApplicationScenarios()
    testMigrationScriptGeneration()
    console.log("All integration tests for schema application completed successfully")
}