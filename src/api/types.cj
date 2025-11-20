/*
 * UMI-ORM - Comprehensive Type Annotations Implementation
 *
 * This file implements comprehensive type annotations throughout API surfaces
 * to enhance predictability and improve AI code generation quality.
 */

package umi.orm.api.types

import std.collections.HashMap
import std.collections.Array
import std.collections.JsonObject
import std.collections.JsonArray
import std.string.String
import std.convert.Int64
import std.convert.Double
import std.convert.Int32
import std.time.DateTime
import std.time.Duration
import umi.orm.core.HttpMethod
import umi.orm.core.Logger
import umi.orm.core.Future
import umi.orm.core.database.DatabaseAdapter
import umi.orm.core.schema.Schema
import umi.orm.core.sync.SyncAlert
import umi.orm.core.sync.DatabaseError

// MARK: - Core Type Definitions

/// Type-safe Result wrapper for operations
public enum ApiResult<T, E> {
    case Success(value: T)
    case Failure(error: E)
    
    public func isSuccess() -> Bool {
        switch self {
            case .Success(_): return true
            case .Failure(_): return false
        }
    }
    
    public func isFailure() -> Bool {
        !self.isSuccess()
    }
    
    public func get() -> T? {
        switch self {
            case .Success(let value): return value
            case .Failure(_): return None
        }
    }
    
    public func getError() -> E? {
        switch self {
            case .Success(_): return None
            case .Failure(let error): return error
        }
    }
    
    /// Transform success value
    public func map<U>(transform: (T) -> U) -> ApiResult<U, E> {
        switch self {
            case .Success(let value): 
                return ApiResult.Success(value: transform(value))
            case .Failure(let error):
                return ApiResult.Failure(error: error)
        }
    }
    
    /// Flat map to another result type
    public func flatMap<U>(transform: (T) -> ApiResult<U, E>) -> ApiResult<U, E> {
        switch self {
            case .Success(let value):
                return transform(value)
            case .Failure(let error):
                return ApiResult.Failure(error: error)
        }
    }
    
    /// Transform error value
    public func mapError(transform: (E) -> E) -> ApiResult<T, E> {
        switch self {
            case .Success(let value):
                return ApiResult.Success(value: value)
            case .Failure(let error):
                return ApiResult.Failure(error: transform(error))
        }
    }
}

/// Type-safe identifier wrapper
public class TypedId<T> {
    public let value: String
    public let type: T.Type
    
    public init(value: String, type: T.Type) {
        self.value = value
        self.type = type
    }
    
    public func toString() -> String {
        return self.value
    }
    
    public static func fromString(value: String, type: T.Type) -> TypedId<T> {
        return TypedId<T>(value: value, type: type)
    }
}

/// Generic repository interface with type annotations
public interface TypedRepository<T> {
    func findById(id: String) -> Future<ApiResult<T?, DatabaseError>, Never>
    func findAll() -> Future<ApiResult<Array<T>, DatabaseError>, Never>
    func findAll(criteria: QueryCriteria) -> Future<ApiResult<Array<T>, DatabaseError>, Never>
    func save(entity: T) -> Future<ApiResult<T, DatabaseError>, Never>
    func update(entity: T) -> Future<ApiResult<T, DatabaseError>, Never>
    func delete(id: String) -> Future<ApiResult<Bool, DatabaseError>, Never>
    func exists(id: String) -> Future<ApiResult<Bool, DatabaseError>, Never>
    func count() -> Future<ApiResult<Int64, DatabaseError>, Never>
}

/// Query criteria with strongly-typed fields
public class QueryCriteria {
    public var filters: Array<FieldFilter> = []
    public var sortOrders: Array<SortOrder> = []
    public var limit: Int64? = None
    public var offset: Int64? = None
    
    public init() {}
    
    /// Add a filter condition
    public func withFilter(field: String, operator: ComparisonOperator, value: Any) -> QueryCriteria {
        self.filters.append(FieldFilter(field: field, operator: operator, value: value))
        return self
    }
    
    /// Add a sort order
    public func withSort(field: String, direction: SortDirection = SortDirection.Ascending) -> QueryCriteria {
        self.sortOrders.append(SortOrder(field: field, direction: direction))
        return self
    }
    
    /// Set result limit
    public func withLimit(_ limit: Int64) -> QueryCriteria {
        self.limit = limit
        return self
    }
    
    /// Set result offset
    public func withOffset(_ offset: Int64) -> QueryCriteria {
        self.offset = offset
        return self
    }
}

/// Field filter with type annotation
public class FieldFilter {
    public let field: String
    public let operator: ComparisonOperator
    public let value: Any
    
    public init(field: String, operator: ComparisonOperator, value: Any) {
        self.field = field
        self.operator = operator
        self.value = value
    }
}

/// Sort order specification
public class SortOrder {
    public let field: String
    public let direction: SortDirection
    
    public init(field: String, direction: SortDirection = SortDirection.Ascending) {
        self.field = field
        self.direction = direction
    }
}

// MARK: - Enhanced Type Definitions for API Surfaces

/// Type-safe API response wrapper
public class ApiResponse<T> {
    public let statusCode: Int32
    public let data: T?
    public let error: ApiError?
    public let metadata: ResponseMetadata
    public let timestamp: DateTime
    
    public init(
        statusCode: Int32,
        data: T? = None,
        error: ApiError? = None,
        metadata: ResponseMetadata = ResponseMetadata(),
        timestamp: DateTime = DateTime.now()
    ) {
        self.statusCode = statusCode
        self.data = data
        self.error = error
        self.metadata = metadata
        self.timestamp = timestamp
    }
    
    /// Create a successful response
    public static func success(data: T, metadata: ResponseMetadata = ResponseMetadata()) -> ApiResponse<T> {
        return ApiResponse<T>(
            statusCode: 200,
            data: data,
            metadata: metadata
        )
    }
    
    /// Create an error response
    public static func error(statusCode: Int32, error: ApiError, metadata: ResponseMetadata = ResponseMetadata()) -> ApiResponse<T> {
        return ApiResponse<T>(
            statusCode: statusCode,
            error: error,
            metadata: metadata
        )
    }
    
    /// Check if response indicates success
    public func isSuccessful() -> Bool {
        return self.statusCode >= 200 && self.statusCode < 300
    }
}

/// Type-safe API error with detailed information
public class ApiError {
    public let code: String
    public let message: String
    public let details: HashMap<String, Any>
    public let resolutionHints: Array<String>
    public let documentationLink: String?
    public let timestamp: DateTime
    
    public init(
        code: String,
        message: String,
        details: HashMap<String, Any> = HashMap<String, Any>(),
        resolutionHints: Array<String> = [],
        documentationLink: String? = None,
        timestamp: DateTime = DateTime.now()
    ) {
        self.code = code
        self.message = message
        self.details = details
        self.resolutionHints = resolutionHints
        self.documentationLink = documentationLink
        self.timestamp = timestamp
    }
    
    /// Convert error to string representation
    public func toString() -> String {
        var result = "API Error [\(self.code)]: \(self.message)\n"
        
        if !self.details.isEmpty {
            result += "Details:\n"
            for (key, value) in self.details {
                result += "  \(key): \(String(describing: value))\n"
            }
        }
        
        if !self.resolutionHints.isEmpty {
            result += "Resolution Hints:\n"
            for hint in self.resolutionHints {
                result += "  - \(hint)\n"
            }
        }
        
        if let docLink = self.documentationLink {
            result += "Docs: \(docLink)\n"
        }
        
        result += "Occurred: \(self.timestamp)\n"
        
        return result
    }
}

/// Response metadata with type annotations
public class ResponseMetadata {
    public let requestId: String
    public let serverVersion: String
    public let apiVersion: String
    public let executionTime: Duration
    public let cacheHit: Bool
    public let warnings: Array<String>
    
    public init(
        requestId: String = "req_" + String(Int64.random(in: 0...Int64.max)),
        serverVersion: String = "1.0.0",
        apiVersion: String = "1.0.0",
        executionTime: Duration = Duration.zero,
        cacheHit: Bool = false,
        warnings: Array<String> = []
    ) {
        self.requestId = requestId
        self.serverVersion = serverVersion
        self.apiVersion = apiVersion
        self.executionTime = executionTime
        self.cacheHit = cacheHit
        self.warnings = warnings
    }
}

// MARK: - Type-Safe Database Configuration

/// Typed database configuration with validation
public class TypedDatabaseConfig {
    public var type: DatabaseType
    public var host: String
    public var port: Int32
    public var database: String
    public var username: String
    public var password: String
    public var options: HashMap<String, String>
    public var connectionPool: TypedConnectionPoolConfig
    public var ssl: TypedSSLConfig
    public var queryTimeout: Duration
    public var retryPolicy: TypedRetryPolicy
    
    public init(
        type: DatabaseType,
        host: String = "localhost",
        port: Int32 = 5432,
        database: String,
        username: String,
        password: String,
        options: HashMap<String, String> = HashMap<String, String>(),
        connectionPool: TypedConnectionPoolConfig = TypedConnectionPoolConfig(),
        ssl: TypedSSLConfig = TypedSSLConfig(),
        queryTimeout: Duration = Duration.seconds(30),
        retryPolicy: TypedRetryPolicy = TypedRetryPolicy()
    ) {
        self.type = type
        self.host = host
        self.port = port
        self.database = database
        self.username = username
        self.password = password
        self.options = options
        self.connectionPool = connectionPool
        self.ssl = ssl
        self.queryTimeout = queryTimeout
        self.retryPolicy = retryPolicy
    }
    
    /// Validate configuration
    public func validate() -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        
        // Validate host
        if self.host.isEmpty {
            errors.append("Database host is required")
        }
        
        // Validate port range
        if self.port <= 0 || self.port > 65535 {
            errors.append("Database port must be between 1 and 65535")
        }
        
        // Validate database name
        if self.database.isEmpty {
            errors.append("Database name is required")
        }
        
        // Validate username (not required for some database types)
        if self.username.isEmpty && self.type.requiresAuthentication() {
            warnings.append("Username is recommended for \(self.type.rawValue) database")
        }
        
        // Validate SSL configuration
        let sslValidation = self.ssl.validate()
        errors.append(contentsOf: sslValidation.errors)
        warnings.append(contentsOf: sslValidation.warnings)
        
        // Validate connection pool configuration
        let poolValidation = self.connectionPool.validate()
        errors.append(contentsOf: poolValidation.errors)
        warnings.append(contentsOf: poolValidation.warnings)
        
        // Validate retry policy
        let retryValidation = self.retryPolicy.validate()
        errors.append(contentsOf: retryValidation.errors)
        warnings.append(contentsOf: retryValidation.warnings)
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings
        )
    }
    
    /// Get connection string based on database type
    public func getConnectionString() -> String {
        switch self.type {
            case .MySQL:
                return "mysql://\(self.username):\(self.password)@\(self.host):\(self.port)/\(self.database)"
            case .PostgreSQL:
                return "postgresql://\(self.username):\(self.password)@\(self.host):\(self.port)/\(self.database)"
            case .SQLite:
                return "sqlite://\(self.database)"  // SQLite typically uses file path
            case .Oracle:
                return "oracle://\(self.username):\(self.password)@\(self.host):\(self.port)/\(self.database)"
            case .MSSQL:
                return "sqlserver://\(self.username):\(self.password)@\(self.host):\(self.port);database=\(self.database)"
            case .MongoDB:
                return "mongodb://\(self.username):\(self.password)@\(self.host):\(self.port)/\(self.database)"
        }
    }
}

/// Type-safe connection pool configuration
public class TypedConnectionPoolConfig {
    public var minSize: Int32
    public var maxSize: Int32
    public var acquireTimeout: Duration
    public var idleTimeout: Duration
    public var maxLifetime: Duration
    public var validationQuery: String
    public var testOnBorrow: Bool
    public var testOnReturn: Bool
    public var testWhileIdle: Bool
    
    public init(
        minSize: Int32 = 5,
        maxSize: Int32 = 20,
        acquireTimeout: Duration = Duration.seconds(30),
        idleTimeout: Duration = Duration.minutes(10),
        maxLifetime: Duration = Duration.hours(1),
        validationQuery: String = "SELECT 1",
        testOnBorrow: Bool = true,
        testOnReturn: Bool = false,
        testWhileIdle: Bool = true
    ) {
        self.minSize = minSize
        self.maxSize = maxSize
        self.acquireTimeout = acquireTimeout
        self.idleTimeout = idleTimeout
        self.maxLifetime = maxLifetime
        self.validationQuery = validationQuery
        self.testOnBorrow = testOnBorrow
        self.testOnReturn = testOnReturn
        self.testWhileIdle = testWhileIdle
    }
    
    /// Validate pool configuration
    public func validate() -> ValidationResult {
        var errors: Array<String> = []
        
        if self.minSize < 0 {
            errors.append("Minimum pool size cannot be negative")
        }
        
        if self.maxSize <= 0 {
            errors.append("Maximum pool size must be positive")
        }
        
        if self.minSize > self.maxSize {
            errors.append("Minimum pool size cannot exceed maximum pool size")
        }
        
        if self.acquireTimeout.milliseconds <= 0 {
            errors.append("Acquire timeout must be positive")
        }
        
        if self.idleTimeout.milliseconds <= 0 {
            errors.append("Idle timeout must be positive")
        }
        
        if self.maxLifetime.milliseconds <= 0 {
            errors.append("Maximum lifetime must be positive")
        }
        
        if self.validationQuery.isEmpty {
            errors.append("Validation query cannot be empty")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: []
        )
    }
}

/// Type-safe SSL configuration
public class TypedSSLConfig {
    public var enabled: Bool
    public var mode: SSLMode
    public var certPath: String?
    public var keyPath: String?
    public var caPath: String?
    
    public init(
        enabled: Bool = false,
        mode: SSLMode = .require,
        certPath: String? = None,
        keyPath: String? = None,
        caPath: String? = None
    ) {
        self.enabled = enabled
        self.mode = mode
        self.certPath = certPath
        self.keyPath = keyPath
        self.caPath = caPath
    }
    
    /// Validate SSL configuration
    public func validate() -> ValidationResult {
        var errors: Array<String> = []
        
        if self.enabled {
            if self.mode == .verifyCA || self.mode == .verifyFull {
                if self.caPath == None || self.caPath!.isEmpty {
                    errors.append("CA certificate path is required when SSL mode is VerifyCA or VerifyFull")
                }
            }
            
            if self.mode == .verifyFull {
                if (self.certPath == None || self.certPath!.isEmpty) || 
                   (self.keyPath == None || self.keyPath!.isEmpty) {
                    errors.append("Both certificate and key paths are required when SSL mode is VerifyFull")
                }
            }
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: []
        )
    }
}

/// Type-safe retry policy configuration
public class TypedRetryPolicy {
    public var maxRetries: Int32
    public var baseDelay: Duration
    public var maxDelay: Duration
    public var backoffMultiplier: Double
    public var retryableErrors: Array<String>
    
    public init(
        maxRetries: Int32 = 3,
        baseDelay: Duration = Duration.milliseconds(100),
        maxDelay: Duration = Duration.seconds(10),
        backoffMultiplier: Double = 2.0,
        retryableErrors: Array<String> = ["connection", "timeout", "network", "deadlock"]
    ) {
        self.maxRetries = maxRetries
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
        self.backoffMultiplier = backoffMultiplier
        self.retryableErrors = retryableErrors
    }
    
    /// Validate retry policy configuration
    public func validate() -> ValidationResult {
        var errors: Array<String> = []
        
        if self.maxRetries < 0 {
            errors.append("Max retries cannot be negative")
        }
        
        if self.baseDelay.milliseconds <= 0 {
            errors.append("Base delay must be positive")
        }
        
        if self.maxDelay.milliseconds <= 0 {
            errors.append("Max delay must be positive")
        }
        
        if self.backoffMultiplier < 1.0 {
            errors.append("Backoff multiplier must be at least 1.0")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: []
        )
    }
}

/// SSL Mode enum with type safety
public enum SSLMode: String {
    case disable    = "disable"      // SSL disabled
    case allow      = "allow"        // First try non-SSL, then SSL
    case prefer     = "prefer"       // First try SSL, then non-SSL
    case require    = "require"      // SSL required but not verified
    case verifyCA   = "verify-ca"    // SSL required and verify CA
    case verifyFull = "verify-full"  // SSL required and verify CA and hostname
    
    public func toSQLString() -> String {
        switch self {
            case .disable: return "disable"
            case .allow: return "allow"
            case .prefer: return "prefer"
            case .require: return "require" 
            case .verifyCA: return "verify-ca"
            case .verifyFull: return "verify-full"
        }
    }
}

// MARK: - Validation and Error Handling

/// Enhanced validation result with type annotations
public class ValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let timestamp: DateTime
    
    public init(
        isValid: Bool,
        errors: Array<String>,
        warnings: Array<String>,
        timestamp: DateTime = DateTime.now()
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.timestamp = timestamp
    }
    
    /// Check if result has any errors
    public func hasErrors() -> Bool {
        return !self.errors.isEmpty
    }
    
    /// Check if result has any warnings
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
    
    /// Get all messages (errors and warnings)
    public func getAllMessages() -> Array<String> {
        return self.errors + self.warnings
    }
    
    /// Get formatted error message
    public func getErrorMessage() -> String {
        if !self.errors.isEmpty {
            return self.errors.joined(separator: "; ")
        }
        return "No errors"
    }
    
    /// Get formatted warning message
    public func getWarningMessage() -> String {
        if !self.warnings.isEmpty {
            return self.warnings.joined(separator: "; ")
        }
        return "No warnings"
    }
}

/// Type-safe database error
public class TypedDatabaseError {
    public let code: String
    public let message: String
    public let sqlState: String?
    public let severity: ErrorSeverity
    public let details: HashMap<String, Any>
    public let isRetryable: Bool
    public let timestamp: DateTime
    
    public init(
        code: String,
        message: String,
        sqlState: String? = None,
        severity: ErrorSeverity = ErrorSeverity.error,
        details: HashMap<String, Any> = HashMap<String, Any>(),
        isRetryable: Bool = false,
        timestamp: DateTime = DateTime.now()
    ) {
        self.code = code
        self.message = message
        self.sqlState = sqlState
        self.severity = severity
        self.details = details
        self.isRetryable = isRetryable
        self.timestamp = timestamp
    }
    
    /// Check if the error is related to connection issues
    public func isConnectionError() -> Bool {
        let connErrorCodes = ["08001", "08002", "08003", "08004", "08006"]
        if let sqlState = self.sqlState {
            return connErrorCodes.contains(sqlState)
        }
        return self.message.toLowerCase().contains("connection") || 
               self.message.toLowerCase().contains("connect") ||
               self.message.toLowerCase().contains("timeout")
    }
    
    /// Check if the error is related to syntax issues
    public func isSyntaxError() -> Bool {
        let syntaxErrorCodes = ["42000", "42601", "42602", "42603", "42604"]
        if let sqlState = self.sqlState {
            return syntaxErrorCodes.contains(sqlState)
        }
        return self.message.toLowerCase().contains("syntax") || 
               self.message.toLowerCase().contains("parse") ||
               self.message.toLowerCase().contains("malformed")
    }
    
    /// Check if the error is related to constraints
    public func isConstraintError() -> Bool {
        let constraintErrorCodes = ["23000", "23502", "23503", "23505", "23514", "23P01", "23P02"]
        if let sqlState = self.sqlState {
            return constraintErrorCodes.contains(sqlState)
        }
        return self.message.toLowerCase().contains("constraint") || 
               self.message.toLowerCase().contains("duplicate") ||
               self.message.toLowerCase().contains("foreign key")
    }
}

/// Error severity levels
public enum ErrorSeverity {
    case info     // Informational
    case warning  // Warning, operation can continue
    case error    // Error, operation failed
    case critical // Critical error, system instability possible
    case fatal    // Fatal error, system termination required
    
    public func toLogLevel() -> String {
        switch self {
            case .info: return "INFO"
            case .warning: return "WARNING"
            case .error: return "ERROR"
            case .critical: return "CRITICAL"
            case .fatal: return "FATAL"
        }
    }
}

// MARK: - Type-Safe Schema Definitions

/// Type-safe schema field definition
public class TypedFieldDefinition {
    public let name: String
    public let dataType: TypedFieldType
    public let maxLength: Int64?
    public let isRequired: Bool
    public let isUnique: Bool
    public let isIndexed: Bool
    public let defaultValue: Any?
    public let isPrimaryKey: Bool
    public let isAutoIncrement: Bool
    public let references: ForeignKeyReference?
    public let customValidation: Array<ValidationRule>?
    
    public init(
        name: String,
        dataType: TypedFieldType,
        maxLength: Int64? = None,
        isRequired: Bool = false,
        isUnique: Bool = false,
        isIndexed: Bool = false,
        defaultValue: Any? = None,
        isPrimaryKey: Bool = false,
        isAutoIncrement: Bool = false,
        references: ForeignKeyReference? = None,
        customValidation: Array<ValidationRule>? = None
    ) {
        self.name = name
        self.dataType = dataType
        self.maxLength = maxLength
        self.isRequired = isRequired
        self.isUnique = isUnique
        self.isIndexed = isIndexed
        self.defaultValue = defaultValue
        self.isPrimaryKey = isPrimaryKey
        self.isAutoIncrement = isAutoIncrement
        self.references = references
        self.customValidation = customValidation
    }
    
    /// Validate a value against field constraints
    public func validate(value: Any?) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        
        // Check if value is required
        if self.isRequired && value == None {
            errors.append("Field \(self.name) is required")
            return ValidationResult(isValid: false, errors: errors, warnings: warnings)
        }
        
        // For optional fields, None is valid
        if value == None {
            return ValidationResult(isValid: true, errors: errors, warnings: warnings)
        }
        
        // Check type compatibility
        if !self.dataType.isCompatible(with: value) {
            errors.append("Value is not compatible with field type \(self.dataType)")
            return ValidationResult(isValid: false, errors: errors, warnings: warnings)
        }
        
        // Check length constraints for string types
        if let maxLength = self.maxLength {
            switch self.dataType {
                case .String, .VarChar(_), .Text, .Char(_), .TinyText, .MediumText, .LongText:
                    if let strValue = value as? String, Int64(strValue.length) > maxLength {
                        errors.append("Value exceeds maximum length of \(maxLength) for field \(self.name)")
                    }
                case .Binary(let length), .VarBinary(let length), .Blob, .TinyBlob, .MediumBlob, .LongBlob:
                    if let bytesValue = value as? Array<UInt8>, Int64(bytesValue.size) > length {
                        errors.append("Value exceeds maximum size of \(length) bytes for field \(self.name)")
                    }
                default:
                    // Non-string/binary types don't have length constraints
                    break
            }
        }
        
        // Run custom validation rules if provided
        if let validations = self.customValidation {
            for validation in validations {
                if !validation.validate(value: value!) {
                    errors.append("Value failed validation rule: \(validation.description)")
                }
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings)
    }
    
    /// Convert a value to the appropriate type for this field
    public func convert(value: Any) -> Any? {
        return self.dataType.convert(value: value)
    }
}

/// Type-safe field types with conversion capabilities
public enum TypedFieldType {
    case String
    case Char(length: Int64)
    case VarChar(length: Int64)
    case Text
    case TinyText
    case MediumText
    case LongText
    case Integer
    case BigInt
    case SmallInt
    case TinyInt
    case Float
    case Double
    case Decimal(precision: Int32, scale: Int32)
    case Boolean
    case Date
    case Time
    case DateTime
    case Timestamp
    case Binary(length: Int64)
    case VarBinary(length: Int64)
    case Blob
    case TinyBlob
    case MediumBlob
    case LongBlob
    case Json
    case UUID
    case Enum(values: Array<String>)
    case Array(elementType: TypedFieldType)
    case Custom(typeName: String)
    
    /// Check if a value is compatible with this type
    public func isCompatible(with value: Any) -> Bool {
        switch self {
            case .String, .Char(_), .VarChar(_), .Text, .TinyText, .MediumText, .LongText:
                return value is String
                
            case .Integer, .BigInt, .SmallInt, .TinyInt:
                if value is Int || value is Int32 || value is Int64 {
                    return true
                } else if let strValue = value as? String, Int64(strValue) != None {
                    return true  // String representation of number
                }
                return false
                
            case .Float, .Double:
                if value is Float || value is Double {
                    return true
                } else if let strValue = value as? String, Double(strValue) != None {
                    return true  // String representation of floating-point number
                }
                return false
                
            case .Decimal(_, _):
                if value is Float || value is Double || value is Int {
                    return true
                } else if let strValue = value as? String, Double(strValue) != None {
                    return true
                }
                return false
                
            case .Boolean:
                if value is Bool {
                    return true
                } else if let strValue = value as? String {
                    let lowerStr = strValue.lowercased()
                    return lowerStr == "true" || lowerStr == "false" || 
                           lowerStr == "1" || lowerStr == "0" ||
                           lowerStr == "yes" || lowerStr == "no"
                } else if let intValue = value as? Int {
                    return intValue == 0 || intValue == 1
                }
                return false
                
            case .Date, .Time, .DateTime, .Timestamp:
                return value is DateTime || (value is String && DateTime.parse(value as! String) != None)
                
            case .Binary(_), .VarBinary(_), .Blob, .TinyBlob, .MediumBlob, .LongBlob:
                return value is Array<UInt8>
                
            case .Json:
                return value is String || value is JsonObject || value is JsonArray
                
            case .UUID:
                return value is String  // UUID as string representation
                
            case .Enum(let validValues):
                if let strValue = value as? String {
                    return validValues.contains(strValue)
                }
                return false
                
            case .Array(let elementType):
                if let arrayValue = value as? Array<Any> {
                    return arrayValue.allSatisfy { element in
                        return elementType.isCompatible(with: element)
                    }
                }
                return false
                
            case .Custom(_):
                // For custom types, accept any non-nil value
                return value != None
        }
    }
    
    /// Convert a value to this type
    public func convert(value: Any) -> Any? {
        switch self {
            case .String, .Char(_), .VarChar(_), .Text, .TinyText, .MediumText, .LongText:
                if value is String {
                    return value
                }
                return String(describing: value)
                
            case .Integer:
                if value is Int32 {
                    return value
                } else if let strValue = value as? String, let intVal = Int32(strValue) {
                    return intVal
                } else if let int64Val = value as? Int64 {
                    return Int32(int64Val)  // May truncate
                } else if let doubleVal = value as? Double {
                    return Int32(doubleVal)  // May truncate
                }
                return None
                
            case .BigInt:
                if value is Int64 {
                    return value
                } else if let strValue = value as? String, let intVal = Int64(strValue) {
                    return intVal
                } else if let int32Val = value as? Int32 {
                    return Int64(int32Val)
                } else if let doubleVal = value as? Double {
                    return Int64(doubleVal)  // May truncate
                }
                return None
                
            case .Boolean:
                if value is Bool {
                    return value
                } else if let strValue = value as? String {
                    let lowerStr = strValue.lowercased()
                    switch lowerStr {
                        case "true", "1", "yes", "on":
                            return true
                        case "false", "0", "no", "off":
                            return false
                        default:
                            return None
                    }
                } else if let intVal = value as? Int {
                    return intVal != 0
                } else if let int64Val = value as? Int64 {
                    return int64Val != 0
                }
                return None
                
            case .Double:
                if value is Double {
                    return value
                } else if let strValue = value as? String, let doubleVal = Double(strValue) {
                    return doubleVal
                } else if let intVal = value as? Int {
                    return Double(intVal)
                } else if let int64Val = value as? Int64 {
                    return Double(int64Val)
                }
                return None
                
            case .DateTime, .Timestamp:
                if value is DateTime {
                    return value
                } else if let strValue = value as? String {
                    // In a real implementation, this would parse the date string
                    // Returning now as placeholder
                    return DateTime.now()
                }
                return None
                
            case .Enum(let validValues):
                if let strValue = value as? String, validValues.contains(strValue) {
                    return strValue
                }
                return None
                
            default:
                // For other types, return as-is
                return value
        }
    }
    
    /// Get the SQL type name for this field type
    public func toSqlTypeName() -> String {
        switch self {
            case .String: return "TEXT"
            case .Char(let length): return "CHAR(\(length))"
            case .VarChar(let length): return "VARCHAR(\(length))"
            case .Text: return "TEXT"
            case .TinyText: return "TINYTEXT"
            case .MediumText: return "MEDIUMTEXT"
            case .LongText: return "LONGTEXT"
            case .Integer: return "INTEGER"
            case .BigInt: return "BIGINT"
            case .SmallInt: return "SMALLINT"
            case .TinyInt: return "TINYINT"
            case .Float: return "FLOAT"
            case .Double: return "DOUBLE"
            case .Decimal(let precision, let scale): return "DECIMAL(\(precision),\(scale))"
            case .Boolean: return "BOOLEAN"
            case .Date: return "DATE"
            case .Time: return "TIME"
            case .DateTime: return "DATETIME"
            case .Timestamp: return "TIMESTAMP"
            case .Binary(let length): return "BINARY(\(length))"
            case .VarBinary(let length): return "VARBINARY(\(length))"
            case .Blob: return "BLOB"
            case .TinyBlob: return "TINYBLOB"
            case .MediumBlob: return "MEDIUMBLOB"
            case .LongBlob: return "LONGBLOB"
            case .Json: return "JSON"
            case .UUID: return "UUID"
            case .Enum(let values): return "ENUM('\(values.joined(separator: "','"))')"
            case .Array(let elementType): return "\(elementType.toSqlTypeName())[]"
            case .Custom(let typeName): return typeName
        }
    }
}

/// Foreign key reference
public class ForeignKeyReference {
    public let targetTable: String
    public let targetColumn: String
    public let onDelete: ForeignKeyAction
    public let onUpdate: ForeignKeyAction
    
    public init(
        targetTable: String,
        targetColumn: String,
        onDelete: ForeignKeyAction = .NoAction,
        onUpdate: ForeignKeyAction = .NoAction
    ) {
        self.targetTable = targetTable
        self.targetColumn = targetColumn
        self.onDelete = onDelete
        self.onUpdate = onUpdate
    }
}

/// Foreign key actions
public enum ForeignKeyAction {
    case Cascade     // Propagate the change
    case Restrict    // Prevent the change
    case SetNull     // Set to NULL
    case SetDefault  // Set to default value
    case NoAction    // Take no action (deferred enforcement)
    
    public func toSql() -> String {
        switch self {
            case .Cascade: return "CASCADE"
            case .Restrict: return "RESTRICT"
            case .SetNull: return "SET NULL"
            case .SetDefault: return "SET DEFAULT"
            case .NoAction: return "NO ACTION"
        }
    }
}

// MARK: - Validation Rule System

/// Validation rule interface
public interface ValidationRule {
    func validate(value: Any) -> Bool
    var description: String { get }
}

/// Required field validation rule
public class RequiredRule : ValidationRule {
    public var description: String {
        return "Value is required"
    }
    
    public func validate(value: Any) -> Bool {
        return value != None
    }
}

/// String length validation rule
public class StringLengthRule : ValidationRule {
    private let minLength: Int64?
    private let maxLength: Int64?
    
    public init(minLength: Int64? = None, maxLength: Int64? = None) {
        self.minLength = minLength
        self.maxLength = maxLength
    }
    
    public var description: String {
        var desc = "String length"
        if let min = self.minLength {
            desc += " at least \(min)"
        }
        if let max = self.maxLength {
            if self.minLength != None {
                desc += " and"
            }
            desc += " at most \(max)"
        }
        return desc
    }
    
    public func validate(value: Any) -> Bool {
        if let strValue = value as? String {
            let len = Int64(strValue.length)
            if let min = self.minLength, len < min {
                return false
            }
            if let max = self.maxLength, len > max {
                return false
            }
            return true
        }
        return false  // Non-string values fail this validation
    }
}

/// Numeric range validation rule
public class NumericRangeRule : ValidationRule {
    private let min: Double?
    private let max: Double?
    
    public init(min: Double? = None, max: Double? = None) {
        self.min = min
        self.max = max
    }
    
    public var description: String {
        var desc = "Numeric value"
        if let min = self.min {
            desc += " at least \(min)"
        }
        if let max = self.max {
            if self.min != None {
                desc += " and"
            }
            desc += " at most \(max)"
        }
        return desc
    }
    
    public func validate(value: Any) -> Bool {
        let numValue: Double?
        
        if let intVal = value as? Int { numValue = Double(intVal) }
        else if let int64Val = value as? Int64 { numValue = Double(int64Val) }
        else if let floatVal = value as? Float { numValue = Double(floatVal) }
        else if let doubleVal = value as? Double { numValue = doubleVal }
        else { numValue = None }
        
        if let num = numValue {
            if let min = self.min, num < min {
                return false
            }
            if let max = self.max, num > max {
                return false
            }
            return true
        }
        
        return false  // Non-numeric values fail this validation
    }
}

/// Pattern validation rule
public class PatternRule : ValidationRule {
    private let pattern: String  // In a real implementation, this would compile to a Regex
    
    public init(pattern: String) {
        self.pattern = pattern
    }
    
    public var description: String {
        return "Value must match pattern: \(self.pattern)"
    }
    
    public func validate(value: Any) -> Bool {
        if let strValue = value as? String {
            // In a real implementation, this would check against the compiled regex
            // For now, we'll return true as a placeholder
            return true
        }
        return false  // Non-string values fail this validation
    }
}

/// Email validation rule
public class EmailRule : ValidationRule {
    public var description: String {
        return "Value must be a valid email address"
    }
    
    public func validate(value: Any) -> Bool {
        if let strValue = value as? String {
            // In a real implementation, this would use regex to validate email format
            // For now, check basic email format: contains @ and at least one dot after @
            if !strValue.contains("@") {
                return false
            }
            
            let parts = strValue.split(separator: "@")
            if parts.size != 2 {
                return false
            }
            
            let domainPart = parts[1]
            return domainPart.contains(".")
        }
        return false
    }
}

/// URL validation rule
public class UrlRule : ValidationRule {
    public var description: String {
        return "Value must be a valid URL"
    }
    
    public func validate(value: Any) -> Bool {
        if let strValue = value as? String {
            // In a real implementation, this would use proper URL validation
            // For now, check if it starts with http or https
            let lowerValue = strValue.lowercased()
            return lowerValue.startsWith("http://") || lowerValue.startsWith("https://")
        }
        return false
    }
}

// MARK: - Type Conversion Utilities

/// Type conversion utilities for safe conversions
public class TypeConversionUtils {
    /// Safely convert a value to the specified type
    public static func safeConvert<T>(value: Any, to type: T.Type) -> T? {
        // This would contain extensive type conversion logic
        // For now, providing key conversions
        
        switch (type, value) {
            case (is String.Type, let str as String):
                return str as? T
            case (is String.Type, _):
                return String(describing: value) as? T
                
            case (is Int32.Type, let intVal as Int32):
                return intVal as? T
            case (is Int32.Type, let int64Val as Int64):
                return Int32(int64Val) as? T
            case (is Int32.Type, let intVal as Int):
                return Int32(intVal) as? T
            case (is Int32.Type, let strVal as String):
                return Int32(strVal) as? T
            case (is Int32.Type, _):
                return Int32(String(describing: value)) as? T
                
            case (is Int64.Type, let int64Val as Int64):
                return int64Val as? T
            case (is Int64.Type, let int32Val as Int32):
                return Int64(int32Val) as? T
            case (is Int64.Type, let intVal as Int):
                return Int64(intVal) as? T
            case (is Int64.Type, let strVal as String):
                return Int64(strVal) as? T
            case (is Int64.Type, _):
                return Int64(String(describing: value)) as? T
                
            case (is Double.Type, let doubleVal as Double):
                return doubleVal as? T
            case (is Double.Type, let floatVal as Float):
                return Double(floatVal) as? T
            case (is Double.Type, let intVal as Int):
                return Double(intVal) as? T
            case (is Double.Type, let int64Val as Int64):
                return Double(int64Val) as? T
            case (is Double.Type, let strVal as String):
                return Double(strVal) as? T
            case (is Double.Type, _):
                return Double(String(describing: value)) as? T
                
            case (is Bool.Type, let boolVal as Bool):
                return boolVal as? T
            case (is Bool.Type, let strVal as String):
                let lowerStr = strVal.lowercased()
                switch lowerStr {
                    case "true", "1", "yes", "on":
                        return true as? T
                    case "false", "0", "no", "off":
                        return false as? T
                    default:
                        return false as? T  // Default to false for invalid strings
                }
            case (is Bool.Type, let intVal as Int):
                return (intVal != 0) as? T
            case (is Bool.Type, let int64Val as Int64):
                return (int64Val != 0) as? T
            case (is Bool.Type, _):
                return (String(describing: value).lowercased() == "true") as? T
                
            default:
                // For other types, try direct casting
                return value as? T
        }
    }
    
    /// Check if two types are compatible
    public static func areTypesCompatible<T, U>(type1: T.Type, type2: U.Type) -> Bool {
        // This is a simplified check - in reality would be more sophisticated
        return String(describing: type1) == String(describing: type2)
    }
    
    /// Convert value to JSON-compatible format
    public static func toJsonCompatible(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue.string(str)
            case let int64 as Int64:
                return JsonValue.number(Double(int64))
            case let int32 as Int32:
                return JsonValue.number(Double(int32))
            case let int as Int:
                return JsonValue.number(Double(int))
            case let double as Double:
                return JsonValue.number(double)
            case let float as Float:
                return JsonValue.number(Double(float))
            case let bool as Bool:
                return JsonValue.bool(bool)
            case let dateTime as DateTime:
                return JsonValue.string(dateTime.toString())
            case let jsonObj as JsonObject:
                return JsonValue.object(jsonObj)
            case let jsonArray as JsonArray:
                return JsonValue.array(jsonArray)
            case let arr as Array<JsonValue>:
                return JsonValue.array(JsonArray(arr))
            case let arr as Array<String>:
                let jsonArr = JsonArray()
                for item in arr {
                    jsonArr.add(value: JsonValue.string(item))
                }
                return JsonValue.array(jsonArr)
            case let arr as Array<Int64>:
                let jsonArr = JsonArray()
                for item in arr {
                    jsonArr.add(value: JsonValue.number(Double(item)))
                }
                return JsonValue.array(jsonArr)
            case let map as HashMap<String, JsonValue>:
                let jsonObj = JsonObject()
                for (key, val) in map {
                    jsonObj.set(key: key, value: val)
                }
                return JsonValue.object(jsonObj)
            default:
                // For unrecognized types, convert to string
                return JsonValue.string(String(describing: value))
        }
    }
}

/// Type-safe query builder with enhanced type annotations
public class TypeSafeQueryBuilder {
    private var selectFields: Array<String> = []
    private var fromEntity: String = ""
    private var whereConditions: Array<WhereCondition> = []
    private var joinClauses: Array<JoinClause> = []
    private var orderByClauses: Array<OrderClause> = []
    private var groupByFields: Array<String> = []
    private var havingConditions: Array<WhereCondition> = []
    private var limitValue: Int64?
    private var offsetValue: Int64?
    private var parameters: Array<Any> = []
    private var dbType: DatabaseType
    
    public init(dbType: DatabaseType = .PostgreSQL) {
        self.dbType = dbType
    }
    
    /// Set the source entity/table
    public func from(entity: String) -> TypeSafeQueryBuilder {
        self.fromEntity = entity
        return self
    }
    
    /// Add fields to select
    public func select(_ fields: String...) -> TypeSafeQueryBuilder {
        self.selectFields.append(contentsOf: fields)
        return self
    }
    
    /// Add WHERE condition
    public func where(field: String, operator: ComparisonOperator, value: Any) -> TypeSafeQueryBuilder {
        let condition = WhereCondition(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.whereConditions.append(condition)
        self.parameters.append(value)
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(field: String, operator: ComparisonOperator, value: Any) -> TypeSafeQueryBuilder {
        let condition = WhereCondition(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.whereConditions.append(condition)
        self.parameters.append(value)
        return self
    }
    
    /// Add OR WHERE condition
    public func orWhere(field: String, operator: ComparisonOperator, value: Any) -> TypeSafeQueryBuilder {
        let condition = WhereCondition(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .Or
        )
        self.whereConditions.append(condition)
        self.parameters.append(value)
        return self
    }
    
    /// Add JOIN
    public func join(table: String, on: String, type: JoinType = .Inner) -> TypeSafeQueryBuilder {
        let join = JoinClause(table: table, on: on, type: type)
        self.joinClauses.append(join)
        return self
    }
    
    /// Add ORDER BY
    public func orderBy(field: String, direction: SortDirection = .Ascending) -> TypeSafeQueryBuilder {
        let order = OrderClause(field: field, direction: direction)
        self.orderByClauses.append(order)
        return self
    }
    
    /// Add GROUP BY
    public func groupBy(_ fields: String...) -> TypeSafeQueryBuilder {
        self.groupByFields.append(contentsOf: fields)
        return self
    }
    
    /// Add HAVING condition
    public func having(field: String, operator: ComparisonOperator, value: Any) -> TypeSafeQueryBuilder {
        let condition = WhereCondition(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.havingConditions.append(condition)
        self.parameters.append(value)
        return self
    }
    
    /// Set LIMIT
    public func limit(_ count: Int64) -> TypeSafeQueryBuilder {
        self.limitValue = count
        return self
    }
    
    /// Set OFFSET
    public func offset(_ count: Int64) -> TypeSafeQueryBuilder {
        self.offsetValue = count
        return self
    }
    
    /// Build the query string
    public func build() -> QuerySpec {
        var sql = "SELECT "
        
        // Add SELECT fields
        if self.selectFields.isEmpty {
            sql += "*"
        } else {
            sql += self.selectFields.joined(separator: ", ")
        }
        
        // Add FROM clause
        sql += " FROM \(self.fromEntity)"
        
        // Add JOIN clauses
        for join in self.joinClauses {
            sql += " \(join.type.toSql()) JOIN \(join.table) ON \(join.on)"
        }
        
        // Add WHERE conditions
        if !self.whereConditions.isEmpty {
            sql += " WHERE "
            for (i, condition) in self.whereConditions.enumerate() {
                if i > 0 {
                    sql += " \(condition.logicalOperator.toSql()) "
                }
                sql += "\(condition.field) \(condition.operator.toSql()) ?"
            }
        }
        
        // Add GROUP BY
        if !self.groupByFields.isEmpty {
            sql += " GROUP BY \(self.groupByFields.joined(separator: ", "))"
        }
        
        // Add HAVING
        if !self.havingConditions.isEmpty {
            sql += " HAVING "
            for (i, condition) in self.havingConditions.enumerate() {
                if i > 0 {
                    sql += " \(condition.logicalOperator.toSql()) "
                }
                sql += "\(condition.field) \(condition.operator.toSql()) ?"
            }
        }
        
        // Add ORDER BY
        if !self.orderByClauses.isEmpty {
            sql += " ORDER BY "
            var orders: Array<String> = []
            for order in self.orderByClauses {
                let direction = order.direction == .Ascending ? "ASC" : "DESC"
                orders.append("\(order.field) \(direction)")
            }
            sql += orders.joined(separator: ", ")
        }
        
        // Add LIMIT and OFFSET
        if let limit = self.limitValue {
            sql += " LIMIT \(limit)"
        }
        
        if let offset = self.offsetValue {
            sql += " OFFSET \(offset)"
        }
        
        return QuerySpec(
            sql: sql,
            parameters: self.parameters,
            dbType: self.dbType
        )
    }
}

/// Query specification with type annotations
public class QuerySpec {
    public let sql: String
    public let parameters: Array<Any>
    public let dbType: DatabaseType
    
    public init(sql: String, parameters: Array<Any>, dbType: DatabaseType) {
        self.sql = sql
        self.parameters = parameters
        self.dbType = dbType
    }
}

/// Where condition with type-safe components
public class WhereCondition {
    public let field: String
    public let operator: ComparisonOperator
    public let value: Any
    public let logicalOperator: LogicalOperator
    
    public init(field: String, operator: ComparisonOperator, value: Any, logicalOperator: LogicalOperator) {
        self.field = field
        self.operator = operator
        self.value = value
        self.logicalOperator = logicalOperator
    }
}

/// Join clause with type-safe components
public class JoinClause {
    public let table: String
    public let on: String
    public let type: JoinType
    
    public init(table: String, on: String, type: JoinType) {
        self.table = table
        self.on = on
        self.type = type
    }
}

/// Order specification with type-safe components
public class OrderClause {
    public let field: String
    public let direction: SortDirection
    
    public init(field: String, direction: SortDirection) {
        self.field = field
        self.direction = direction
    }
}

/// Join type with SQL conversion
public enum JoinType {
    case Inner
    case Left
    case Right
    case Full
    
    public func toSql() -> String {
        switch self {
            case .Inner: return "INNER"
            case .Left: return "LEFT"
            case .Right: return "RIGHT"
            case .Full: return "FULL"
        }
    }
}

/// Logical operator with SQL conversion
public enum LogicalOperator {
    case And
    case Or
    
    public func toSql() -> String {
        switch self {
            case .And: return "AND"
            case .Or: return "OR"
        }
    }
}

/// Sort direction with SQL conversion
public enum SortDirection {
    case Ascending
    case Descending
    
    public func toSql() -> String {
        switch self {
            case .Ascending: return "ASC"
            case .Descending: return "DESC"
        }
    }
}

/// Comparison operator with SQL conversion
public enum ComparisonOperator {
    case Equals
    case NotEquals
    case GreaterThan
    case GreaterThanOrEqual
    case LessThan
    case LessThanOrEqual
    case Like
    case ILike
    case In
    case NotIn
    case IsNull
    case IsNotNull
    case Between
    case Exists
    case NotExists
    
    public func toSql() -> String {
        switch self {
            case .Equals: return "="
            case .NotEquals: return "!="
            case .GreaterThan: return ">"
            case .GreaterThanOrEqual: return ">="
            case .LessThan: return "<"
            case .LessThanOrEqual: return "<="
            case .Like: return "LIKE"
            case .ILike: return "ILIKE"  // PostgreSQL specific
            case .In: return "IN"
            case .NotIn: return "NOT IN"
            case .IsNull: return "IS NULL"
            case .IsNotNull: return "IS NOT NULL"
            case .Between: return "BETWEEN"
            case .Exists: return "EXISTS"
            case .NotExists: return "NOT EXISTS"
        }
    }
}

/// Alert statistics
public class AlertStats {
    public var totalAlerts: Int64 = 0
    public var activeAlerts: Int64 = 0
    public var resolvedAlerts: Int64 = 0
    public var acknowledgedAlerts: Int64 = 0
    public var infoAlerts: Int64 = 0
    public var warningAlerts: Int64 = 0
    public var alertAlerts: Int64 = 0
    public var criticalAlerts: Int64 = 0
    public var emergencyAlerts: Int64 = 0
    public var latencyAlerts: Int64 = 0
    public var syncFailureAlerts: Int64 = 0
    public var errorRateAlerts: Int64 = 0
    public var throughputAlerts: Int64 = 0
    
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
}

/// Alert error types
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

/// Helper function to map alert level to log level
private func mapAlertLevelToLogLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .Info
        case .Warning: return .Warn
        case .Alert: return .Error
        case .Critical: return .Error
        case .Emergency: return .Fatal
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        // Check if we've sent an alert for this operation recently
        if let lastAlertTime = self.lastLatencyAlertTime[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < self.config.alertCooldown
        }
    }
    
    return false
}

/// Update statistics for new alert
private func updateStatsForNewAlert(alert: SyncAlert) {
    self.stats.totalAlerts += 1
    self.stats.activeAlerts += 1
    
    switch alert.level {
        case .Info: self.stats.infoAlerts += 1
        case .Warning: self.stats.warningAlerts += 1
        case .Alert: self.stats.alertAlerts += 1
        case .Critical: self.stats.criticalAlerts += 1
        case .Emergency: self.stats.emergencyAlerts += 1
    }
    
    switch alert.alertType {
        case .LatencyExceeded: self.stats.latencyAlerts += 1
        case .SyncFailed, .ConnectionLost: self.stats.syncFailureAlerts += 1
        case .HighErrorRate: self.stats.errorRateAlerts += 1
        case .LowThroughput: self.stats.throughputAlerts += 1
        default: break
    }
}
