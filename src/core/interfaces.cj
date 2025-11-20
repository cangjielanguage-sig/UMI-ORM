package umi.orm.core

import umi.orm.utils.{NodeInfo, NodeStatus}
import std.time.{DateTime, Duration}
import std.collections.{Array, Dictionary, Iterator}

/// Common interfaces and base classes for UMI-ORM core components

// MARK: - Database Interfaces

/// Database Connection Interface
/// Defines the contract for all database connections
public interface IDatabaseConnection {
    /// Open connection to database
    func open(): Void throws UMIError
    
    /// Close database connection
    func close(): Void throws UMIError
    
    /// Check if connection is active
    func isOpen(): Bool
    
    /// Execute a query and return results
    func execute(query: String, parameters: Array<Any>? = None): QueryResult throws UMIError
    
    /// Execute a query that doesn't return results (INSERT, UPDATE, DELETE)
    func executeNonQuery(query: String, parameters: Array<Any>? = None): Int64 throws UMIError
    
    /// Start a transaction
    func beginTransaction(): Transaction throws UMIError
    
    /// Commit current transaction
    func commit(): Void throws UMIError
    
    /// Rollback current transaction
    func rollback(): Void throws UMIError
    
    /// Get database metadata
    func getMetadata(): DatabaseMetadata throws UMIError
}

/// Query Result Interface
/// Represents the result of a database query
public interface IQueryResult {
    /// Number of rows affected
    func getAffectedRows(): Int64
    
    /// Get all rows as array of dictionaries
    func getRows(): Array<Dictionary<String, Any>>
    
    /// Get first row as dictionary
    func getFirstRow(): Dictionary<String, Any>?
    
    /// Get single column from all rows
    func getColumn(columnName: String): Array<Any>
    
    /// Get single value from first row and first column
    func getScalar(): Any?
    
    /// Check if result has rows
    func hasRows(): Bool
    
    /// Iterate through results
    func iterator(): Iterator<Dictionary<String, Any>>
}

/// Transaction Interface
/// Represents a database transaction
public interface ITransaction : IDatabaseConnection {
    /// Get transaction ID
    func getTransactionId(): String
    
    /// Get transaction isolation level
    func getIsolationLevel(): IsolationLevel
    
    /// Set savepoint within transaction
    func setSavepoint(name: String): Void throws UMIError
    
    /// Rollback to savepoint
    func rollbackToSavepoint(name: String): Void throws UMIError
    
    /// Release savepoint
    func releaseSavepoint(name: String): Void throws UMIError
}

/// Database Adapter Interface
/// Defines the contract for database-specific implementations
public interface IDatabaseAdapter {
    /// Get database type
    func getDatabaseType(): DatabaseType
    
    /// Create connection using configuration
    func createConnection(config: DatabaseConfig): IDatabaseConnection throws UMIError
    
    /// Generate SQL for specific operation
    func generateSql(operation: QueryOperation): String throws UMIError
    
    /// Parse native error to UMIError
    func parseError(error: Any): UMIError
    
    /// Get database-specific features
    func getSupportedFeatures(): Array<DatabaseFeature>
    
    /// Validate query before execution
    func validateQuery(query: Query): Void throws UMIError
    
    /// Escape identifiers (table names, column names)
    func escapeIdentifier(identifier: String): String
    
    /// Escape string values
    func escapeString(value: String): String
    
    /// Get native type mapping
    func getTypeMapping(fieldType: FieldType): String
}

// MARK: - Query Builder Interfaces

/// Query Builder Interface
/// Defines the contract for building database queries
public interface IQueryBuilder {
    /// Select specific columns
    func select(columns: Array<String>): IQueryBuilder
    
    /// Set table to query from
    func from(table: String): IQueryBuilder
    
    /// Add WHERE condition
    func where(condition: WhereClause): IQueryBuilder
    
    /// Add AND condition
    func andWhere(condition: WhereClause): IQueryBuilder
    
    /// Add OR condition
    func orWhere(condition: WhereClause): IQueryBuilder
    
    /// Add JOIN clause
    func join(table: String, onCondition: String, joinType: JoinType = JoinType.Inner): IQueryBuilder
    
    /// Add GROUP BY clause
    func groupBy(columns: Array<String>): IQueryBuilder
    
    /// Add HAVING clause
    func having(condition: WhereClause): IQueryBuilder
    
    /// Add ORDER BY clause
    func orderBy(column: String, direction: OrderDirection = OrderDirection.Asc): IQueryBuilder
    
    /// Set LIMIT clause
    func limit(count: Int64): IQueryBuilder
    
    /// Set OFFSET clause
    func offset(count: Int64): IQueryBuilder
    
    /// Build final query
    func build(): Query throws UMIError
    
    /// Execute query and return results
    func execute(): IQueryResult throws UMIError
    
    /// Execute query and return single result
    func first(): Dictionary<String, Any>? throws UMIError
    
    /// Execute query and return count
    func count(): Int64 throws UMIError
}

/// Schema Management Interfaces

/// Schema Parser Interface
/// Defines the contract for parsing schema definitions
public interface ISchemaParser {
    /// Parse schema from JSON string
    func parseFromJson(json: String): Schema throws UMIError
    
    /// Parse schema from YAML string
    func parseFromYaml(yaml: String): Schema throws UMIError
    
    /// Parse schema from file
    func parseFromFile(filePath: String): Schema throws UMIError
    
    /// Validate schema structure
    func validateSchema(schema: Schema): Void throws UMIError
}

/// Code Generator Interface
/// Defines the contract for generating client code from schemas
public interface ICodeGenerator {
    /// Get supported target languages
    func getSupportedLanguages(): Array<String>
    
    /// Generate code for specific target language
    func generate(schema: Schema, targetLanguage: String, outputPath: String): GenerationResult throws UMIError
    
    /// Validate generation parameters
    func validateParameters(schema: Schema, targetLanguage: String, outputPath: String): Void throws UMIError
}

/// Synchronization Interfaces

/// Sync Engine Interface
/// Defines the contract for data synchronization
public interface ISyncEngine {
    /// Start continuous synchronization
    func startSync(config: SyncConfig): Void throws UMIError
    
    /// Stop synchronization
    func stopSync(): Void throws UMIError
    
    /// Perform one-time synchronization
    func syncOnce(config: SyncConfig): SyncResult throws UMIError
    
    /// Get sync status
    func getSyncStatus(): SyncStatus
    
    /// Resolve conflicts using specified strategy
    func resolveConflicts(conflicts: Array<Conflict>, strategy: ConflictResolutionStrategy): Array<ConflictResolution> throws UMIError
}

/// Security Interfaces

/// Authentication Service Interface
/// Defines the contract for user authentication
public interface IAuthService {
    /// Authenticate user with credentials
    func authenticate(username: String, password: String): AuthResult throws UMIError
    
    /// Validate JWT token
    func validateToken(token: String): TokenValidationResult throws UMIError
    
    /// Generate JWT token for user
    func generateToken(user: User, expiration: Duration): String throws UMIError
    
    /// Refresh expired token
    func refreshToken(refreshToken: String): AuthResult throws UMIError
    
    /// Logout user and invalidate token
    func logout(token: String): Void throws UMIError
}

/// Authorization Service Interface
/// Defines the contract for checking user permissions
public interface IAuthorizationService {
    /// Check if user has specific permission
    func hasPermission(userId: String, resource: String, action: String): Bool throws UMIError
    
    /// Check if user has any of specified permissions
    func hasAnyPermission(userId: String, permissions: Array<PermissionCheck>): Bool throws UMIError
    
    /// Get all permissions for user
    func getUserPermissions(userId: String): Array<Permission> throws UMIError
    
    /// Add permission to user
    func grantPermission(userId: String, permission: Permission): Void throws UMIError
    
    /// Remove permission from user
    func revokePermission(userId: String, permission: Permission): Void throws UMIError
}

// MARK: - Base Classes

/// Base Database Connection
/// Provides common functionality for all database connections
public abstract class BaseDatabaseConnection : IDatabaseConnection {
    protected let config: DatabaseConfig
    protected var isOpen: Bool = false
    protected var transactionCount: Int32 = 0
    
    public init(config: DatabaseConfig) {
        self.config = config
    }
    
    public func isOpen(): Bool {
        return isOpen
    }
    
    public func beginTransaction(): Transaction throws UMIError {
        if (transactionCount == 0) {
            doBeginTransaction()
        }
        transactionCount += 1
        return ConcreteTransaction(connection: self, transactionId: generateTransactionId())
    }
    
    public func commit(): Void throws UMIError {
        if (transactionCount > 0) {
            transactionCount -= 1
            if (transactionCount == 0) {
                doCommit()
            }
        }
    }
    
    public func rollback(): Void throws UMIError {
        if (transactionCount > 0) {
            transactionCount -= 1
            if (transactionCount == 0) {
                doRollback()
            }
        }
    }
    
    // Abstract methods to be implemented by concrete classes
    protected abstract func doBeginTransaction(): Void throws UMIError
    protected abstract func doCommit(): Void throws UMIError
    protected abstract func doRollback(): Void throws UMIError
    protected abstract func generateTransactionId(): String
}

/// Concrete Transaction Implementation
/// Simple transaction wrapper around database connection
public class ConcreteTransaction : ITransaction {
    private let connection: IDatabaseConnection
    private let transactionId: String
    
    public init(connection: IDatabaseConnection, transactionId: String) {
        self.connection = connection
        self.transactionId = transactionId
    }
    
    public func getTransactionId(): String {
        return transactionId
    }
    
    public func getIsolationLevel(): IsolationLevel {
        return IsolationLevel.ReadCommitted // Default implementation
    }
    
    public func setSavepoint(name: String): Void throws UMIError {
        // Default implementation - not all databases support savepoints
        throw UMIError(
            code: "FEATURE_NOT_SUPPORTED",
            message: "Savepoints are not supported by this database adapter"
        )
    }
    
    public func rollbackToSavepoint(name: String): Void throws UMIError {
        throw UMIError(
            code: "FEATURE_NOT_SUPPORTED",
            message: "Savepoints are not supported by this database adapter"
        )
    }
    
    public func releaseSavepoint(name: String): Void throws UMIError {
        throw UMIError(
            code: "FEATURE_NOT_SUPPORTED",
            message: "Savepoints are not supported by this database adapter"
        )
    }
    
    // Delegate other methods to connection
    public func open(): Void throws UMIError {
        connection.open()
    }
    
    public func close(): Void throws UMIError {
        connection.close()
    }
    
    public func isOpen(): Bool {
        return connection.isOpen()
    }
    
    public func execute(query: String, parameters: Array<Any>? = None): QueryResult throws UMIError {
        return connection.execute(query: query, parameters: parameters)
    }
    
    public func executeNonQuery(query: String, parameters: Array<Any>? = None): Int64 throws UMIError {
        return connection.executeNonQuery(query: query, parameters: parameters)
    }
    
    public func getMetadata(): DatabaseMetadata throws UMIError {
        return connection.getMetadata()
    }
    
    public func beginTransaction(): Transaction throws UMIError {
        throw UMIError(
            code: "NESTED_TRANSACTION_NOT_SUPPORTED",
            message: "Nested transactions are not supported"
        )
    }
    
    public func commit(): Void throws UMIError {
        connection.commit()
    }
    
    public func rollback(): Void throws UMIError {
        connection.rollback()
    }
}

// MARK: - Enums

/// Isolation Level
public enum IsolationLevel {
    case ReadUncommitted
    case ReadCommitted
    case RepeatableRead
    case Serializable
}

/// Join Type
public enum JoinType {
    case Inner
    case Left
    case Right
    case Full
    case Cross
}

/// Order Direction
public enum OrderDirection {
    case Asc
    case Desc
}

/// Database Feature
public enum DatabaseFeature {
    case Transactions
    case Savepoints
    case NestedTransactions
    case FullTextSearch
    case JsonSupport
    case WindowFunctions
    case RecursiveQueries
}

/// Conflict Resolution Strategy
public enum ConflictResolutionStrategy {
    case LastWriteWins
    case FirstWriteWins
    case Manual
    case Merge
    case SourceWins
    case TargetWins
}
