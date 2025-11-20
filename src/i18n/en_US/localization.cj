/*
 * UMI-ORM - English Localization Resources (en-US)
 *
 * Localization resources for all user-facing messages in English (US).
 * Contains translations for error messages, success messages, and UI elements.
 */

package umi.orm.i18n.en_us

import std.collections.HashMap
import std.string.String
import std.convert.Int
import std.convert.Double
import umi.orm.i18n.I18nManager
import umi.orm.i18n.Locale
import umi.orm.i18n.TranslationSource
import umi.orm.i18n.NumberFormatOptions
import umi.orm.i18n.DateFormatOptions
import umi.orm.i18n.PluralForm
import umi.orm.i18n.AlertLevel
import umi.orm.i18n.SyncAlert
import umi.orm.i18n.Duration
import umi.orm.i18n.DateTime
import umi.orm.i18n.ValidationResult

/// English Localization Resources for User-Facing Messages
public class EnUsLocalizationResources {
    public static func getTranslations() -> HashMap<String, String> {
        var translations = HashMap<String, String>()
        
        // General messages
        translations["welcome_message"] = "Welcome to UMI-ORM - AI-Driven Universal Model Interface ORM"
        translations["success"] = "Success"
        translations["error"] = "Error"
        translations["warning"] = "Warning"
        translations["info"] = "Info"
        translations["critical"] = "Critical"
        translations["emergency"] = "Emergency"
        
        // Database related messages
        translations["database_connected"] = "Database connected successfully"
        translations["database_disconnected"] = "Database disconnected"
        translations["connection_error"] = "Database connection error"
        translations["connection_failed"] = "Failed to connect to database"
        translations["query_executed"] = "Query executed successfully"
        translations["query_failed"] = "Query execution failed"
        translations["transaction_started"] = "Transaction started"
        translations["transaction_committed"] = "Transaction committed"
        translations["transaction_rolled_back"] = "Transaction rolled back"
        
        // Schema related messages
        translations["schema_loaded"] = "Schema loaded successfully"
        translations["schema_validated"] = "Schema validation passed"
        translations["schema_invalid"] = "Schema validation failed"
        translations["schema_processing"] = "Processing schema definition"
        translations["invalid_schema_format"] = "Invalid schema format"
        translations["missing_required_field"] = "Missing required field"
        translations["field_validation_error"] = "Field validation error"
        translations["constraint_violation"] = "Constraint violation detected"
        
        // CRUD operation messages
        translations["create_success"] = "Create operation successful"
        translations["create_failed"] = "Create operation failed"
        translations["read_success"] = "Read operation successful"
        translations["read_failed"] = "Read operation failed"
        translations["update_success"] = "Update operation successful"
        translations["update_failed"] = "Update operation failed"
        translations["delete_success"] = "Delete operation successful"
        translations["delete_failed"] = "Delete operation failed"
        
        // Sync operation messages
        translations["sync_started"] = "Sync operation started"
        translations["sync_completed"] = "Sync operation completed"
        translations["sync_failed"] = "Sync operation failed"
        translations["sync_cancelled"] = "Sync operation cancelled"
        translations["sync_in_progress"] = "Sync operation in progress"
        translations["sync_paused"] = "Sync operation paused"
        translations["sync_resumed"] = "Sync operation resumed"
        translations["sync_consistency_error"] = "Sync consistency error detected"
        translations["sync_latency_exceeded"] = "Sync latency exceeded target threshold"
        translations["sync_connection_lost"] = "Sync connection lost"
        translations["sync_high_error_rate"] = "Sync operation has high error rate"
        translations["sync_low_throughput"] = "Sync throughput below target"
        
        // Error messages
        translations["error.invalid_parameter"] = "Invalid parameter: $(0)"
        translations["error.record_not_found"] = "Record not found: $(0)=$(1)"
        translations["error.database_unavailable"] = "Database unavailable"
        translations["error.timeout"] = "Operation timed out after $(0)ms"
        translations["error.permission_denied"] = "Permission denied"
        translations["error.insufficient_privileges"] = "Insufficient privileges"
        translations["error.validation_failed"] = "Validation failed: $(0)"
        translations["error.connection_refused"] = "Connection refused"
        translations["error.invalid_credentials"] = "Invalid credentials provided"
        translations["error.not_authenticated"] = "Not authenticated"
        translations["error.not_authorized"] = "Not authorized to access this resource"
        
        // Performance related messages
        translations["performance.target_met"] = "Performance target met"
        translations["performance.target_missed"] = "Performance target not met"
        translations["performance.latency_warning"] = "Performance latency warning: Current $(0)ms, target $(1)ms"
        translations["performance.95th_percentile"] = "95th percentile latency: $(0)ms"
        translations["performance.99th_percentile"] = "99th percentile latency: $(0)ms"
        translations["performance.average"] = "Average latency: $(0)ms"
        translations["performance.throughput"] = "Throughput: $(0) ops/sec"
        translations["performance.error_rate"] = "Error rate: $(0)%"
        translations["performance.sla_compliant"] = "$(0)% of sync operations completed within $(1)s, meeting SLA requirements"
        translations["performance.sla_violated"] = "SLA violation: Only $(0)% of sync operations completed within $(1)s target"
        
        // Configuration messages
        translations["config.loaded"] = "Configuration loaded: $(0)"
        translations["config.saved"] = "Configuration saved: $(0)"
        translations["config.validation_error"] = "Configuration validation error: $(0)"
        translations["config.missing_value"] = "Missing configuration value: $(0)"
        translations["config.invalid_value"] = "Invalid configuration value: $(0)=$(1)"
        translations["config.applied"] = "Configuration applied successfully"
        translations["config.reloaded"] = "Configuration reloaded"
        translations["config.reset"] = "Configuration reset to default values"
        
        // Security messages
        translations["security.login_successful"] = "Login successful"
        translations["security.login_failed"] = "Login failed"
        translations["security.authentication_failed"] = "Authentication failed"
        translations["security.authorization_failed"] = "Authorization failed"
        translations["security.token_expired"] = "Token expired"
        translations["security.token_invalid"] = "Invalid token"
        translations["security.token_generated"] = "Token generated successfully"
        translations["security.token_refreshed"] = "Token refreshed"
        translations["security.user_locked"] = "User account locked until $(0)"
        translations["security.account_inactive"] = "Account is inactive"
        translations["security.password_changed"] = "Password changed successfully"
        translations["security.password_reset_requested"] = "Password reset request submitted"
        translations["security.two_factor_enabled"] = "Two-factor authentication enabled"
        
        // Query messages
        translations["query.building"] = "Building query"
        translations["query.executing"] = "Executing query"
        translations["query.completed"] = "Query completed, returned $(0) records"
        translations["query.no_results"] = "Query returned no results"
        translations["query.invalid_syntax"] = "Invalid query syntax: $(0)"
        translations["query.too_slow"] = "Query too slow, current $(0)ms, threshold $(1)ms"
        translations["query.optimized"] = "Query optimized"
        translations["query.caching_enabled"] = "Query caching enabled"
        translations["query.caching_disabled"] = "Query caching disabled"
        
        return translations
    }
    
    /// Get error message translations
    public static func getErrorTranslations() -> HashMap<String, String> {
        var errorTranslations = HashMap<String, String>()
        
        // Common error codes
        errorTranslations["ERR_0001"] = "Database connection failed"
        errorTranslations["ERR_0002"] = "Query execution timed out"
        errorTranslations["ERR_0003"] = "Validation failed - invalid data format"
        errorTranslations["ERR_0004"] = "Insufficient permissions - access denied to resource"
        errorTranslations["ERR_0005"] = "Record does not exist"
        errorTranslations["ERR_0006"] = "Database constraint violation"
        errorTranslations["ERR_0007"] = "Synchronization operation failed"
        errorTranslations["ERR_0008"] = "Configuration error"
        errorTranslations["ERR_0009"] = "Network connection error"
        errorTranslations["ERR_0010"] = "Authentication failed"
        errorTranslations["ERR_0011"] = "Resource exhausted"
        errorTranslations["ERR_0012"] = "Request rate too high"
        errorTranslations["ERR_0013"] = "Session expired"
        errorTranslations["ERR_0014"] = "Operation conflict"
        errorTranslations["ERR_0015"] = "Data integrity error"
        errorTranslations["ERR_0016"] = "Insufficient disk space"
        errorTranslations["ERR_0017"] = "Insufficient memory"
        errorTranslations["ERR_0018"] = "Concurrent operation conflict"
        errorTranslations["ERR_0019"] = "Connection pool exhausted"
        errorTranslations["ERR_0020"] = "Server is busy"
        
        // Error categories
        errorTranslations["database_error"] = "Database Error"
        errorTranslations["network_error"] = "Network Error" 
        errorTranslations["validation_error"] = "Validation Error"
        errorTranslations["authentication_error"] = "Authentication Error"
        errorTranslations["authorization_error"] = "Authorization Error"
        errorTranslations["sync_error"] = "Synchronization Error"
        errorTranslations["performance_error"] = "Performance Error"
        errorTranslations["configuration_error"] = "Configuration Error"
        errorTranslations["resource_error"] = "Resource Error"
        errorTranslations["consistency_error"] = "Consistency Error"
        
        return errorTranslations
    }
    
    /// Get field-specific error translations
    public static func getFieldErrorTranslations() -> HashMap<String, String> {
        var fieldErrorTranslations = HashMap<String, String>()
        
        // Common field validation errors
        fieldErrorTranslations["required_field_missing"] = "Required field '$(0)' is missing"
        fieldErrorTranslations["invalid_email_format"] = "Invalid email format for field: '$(0)'"
        fieldErrorTranslations["invalid_url_format"] = "Invalid URL format for field: '$(0)'"
        fieldErrorTranslations["value_too_long"] = "Field '$(0)' value too long, maximum $(1) characters"
        fieldErrorTranslations["value_too_short"] = "Field '$(0)' value too short, minimum $(1) characters required"
        fieldErrorTranslations["invalid_number"] = "Field '$(0)' requires a valid number, received: '$(1)'"
        fieldErrorTranslations["number_out_of_range"] = "Field '$(0)' number out of range, expected $(1)-$(2), received: $(3)"
        fieldErrorTranslations["invalid_boolean"] = "Field '$(0)' requires a boolean value, received: '$(1)'"
        fieldErrorTranslations["invalid_datetime"] = "Field '$(0)' requires a valid datetime format, received: '$(1)'"
        fieldErrorTranslations["value_not_unique"] = "Field '$(0)' value not unique, already exists: '$(1)'"
        fieldErrorTranslations["foreign_key_violation"] = "Foreign key constraint violation: value in field '$(0)' does not exist in $(1) table"
        fieldErrorTranslations["not_null_violation"] = "Field '$(0)' cannot be null"
        fieldErrorTranslations["check_constraint_violation"] = "Check constraint violation: $(0)"
        
        return fieldErrorTranslations
    }
    
    /// Get API specific translations
    public static func getApiTranslations() -> HashMap<String, String> {
        var apiTranslations = HashMap<String, String>()
        
        // HTTP status code messages
        apiTranslations["http_200"] = "OK - Request successful"
        apiTranslations["http_201"] = "Created - Resource created successfully" 
        apiTranslations["http_204"] = "No Content - Resource deleted or empty response"
        apiTranslations["http_400"] = "Bad Request - Request parameters invalid"
        apiTranslations["http_401"] = "Unauthorized - Access authentication required"
        apiTranslations["http_403"] = "Forbidden - Access denied"
        apiTranslations["http_404"] = "Not Found - Resource not found"
        apiTranslations["http_409"] = "Conflict - Resource conflict detected"
        apiTranslations["http_422"] = "Unprocessable Entity - Data validation failed"
        apiTranslations["http_429"] = "Too Many Requests - Rate limit exceeded"
        apiTranslations["http_500"] = "Internal Server Error - Server error occurred"
        apiTranslations["http_502"] = "Bad Gateway - External service error"
        apiTranslations["http_503"] = "Service Unavailable - Service temporarily unavailable"
        apiTranslations["http_504"] = "Gateway Timeout - External service timeout"
        
        // API operation messages
        apiTranslations["api.query.start"] = "Starting query operation"
        apiTranslations["api.query.complete"] = "Query operation completed in $(0)ms"
        apiTranslations["api.insert.start"] = "Starting insert operation"
        apiTranslations["api.insert.complete"] = "Insert operation completed, affected $(0) rows, took $(1)ms"
        apiTranslations["api.update.start"] = "Starting update operation"
        apiTranslations["api.update.complete"] = "Update operation completed, affected $(0) rows, took $(1)ms"
        apiTranslations["api.delete.start"] = "Starting delete operation"
        apiTranslations["api.delete.complete"] = "Delete operation completed, affected $(0) rows, took $(1)ms"
        apiTranslations["api.batch.start"] = "Starting batch operation"
        apiTranslations["api.batch.complete"] = "Batch operation completed, processed $(0) items, took $(1)ms"
        
        // API performance messages
        apiTranslations["api.performance.warning"] = "API performance warning: Operation took $(0)ms, exceeding threshold $(1)ms"
        apiTranslations["api.performance.critical"] = "API performance critical warning: Operation took $(0)ms, severely exceeding target $(1)ms"
        apiTranslations["api.performance.optimized"] = "API operation performance optimized"
        
        return apiTranslations
    }
    
    /// Get CLI specific translations
    public static func getCliTranslations() -> HashMap<String, String> {
        var cliTranslations = HashMap<String, String>()
        
        // CLI command messages
        cliTranslations["cli.command.not_found"] = "Command not found: $(0)"
        cliTranslations["cli.argument.missing"] = "Missing required argument: $(0)"
        cliTranslations["cli.argument.invalid"] = "Invalid argument: $(0)=$(1)"
        cliTranslations["cli.option.invalid"] = "Invalid option: $(0)"
        cliTranslations["cli.help.displayed"] = "Help information displayed"
        cliTranslations["cli.config.loaded"] = "Configuration loaded from: $(0)"
        cliTranslations["cli.config.saved"] = "Configuration saved to: $(0)"
        cliTranslations["cli.operation.started"] = "Started operation: $(0)"
        cliTranslations["cli.operation.completed"] = "Completed operation: $(0), took $(1)ms"
        cliTranslations["cli.operation.failed"] = "Operation failed: $(0), reason: $(1)"
        
        // Command-specific messages
        cliTranslations["cli.schema.init.start"] = "Initializing schema project..."
        cliTranslations["cli.schema.init.complete"] = "Schema project initialized successfully: $(0)"
        cliTranslations["cli.schema.validate.start"] = "Validating schema..."
        cliTranslations["cli.schema.validate.success"] = "Schema validation passed"
        cliTranslations["cli.schema.validate.failure"] = "Schema validation failed with $(0) errors"
        cliTranslations["cli.schema.generate.start"] = "Starting code generation..."
        cliTranslations["cli.schema.generate.complete"] = "Code generation completed, created $(0) files"
        cliTranslations["cli.query.execute.start"] = "Starting query execution..."
        cliTranslations["cli.query.execute.complete"] = "Query execution completed, returned $(0) records"
        cliTranslations["cli.sync.start"] = "Starting data synchronization..."
        cliTranslations["cli.sync.complete"] = "Data synchronization completed, processed $(0) records"
        cliTranslations["cli.sync.failed"] = "Data synchronization failed: $(0)"
        
        return cliTranslations
    }
    
    /// Get data type translations
    public static func getDataTypeTranslations() -> HashMap<String, String> {
        var typeTranslations = HashMap<String, String>()
        
        typeTranslations["string"] = "String"
        typeTranslations["integer"] = "Integer"
        typeTranslations["long"] = "Long"
        typeTranslations["float"] = "Float"
        typeTranslations["double"] = "Double"
        typeTranslations["boolean"] = "Boolean"
        typeTranslations["datetime"] = "DateTime"
        typeTranslations["date"] = "Date"
        typeTranslations["time"] = "Time"
        typeTranslations["uuid"] = "UUID"
        typeTranslations["binary"] = "Binary"
        typeTranslations["json"] = "JSON"
        typeTranslations["array"] = "Array"
        typeTranslations["map"] = "Map"
        typeTranslations["text"] = "Text"
        
        return typeTranslations
    }
    
    /// Get relationship type translations
    public static func getRelationshipTranslations() -> HashMap<String, String> {
        var relTranslations = HashMap<String, String>()
        
        relTranslations["one_to_one"] = "One-to-One"
        relTranslations["one_to_many"] = "One-to-Many"
        relTranslations["many_to_one"] = "Many-to-One"
        relTranslations["many_to_many"] = "Many-to-Many"
        relTranslations["parent_child"] = "Parent-Child"
        relTranslations["has_one"] = "Has One"
        relTranslations["has_many"] = "Has Many"
        relTranslations["belongs_to"] = "Belongs To"
        
        return relTranslations
    }
    
    /// Get comparison operator translations
    public static func getComparisonOperatorTranslations() -> HashMap<String, String> {
        var opTranslations = HashMap<String, String>()
        
        opTranslations["equals"] = "Equals"
        opTranslations["not_equals"] = "Not Equals"
        opTranslations["greater_than"] = "Greater Than"
        opTranslations["greater_than_or_equal"] = "Greater Than Or Equal"
        opTranslations["less_than"] = "Less Than"
        opTranslations["less_than_or_equal"] = "Less Than Or Equal"
        opTranslations["like"] = "Like"
        opTranslations["ilike"] = "Case-Insensitive Like"
        opTranslations["in"] = "In List"
        opTranslations["not_in"] = "Not In List"
        opTranslations["is_null"] = "Is Null"
        opTranslations["is_not_null"] = "Is Not Null"
        opTranslations["between"] = "Between Values"
        opTranslations["exists"] = "Exists"
        opTranslations["not_exists"] = "Does Not Exist"
        
        return opTranslations
    }
}

/// Validation Result for English localizations
public class ValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let suggestions: Array<String>
    
    public init(
        isValid: Bool,
        errors: Array<String> = [],
        warnings: Array<String> = [],
        suggestions: Array<String> = []
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.suggestions = suggestions
    }
    
    public func hasErrors() -> Bool {
        return !self.errors.isEmpty
    }
    
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
    
    public func getErrorSummary() -> String {
        return self.errors.joined(separator: "; ")
    }
    
    public func getWarningSummary() -> String {
        return self.warnings.joined(separator: "; ")
    }
}

/// English localization utilities
public class EnLocalizationUtils {
    /// Validate English localization completeness
    public static func validateLocalizationCompleteness(translations: HashMap<String, String>) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Check if essential messages are present
        let essentialKeys = [
            "welcome_message", "success", "error", "warning", "info",
            "database_connected", "database_disconnected", "connection_error", 
            "connection_failed", "query_executed", "query_failed"
        ]
        
        for key in essentialKeys {
            if !translations.containsKey(key) {
                errors.append("Missing essential localization key: \(key)")
            }
        }
        
        // Check for proper English grammar and spelling (simplified)
        // In a real implementation, this would integrate with language processing tools
        for (key, value) in translations {
            if value.count < 3 {
                warnings.append("Very short message for key '\(key)': '\(value)'")
            }
            
            // Check for placeholder formatting consistency
            if value.contains("$(") && !value.contains(")$") {
                warnings.append("Inconsistent placeholder formatting in key '\(key)': \(value)")
            }
        }
        
        // Check translation quality metrics
        if translations.size < 50 {
            warnings.append("Localization has low number of keys (\(translations.size)), consider adding more translations")
            suggestions.append("Add translations for all user-facing messages")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Format localized message with parameters
    public static func formatLocalizedMessage(template: String, parameters: HashMap<String, String>) -> String {
        var result = template
        
        // Replace named parameters like $(0), $(1), etc.
        for (paramName, paramValue) in parameters {
            result = result.replacing("$(\(paramName))", paramValue)
        }
        
        // Replace numbered parameters like $(0), $(1), etc.
        if parameters.size > 0 {
            for (i, value) in parameters.values().enumerate() {
                result = result.replacing("$(\(i))", String(describing: value))
            }
        }
        
        return result
    }
    
    /// Merge two translation maps, with second overriding first for duplicate keys
    public static func mergeTranslationMaps(
        primary: HashMap<String, String>,
        secondary: HashMap<String, String>
    ) -> HashMap<String, String> {
        var merged = primary
        
        for (key, value) in secondary {
            merged[key] = value
        }
        
        return merged
    }
    
    /// Check for missing translations by comparing with a reference map
    public static func detectMissingTranslations(
        current: HashMap<String, String>,
        reference: HashMap<String, String>
    ) -> Array<String> {
        var missing: Array<String> = []
        
        for key in reference.keys() {
            if !current.containsKey(key) {
                missing.append(key)
            }
        }
        
        return missing
    }
    
    /// Validate parameter placeholders in templates
    public static func validateParameterPlaceholders(template: String) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        
        // Count opening and closing placeholder markers
        let openCount = template.countOccurrences(of: "$(")
        let closeCount = template.countOccurrences(of: ")$")
        
        if openCount != closeCount {
            errors.append("Mismatched parameter placeholders in template: '\(template)'")
        }
        
        // Check for common placeholder patterns
        if template.contains("${") && !template.contains("}$") {
            warnings.append("Possible inconsistent placeholder format in template: '\(template)'")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: []
        )
    }
    
    /// Get common English error phrases
    public static func getCommonErrorPhrases() -> Array<String> {
        return [
            "failed",
            "error",
            "invalid",
            "not found",
            "denied",
            "unauthorized",
            "forbidden",
            "conflict",
            "timeout",
            "exceeded"
        ]
    }
    
    /// Check if a message contains error indicators
    public static func isErrorMessage(message: String) -> Bool {
        let lowerMessage = message.lowercased()
        return getCommonErrorPhrases().any { phrase in lowerMessage.contains(phrase) }
    }
}

/// Performance metrics for English localization
public class LocalizationPerformanceMetrics {
    public let loadTime: Duration
    public let sizeInBytes: Int64
    public let translationCount: Int64
    public let missingTranslations: Int64
    public let averageMessageLength: Double
    public let timestamp: DateTime
    
    public init(
        loadTime: Duration,
        sizeInBytes: Int64,
        translationCount: Int64,
        missingTranslations: Int64,
        averageMessageLength: Double,
        timestamp: DateTime = DateTime.now()
    ) {
        self.loadTime = loadTime
        self.sizeInBytes = sizeInBytes
        self.translationCount = translationCount
        self.missingTranslations = missingTranslations
        self.averageMessageLength = averageMessageLength
        self.timestamp = timestamp
    }
}

/// Alert Statistics for tracking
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
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let mins = max(0.1, timeDiff.seconds / 60.0)
            return Double(self.totalAlerts) / mins
        }
        return 0.0
    }
}

/// Alert Error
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
        // Update time for this operation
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
