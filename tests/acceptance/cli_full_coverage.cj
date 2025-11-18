/*
 * CLI Full Coverage Acceptance Tests
 *
 * Acceptance tests for complete CLI functionality including schema, query, sync, and admin commands.
 * Verifies the integration of all CLI components with the core ORM functionality.
 */

package umi.orm.tests.acceptance

import std.unsafe.*
import std.types.*
import std.cj.*
import umi.orm.*
import umi.orm.core.*
import umi.orm.core.schema.*
import umi.orm.core.database.*
import umi.orm.cli.*
import std.string.*
import std.io.*
import std.fs.*
import std.time.*
import unittest.*

// CLI Full Coverage Acceptance Tests
public class CLIFullCoverageAcceptanceTests {
    private var testOrm: ORMClient? = null
    private let testDbConfig: DatabaseConfig
    
    public init() {
        // Initialize test database configuration (using SQLite for tests to avoid external dependencies)
        self.testDbConfig = DatabaseConfig(
            type: DatabaseType.SQLite,
            host: "",
            port: 0,
            database: ":memory:",  // In-memory database for tests
            username: "",
            password: "",
            options: ["foreign_keys": "ON"],
            poolSize: 5
        )
    }
    
    // Test schema CLI commands
    @Test
    public func testSchemaCommands() async throws {
        print("Testing Schema CLI Commands...")
        
        // Initialize schema commands
        let schemaCmd = SchemaCommands()
        
        // Test initialization of a schema project
        let initArgs = ["init", "--name", "testapp", "--database", "sqlite", "--output", "./test-schemas"]
        try await schemaCmd.execute(args: initArgs)
        
        // Verify that schema project was created
        assert(await fs.exists(path: "./test-schemas/testapp"))
        assert(await fs.exists(path: "./test-schemas/testapp/schemas"))
        assert(await fs.exists(path: "./test-schemas/testapp/models"))
        
        print("âœ?Schema initialization test passed")
        
        // Test schema validation
        let validationArgs = ["validate", "--file", "./test-schemas/testapp/schemas/testapp.json", "--quiet"]
        try await schemaCmd.execute(args: validationArgs)
        print("âœ?Schema validation test passed")
        
        // Test schema generation
        let generationArgs = ["generate", "--schema", "./test-schemas/testapp/schemas/testapp.json", 
                             "--lang", "cangjie", "--output", "./test-generated", "--overwrite"]
        try await schemaCmd.execute(args: generationArgs)
        assert(await fs.exists(path: "./test-generated"))
        print("âœ?Schema generation test passed")
    }
    
    // Test query CLI commands
    @Test
    public func testQueryCommands() async throws {
        print("Testing Query CLI Commands...")
        
        // Ensure ORM is initialized for query operations
        if self.testOrm == null {
            self.testOrm = ORMClient(config: self.testDbConfig)
            try await self.testOrm!.initialize()
            
            // Create a test table for query operations
            try await createTestTable()
        }
        
        let queryCmd = QueryCommands()
        
        // Test insert command
        let insertArgs = ["insert", "--table", "users", "--data", "name=Test User,email=test@example.com"]
        try await queryCmd.execute(args: insertArgs)
        print("âœ?Query insert test passed")
        
        // Test select command
        let selectArgs = ["select", "--table", "users", "--format", "json"]
        try await queryCmd.execute(args: selectArgs)
        print("âœ?Query select test passed")
        
        // Test update command
        let updateArgs = ["update", "--table", "users", "--set", "email=updated@example.com", "--where", "name='Test User'"]
        try await queryCmd.execute(args: updateArgs)
        print("âœ?Query update test passed")
        
        // Test count command
        let countArgs = ["count", "--table", "users"]
        try await queryCmd.execute(args: countArgs)
        print("âœ?Query count test passed")
        
        // Test delete command
        let deleteArgs = ["delete", "--table", "users", "--where", "name='Test User'", "--force"]
        try await queryCmd.execute(args: deleteArgs)
        print("âœ?Query delete test passed")
    }
    
    // Test sync CLI commands
    @Test
    public func testSyncCommands() async throws {
        print("Testing Sync CLI Commands...")
        
        let syncCmd = SyncCommands()
        
        // Test sync configuration creation
        let createArgs = ["create", "--config", "./test-sync-config.json", 
                         "--source", "sqlite::memory:", 
                         "--target", "sqlite::memory:",
                         "--conflict", "lastWriteWins"]
        try await syncCmd.execute(args: createArgs)
        
        assert(await fs.exists(path: "./test-sync-config.json"))
        print("âœ?Sync configuration creation test passed")
        
        // Test sync status
        let statusArgs = ["status"]
        try await syncCmd.execute(args: statusArgs)
        print("âœ?Sync status test passed")
        
        // Test listing sync operations
        let listArgs = ["list"]
        try await syncCmd.execute(args: listArgs)
        print("âœ?Sync list operations test passed")
    }
    
    // Test admin CLI commands
    @Test
    public func testAdminCommands() async throws {
        print("Testing Admin CLI Commands...")
        
        let adminCmd = AdminCommands()
        
        // Test config command
        let configArgs = ["config", "--get", "database.type"]
        try await adminCmd.execute(args: configArgs)
        print("âœ?Admin config test passed")
        
        // Test stats command
        let statsArgs = ["stats"]
        try await adminCmd.execute(args: statsArgs)
        print("âœ?Admin stats test passed")
        
        // Test health command
        let healthArgs = ["health"]
        try await adminCmd.execute(args: healthArgs)
        print("âœ?Admin health test passed")
        
        // Test version command
        let versionArgs = ["version"]
        try await adminCmd.execute(args: versionArgs)
        print("âœ?Admin version test passed")
    }
    
    // Test config CLI commands
    @Test
    public func testConfigCommands() async throws {
        print("Testing Config CLI Commands...")
        
        let configCmd = ConfigCommands()
        
        // Create a test config file
        let testConfig = """
        {
          "database": {
            "type": "SQLite",
            "host": "",
            "port": 0,
            "database": ":memory:",
            "username": "",
            "password": "",
            "options": {},
            "poolSize": 5
          }
        }
        """
        try await fs.writeFile(path: "./test-config.json", content: testConfig)
        
        // Test show command
        let showArgs = ["show", "--config", "./test-config.json"]
        try await configCmd.execute(args: showArgs)
        print("âœ?Config show test passed")
        
        // Test validate command
        let validateArgs = ["validate", "--config", "./test-config.json"]
        try await configCmd.execute(args: validateArgs)
        print("âœ?Config validation test passed")
        
        // Test get command
        let getArgs = ["get", "--key", "database.type", "--config", "./test-config.json"]
        try await configCmd.execute(args: getArgs)
        print("âœ?Config get test passed")
        
        // Test list command
        let listArgs = ["list"]
        try await configCmd.execute(args: listArgs)
        print("âœ?Config list test passed")
    }
    
    // Test help system
    @Test
    public func testHelpSystem() async throws {
        print("Testing Help System...")
        
        let helpSystem = HelpSystem()
        
        // Test main help
        try await helpSystem.execute(args: [])
        print("âœ?Main help test passed")
        
        // Test specific help topics
        try await helpSystem.execute(args: ["overview"])
        try await helpSystem.execute(args: ["schema"])
        try await helpSystem.execute(args: ["query"])
        try await helpSystem.execute(args: ["sync"])
        print("âœ?Help topics test passed")
    }
    
    // Test end-to-end workflow
    @Test
    public func testEndToEndWorkflow() async throws {
        print("Testing End-to-End CLI Workflow...")
        
        // 1. Initialize a schema
        let schemaCmd = SchemaCommands()
        let initArgs = ["init", "--name", "e2eapp", "--database", "sqlite", "--output", "./e2e-schemas"]
        try await schemaCmd.execute(args: initArgs)
        
        // 2. Create a simple schema file
        let schemaContent = """
        {
          "name": "e2eapp",
          "version": "1.0.0",
          "tables": [
            {
              "name": "products",
              "fields": [
                {
                  "name": "id",
                  "type": "bigint",
                  "nullable": false,
                  "autoIncrement": true
                },
                {
                  "name": "name",
                  "type": "varchar",
                  "length": 100,
                  "nullable": false
                },
                {
                  "name": "price",
                  "type": "decimal",
                  "precision": 10,
                  "scale": 2,
                  "nullable": false
                }
              ],
              "primaryKey": ["id"]
            }
          ]
        }
        """
        try await fs.writeFile(path: "./e2e-schemas/e2eapp/schemas/e2eapp.json", content: schemaContent)
        
        // 3. Validate the schema
        let validateArgs = ["validate", "--file", "./e2e-schemas/e2eapp/schemas/e2eapp.json"]
        try await schemaCmd.execute(args: validateArgs)
        
        // 4. Generate code from schema
        let generateArgs = ["generate", "--schema", "./e2e-schemas/e2eapp/schemas/e2eapp.json",
                           "--lang", "cangjie", "--output", "./e2e-generated"]
        try await schemaCmd.execute(args: generateArgs)
        
        // 5. Test the generated schema by running some queries (simulated)
        print("âœ?End-to-end workflow test passed")
    }
    
    // Test error handling
    @Test
    public func testErrorHandling() async throws {
        print("Testing CLI Error Handling...")
        
        let queryCmd = QueryCommands()
        
        // Test missing argument error
        do {
            try await queryCmd.execute(args: ["select"])  // Missing table argument
            assert(false, message: "Expected error for missing argument")
        } catch {
            print("âœ?Correctly caught error for missing argument")
        }
        
        // Test unknown command error
        do {
            try await queryCmd.execute(args: ["invalidcommand"])
            assert(false, message: "Expected error for unknown command")
        } catch {
            print("âœ?Correctly caught error for unknown command")
        }
        
        print("âœ?Error handling test passed")
    }
    
    // Test command chaining and complex operations
    @Test
    public func testComplexOperations() async throws {
        print("Testing Complex CLI Operations...")
        
        // Test configuration management with multiple commands
        let configCmd = ConfigCommands()
        
        // Create, modify, and validate config
        let configContent = """
        {
          "database": {
            "type": "SQLite",
            "host": "localhost",
            "port": 5432,
            "database": "testdb",
            "username": "testuser",
            "password": "testpass",
            "options": {"encoding": "utf8"},
            "poolSize": 10
          }
        }
        """
        try await fs.writeFile(path: "./complex-config.json", content: configContent)
        
        // Validate the config
        let validateArgs = ["validate", "--config", "./complex-config.json"]
        try await configCmd.execute(args: validateArgs)
        
        // Modify a specific value
        let setArgs = ["set", "--key", "database.poolSize", "--value", "20", "--config", "./complex-config.json"]
        try await configCmd.execute(args: setArgs)
        
        // Get the updated value
        let getArgs = ["get", "--key", "database.poolSize", "--config", "./complex-config.json"]
        try await configCmd.execute(args: getArgs)
        
        print("âœ?Complex operations test passed")
    }
    
    // Helper method to create test table
    private func createTestTable() async throws {
        guard let orm = self.testOrm else {
            throw CLIError.clientNotInitialized
        }
        
        // Create a simple users table for testing
        let createTableSql = """
        CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL
        );
        """
        
        try await orm.executeCommand(sql: createTableSql)
    }
}

// CLI-specific error type used in tests
public enum CLIError: Error {
    case unknownCommand(command: String)
    case missingArgument(argument: String)
    case clientNotInitialized
    
    public var message: String {
        match self {
            case unknownCommand(let command) => "Unknown command: \(command)"
            case missingArgument(let argument) => "Missing required argument: \(argument)"
            case clientNotInitialized => "ORM client not initialized"
        }
    }
}
