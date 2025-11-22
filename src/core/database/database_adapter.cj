/*
 * UMI-ORM - Database Adapter Interface Specification
 * 
 * This file defines the common interface that all database adapters must implement
 * to provide unified access to different database systems.
 */

package umi.database

import std.unittest.TestCase
import stdx.encoding.json.JsonObject
import stdx.encoding.json.JsonValue
import std.time.Time
import std.time.Duration
// import std.async.Future  // Removed: Cangjie may handle async differently or not have this module
import std.sync.Map

/**
 * Database operation result
 */
public class DatabaseResult {
    public let affectedRows: Int64
    public let lastInsertId: String?
    public let data: Array<JsonObject>
    public let executionTime: Duration
    public let warnings: Array<String>
    public let error: DatabaseError?
    
    public init(
        affectedRows: Int64 = 0,
        lastInsertId: String? = None,
        data: Array<JsonObject> = Array<JsonObject>(),
        executionTime: Duration = Duration.millisecond * 0,
        warnings: Array<String> = Array<String>(),
        error: DatabaseError? = None
    ) {
        self.affectedRows = affectedRows
        self.lastInsertId = lastInsertId
        self.data = data
        self.executionTime = executionTime
        self.warnings = warnings
        self.error = error
    }
    
    public func isSuccess() -> Bool {
        return error == None
    }
    
    public func hasData() -> Bool {
        return data.size > 0
    }
    
    public func firstRow() -> JsonObject? {
        return data.get(0)
    }
}

/**
 * Database error information
 */
public class DatabaseError {
    public let code: String
    public let message: String
    public let sqlState: String?
    public let severity: ErrorSeverity
    public let details: Map<String, String>
    
    public init(
        code: String,
        message: String,
        sqlState: String? = None,
        severity: ErrorSeverity = ErrorSeverity.Error,
        details: Map<String, String> = Map<String, String>()
    ) {
        self.code = code
        self.message = message
        self.sqlState = sqlState
        self.severity = severity
        self.details = details
    }
}

/**
 * Error severity levels
 */
public enum ErrorSeverity {
    Warning
    Error
    Fatal
    Panic
}

/**
 * Database transaction information
 */
public class TransactionInfo {
    public let transactionId: String
    public let isolationLevel: IsolationLevel
    public let readOnly: Bool
    public let startTime: Time
    public let savePoints: Array<String>
    
    public init(
        transactionId: String,
        isolationLevel: IsolationLevel = IsolationLevel.ReadCommitted,
        readOnly: Bool = false,
        startTime: Time = Time.current(),
        savePoints: Array<String> = Array<String>()
    ) {
        self.transactionId = transactionId
        self.isolationLevel = isolationLevel
        self.readOnly = readOnly
        self.startTime = startTime
        self.savePoints = savePoints
    }
}

/**
 * Transaction isolation levels
 */
public enum IsolationLevel {
    ReadUncommitted
    ReadCommitted
    RepeatableRead
    Serializable
    Snapshot
}

/**
 * Query execution options
 */
public class QueryOptions {
    public let timeout: Duration
    public let retries: Int32
    public let batchSize: Int64
    public let fetchSize: Int64
    public let skipCache: Bool
    public let consistencyLevel: ConsistencyLevel
    
    public init(
        timeout: Duration = Duration.second * 30,
        retries: Int32 = 3,
        batchSize: Int64 = 1000,
        fetchSize: Int64 = 100,
        skipCache: Bool = false,
        consistencyLevel: ConsistencyLevel = ConsistencyLevel.Strong
    ) {
        self.timeout = timeout
        self.retries = retries
        self.batchSize = batchSize
        self.fetchSize = fetchSize
        self.skipCache = skipCache
        self.consistencyLevel = consistencyLevel
    }
}

/**
 * Data consistency levels
 */
public enum ConsistencyLevel {
    Strong
    Eventual
    Quorum
    LocalQuorum
    One
    All
}

/**
 * Database schema information
 */
public class DatabaseSchema {
    public let schemaName: String
    public let tables: Map<String, TableSchema>
    public let views: Map<String, ViewSchema>
    public let procedures: Map<String, ProcedureSchema>
    public let functions: Map<String, FunctionSchema>
    public let sequences: Map<String, SequenceSchema>
    
    public init(
        schemaName: String,
        tables: Map<String, TableSchema> = Map<String, TableSchema>(),
        views: Map<String, ViewSchema> = Map<String, ViewSchema>(),
        procedures: Map<String, ProcedureSchema> = Map<String, ProcedureSchema>(),
        functions: Map<String, FunctionSchema> = Map<String, FunctionSchema>(),
        sequences: Map<String, SequenceSchema> = Map<String, SequenceSchema>()
    ) {
        self.schemaName = schemaName
        self.tables = tables
        self.views = views
        self.procedures = procedures
        self.functions = functions
        self.sequences = sequences
    }
}

/**
 * Table schema information
 */
public class TableSchema {
    public let tableName: String
    public let schemaName: String
    public let columns: Map<String, ColumnSchema>
    public let primaryKey: Array<String>
    public let foreignKeys: Array<ForeignKeySchema>
    public let indexes: Array<IndexSchema>
    public let constraints: Array<ConstraintSchema>
    public let statistics: TableStatistics
    
    public init(
        tableName: String,
        schemaName: String,
        columns: Map<String, ColumnSchema>,
        primaryKey: Array<String>,
        foreignKeys: Array<ForeignKeySchema> = Array<ForeignKeySchema>(),
        indexes: Array<IndexSchema> = Array<IndexSchema>(),
        constraints: Array<ConstraintSchema> = Array<ConstraintSchema>(),
        statistics: TableStatistics = TableStatistics()
    ) {
        self.tableName = tableName
        self.schemaName = schemaName
        self.columns = columns
        self.primaryKey = primaryKey
        self.foreignKeys = foreignKeys
        self.indexes = indexes
        self.constraints = constraints
        self.statistics = statistics
    }
}

/**
 * Column schema information
 */
public class ColumnSchema {
    public let columnName: String
    public let dataType: String
    public let size: Int64?
    public let precision: Int32?
    public let scale: Int32?
    public let nullable: Bool
    public let defaultValue: String?
    public let autoIncrement: Bool
    public let unsigned: Bool
    public let charset: String?
    public let collation: String?
    public let comment: String?
    
    public init(
        columnName: String,
        dataType: String,
        size: Int64? = None,
        precision: Int32? = None,
        scale: Int32? = None,
        nullable: Bool = true,
        defaultValue: String? = None,
        autoIncrement: Bool = false,
        unsigned: Bool = false,
        charset: String? = None,
        collation: String? = None,
        comment: String? = None
    ) {
        self.columnName = columnName
        self.dataType = dataType
        self.size = size
        self.precision = precision
        self.scale = scale
        self.nullable = nullable
        self.defaultValue = defaultValue
        self.autoIncrement = autoIncrement
        self.unsigned = unsigned
        self.charset = charset
        self.collation = collation
        self.comment = comment
    }
}

/**
 * Foreign key schema information
 */
public class ForeignKeySchema {
    public let name: String
    public let sourceColumns: Array<String>
    public let targetTable: String
    public let targetColumns: Array<String>
    public let onUpdate: ReferentialAction
    public let onDelete: ReferentialAction
    
    public init(
        name: String,
        sourceColumns: Array<String>,
        targetTable: String,
        targetColumns: Array<String>,
        onUpdate: ReferentialAction = ReferentialAction.NoAction,
        onDelete: ReferentialAction = ReferentialAction.NoAction
    ) {
        self.name = name
        self.sourceColumns = sourceColumns
        self.targetTable = targetTable
        self.targetColumns = targetColumns
        self.onUpdate = onUpdate
        self.onDelete = onDelete
    }
}

/**
 * Referential action for foreign keys
 */
public enum ReferentialAction {
    Cascade
    Restrict
    SetNull
    SetDefault
    NoAction
}

/**
 * Index schema information
 */
public class IndexSchema {
    public let name: String
    public let columns: Array<String>
    public let unique: Bool
    public let type: IndexType
    public let expression: String?
    
    public init(
        name: String,
        columns: Array<String>,
        unique: Bool = false,
        type: IndexType = IndexType.BTree,
        expression: String? = None
    ) {
        self.name = name
        self.columns = columns
        self.unique = unique
        self.type = type
        self.expression = expression
    }
}

/**
 * Index types
 */
public enum IndexType {
    BTree
    Hash
    GIN
    GiST
    SPGiST
    BRIN
    FullText
    Spatial
}

/**
 * Constraint schema information
 */
public class ConstraintSchema {
    public let name: String
    public let type: ConstraintType
    public let columns: Array<String>
    public let checkExpression: String?
    
    public init(
        name: String,
        type: ConstraintType,
        columns: Array<String>,
        checkExpression: String? = None
    ) {
        self.name = name
        self.type = type
        self.columns = columns
        self.checkExpression = checkExpression
    }
}

/**
 * Constraint types
 */
public enum ConstraintType {
    PrimaryKey
    ForeignKey
    Unique
    Check
    NotNull
    Exclusion
}

/**
 * View schema information
 */
public class ViewSchema {
    public let viewName: String
    public let schemaName: String
    public let definition: String
    public let columns: Map<String, ColumnSchema>
    public let checkOption: CheckOption?
    
    public init(
        viewName: String,
        schemaName: String,
        definition: String,
        columns: Map<String, ColumnSchema>,
        checkOption: CheckOption? = None
    ) {
        self.viewName = viewName
        self.schemaName = schemaName
        self.definition = definition
        self.columns = columns
        self.checkOption = checkOption
    }
}

/**
 * View check options
 */
public enum CheckOption {
    None
    Local
    Cascaded
}

/**
 * Procedure schema information
 */
public class ProcedureSchema {
    public let procedureName: String
    public let schemaName: String
    public let parameters: Array<ParameterSchema>
    public let returnType: String?
    public let definition: String?
    public let language: String?
    
    public init(
        procedureName: String,
        schemaName: String,
        parameters: Array<ParameterSchema>,
        returnType: String? = None,
        definition: String? = None,
        language: String? = None
    ) {
        self.procedureName = procedureName
        self.schemaName = schemaName
        self.parameters = parameters
        self.returnType = returnType
        self.definition = definition
        self.language = language
    }
}

/**
 * Function schema information
 */
public class FunctionSchema {
    public let functionName: String
    public let schemaName: String
    public let parameters: Array<ParameterSchema>
    public let returnType: String?
    public let definition: String?
    public let language: String?
    public let deterministic: Bool
    public let volatility: Volatility
    
    public init(
        functionName: String,
        schemaName: String,
        parameters: Array<ParameterSchema>,
        returnType: String? = None,
        definition: String? = None,
        language: String? = None,
        deterministic: Bool = false,
        volatility: Volatility = Volatility.Volatile
    ) {
        self.functionName = functionName
        self.schemaName = schemaName
        self.parameters = parameters
        self.returnType = returnType
        self.definition = definition
        self.language = language
        self.deterministic = deterministic
        self.volatility = volatility
    }
}

/**
 * Function volatility types
 */
public enum Volatility {
    Immutable
    Stable
    Volatile
}

/**
 * Sequence schema information
 */
public class SequenceSchema {
    public let sequenceName: String
    public let schemaName: String
    public let startValue: Int64
    public let increment: Int64
    public let maxValue: Int64?
    public let minValue: Int64?
    public let cycle: Bool
    public let cacheSize: Int32
    
    public init(
        sequenceName: String,
        schemaName: String,
        startValue: Int64 = 1,
        increment: Int64 = 1,
        maxValue: Int64? = None,
        minValue: Int64? = None,
        cycle: Bool = false,
        cacheSize: Int32 = 1
    ) {
        self.sequenceName = sequenceName
        self.schemaName = schemaName
        self.startValue = startValue
        self.increment = increment
        self.maxValue = maxValue
        self.minValue = minValue
        self.cycle = cycle
        self.cacheSize = cacheSize
    }
}

/**
 * Parameter schema information
 */
public class ParameterSchema {
    public let parameterName: String
    public let dataType: String
    public let mode: ParameterMode
    public let defaultValue: String?
    
    public init(
        parameterName: String,
        dataType: String,
        mode: ParameterMode = ParameterMode.In,
        defaultValue: String? = None
    ) {
        self.parameterName = parameterName
        self.dataType = dataType
        self.mode = mode
        self.defaultValue = defaultValue
    }
}

/**
 * Parameter modes
 */
public enum ParameterMode {
    In
    Out
    InOut
}

/**
 * Table statistics information
 */
public class TableStatistics {
    public let rowCount: Int64
    public let averageRowSize: Int64
    public let totalSize: Int64
    public let indexSize: Int64
    public let lastAnalyzed: Time?
    
    public init(
        rowCount: Int64 = 0,
        averageRowSize: Int64 = 0,
        totalSize: Int64 = 0,
        indexSize: Int64 = 0,
        lastAnalyzed: Time? = None
    ) {
        self.rowCount = rowCount
        self.averageRowSize = averageRowSize
        self.totalSize = totalSize
        self.indexSize = indexSize
        self.lastAnalyzed = lastAnalyzed
    }
}

/**
 * Main database adapter interface
 * 
 * This interface defines the contract that all database adapters must implement
 * to provide unified access to different database systems.
 */
public interface DatabaseAdapter {
    /**
     * Get the database type this adapter supports
     */
    func getDatabaseType() -> DbType
    
    /**
     * Get adapter version information
     */
    func getVersion() -> String
    
    /**
     * Connect to the database using the provided configuration
     */
    func connect(config: DatabaseConfig) -> Future<Bool, DatabaseError>
    
    /**
     * Disconnect from the database
     */
    func disconnect() -> Future<Bool, DatabaseError>
    
    /**
     * Check if the connection is active
     */
    func isConnected() -> Bool
    
    /**
     * Execute a query and return results
     */
    func executeQuery(
        query: String,
        parameters: Array<String> = Array<String>(),
        options: QueryOptions? = None
    ) -> Future<DatabaseResult, DatabaseError>
    
    /**
     * Execute an update/insert/delete statement
     */
    func executeUpdate(
        statement: String,
        parameters: Array<String> = Array<String>(),
        options: QueryOptions? = None
    ) -> Future<DatabaseResult, DatabaseError>
    
    /**
     * Execute a batch of statements
     */
    func executeBatch(
        statements: Array<String>,
        parameters: Array<Array<String>> = Array<Array<String>>(),
        options: QueryOptions? = None
    ) -> Future<Array<DatabaseResult>, DatabaseError>
    
    /**
     * Start a new transaction
     */
    func beginTransaction(
        isolationLevel: IsolationLevel = IsolationLevel.ReadCommitted,
        readOnly: Bool = false
    ) -> Future<TransactionInfo, DatabaseError>
    
    /**
     * Commit the current transaction
     */
    func commitTransaction(transactionId: String) -> Future<Bool, DatabaseError>
    
    /**
     * Rollback the current transaction
     */
    func rollbackTransaction(transactionId: String) -> Future<Bool, DatabaseError>
    
    /**
     * Create a savepoint in the current transaction
     */
    func createSavepoint(transactionId: String, savepointName: String) -> Future<Bool, DatabaseError>
    
    /**
     * Rollback to a savepoint
     */
    func rollbackToSavepoint(transactionId: String, savepointName: String) -> Future<Bool, DatabaseError>
    
    /**
     * Release a savepoint
     */
    func releaseSavepoint(transactionId: String, savepointName: String) -> Future<Bool, DatabaseError>
    
    /**
     * Get database schema information
     */
    func getSchema(schemaName: String? = None) -> Future<DatabaseSchema, DatabaseError>
    
    /**
     * Get table schema information
     */
    func getTableSchema(schemaName: String, tableName: String) -> Future<TableSchema, DatabaseError>
    
    /**
     * Check if a table exists
     */
    func tableExists(schemaName: String, tableName: String) -> Future<Bool, DatabaseError>
    
    /**
     * Get list of tables in a schema
     */
    func getTables(schemaName: String? = None) -> Future<Array<String>, DatabaseError>
    
    /**
     * Get list of schemas in the database
     */
    func getSchemas() -> Future<Array<String>, DatabaseError>
    
    /**
     * Prepare a statement for repeated execution
     */
    func prepareStatement(query: String) -> Future<String, DatabaseError>
    
    /**
     * Execute a prepared statement
     */
    func executePreparedStatement(
        statementId: String,
        parameters: Array<String> = Array<String>(),
        options: QueryOptions? = None
    ) -> Future<DatabaseResult, DatabaseError>
    
    /**
     * Close a prepared statement
     */
    func closePreparedStatement(statementId: String) -> Future<Bool, DatabaseError>
    
    /**
     * Get database server information
     */
    func getServerInfo() -> Future<Map<String, String>, DatabaseError>
    
    /**
     * Get current database statistics
     */
    func getStatistics() -> Future<Map<String, String>, DatabaseError>
    
    /**
     * Test the database connection
     */
    func testConnection() -> Future<Bool, DatabaseError>
    
    /**
     * Get connection pool status
     */
    func getConnectionPoolStatus() -> Future<Map<String, String>, DatabaseError>
    
    /**
     * Clear the query cache
     */
    func clearCache() -> Future<Bool, DatabaseError>
    
    /**
     * Get the current configuration
     */
    func getConfiguration() -> DatabaseConfig
    
    /**
     * Update the configuration (may require reconnection)
     */
    func updateConfiguration(config: DatabaseConfig) -> Future<Bool, DatabaseError>
    
    /**
     * Get supported features for this database type
     */
    func getSupportedFeatures() -> Map<String, Bool>
    
    /**
     * Validate the provided query syntax
     */
    func validateQuery(query: String) -> Future<Bool, DatabaseError>
    
    /**
     * Get query execution plan
     */
    func getExecutionPlan(query: String, parameters: Array<String> = Array<String>()) -> Future<String, DatabaseError>
    
    /**
     * Check if the database supports a specific feature
     */
    func supportsFeature(feature: String) -> Bool
}

/**
 * Database adapter factory interface
 */
public interface DatabaseAdapterFactory {
    /**
     * Create a new database adapter for the specified database type
     */
    func createAdapter(dbType: DbType) -> DatabaseAdapter
    
    /**
     * Get supported database types
     */
    func getSupportedTypes() -> Array<DbType>
    
    /**
     * Check if a database type is supported
     */
    func isSupported(dbType: DbType) -> Bool
    
    /**
     * Get adapter information
     */
    func getAdapterInfo(dbType: DbType) -> Map<String, String>
}
