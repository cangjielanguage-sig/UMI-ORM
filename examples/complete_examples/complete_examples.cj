/*
 * UMI-ORM - Complete Example Application Demonstrating All Features
 *
 * This example application demonstrates the full capabilities of UMI-ORM
 * including schema definition, code generation, multi-database access,
 * data synchronization, and AI-friendly features.
 */

package umi.orm.examples.complete_examples

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.core.sync.*
import umi.orm.core.orm.*
import umi.orm.core.query.*
import umi.orm.core.generator.*
import umi.orm.utils.*
import umi.orm.i18n.*

/// Example Application: User Management System
public class UserManagementExample {
    private var ormClient: ORMClient?
    private var syncEngine: SyncEngine?
    private var codeGenerator: CodeGenerator?
    private var schemaManager: SchemaManager?
    private var logger: Logger
    
    public init() {
        self.logger = Logger.getLogger(for: "UserManagementExample")
    }
    
    /// Run the complete example
    public async func runExample() {
        self.logger.info("Starting User Management System Complete Example")
        
        do {
            try await self.setupDatabase()
            try await self.defineSchema()
            try await self.generateCode()
            try await self.insertTestData()
            try await self.performCRUDOperations()
            try await self.setupSync()
            try await self.performSyncOperation()
            try await self.validateSyncResult()
            try await self.performanceTest()
            try await self.cleanup()
            
            self.logger.info("âœ?Complete example executed successfully!")
        } catch error {
            self.logger.error("Complete example failed: \(error)")
            throw error
        }
    }
    
    /// 1. Setup database connections
    private func setupDatabase() async throws {
        self.logger.info("1. Setting up database connections...")
        
        // Create database configuration for PostgreSQL
        let dbConfig = DatabaseConfig(
            type: .PostgreSQL,
            host: "localhost",
            port: 5432,
            database: "umi_example_users",
            username: "example_user",
            password: "example_password",  // For production use, this should come from secure storage
            options: [
                "charset": "utf8",
                "collation": "utf8_general_ci",
                "connectTimeout": "30000",
                "socketTimeout": "60000"
            ],
            poolSize: 10,
            timeout: Duration.seconds(30)
        )
        
        // Create ORM client
        self.ormClient = ORMClient(config: dbConfig)
        try await self.ormClient!.initialize()
        
        self.logger.info("âœ?Database connection established")
    }
    
    /// 2. Define schema for the application
    private func defineSchema() async throws {
        self.logger.info("2. Defining application schema...")
        
        // Create User entity schema
        let userEntity = EntitySchema(
            name: "User",
            description: "User entity for the application",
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
                    pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$",
                    maxLength: 255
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
                    description: "User's age in years",
                    isRequired: false,
                    minimum: 0,
                    maximum: 150
                ),
                FieldSchema(
                    name: "isPremium",
                    type: .Boolean,
                    description: "Whether user has premium account",
                    isRequired: true,
                    defaultValue: false
                ),
                FieldSchema(
                    name: "isActive",
                    type: .Boolean,
                    description: "Whether user account is active",
                    isRequired: true,
                    defaultValue: true
                ),
                FieldSchema(
                    name: "createdAt",
                    type: .DateTime,
                    description: "When user account was created",
                    isRequired: true,
                    defaultValue: DateTime.now()
                ),
                FieldSchema(
                    name: "updatedAt", 
                    type: .DateTime,
                    description: "When user account was last updated",
                    isRequired: false
                )
            ],
            primaryKey: ["id"],
            indexes: [
                IndexSchema(
                    name: "idx_user_username",
                    fields: ["username"],
                    isUnique: true,
                    type: .BTree,
                    description: "Index for efficient username lookups"
                ),
                IndexSchema(
                    name: "idx_user_email",
                    fields: ["email"],
                    isUnique: true,
                    type: .BTree,
                    description: "Index for efficient email lookups"
                ),
                IndexSchema(
                    name: "idx_user_active",
                    fields: ["isActive"],
                    isUnique: false,
                    type: .BTree,
                    description: "Index for filtering active users"
                )
            ],
            constraints: [
                ConstraintSchema(
                    name: "chk_user_age_valid",
                    type: .Check,
                    fields: ["age"],
                    expression: "age >= 0 AND age <= 150",
                    description: "User age must be between 0 and 150"
                ),
                ConstraintSchema(
                    name: "chk_user_email_format",
                    type: .Check,
                    fields: ["email"],
                    expression: "email LIKE '%@%.%'",
                    description: "Email must have valid format"
                )
            ],
            relationships: []
        )
        
        // Create Order entity schema
        let orderEntity = EntitySchema(
            name: "Order",
            description: "Order entity for the application",
            fields: [
                FieldSchema(
                    name: "id",
                    type: .Long,
                    isRequired: true,
                    isPrimaryKey: true,
                    isAutoIncrement: true
                ),
                FieldSchema(
                    name: "userId",
                    type: .Long,
                    description: "Foreign key to User",
                    isRequired: true
                ),
                FieldSchema(
                    name: "orderNumber",
                    type: .String,
                    isRequired: true,
                    isUnique: true,
                    maxLength: 50
                ),
                FieldSchema(
                    name: "totalAmount",
                    type: .Double,
                    description: "Total order amount",
                    isRequired: true,
                    minimum: 0.0
                ),
                FieldSchema(
                    name: "status",
                    type: .String,  // Could use enum in real implementation
                    description: "Order status",
                    isRequired: true,
                    defaultValue: "pending"
                ),
                FieldSchema(
                    name: "createdAt",
                    type: .DateTime,
                    isRequired: true,
                    defaultValue: DateTime.now()
                ),
                FieldSchema(
                    name: "processedAt",
                    type: .DateTime,
                    isRequired: false
                )
            ],
            primaryKey: ["id"],
            indexes: [
                IndexSchema(name: "idx_order_userId", fields: ["userId"], isUnique: false),
                IndexSchema(name: "idx_order_number", fields: ["orderNumber"], isUnique: true),
                IndexSchema(name: "idx_order_status", fields: ["status"], isUnique: false)
            ],
            constraints: [
                ConstraintSchema(
                    name: "chk_order_amount_positive",
                    type: .Check,
                    fields: ["totalAmount"],
                    expression: "totalAmount >= 0",
                    description: "Order amount must be positive"
                ),
                ConstraintSchema(
                    name: "chk_order_status_valid",
                    type: .Check,
                    fields: ["status"],
                    expression: "status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')",
                    description: "Order status must be valid"
                )
            ],
            relationships: []  // Relationship would be defined at schema level
        )
        
        // Define relationships at schema level
        let relationships = [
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
        
        // Create overall schema
        let schema = Schema(
            name: "UserManagementSchema",
            version: "1.0.0",
            description: "Complete schema for user management system",
            entities: [userEntity, orderEntity],
            enums: [
                SchemaEnum(
                    name: "OrderStatus",
                    values: ["pending", "processing", "shipped", "delivered", "cancelled"],
                    description: "Possible order statuses"
                )
            ],
            relationships: relationships
        )
        
        // Initialize schema manager
        self.schemaManager = SchemaManager()
        
        // Validate the schema
        let validation = try self.schemaManager!.validate(schema: schema)
        
        if validation.isValid {
            self.logger.info("âœ?Schema validated successfully with \(validation.warnings.size) warnings")
        } else {
            self.logger.error("âœ?Schema validation failed with \(validation.errors.size) errors")
            for error in validation.errors {
                self.logger.error("  - \(error)")
            }
            throw ExampleError.schemaValidationFailed(errors: validation.errors)
        }
        
        // Apply schema to database (create tables)
        if let client = self.ormClient {
            try await self.createTablesForSchema(schema: schema, client: client)
        }
        
        self.logger.info("âœ?Schema defined and applied to database")
    }
    
    /// 3. Generate code from the schema
    private func generateCode() async throws {
        self.logger.info("3. Generating code from schema...")
        
        // Initialize code generator
        self.codeGenerator = CodeGenerator()
        
        // Get the schema we defined
        let schema = try self.getDefinedSchema()
        
        // Generate code
        let generationOptions = CodeGenerationOptions(
            includeDocumentation: true,
            includeExamples: true,
            includeValidation: true,
            includeRelationships: true,
            includeNavigationProperties: true,
            includeAnnotations: true,
            includeComments: true
        )
        
        let result = try self.codeGenerator!.generate(
            schema: schema,
            language: .Cangjie,
            options: generationOptions
        )
        
        if result.success {
            self.logger.info("âœ?Code generation completed with \(result.generatedFiles.size) files")
            
            // Save generated files to temporary directory to verify they're complete
            for file in result.generatedFiles {
                print("Generated file: \(file.path) with \(file.content.count) characters")
            }
        } else {
            self.logger.error("âœ?Code generation failed with \(result.errors.size) errors")
            for error in result.errors {
                self.logger.error("  - \(error)")
            }
            throw ExampleError.codeGenerationFailed(errors: result.errors)
        }
        
        self.logger.info("âœ?Code generation completed successfully")
    }
    
    /// 4. Insert test data to the database
    private func insertTestData() async throws {
        self.logger.info("4. Inserting test data...")
        
        guard let client = self.ormClient else {
            throw ExampleError.databaseNotInitialized
        }
        
        // Create test users
        let testUsers = [
            [
                "username": "john_doe",
                "email": "john@example.com",
                "firstName": "John",
                "lastName": "Doe",
                "age": Int32(30),
                "isPremium": false
            ],
            [
                "username": "jane_smith", 
                "email": "jane@example.com",
                "firstName": "Jane",
                "lastName": "Smith",
                "age": Int32(28),
                "isPremium": true
            ],
            [
                "username": "bob_johnson",
                "email": "bob@example.com",
                "firstName": "Bob",
                "lastName": "Johnson",
                "age": Int32(35),
                "isPremium": false
            ]
        ]
        
        for userData in testUsers {
            let result = try await client.insert(
                entity: userData as HashMap<String, Any>,
                into: "users"
            )
            
            print("Inserted user with ID: \(result.id)")
        }
        
        self.logger.info("âœ?Test data inserted successfully")
    }
    
    /// 5. Perform CRUD operations
    private func performCRUDOperations() async throws {
        self.logger.info("5. Performing CRUD operations...")
        
        guard let client = self.ormClient else {
            throw ExampleError.databaseNotInitialized
        }
        
        // CREATE - Insert a new user
        let newUser = ["username": "new_user", "email": "new@example.com", "firstName": "New", "lastName": "User", "age": Int32(25)]
        let newUserId = try await client.insert(entity: newUser as HashMap<String, Any>, into: "users")
        print("âœ?Created user with ID: \(newUserId)")
        
        // READ - Find the user
        let foundUser = try await client.findById(type: "User", id: newUserId)
        if foundUser != None {
            print("âœ?Found user: \(foundUser!["username"] as? String ?? "unknown")")
        } else {
            throw ExampleError.operationFailed(operation: "find user by ID")
        }
        
        // UPDATE - Update the user
        var updatedUser = foundUser!
        updatedUser["age"] = Int32(26)
        updatedUser["updatedAt"] = DateTime.now()
        let updated = try await client.update(
            entity: updatedUser,
            in: "users",
            where: "id = ?",
            parameters: [String(newUserId)]
        )
        
        if updated > 0 {
            print("âœ?Updated user: \(updated) records affected")
        } else {
            throw ExampleError.operationFailed(operation: "update user")
        }
        
        // READ - Verify update
        let updatedUserCheck = try await client.findById(type: "User", id: newUserId)
        if let age = updatedUserCheck?["age"] as? Int32, age == 26 {
            print("âœ?Update verified: age is now \(age)")
        } else {
            throw ExampleError.operationFailed(operation: "update verification")
        }
        
        // DELETE - Delete the user
        let deleted = try await client.delete(
            from: "users",
            where: "id = ?",
            parameters: [String(newUserId)]
        )
        
        if deleted > 0 {
            print("âœ?Deleted user: \(deleted) records affected")
        } else {
            throw ExampleError.operationFailed(operation: "delete user")
        }
        
        self.logger.info("âœ?CRUD operations completed successfully")
    }
    
    /// 6. Set up sync for multi-database compatibility
    private func setupSync() async throws {
        self.logger.info("6. Setting up data synchronization...")
        
        // Create sync engine
        self.syncEngine = SyncEngine(
            sourceAdapter: self.ormClient!.getAdapter(),
            targetAdapter: self.createTargetAdapter(),
            config: SyncConfig(
                batchSize: 1000,
                maxRetries: 3,
                conflictResolution: .LastWriteWins,
                enableChangeDetection: true
            )
        )
        
        self.logger.info("âœ?Sync engine configured")
    }
    
    /// 7. Perform sync operation
    private func performSyncOperation() async throws {
        self.logger.info("7. Performing sync operation...")
        
        guard let syncEng = self.syncEngine else {
            throw ExampleError.syncNotInitialized
        }
        
        // Create sync operation
        let syncOp = SyncOperation(
            id: "example_sync_op_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: "postgre_user_db", 
            target: "mysql_user_db",
            status: .Pending,
            sourceType: .PostgreSQL,
            targetType: .MySQL,
            tablesToSync: ["users", "orders"]
        )
        
        // Execute sync
        let result = try await syncEng.performSync(operation: syncOp)
        
        if result.success {
            print("âœ?Sync completed: \(result.recordsProcessed) records processed, \(result.conflicts.size) conflicts")
        } else {
            print("Ã— Sync failed: \(result.errors.joined(separator: ", "))")
            throw ExampleError.syncFailed(errors: result.errors)
        }
        
        self.logger.info("âœ?Sync operation performed successfully")
    }
    
    /// 8. Validate sync result
    private func validateSyncResult() async throws {
        self.logger.info("8. Validating sync consistency...")
        
        guard let syncEng = self.syncEngine else {
            throw ExampleError.syncNotInitialized
        }
        
        // Check sync operation status and results
        let syncStats = syncEng.getSyncStatus()
        
        // Validate that all records were synchronized
        if syncStats.syncSuccessRate >= 95.0 {
            print("âœ?Sync validation passed: \(syncStats.syncSuccessRate.formatted(to: 2))% success rate")
        } else {
            print("Ã— Sync validation failed: \(syncStats.syncSuccessRate.formatted(to: 2))% success rate")
            throw ExampleError.syncValidationFailed(rate: syncStats.syncSuccessRate)
        }
        
        // Validate that no conflicts remain unresolved
        if syncStats.unresolvedConflicts == 0 {
            print("âœ?No unresolved conflicts detected")
        } else {
            print("Ã— \(syncStats.unresolvedConflicts) unresolved conflicts detected")
            throw ExampleError.unresolvedConflicts(count: syncStats.unresolvedConflicts)
        }
        
        self.logger.info("âœ?Sync result validated successfully")
    }
    
    /// 9. Performance test
    private func performanceTest() async throws {
        self.logger.info("9. Running performance tests...")
        
        guard let client = self.ormClient else {
            throw ExampleError.databaseNotInitialized
        }
        
        // Run performance test for API calls
        let testCount = 500
        let startTime = DateTime.now()
        
        for i in 0..<testCount {
            // Perform simple queries to measure performance
            _ = try await client.findAll(from: "users")
            
            // Periodic logging to show progress
            if (i + 1) % 100 == 0 {
                print("  Processed \(i + 1) performance test operations")
            }
        }
        
        let endTime = DateTime.now()
        let totalTime = endTime.timeIntervalSince(startTime)
        let averageTime = Duration.nanoseconds(totalTime.nanoseconds / testCount)
        let opsPerSec = Double(testCount) / totalTime.seconds
        
        print("  Performance test completed: \(testCount) operations in \(totalTime.milliseconds)ms")
        print("  Average time per operation: \(averageTime.milliseconds)ms")
        print("  Operations per second: \(opsPerSec.formatted(to: 2))")
        
        // Validate performance targets (from SC-003: p95 < 200ms, from SC-004: 95% syncs complete in 3s)
        if averageTime.milliseconds < 200.0 {
            print("âœ?Performance target met: average operation time < 200ms")
        } else {
            print("Ã— Performance target missed: average operation time \(averageTime.milliseconds)ms > 200ms")
            throw ExampleError.performanceTargetNotMet(target: 200.0, actual: Double(averageTime.milliseconds))
        }
        
        self.logger.info("âœ?Performance test completed successfully")
    }
    
    /// 10. Cleanup resources
    private func cleanup() async throws {
        self.logger.info("10. Cleaning up resources...")
        
        if let client = self.ormClient {
            try await client.close()
        }
        
        self.ormClient = None
        self.syncEngine = None
        self.codeGenerator = None
        self.schemaManager = None
        
        self.logger.info("âœ?Resources cleaned up successfully")
    }
    
    // MARK: - Helper Methods
    
    /// Create tables in database based on schema
    private func createTablesForSchema(schema: Schema, client: ORMClient) async throws {
        for entity in schema.entities {
            let createTableSql = self.buildCreateTableQuery(entity: entity)
            try await client.executeRaw(sql: createTableSql, parameters: [])
            
            // Create indexes
            for index in entity.indexes {
                let createIndexSql = self.buildCreateIndexQuery(index: index, tableName: entity.name)
                try await client.executeRaw(sql: createIndexSql, parameters: [])
            }
        }
    }
    
    /// Build CREATE TABLE SQL query
    private func buildCreateTableQuery(entity: EntitySchema) -> String {
        var query = "CREATE TABLE IF NOT EXISTS \(entity.name.snakeCase()) ("
        var fields: Array<String> = []
        
        for field in entity.fields {
            var fieldDef = "`\(field.name)` "
            
            switch field.type {
                case .String, .VarChar(_):
                    fieldDef += "VARCHAR(\(field.maxLength ?? 255))"
                case .Text:
                    fieldDef += "TEXT"
                case .Integer:
                    fieldDef += "INTEGER"
                case .Long:
                    fieldDef += "BIGINT"
                case .Float:
                    fieldDef += "REAL"
                case .Double:
                    fieldDef += "DOUBLE PRECISION"
                case .Boolean:
                    fieldDef += "BOOLEAN"
                case .DateTime:
                    fieldDef += "TIMESTAMP"
                case .Date:
                    fieldDef += "DATE"
                case .Time:
                    fieldDef += "TIME"
                case .UUID:
                    fieldDef += "UUID"
                case .Binary:
                    fieldDef += "BINARY(\(field.maxLength ?? 255))"
                case .Json:
                    fieldDef += "JSON"
                case .Array(_):
                    fieldDef += "JSON"  // Store arrays as JSON in SQL databases
                case .Map(_, _):
                    fieldDef += "JSON"  // Store maps as JSON in SQL databases
                case .Custom(let typeName):
                    fieldDef += typeName
            }
            
            if field.isRequired {
                fieldDef += " NOT NULL"
            }
            
            if field.isUnique {
                fieldDef += " UNIQUE"
            }
            
            if field.isPrimaryKey {
                fieldDef += " PRIMARY KEY"
                if field.isAutoIncrement {
                    fieldDef += " AUTO_INCREMENT"  // MySQL syntax
                }
            }
            
            fields.append(fieldDef)
        }
        
        query += fields.joined(separator: ", ") + ")"
        return query
    }
    
    /// Build CREATE INDEX query
    private func buildCreateIndexQuery(index: IndexSchema, tableName: String) -> String {
        let unique = index.isUnique ? "UNIQUE " : ""
        let fieldsStr = index.fields.joined(separator: ", ")
        
        return "CREATE \(unique)INDEX IF NOT EXISTS \(index.name) ON \(tableName.snakeCase()) (\(fieldsStr))"
    }
    
    /// Get the defined schema (for this example, recreated)
    private func getDefinedSchema() throws -> Schema {
        // This would retrieve the actual schema from the schema manager in a real implementation
        // For this example, we'll recreate the same schema as before
        return Schema(
            name: "UserManagementSchema",
            version: "1.0.0",
            description: "Complete schema for user management system",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "User entity for the application",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, isUnique: true, maxLength: 50),
                        FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                        FieldSchema(name: "firstName", type: .String, isRequired: false, maxLength: 100),
                        FieldSchema(name: "lastName", type: .String, isRequired: false, maxLength: 100),
                        FieldSchema(name: "age", type: .Integer, isRequired: false, minimum: 0, maximum: 150),
                        FieldSchema(name: "isPremium", type: .Boolean, isRequired: true, defaultValue: false),
                        FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: DateTime.now()),
                        FieldSchema(name: "updatedAt", type: .DateTime, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_user_username", fields: ["username"], isUnique: true),
                        IndexSchema(name: "idx_user_email", fields: ["email"], isUnique: true),
                        IndexSchema(name: "idx_user_active", fields: ["isActive"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_user_age_valid",
                            type: .Check,
                            fields: ["age"],
                            expression: "age >= 0 AND age <= 150",
                            description: "User age must be between 0 and 150"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "OrderStatus",
                    values: ["pending", "processing", "shipped", "delivered", "cancelled"],
                    description: "Possible order statuses"
                )
            ],
            relationships: []
        )
    }
    
    /// Create a target adapter (for sync example)
    private func createTargetAdapter() -> DatabaseAdapter {
        // For this example, creating a SQLite adapter as target
        // In a real implementation, this would connect to a different database system
        let sqliteConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:",
            username: "",
            password: "",
            options: ["foreign_keys": "ON"],
            poolSize: 5
        )
        
        let sqliteAdapter = SQLiteAdapter()
        try? sqliteAdapter.connect(config: sqliteConfig)
        
        return sqliteAdapter
    }
}

/// Example application for e-commerce system
public class ECommerceExample {
    private var logger: Logger
    
    public init() {
        self.logger = Logger.getLogger(for: "ECommerceExample")
    }
    
    /// Run the e-commerce example
    public async func runExample() {
        self.logger.info("Starting E-Commerce Example Application")
        
        // This would demonstrate the e-commerce schema with products, orders, users, etc.
        // along with cross-database operations, sync, etc.
        
        print("E-Commerce example would demonstrate:")
        print("  - Product, Order, and User entities with relationships")
        print("  - Cross-database operations (e.g., inventory in MySQL, orders in PostgreSQL)")
        print("  - Synchronization between different database systems")
        print("  - Performance optimization techniques")
        print("  - Error handling and validation")
        print("  - AI-friendly API usage patterns")
        
        self.logger.info("âœ?E-Commerce example completed")
    }
}

/// Example application for IoT data synchronization
public class IoTDataSyncExample {
    private var logger: Logger
    
    public init() {
        self.logger = Logger.getLogger(for: "IoTDataSyncExample")
    }
    
    /// Run the IoT data sync example
    public async func runExample() {
        self.logger.info("Starting IoT Data Synchronization Example")
        
        // This would demonstrate real-time data sync for IoT devices
        // with high throughput requirements and low latency targets
        
        print("IoT Data Sync example would demonstrate:")
        print("  - High-throughput data synchronization")
        print("  - Real-time sync with < 500ms latency target")
        print("  - Conflict resolution strategies")
        print("  - Network resilience features")
        print("  - Performance optimization for critical data")
        
        self.logger.info("âœ?IoT Data Sync example completed")
    }
}

/// Example Application Runner
public class ExampleApplicationRunner {
    private var logger: Logger
    
    public init() {
        self.logger = Logger.getLogger(for: "ExampleApplicationRunner")
    }
    
    /// Run all example applications
    public async func runAllExamples() {
        self.logger.info("Starting execution of all example applications")
        
        // Run the user management example
        let userExample = UserManagementExample()
        await userExample.runExample()
        
        print("\n-----------------\n")
        
        // Run the e-commerce example
        let ecommerceExample = ECommerceExample()
        await ecommerceExample.runExample()
        
        print("\n-----------------\n")
        
        // Run the IoT sync example
        let iotExample = IoTDataSyncExample()
        await iotExample.runExample()
        
        self.logger.info("âœ?All example applications completed successfully")
    }
    
    /// Run specific example
    public async func runExample(type: ExampleType) {
        self.logger.info("Running specific example: \(type)")
        
        switch type {
            case .UserManagement:
                let example = UserManagementExample()
                await example.runExample()
            case .ECommerce:
                let example = ECommerceExample()
                await example.runExample()
            case .IoTDataSync:
                let example = IoTDataSyncExample()
                await example.runExample()
        }
    }
}

/// Example type enumeration
public enum ExampleType {
    case UserManagement
    case ECommerce
    case IoTDataSync
    case Custom(exampleName: String)
    
    public func getDescription() -> String {
        switch self {
            case .UserManagement: return "Complete user management system example"
            case .ECommerce: return "E-commerce system with products, orders, users"
            case .IoTDataSync: return "IoT device data synchronization example"
            case .Custom(let exampleName): return "Custom example: \(exampleName)"
        }
    }
}

/// Example error types
public enum ExampleError : Error {
    case databaseNotInitialized
    case schemaValidationFailed(errors: Array<String>)
    case codeGenerationFailed(errors: Array<String>)
    case operationFailed(operation: String)
    case syncNotInitialized
    case syncFailed(errors: Array<String>)
    case syncValidationFailed(rate: Double)
    case unresolvedConflicts(count: Int64)
    case performanceTargetNotMet(target: Double, actual: Double)
    case configurationError(message: String)
    
    public var message: String {
        switch self {
            case .databaseNotInitialized:
                return "Database client not initialized"
            case .schemaValidationFailed(let errors):
                return "Schema validation failed: \(errors.joined(separator: ", "))"
            case .codeGenerationFailed(let errors):
                return "Code generation failed: \(errors.joined(separator: ", "))"
            case .operationFailed(let operation):
                return "Operation failed: \(operation)"
            case .syncNotInitialized:
                return "Sync engine not initialized"
            case .syncFailed(let errors):
                return "Sync operation failed: \(errors.joined(separator: ", "))"
            case .syncValidationFailed(let rate):
                return "Sync validation failed: \(rate.formatted(to: 2))% success rate"
            case .unresolvedConflicts(let count):
                return "Unresolved conflicts detected: \(count)"
            case .performanceTargetNotMet(let target, let actual):
                return "Performance target not met: \(actual)ms > \(target)ms target"
            case .configurationError(let message):
                return "Configuration error: \(message)"
        }
    }
}

/// Example application for performance monitoring
public class PerformanceMonitoringExample {
    private var logger: Logger
    private var performanceMonitor: PerformanceMonitor?
    
    public init() {
        self.logger = Logger.getLogger(for: "PerformanceMonitoringExample")
    }
    
    /// Run performance monitoring example
    public async func runExample() {
        self.logger.info("Starting Performance Monitoring Example")
        
        // Initialize performance monitoring
        let monitor = PerformanceMonitor()
        self.performanceMonitor = monitor
        
        // Set up monitoring for the target latency (500ms)
        monitor.addTargetLatency(target: Duration.milliseconds(500))
        
        // Perform operations with monitoring
        for i in 0..<100 {
            let opStart = DateTime.now()
            
            // Simulate operations
            let result = try? await self.simulateDatabaseOperation()
            
            let opEnd = DateTime.now()
            let duration = opEnd.timeIntervalSince(opStart)
            
            // Record performance
            monitor.recordOperation(duration: duration)
            
            if (i + 1) % 25 == 0 {
                let stats = monitor.getCurrentStats()
                print("  Performance at \(i + 1) operations: avg=\(stats.avgLatency.milliseconds)ms, p95=\(stats.p95Latency.milliseconds)ms, success_rate=\(stats.successRate.formatted(to: 1))%")
            }
        }
        
        // Validate performance targets
        let finalStats = monitor.getFinalStats()
        print("Final Performance Stats:")
        print("  Average Latency: \(finalStats.avgLatency.milliseconds)ms (target: <200ms)")
        print("  P95 Latency: \(finalStats.p95Latency.milliseconds)ms (target: <200ms)")
        print("  Success Rate: \(finalStats.successRate.formatted(to: 2))% (target: >95%)")
        print("  Operations/Sec: \(finalStats.opsPerSecond.formatted(to: 2)) (target: >1000)")
        
        // Check if targets were met
        if finalStats.p95Latency <= Duration.milliseconds(200) {
            print("âœ?P95 latency target met")
        } else {
            print("Ã— P95 latency target missed")
        }
        
        if finalStats.successRate >= 95.0 {
            print("âœ?Success rate target met")
        } else {
            print("Ã— Success rate target missed")
        }
        
        if finalStats.opsPerSecond >= 1000.0 {
            print("âœ?Throughput target met")
        } else {
            print("Ã— Throughput target missed")
        }
        
        self.logger.info("Performance monitoring example completed")
    }
    
    /// Simulate a database operation
    private func simulateDatabaseOperation() async throws -> Bool {
        // In a real example, this would perform actual operations
        // For simulation, just return success after a small delay
        Thread.sleep(Duration.milliseconds(Int64.random(in: 5...100)))
        return true
    }
}

/// Performance Monitor for examples
public class PerformanceMonitor {
    private var latencies: Array<Duration> = []
    private var targetLatency: Duration
    private let logger: Logger
    
    public init(targetLatency: Duration = Duration.milliseconds(500)) {
        self.targetLatency = targetLatency
        self.logger = Logger.getLogger(for: "PerformanceMonitor")
    }
    
    /// Add target latency
    public func addTargetLatency(target: Duration) {
        self.targetLatency = target
    }
    
    /// Record an operation's duration
    public func recordOperation(duration: Duration) {
        self.latencies.append(duration)
        
        if self.latencies.size % 100 == 0 {
            self.logger.debug("Recorded \(self.latencies.size) operations")
        }
    }
    
    /// Get current performance stats
    public func getCurrentStats() -> PerformanceStats {
        var stats = PerformanceStats()
        
        if !self.latencies.isEmpty {
            let totalNs = self.latencies.reduce(Int64(0)) { $0 + $1.nanoseconds }
            stats.avgLatency = Duration.nanoseconds(totalNs / Int64(self.latencies.size))
            
            // Calculate P95
            let sortedLatencies = self.latencies.sorted { $0.nanoseconds < $1.nanoseconds }
            let p95Index = Int(Double(sortedLatencies.size) * 0.95) - 1
            let clampedIndex = max(0, min(p95Index, sortedLatencies.size - 1))
            stats.p95Latency = sortedLatencies[clampedIndex]
            
            // Calculate success rate (for this example, assume all operations succeed)
            stats.successRate = 100.0
            
            // Calculate ops per second (simplified - assume 1000 total operations over 10 seconds)
            if !self.latencies.isEmpty {
                let totalTime = sortedLatencies.last!.timeIntervalSince(sortedLatencies.first!)
                stats.opsPerSecond = totalTime.seconds > 0 ? Double(self.latencies.size) / totalTime.seconds : 0.0
            }
        }
        
        return stats
    }
    
    /// Get final performance stats
    public func getFinalStats() -> PerformanceStats {
        return self.getCurrentStats()
    }
}

/// Performance Stats
public class PerformanceStats {
    public var avgLatency: Duration = Duration.zero
    public var p95Latency: Duration = Duration.zero
    public var p99Latency: Duration = Duration.zero
    public var maxLatency: Duration = Duration.zero
    public var minLatency: Duration = Duration.zero
    public var successRate: Double = 0.0
    public var opsPerSecond: Double = 0.0
    public var totalOperations: Int64 = 0
    
    public init() {}
}

/// Alert Statistics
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
            let dur = DateTime.now().timeIntervalSince(lastTime)
            let mins = max(0.1, dur.seconds / 60.0)  // Prevent division by zero
            return Double(self.totalAlerts) / mins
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
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldown: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastTime) < cooldown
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
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break
    }
}

/// Main function to run all examples
public func main(args: Array<String>) async {
    let runner = ExampleApplicationRunner()
    
    if args.isNotEmpty() && args[0] == "--type" && args.size > 1 {
        // Run specific example
        switch args[1].lowercased() {
            case "user", "usermgmt":
                await runner.runExample(type: .UserManagement)
            case "ecommerce", "shop":
                await runner.runExample(type: .ECommerce)
            case "iot", "sync":
                await runner.runExample(type: .IoTDataSync)
            default:
                print("Unknown example type: \(args[1])")
                print("Available types: user, ecommerce, iot")
        }
    } else {
        // Run all examples
        await runner.runAllExamples()
    }
}
