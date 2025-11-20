package umi.orm.utils

import std.`unsafe`.Pointer
import std.time.DateTime
import std.collections.Array
import std.collections.Dictionary

/// UMI-ORM Error Types
/// All errors in UMI-ORM must inherit from this base class
public open class UMIError {
    public let code: String
    public let message: String
    public let details: Dictionary<String, String>?
    public let suggestion: String?
    public let timestamp: DateTime
    public let innerError: UMIError?
    
    protected init(code: String, message: String, details: Dictionary<String, String>? = None, suggestion: String? = None, innerError: UMIError? = None) {
        self.code = code
        self.message = message
        self.details = details
        self.suggestion = suggestion
        self.timestamp = DateTime.now()
        self.innerError = innerError
    }
}

/// Validation Error
/// Occurs when input data fails validation rules
public class ValidationError : UMIError {
    public let field: String
    public let value: Any?
    public let validationRule: String
    
    public init(field: String, value: Any?, validationRule: String, message: String, suggestion: String? = None) {
        let details = Dictionary<String, String>()
        details["field"] = field
        details["validationRule"] = validationRule
        if (value != None) {
            details["value"] = stringRepresentation(value)
        }
        
        super(code: "VALIDATION_ERROR", message: message, details: details, suggestion: suggestion)
    }
}

/// Database Connection Error
/// Occurs when database connection fails or is lost
public class DatabaseConnectionError : UMIError {
    public let databaseType: String
    public let host: String
    public let port: Int32
    
    public init(databaseType: String, host: String, port: Int32, message: String, suggestion: String? = None, innerError: UMIError? = None) {
        let details = Dictionary<String, String>()
        details["databaseType"] = databaseType
        details["host"] = host
        details["port"] = port.toString()
        
        super(code: "DATABASE_CONNECTION_ERROR", message: message, details: details, suggestion: suggestion, innerError: innerError)
    }
}

/// Query Execution Error
/// Occurs when database query fails to execute
public class QueryExecutionError : UMIError {
    public let query: String
    public let parameters: Array<Any>?
    
    public init(query: String, parameters: Array<Any>?, message: String, suggestion: String? = None, innerError: UMIError? = None) {
        let details = Dictionary<String, String>()
        details["query"] = query
        if (parameters != None && parameters.size > 0) {
            let paramStrings = parameters.map { p -> stringRepresentation(p) }
            details["parameters"] = paramStrings.join(", ")
        }
        
        super(code: "QUERY_EXECUTION_ERROR", message: message, details: details, suggestion: suggestion, innerError: innerError)
    }
}

/// Schema Validation Error
/// Occurs when schema definition is invalid
public class SchemaValidationError : UMIError {
    public let schemaName: String
    public let validationIssues: Array<String>
    
    public init(schemaName: String, validationIssues: Array<String>, suggestion: String? = None) {
        let details = Dictionary<String, String>()
        details["schemaName"] = schemaName
        details["validationIssues"] = validationIssues.join("; ")
        
        super(code: "SCHEMA_VALIDATION_ERROR", message: "Schema validation failed with ${validationIssues.size} issues", details: details, suggestion: suggestion)
    }
}

/// Code Generation Error
/// Occurs during client code generation
public class CodeGenerationError : UMIError {
    public let targetType: String
    public let templateName: String
    
    public init(targetType: String, templateName: String, message: String, suggestion: String? = None, innerError: UMIError? = None) {
        let details = Dictionary<String, String>()
        details["targetType"] = targetType
        details["templateName"] = templateName
        
        super(code: "CODE_GENERATION_ERROR", message: message, details: details, suggestion: suggestion, innerError: innerError)
    }
}

/// Authentication Error
/// Occurs during authentication operations
public class AuthenticationError : UMIError {
    public let userId: String?
    public let operation: String
    
    public init(operation: String, userId: String? = None, message: String, suggestion: String? = None) {
        let details = Dictionary<String, String>()
        details["operation"] = operation
        if (userId != None) {
            details["userId"] = userId
        }
        
        super(code: "AUTHENTICATION_ERROR", message: message, details: details, suggestion: suggestion)
    }
}

/// Authorization Error
/// Occurs when user lacks required permissions
public class AuthorizationError : UMIError {
    public let userId: String
    public let requiredPermission: String
    public let resource: String
    
    public init(userId: String, requiredPermission: String, resource: String, suggestion: String? = None) {
        let details = Dictionary<String, String>()
        details["userId"] = userId
        details["requiredPermission"] = requiredPermission
        details["resource"] = resource
        
        super(code: "AUTHORIZATION_ERROR", message: "User ${userId} lacks permission ${requiredPermission} for resource ${resource}", details: details, suggestion: suggestion)
    }
}

/// Synchronization Error
/// Occurs during data synchronization
public class SynchronizationError : UMIError {
    public let source: String
    public let target: String
    public let operationType: String
    
    public init(source: String, target: String, operationType: String, message: String, suggestion: String? = None, innerError: UMIError? = None) {
        let details = Dictionary<String, String>()
        details["source"] = source
        details["target"] = target
        details["operationType"] = operationType
        
        super(code: "SYNCHRONIZATION_ERROR", message: message, details: details, suggestion: suggestion, innerError: innerError)
    }
}

/// Performance Error
/// Occurs when performance thresholds are exceeded
public class PerformanceError : UMIError {
    public let metric: String
    public let threshold: String
    public let actualValue: String
    
    public init(metric: String, threshold: String, actualValue: String, suggestion: String? = None) {
        let details = Dictionary<String, String>()
        details["metric"] = metric
        details["threshold"] = threshold
        details["actualValue"] = actualValue
        
        super(code: "PERFORMANCE_ERROR", message: "Performance threshold exceeded for ${metric}: ${actualValue} > ${threshold}", details: details, suggestion: suggestion)
    }
}

/// Utility function for converting Any to String representation
func stringRepresentation(value: Any) -> String {
    match (value) {
        case String(s) => s
        case Int32(i) => i.toString()
        case Int64(i) => i.toString()
        case Float32(f) => f.toString()
        case Float64(f) => f.toString()
        case Bool(b) => b.toString()
        case DateTime(dt) => dt.toString()
        case _ => "<${typeof(value)}>"
    }
}

/// Error Handler Interface
/// Defines how errors should be handled throughout the application
public interface IErrorHandler {
    /// Handle an error
    func handleError(error: UMIError): Unit
}

/// Default Error Handler
/// Basic implementation that logs errors and can be extended
public class DefaultErrorHandler : IErrorHandler {
    public let logger: Logger
    
    public init(logger: Logger) {
        self.logger = logger
    }
    
    public func handleError(error: UMIError): Unit {
        let logMessage = "[${error.code}] ${error.message}"
        if (error.details != None) {
            logMessage += " | Details: ${error.details.toString()}"
        }
        if (error.suggestion != None) {
            logMessage += " | Suggestion: ${error.suggestion}"
        }
        
        logger.error(logMessage, error: error)
    }
}

/// Logger Interface (will be implemented in logger.cj)
public interface Logger {
    func debug(message: String, error: UMIError? = None)
    func info(message: String, error: UMIError? = None)
    func warn(message: String, error: UMIError? = None)
    func error(message: String, error: UMIError? = None)
    func fatal(message: String, error: UMIError? = None)
}
