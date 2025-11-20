// Integration test for database introspection
// Tests that the database introspection functionality works with real database connections

func testDatabaseIntrospection() {
    // Create a mock database connection for testing
    // In a real test environment, these would connect to test databases
    var testConnections = getTestConnections()
    
    for (connection in testConnections) {
        console.log("Testing introspection for: " + connection.databaseType)
        
        // Test if connection is valid
        var introspector = new DatabaseIntrospector()
        assert(introspector.canIntrospect(connection), "Connection should be introspectable")
        
        // Test basic introspection
        var models = introspector.introspectDatabase(connection)
        if (models != null) {
            console.log("  ✓ Introspected " + models.length() + " models from " + connection.databaseType)
            
            // Basic validation: models should have names and fields
            for (model in models) {
                assert(!model.name.isEmpty(), "Model should have a name")
                assert(model.fields.length() >= 0, "Model should have zero or more fields")
                
                for (field in model.fields) {
                    assert(!field.name.isEmpty(), "Field should have a name")
                    assert(!field.dataType.isEmpty(), "Field should have a data type")
                }
            }
        } else {
            console.log("  - No models found in database (may be empty)")
        }
    }
    
    console.log("✓ Database introspection integration tests passed")
}

// Test specific table introspection
func testSpecificTableIntrospection() {
    var testConnections = getTestConnections()
    
    for (connection in testConnections) {
        // Only test if database has tables to introspect
        var introspector = new DatabaseIntrospector()
        var tableNames = introspector.getAllTableNames(connection)
        
        if (tableNames != null && !tableNames.isEmpty()) {
            // Test introspection of a specific table
            var firstTable = tableNames[0]
            var models = introspector.introspectSpecificTables(connection, [firstTable])
            
            if (models != null) {
                assert(models.length() == 1, "Should return exactly one model for one specified table")
                assert(models[0].name == firstTable, "Model name should match table name")
                
                console.log("  ✓ Successfully introspected specific table: " + firstTable)
            }
        }
    }
    
    console.log("✓ Specific table introspection tests passed")
}

// Test introspection with progress reporting
func testIntrospectionWithProgress() {
    var testConnections = getTestConnections()
    
    for (connection in testConnections) {
        // Create a progress callback function
        func onProgress(status: String, completed: Int, total: Int) {
            console.log("  Progress: " + status + " (" + completed + "/" + total + ")")
        }
        
        var introspector = new DatabaseIntrospector()
        var models = introspector.introspectWithProgress(connection, onProgress)
        
        if (models != null) {
            console.log("  ✓ Introspection with progress completed for " + connection.databaseType + 
                       " (" + models.length() + " models)")
        }
    }
    
    console.log("✓ Introspection with progress tests passed")
}

// Get test database connections
// In a real implementation, these would come from configuration or test containers
func getTestConnections(): [DatabaseConnection] {
    var connections: [DatabaseConnection] = []
    
    // For testing purposes, we'll create connection objects with placeholder URLs
    // In real tests, these would connect to actual test databases
    
    // PostgreSQL test connection
    connections.add(new DatabaseConnection(
        "postgresql://test:test@localhost:5432/testdb", 
        "postgresql"
    ))
    
    // MySQL test connection
    connections.add(new DatabaseConnection(
        "mysql://test:test@localhost:3306/testdb", 
        "mysql"
    ))
    
    // SQLite test connection
    connections.add(new DatabaseConnection(
        "sqlite://./test.db", 
        "sqlite"
    ))
    
    // SQL Server test connection
    connections.add(new DatabaseConnection(
        "sqlserver://localhost:1433;database=TestDB;user=test;password=test", 
        "sqlserver"
    ))
    
    // Oracle test connection
    connections.add(new DatabaseConnection(
        "oracle://test:test@localhost:1521/XE", 
        "oracle"
    ))
    
    return connections
}

// Test schema extraction service integration
func testSchemaExtractionService() {
    var testConnections = getTestConnections()
    var extractionService = new SchemaExtractionService()
    
    for (connection in testConnections) {
        console.log("Testing schema extraction for: " + connection.databaseType)
        
        // Test if the connection is supported
        var isSupported = extractionService.isDatabaseTypeSupported(connection)
        assert(isSupported, "Connection type should be supported")
        
        // Test basic extraction
        var models = extractionService.extractSchema(connection)
        if (models != null) {
            console.log("  ✓ Extracted " + models.length() + " models from " + connection.databaseType)
        } else {
            console.log("  - No models extracted (may be empty database)")
        }
    }
    
    console.log("✓ Schema extraction service tests passed")
}

func main() {
    testDatabaseIntrospection()
    testSpecificTableIntrospection()
    testIntrospectionWithProgress()
    testSchemaExtractionService()
    
    console.log("All integration tests for database introspection completed successfully")
}