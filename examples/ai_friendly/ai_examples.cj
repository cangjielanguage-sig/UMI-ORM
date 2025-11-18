/*
 * UMI-ORM - AI-Friendly Code Examples Repository
 *
 * This file contains comprehensive, well-documented code examples designed 
 * specifically for AI systems to learn from and generate similar code patterns.
 */

package umi.orm.examples.ai_friendly

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.json.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.core.query.*
import umi.orm.client.*

// MARK: - Basic Examples

/// Example 1: Creating a basic ORM client connection
public func example1_BasicConnection() {
    // Initialize database configuration
    let config = DatabaseConfig(
        type: DatabaseType.PostgreSQL,
        host: "localhost",
        port: 5432,
        database: "myapp",
        username: "user", 
        password: "password",
        poolSize: 10
    )
    
    // Create ORM client
    let client = ORMClient(config: config)
    
    // Initialize the client (handle potential errors)
    do {
        try await client.initialize()
        print("âœ?Database connection established")
    } catch {
        print("âœ?Connection failed: \(error)")
    }
    
    // Close client when done
    defer {
        try? client.close()
    }
}

/// Example 2: Defining a schema entity
public func example2_EntityDefinition() {
    // Define a User entity with comprehensive field definitions
    let userEntity = EntityDefinition(
        name: "User",
        description: "Represents a system user with authentication details",
        fields: [
            FieldDefinition(
                name: "id",
                type: FieldType.Long,
                description: "Unique user identifier",
                isRequired: true,
                isPrimaryKey: true,
                isAutoIncrement: true
            ),
            FieldDefinition(
                name: "username",
                type: FieldType.VarChar(maxLength: 50),
                description: "Unique username for the user",
                isRequired: true,
                isUnique: true,
                maxLength: 50
            ),
            FieldDefinition(
                name: "email",
                type: FieldType.VarChar(maxLength: 255),
                description: "User's email address",
                isRequired: true,
                isUnique: true,
                pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$",
                example: "user@example.com"
            ),
            FieldDefinition(
                name: "firstName",
                type: FieldType.VarChar(maxLength: 100),
                description: "User's first name",
                isRequired: false,
                maxLength: 100
            ),
            FieldDefinition(
                name: "lastName",
                type: FieldType.VarChar(maxLength: 100),
                description: "User's last name",
                isRequired: false,
                maxLength: 100
            ),
            FieldDefinition(
                name: "createdAt",
                type: FieldType.DateTime,
                description: "When the user account was created",
                isRequired: true,
                defaultValue: DateTime.now()
            ),
            FieldDefinition(
                name: "updatedAt",
                type: FieldType.DateTime,
                description: "When the user account was last updated",
                isRequired: true,
                defaultValue: DateTime.now()
            )
        ],
        indexes: [
            IndexDefinition(
                name: "idx_user_username",
                fields: ["username"],
                isUnique: true,
                type: .BTree
            ),
            IndexDefinition(
                name: "idx_user_email",
                fields: ["email"],
                isUnique: true,
                type: .BTree
            )
        ],
        constraints: [
            ConstraintDefinition(
                name: "chk_user_email_format",
                type: .Check,
                fields: ["email"],
                expression: "email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'",
                description: "Email must match standard email format"
            )
        ]
    )
    
    print("âœ?User entity defined with \(userEntity.fields.size) fields, \(userEntity.indexes.size) indexes, and \(userEntity.constraints.size) constraints")
}

/// Example 3: Creating a schema and generating code
public func example3_SchemaGeneration() {
    // Define schema
    let userSchema = SchemaDefinition(
        name: "user_management",
        version: "1.0.0",
        description: "Schema for user management system",
        entities: [getUserEntity()],
        relationships: [
            RelationshipDefinition(
                name: "user_posts",
                type: .OneToMany,
                sourceEntity: "User",
                targetEntity: "Post",
                sourceField: "id",
                targetField: "userId"
            )
        ]
    )
    
    // Create schema manager and register the schema
    let schemaManager = SchemaManager()
    schemaManager.registerSchema(schema: userSchema)
    
    // Validate schema
    let validationResult = schemaManager.validateSchema(schema: userSchema)
    if validationResult.isValid {
        print("âœ?Schema validated successfully")
    } else {
        print("âœ?Schema validation failed:")
        for error in validationResult.errors {
            print("  - \(error)")
        }
    }
    
    // Generate code from schema
    let generator = CodeGenerator()
    let generatedCode = generator.generateCode(
        schema: userSchema,
        targetLanguage: .Cangjie,
        options: CodeGenerationOptions(
            includeValidation: true,
            includeDocumentation: true,
            includeExamples: true
        )
    )
    
    // Write generated code to file
    try await fs.writeFile(path: "./generated/UserModels.cj", content: generatedCode)
    
    print("âœ?Code generated from schema and saved to file")
}

// MARK: - Query Examples

/// Example 4: Fluent query building
public func example4_FluentQueryBuilding(client: ORMClient) {
    // Single record query
    let userQuery = client.createQuery()
        .select("id", "username", "email", "firstName", "lastName")
        .from("users")
        .where("id", .Equals, 123)
        .build()
    
    let userResult = try await client.executeQuery(query: userQuery)
    if let user = userResult.first() {
        print("Found user: \(user["username"] as? String ?? "Unknown")")
    }
    
    // Complex query with JOIN
    let complexQuery = client.createQuery()
        .select("u.id", "u.username", "p.title", "p.createdAt")
        .from("users u")
        .leftJoin("posts p", on: "u.id = p.userId")
        .where("u.active", .Equals, true)
        .andWhere("p.createdAt", .GreaterThan, "2023-01-01")
        .orderBy("p.createdAt", .Descending)
        .limit(10)
        .build()
    
    let results = try await client.executeQuery(query: complexQuery)
    print("Found \(results.size) user-posts combinations")
    
    // Batch operations
    let batchQuery = client.createQuery()
        .insertInto("users")
        .values([
            ["username": "john_doe", "email": "john@example.com"],
            ["username": "jane_smith", "email": "jane@example.com"],
            ["username": "bob_jones", "email": "bob@example.com"]
        ])
        .build()
    
    let batchResult = try await client.executeBatchQuery(query: batchQuery)
    print("Inserted \(batchResult.affectedRows) users in batch")
}

/// Example 5: Advanced querying with parameters
public func example5_AdvancedQuerying(client: ORMClient) {
    // Parameterized query to prevent injection
    let paramQuery = client.createQuery()
        .select("*")
        .from("users")
        .where("username", .Like, "%search_term%")
        .andWhere("active", .Equals, true)
        .orderBy("username", .Ascending)
        .limit(20)
        .offset(0)
        .build()
    
    let paramResult = try await client.executeQuery(query: paramQuery)
    print("Found \(paramResult.size) active users matching search")
    
    // Aggregation query
    let aggQuery = client.createQuery()
        .select("COUNT(*) as user_count", "AVG(age) as avg_age")
        .from("users")
        .where("created_at", .GreaterThan, "2023-01-01")
        .build()
    
    let aggResult = try await client.executeQuery(query: aggQuery)
    if !aggResult.isEmpty() {
        let row = aggResult[0]
        let count = row["user_count"] as? Int64 ?? 0
        let avgAge = row["avg_age"] as? Double ?? 0.0
        print("New users since 2023: \(count), average age: \(avgAge)")
    }
    
    // Subquery
    let subQuery = client.createQuery()
        .select("*")
        .from("users")
        .where("id", .In, client.createQuery()
            .select("user_id")
            .from("user_roles")
            .where("role", .Equals, "admin")
        )
        .build()
    
    let subResult = try await client.executeQuery(query: subQuery)
    print("Found \(subResult.size) admin users")
}

// MARK: - CRUD Examples

/// Example 6: Complete CRUD operations
public func example6_CRUDOperations(client: ORMClient) {
    // CREATE
    let newUser = [
        "username": "ai_example_user",
        "email": "ai@example.com",
        "first_name": "AI",
        "last_name": "Example",
        "active": true,
        "created_at": DateTime.now().toISOString(),
        "updated_at": DateTime.now().toISOString()
    ]
    
    let userId = try await client.insert(table: "users", data: newUser)
    print("âœ?Created user with ID: \(userId)")
    
    // READ
    let user = try await client.findById(table: "users", id: userId)
    if let userData = user {
        print("âœ?Retrieved user: \(userData["username"] as? String ?? "Unknown")")
    }
    
    // UPDATE
    let updateData = ["last_name": "Updated", "updated_at": DateTime.now().toISOString()]
    let updated = try await client.update(table: "users", id: userId, data: updateData)
    if updated {
        print("âœ?Updated user \(userId)")
    }
    
    // Conditional update
    let conditionalUpdate = client.createQuery()
        .update("users")
        .set(["last_login": DateTime.now().toISOString()])
        .where("id", .Equals, userId)
        .build()
    
    let updateResult = try await client.execute(query: conditionalUpdate)
    print("âœ?Updated login time for user \(userId), affected rows: \(updateResult.affectedRows)")
    
    // DELETE (soft delete example)
    let softDelete = try await client.update(
        table: "users", 
        id: userId, 
        data: ["deleted_at": DateTime.now().toISOString(), "active": false]
    )
    
    if softDelete {
        print("âœ?Soft deleted user \(userId)")
    }
    
    // DELETE (hard delete option)
    // let hardDelete = try await client.delete(table: "users", id: userId)
    // print("âœ?Hard deleted user \(userId)")
}

/// Example 7: Batch operations
public func example7_BatchOperations(client: ORMClient) {
    // Batch insert
    let usersToInsert = [
        ["username": "user1", "email": "user1@example.com", "active": true],
        ["username": "user2", "email": "user2@example.com", "active": true],
        ["username": "user3", "email": "user3@example.com", "active": true]
    ]
    
    let insertedIds = try await client.batchInsert(table: "users", data: usersToInsert)
    print("âœ?Batch inserted \(insertedIds.size) users: \(insertedIds)")
    
    // Batch update
    let updateConditions = [
        ["username": "user1", "active": false],
        ["username": "user2", "active": false]
    ]
    
    let updateCount = try await client.batchUpdate(
        table: "users",
        updates: updateConditions,
        field: "username"
    )
    
    print("âœ?Batch updated \(updateCount) users")
    
    // Batch delete
    let usersToDelete = ["user1", "user2", "user3"]
    let deleteCount = try await client.batchDelete(
        table: "users",
        field: "username",
        values: usersToDelete
    )
    
    print("âœ?Batch deleted \(deleteCount) users")
}

// MARK: - Transaction Examples

/// Example 8: Transaction management
public func example8_TransactionManagement(client: ORMClient) {
    // Simple transaction
    let transactionResult = try await client.transaction { tx in
        // Create user
        let userId = try await tx.insert(
            table: "users",
            data: [
                "username": "transaction_user",
                "email": "transaction@example.com",
                "active": true
            ]
        )
        
        // Create related profile
        try await tx.insert(
            table: "user_profiles",
            data: [
                "user_id": userId,
                "bio": "Created in transaction",
                "joined_date": DateTime.now().toISOString()
            ]
        )
        
        print("âœ?Created user and profile in transaction")
        return userId
    }
    
    print("âœ?Transaction completed successfully, user ID: \(transactionResult)")
    
    // Transaction with error handling and rollback
    do {
        let result = try await client.transaction { tx in
            // Insert user
            let userId = try await tx.insert(
                table: "users",
                data: [
                    "username": "rollback_test",
                    "email": "rollback@example.com",
                    "active": true
                ]
            )
            
            // Insert profile (but this will intentionally fail due to constraint)
            try await tx.insert(
                table: "user_profiles",
                data: [
                    "user_id": userId + 9999999,  // Non-existent user ID to trigger foreign key error
                    "bio": "This will fail",
                    "joined_date": DateTime.now().toISOString()
                ]
            )
            
            return userId
        }
        
        print("âœ?Transaction should have failed but didn't")
    } catch {
        print("âœ?Transaction rolled back as expected due to constraint violation: \(error)")
    }
    
    // Transaction with savepoint
    let spResult = try await client.transaction { tx in
        // Insert first user
        let user1Id = try await tx.insert(
            table: "users",
            data: [
                "username": "savepoint_user1",
                "email": "sp1@example.com",
                "active": true
            ]
        )
        
        // Create savepoint
        try await tx.createSavepoint(name: "after_first_insert")
        
        // Insert second user
        let user2Id = try await tx.insert(
            table: "users",
            data: [
                "username": "savepoint_user2",
                "email": "sp2@example.com", 
                "active": true
            ]
        )
        
        // Something goes wrong, rollback to savepoint
        // In this example, we'll continue without rolling back
        // But if we wanted to rollback: try await tx.rollbackToSavepoint(name: "after_first_insert")
        
        print("âœ?Transaction with savepoint: created users \(user1Id) and \(user2Id)")
        return (user1Id, user2Id)
    }
    
    print("âœ?Transaction with savepoint completed successfully")
}

// MARK: - Synchronization Examples

/// Example 9: Data synchronization
public func example9_DataSynchronization() {
    // Create sync configuration
    let syncConfig = SyncConfig(
        batchSize: 1000,
        maxRetries: 3,
        syncInterval: Duration.seconds(30),
        conflictResolution: .LastWriteWins,
        enableChangeDetection: true,
        enableRealtimeSync: true,
        realtimeSyncInterval: Duration.milliseconds(100)
    )
    
    // Create sync manager
    let sourceAdapter = createDatabaseAdapter(type: .PostgreSQL, config: getPostgresConfig())
    let targetAdapter = createDatabaseAdapter(type: .MySQL, config: getMysqlConfig())
    
    let syncManager = SyncManager(
        sourceAdapter: sourceAdapter,
        targetAdapter: targetAdapter,
        config: syncConfig
    )
    
    // Configure sync operation
    let syncOperation = SyncOperation(
        id: "user_sync_001",
        type: .RealTimeSync,
        source: "postgres://users_table",
        target: "mysql://users_table",
        status: .Pending,
        options: [
            "tables": ["users", "profiles"],
            "conflictResolution": "last_write_wins",
            "batchSize": 1000
        ]
    )
    
    // Start synchronization
    let syncResult = try await syncManager.executeSync(operation: syncOperation)
    
    print("âœ?Sync completed: \(syncResult.success ? 'SUCCESS' : 'FAILURE')")
    print("  Processed: \(syncResult.recordsProcessed)")
    print("  Synced: \(syncResult.recordsSynced)")
    print("  Failed: \(syncResult.recordsFailed)")
    
    if !syncResult.conflicts.isEmpty {
        print("  Conflicts resolved: \(syncResult.conflicts.size)")
    }
}

/// Example 10: Conflict resolution in sync
public func example10_ConflictResolution() {
    // Set up conflict resolution strategies
    let resolver = ConflictResolver()
    
    // Register different resolution strategies
    resolver.registerStrategy(name: "last_write_wins", strategy: LastWriteWinsStrategy())
    resolver.registerStrategy(name: "source_wins", strategy: SourceWinsStrategy()) 
    resolver.registerStrategy(name: "target_wins", strategy: TargetWinsStrategy())
    resolver.registerStrategy(name: "merge", strategy: MergeStrategy())
    resolver.registerStrategy(name: "manual", strategy: ManualResolutionStrategy())
    
    // Simulate conflict detection and resolution
    let conflict = Conflict(
        id: "conflict_001",
        field: "email",
        sourceValue: "updated@example.com",
        targetValue: "original@example.com",
        timestamp: DateTime.now(),
        severity: .Medium,
        description: "Email value differs between source and target"
    )
    
    // Resolve using last-write-wins strategy
    let resolutionResult = try await resolver.resolve(
        conflict: conflict,
        strategyName: "last_write_wins"
    )
    
    print("âœ?Conflict resolved: \(resolutionResult.resolvedValue as? String ?? "Unknown")")
    print("  Using strategy: \(resolutionResult.strategyUsed)")
    print("  Resolution notes: \(resolutionResult.notes)")
}

// MARK: - Error Handling Examples

/// Example 11: Comprehensive error handling
public func example11_ErrorHandling(client: ORMClient) {
    do {
        // Attempt an operation that might fail
        let result = try await client.findById(table: "nonexistent_table", id: 123)
        
        if result == None {
            print("âœ?Expected result: no record found")
        } else {
            print("Found record: \(result!)")
        }
    } catch DatabaseError.ConnectionFailed(let message) {
        print("âœ?Connection failed: \(message)")
        // Handle connection failure - maybe retry or use fallback
    } catch DatabaseError.QueryFailed(let query, let message) {
        print("âœ?Query failed: \(message) for query: \(query)")
        // Handle query failure - possibly validate input or check SQL
    } catch DatabaseError.ConstraintViolation(let constraint, let message) {
        print("âœ?Constraint violation: \(message) in constraint: \(constraint)")
        // Handle constraint violation - might need to adjust data
    } catch DatabaseError.Timeout(let timeout) {
        print("âœ?Operation timed out after \(timeout)")
        // Handle timeout - maybe increase timeout or implement retry logic
    } catch let error as DatabaseError {
        print("âœ?Database error: \(error)")
        // Handle other database errors
    } catch {
        print("âœ?Unexpected error: \(error)")
        // Handle other unexpected errors
    }
    
    // Example of validation error handling
    do {
        let validationResult = validateUserData(userData: ["email": "invalid-email"])
        if !validationResult.isValid {
            print("âœ?Validation failed:")
            for error in validationResult.errors {
                print("  - \(error)")
            }
        }
    } catch {
        print("âœ?Validation error during processing: \(error)")
    }
}

/// Example 12: Error recovery and retry patterns
public func example12_ErrorRecoveryAndRetry(client: ORMClient) {
    let retryConfig = RetryConfig(
        maxRetries: 5,
        baseDelay: Duration.milliseconds(100),
        maxDelay: Duration.seconds(5),
        backoffMultiplier: 2.0,
        retryableErrors: [".ConnectionFailed", ".Timeout", ".Deadlock"]
    )
    
    // Implement retry pattern with exponential backoff
    func executeWithRetry<T>(operation: () async throws -> T) async throws -> T {
        var lastError: Error?
        
        for attempt in 0..<retryConfig.maxRetries {
            do {
                let result = try await operation()
                print("âœ?Operation succeeded on attempt \(attempt + 1)")
                return result
            } catch error {
                lastError = error
                print("Attempt \(attempt + 1) failed: \(error)")
                
                if attempt < retryConfig.maxRetries - 1 {
                    // Calculate delay with exponential backoff
                    let delay = min(
                        retryConfig.baseDelay.multiplying(by: pow(retryConfig.backoffMultiplier, Double(attempt))),
                        retryConfig.maxDelay
                    )
                    
                    print("Waiting \(delay) before retry...")
                    Thread.sleep(delay)
                }
            }
        }
        
        print("âœ?All \(retryConfig.maxRetries) retry attempts failed")
        throw lastError!  // Throw the last error
    }
    
    // Example usage
    do {
        let result = try await executeWithRetry {
            return try await client.findById(table: "users", id: 123)
        }
        print("âœ?Successfully retrieved user after potential retries")
    } catch {
        print("âœ?Final operation failed after all retries: \(error)")
    }
}

// MARK: - Performance Optimization Examples

/// Example 13: Performance optimization techniques
public func example13_PerformanceOptimization(client: ORMClient) {
    // Use connection pooling (configured automatically in client)
    print("âœ?Using connection pooling for performance")
    
    // Implement query optimization
    let optimizedQuery = client.createQuery()
        .select("id", "username")  // Only select needed fields
        .from("users")
        .where("active", .Equals, true)  // Use indexed field for filtering
        .orderBy("username", .Ascending)  // Use indexed field for sorting
        .limit(100)  // Always use LIMIT for large datasets
        .build()
    
    let startTime = DateTime.now()
    let result = try await client.executeQuery(query: optimizedQuery)
    let endTime = DateTime.now()
    
    let duration = endTime.timeIntervalSince(startTime)
    print("âœ?Query executed in \(duration.milliseconds)ms, returned \(result.size) records")
    
    // Batch operations for better performance
    let batchData = Array(1...1000).map { i in
        ["username": "perf_user_\(i)", "email": "perf_\(i)@example.com"]
    }
    
    let batchStart = DateTime.now()
    _ = try await client.batchInsert(table: "users", data: batchData)
    let batchEnd = DateTime.now()
    
    let batchDuration = batchEnd.timeIntervalSince(batchStart)
    print("âœ?Batch inserted 1000 records in \(batchDuration.milliseconds)ms")
    
    // Use prepared statements for repeated queries
    let preparedQuery = try await client.prepare(query: "SELECT * FROM users WHERE username = ?")
    
    for i in 1...10 {
        let prepResult = try await client.executePrepared(queryId: preparedQuery, parameters: ["perf_user_\(i)"])
        print("  Prepared query returned \(prepResult.size) results for perf_user_\(i)")
    }
    
    try await client.closePrepared(queryId: preparedQuery)
    print("âœ?Used prepared statements for performance")
    
    // Enable caching if available
    client.enableCaching(enabled: true)
    print("âœ?Caching enabled for repeated queries")
}

/// Example 14: Caching strategies
public func example14_CachingStrategies(client: ORMClient) {
    // Schema caching
    let schemaCache = SchemaCache(maxSize: 1000)
    schemaCache.set(entityName: "User", schema: getUserSchema())
    let cachedSchema = schemaCache.get(entityName: "User")
    
    if cachedSchema != None {
        print("âœ?Schema retrieved from cache")
    }
    
    // Query result caching
    let resultCache = ResultCache(maxSize: 10000)
    let queryKey = "active_users_list"
    
    if let cachedResult = resultCache.get(key: queryKey) as? Array<HashMap<String, Any>> {
        print("âœ?Query result retrieved from cache: \(cachedResult.size) records")
    } else {
        // Execute query and cache result
        let freshResult = try await client.findAll(table: "users", condition: "active = true")
        resultCache.set(key: queryKey, value: freshResult, ttl: Duration.minutes(5))
        print("âœ?Query result cached with 5-minute TTL: \(freshResult.size) records")
    }
    
    // Enable client-side caching for frequently accessed data
    client.enableQueryCaching(enabled: true, ttl: Duration.minutes(10))
    print("âœ?Client-side query caching enabled with 10-minute TTL")
}

// MARK: - AI-Specific Usage Examples

/// Example 15: AI-friendly API usage patterns
public func example15_AIFriendlyAPIMethods(client: ORMClient) {
    // Use predictable method names for AI generation
    let users = try await getUsers(activeOnly: true, limit: 100)
    print("âœ?Used predictable method name for AI recognition")
    
    // Consistent error response format
    let apiResponse = wrapInApiFormat {
        return try await client.findAll(table: "users", condition: "active = true")
    }
    
    print("âœ?Wrapped result in consistent API response format")
    
    // Use descriptive parameter names for AI understanding
    let filteredUsers = try await getUsersWithFilters(
        isActive: true,
        minAge: 18,
        maxAge: 65,
        country: "US",
        includeProfile: true
    )
    
    print("âœ?Used descriptive parameters for clear AI understanding")
    
    // Provide structured metadata
    let resultWithMeta = getResultWithMetadata(
        data: filteredUsers,
        pagination: PaginationInfo(currentPage: 1, totalPages: 1, totalRecords: Int64(filteredUsers.size)),
        executionTime: Duration.zero,  // Would calculate actual time in real implementation
        query: "SELECT * FROM users WHERE active = true AND age BETWEEN 18 AND 65"
    )
    
    print("âœ?Added structured metadata for AI consumption")
}

/// Example 16: Type annotations for AI learning
public func example16_TypeAnnotations(client: ORMClient) {
    // Use explicit type annotations to help AI understand the code
    let userId: Int64 = 123
    let username: String = "example_user"
    let isActive: Bool = true
    let createdAt: DateTime = DateTime.now()
    let profileData: HashMap<String, Any> = HashMap<String, Any>()
    
    // Explicit type parameters for collections
    let userFields: Array<String> = ["id", "username", "email", "active"]
    let userConditions: HashMap<String, Any> = HashMap<String, Any>([
        "id": userId,
        "active": isActive
    ])
    
    // Typed queries
    let query: SelectQuery = client.createQuery()
        .select(userFields)
        .from("users")
        .where("id", .Equals, userId)
        .build()
    
    let result: QueryResult = try await client.execute(query: query)
    let users: Array<HashMap<String, Any>> = result.data
    
    print("âœ?Used explicit type annotations to help AI understand data types")
    
    // Type-safe operations
    for user: HashMap<String, Any> in users {
        let id: Int64? = user["id"] as? Int64
        let name: String? = user["username"] as? String
        let active: Bool? = user["active"] as? Bool
        
        if let userId = id, let userName = name {
            print("  Processing user \(userName) (ID: \(userId)) with type-safe extraction")
        }
    }
}

/// Example 17: Documentation and annotations for AI
public func example17_DocumentationForAI(client: ORMClient) {
    // Use extensive inline documentation that AI can parse
    /*
     * Function: getUserActivityReport
     * Purpose: Generate a comprehensive activity report for a user
     * Input: userId (Int64) - The unique identifier of the user
     *        startDate (DateTime) - Beginning of the reporting period  
     *        endDate (DateTime) - End of the reporting period
     *        
     * Output: ActivityReport - Structured report containing:
     *   - loginCount: Total number of logins in the period
     *   - lastLogin: DateTime of last login in the period
     *   - actionsPerformed: Count of actions taken by user
     *   - averageSessionDuration: Average time spent per session
     *   
     * Process: 
     *   1. Query login_events table using userId and date range
     *   2. Query user_actions table using userId and date range
     *   3. Aggregate data to compute metrics
     *   4. Return structured report object
     *   
     * Performance: Expected execution time < 200ms for user with < 10K events
     *              Efficiently uses indexes on user_id and timestamp columns
     *   
     * Error Handling: 
     *   - Handles missing user gracefully (returns empty report)
     *   - Handles database errors with structured error responses
     *   - Validates date range to prevent invalid queries
     */
    let report = try await getUserActivityReport(
        userId: 123,
        startDate: DateTime.now().subtracting(Duration.days(30)),
        endDate: DateTime.now()
    )
    
    print("âœ?Generated AI-friendly documentation for method")
    
    // Use consistent naming conventions that AI can learn
    let normalizedUserData = normalizeInputData(rawData: getRawUserData())
    let validatedUserModel = validateUserModel(input: normalizedUserData)
    let processedUserEntity = try await processUserEntity(model: validatedUserModel)
    
    print("âœ?Used consistent, predictable naming patterns")
}

// MARK: - Helper Functions

/// Get a sample user entity definition
private func getUserEntity() -> EntityDefinition {
    return EntityDefinition(
        name: "User",
        description: "User entity with comprehensive field definitions",
        fields: [
            FieldDefinition(
                name: "id",
                type: .Long,
                description: "Primary key identifier",
                isRequired: true,
                isPrimaryKey: true,
                isAutoIncrement: true
            ),
            FieldDefinition(
                name: "username", 
                type: .VarChar(maxLength: 50),
                description: "Unique username",
                isRequired: true,
                isUnique: true
            ),
            FieldDefinition(
                name: "email",
                type: .VarChar(maxLength: 255),
                description: "User's email address",
                isRequired: true,
                isUnique: true
            ),
            FieldDefinition(
                name: "active",
                type: .Boolean,
                description: "Whether the user is active",
                isRequired: true,
                defaultValue: true
            ),
            FieldDefinition(
                name: "created_at",
                type: .DateTime,
                description: "When the user was created",
                isRequired: true
            ),
            FieldDefinition(
                name: "updated_at", 
                type: .DateTime,
                description: "When the user was last updated",
                isRequired: true
            )
        ],
        indexes: [
            IndexDefinition(
                name: "idx_users_username",
                fields: ["username"],
                isUnique: true
            ),
            IndexDefinition(
                name: "idx_users_active_created",
                fields: ["active", "created_at"],
                isUnique: false
            )
        ]
    )
}

/// Get user schema
private func getUserSchema() -> SchemaDefinition {
    return SchemaDefinition(
        name: "user_schema",
        version: "1.0.0", 
        description: "Schema for user management",
        entities: [getUserEntity()]
    )
}

/// Create PostgreSQL database config
private func getPostgresConfig() -> DatabaseConfig {
    return DatabaseConfig(
        type: DatabaseType.PostgreSQL,
        host: "localhost",
        port: 5432,
        database: "users_db",
        username: "pg_user",
        password: "pg_password",
        poolSize: 10
    )
}

/// Create MySQL database config
private func getMysqlConfig() -> DatabaseConfig {
    return DatabaseConfig(
        type: DatabaseType.MySQL,
        host: "localhost", 
        port: 3306,
        database: "users_db",
        username: "mysql_user",
        password: "mysql_password",
        poolSize: 10
    )
}

/// Validate user data
private func validateUserData(userData: HashMap<String, Any>) -> ValidationResult {
    var errors: Array<String> = []
    var warnings: Array<String> = []
    
    // Validate required fields
    if !userData.containsKey("username") || (userData["username"] as? String ?? "").isEmpty {
        errors.append("Username is required")
    }
    
    if !userData.containsKey("email") || (userData["email"] as? String ?? "").isEmpty {
        errors.append("Email is required")
    }
    
    // Validate email format
    if let email = userData["email"] as? String {
        if !isValidEmail(email: email) {
            errors.append("Invalid email format: \(email)")
        }
    }
    
    return ValidationResult(
        isValid: errors.isEmpty,
        errors: errors,
        warnings: warnings
    )
}

/// Validate email format
private func isValidEmail(email: String) -> Bool {
    // Simple email validation - in a real implementation would use more robust validation
    let pattern = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
    return email.matches(pattern: pattern)  // Assuming String has matches method
}

/// Normalize input data
private func normalizeInputData(rawData: HashMap<String, Any>) -> HashMap<String, Any> {
    var normalized = rawData
    
    // Normalize email to lowercase
    if let email = rawData["email"] as? String {
        normalized["email"] = email.lowercased()
    }
    
    // Normalize username to remove extra spaces
    if let username = rawData["username"] as? String {
        normalized["username"] = username.trimmingWhitespace()
    }
    
    return normalized
}

/// Validate user model
private func validateUserModel(input: HashMap<String, Any>) -> HashMap<String, Any> {
    // Perform validation on the input model
    // Return validated model, possibly with corrections
    return input  // Simplified implementation
}

/// Process user entity
private func processUserEntity(model: HashMap<String, Any>) async throws -> HashMap<String, Any> {
    // Process the user entity in the database
    // This would involve saving to the database
    return model  // Simplified implementation
}

/// Get raw user data
private func getRawUserData() -> HashMap<String, Any> {
    var rawData = HashMap<String, Any>()
    rawData["username"] = "sample_user"
    rawData["email"] = "sample@example.com"
    rawData["active"] = true
    rawData["profile"] = HashMap<String, Any>([
        "firstName": "Sample",
        "lastName": "User",
        "age": 30
    ])
    
    return rawData
}

/// Get users with filters
private func getUsersWithFilters(
    isActive: Bool,
    minAge: Int32,
    maxAge: Int32,
    country: String,
    includeProfile: Bool
) async throws -> Array<HashMap<String, Any>> {
    // This would build a query based on the provided filters
    // For now, returning a mock result
    return [
        [
            "id": Int64(1),
            "username": "filtered_user",
            "email": "filtered@example.com",
            "active": isActive,
            "age": Int64(minAge + 5)
        ]
    ]
}

/// Wrap operation result in API format
private func wrapInApiFormat<T>(operation: () async throws -> T) -> ApiResponse<T> {
    do {
        let result = try await operation()
        return ApiResponse.success(data: result, message: "Operation successful")
    } catch error {
        return ApiResponse.error(
            statusCode: 500,
            message: "Operation failed",
            error: createApiError(from: error)
        )
    }
}

/// Create API error from operation error
private func createApiError(from error: Error) -> ApiError {
    return ApiError(
        code: "OPERATION_FAILED",
        message: "Operation failed: \(error)",
        details: HashMap<String, Any>(),
        resolutionHints: ["Check inputs and try again", "Contact administrator if issue persists"]
    )
}

/// Get result with metadata
private func getResultWithMetadata<T>(
    data: T,
    pagination: PaginationInfo,
    executionTime: Duration,
    query: String
) -> ResultWithMetadata<T> {
    return ResultWithMetadata(
        data: data,
        pagination: pagination,
        executionTime: executionTime,
        query: query
    )
}

/// Get users with active filter
private func getUsers(activeOnly: Bool, limit: Int64) async throws -> Array<HashMap<String, Any>> {
    // Mock implementation - would query database in real implementation
    return [
        [
            "id": Int64(1),
            "username": "active_user",
            "email": "active@example.com",
            "active": activeOnly
        ]
    ]
}

// MARK: - Supporting Types

/// API Response wrapper
public class ApiResponse<T> {
    public let success: Bool
    public let data: T?
    public let error: ApiError?
    public let timestamp: DateTime
    
    public init(success: Bool, data: T? = None, error: ApiError? = None, timestamp: DateTime = DateTime.now()) {
        self.success = success
        self.data = data
        self.error = error
        self.timestamp = timestamp
    }
    
    public static func success(data: T, message: String = "Operation successful") -> ApiResponse<T> {
        return ApiResponse(success: true, data: data)
    }
    
    public static func error(statusCode: Int32, message: String, error: ApiError? = None) -> ApiResponse<T> {
        return ApiResponse(success: false, error: error ?? ApiError(code: String(statusCode), message: message))
    }
}

/// Pagination info
public class PaginationInfo {
    public let currentPage: Int32
    public let totalPages: Int32
    public let totalRecords: Int64
    public let pageSize: Int32
    
    public init(currentPage: Int32, totalPages: Int32, totalRecords: Int64, pageSize: Int32 = 20) {
        self.currentPage = currentPage
        self.totalPages = totalPages
        self.totalRecords = totalRecords
        self.pageSize = pageSize
    }
}

/// Result with metadata wrapper
public class ResultWithMetadata<T> {
    public let data: T
    public let pagination: PaginationInfo?
    public let executionTime: Duration
    public let query: String
    public let serverInfo: ServerInfo?
    
    public init(data: T, pagination: PaginationInfo? = None, executionTime: Duration, query: String, serverInfo: ServerInfo? = None) {
        self.data = data
        self.pagination = pagination
        self.executionTime = executionTime
        self.query = query
        self.serverInfo = serverInfo
    }
}

/// Server information
public class ServerInfo {
    public let version: String
    public let uptime: Duration
    public let connections: Int32
    
    public init(version: String, uptime: Duration, connections: Int32) {
        self.version = version
        self.uptime = uptime
        self.connections = connections
    }
}

/// API Error
public class ApiError {
    public let code: String
    public let message: String
    public let details: HashMap<String, Any>
    public let resolutionHints: Array<String>
    
    public init(
        code: String,
        message: String,
        details: HashMap<String, Any> = HashMap<String, Any>(),
        resolutionHints: Array<String> = []
    ) {
        self.code = code
        self.message = message
        self.details = details
        self.resolutionHints = resolutionHints
    }
}

/// Schema Cache
public class SchemaCache {
    private var cache: HashMap<String, Any> = HashMap<String, Any>()
    private var maxSize: Int32
    private var accessOrder: Array<String> = []
    
    public init(maxSize: Int32 = 100) {
        self.maxSize = maxSize
    }
    
    public func set(entityName: String, schema: Any) {
        if !self.cache.containsKey(entityName) && self.cache.size >= self.maxSize {
            // Remove least recently used
            if !self.accessOrder.isEmpty {
                let lruKey = self.accessOrder.remove(at: 0)
                self.cache.remove(key: lruKey)
            }
        }
        
        self.cache[entityName] = schema
        self.accessOrder.append(entityName)  // Move to end (most recently used)
    }
    
    public func get(entityName: String) -> Any? {
        let schema = self.cache[entityName]
        if schema != None {
            // Move to end (most recently used)
            if let index = self.accessOrder.firstIndex(of: entityName) {
                self.accessOrder.remove(at: index)
                self.accessOrder.append(entityName)
            }
        }
        return schema
    }
}

/// Result Cache
public class ResultCache {
    private var cache: HashMap<String, CachedResult> = HashMap<String, CachedResult>()
    
    public init() {}
    
    public func set(key: String, value: Any, ttl: Duration) {
        let expiration = DateTime.now().addingTimeInterval(ttl)
        self.cache[key] = CachedResult(value: value, expiresAt: expiration)
    }
    
    public func get(key: String) -> Any? {
        if let cachedResult = self.cache[key], cachedResult.expiresAt > DateTime.now() {
            return cachedResult.value
        }
        
        // Remove expired entry
        self.cache.remove(key: key)
        return None
    }
}

/// Cached Result
public class CachedResult {
    public let value: Any
    public let expiresAt: DateTime
    
    public init(value: Any, expiresAt: DateTime) {
        self.value = value
        self.expiresAt = expiresAt
    }
}

/// Alert statistics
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
    public var highErrorRateAlerts: Int64 = 0
    public var lowThroughputAlerts: Int64 = 0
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
        // Calculate average resolution time if possible
        // This would require tracking when alerts were created vs resolved
        return None
    }
}

/// Alert Error
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(channel: String, error: String)
    case configError(message: String)
    
    public var message: String {
        switch self {
            case .alertNotFound(let id):
                return "Alert with ID \(id) not found"
            case .invalidAlertData(let details):
                return "Invalid alert data: \(details.joined(separator: ", "))"
            case .notificationFailed(let channel, let error):
                return "Failed to send notification via \(channel): \(error)"
            case .configError(let message):
                return "Configuration error: \(message)"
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
        case .HighErrorRate: stats.highErrorRateAlerts += 1
        case .LowThroughput: stats.lowThroughputAlerts += 1
        default: break
    }
}
