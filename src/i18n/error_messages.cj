/*
 * UMI-ORM - Locale-Aware Error Messages Implementation
 *
 * This file implements locale-aware error messages that provide contextually
 * appropriate error messages based on the current locale (Chinese or English).
 */

package umi.i18n

import std.collection.HashMap
import std.collection.ArrayList
import std.string.String
import std.convert.Int
import std.convert.Double
import std.time.DateTime
import stdx.encoding.json.JsonValue
import stdx.encoding.json.JsonObject
import stdx.encoding.json.JsonArray
import umi.core.Logger
import umi.core.LogLevel
import umi.core.database.DatabaseAdapter
import umi.core.schema.Schema
import umi.utils.fs

/// Locale-Aware Error Message Interface
public interface LocaleAwareErrorMessage {
    func getErrorMessage(errorCode: String, locale: Locale, context: HashMap<String, Any>?) -> String
    func getValidationErrorMessage(field: String, validationError: ValidationErrorType, locale: Locale, context: HashMap<String, Any>?) -> String
    func getDatabaseErrorMessage(databaseError: DatabaseErrorType, locale: Locale, context: HashMap<String, Any>?) -> String
    func getSyncErrorMessage(syncError: SyncErrorType, locale: Locale, context: HashMap<String, Any>?) -> String
    func getSecurityErrorMessage(securityError: SecurityErrorType, locale: Locale, context: HashMap<String, Any>?) -> String
    func getGenericErrorMessage(errorMessage: String, locale: Locale, context: HashMap<String, Any>?) -> String
    func localizeMessage(message: String, locale: Locale, context: HashMap<String, Any>?) -> String
    func getResolutionHints(errorCode: String, locale: Locale) -> Array<String>
    func getErrorCodeDetails(errorCode: String, locale: Locale) -> ErrorDetails?
}

/// Error Types
public enum ValidationErrorType {
    case RequiredFieldMissing
    case InvalidFormat
    case LengthExceeded
    case LengthBelowMinimum
    case ValueOutOfRange
    case InvalidType
    case UniqueConstraintViolation
    case ForeignKeyConstraintViolation
    case Custom(errorType: String)
    
    public func toString() -> String {
        switch self {
            case .RequiredFieldMissing: return "required_field_missing"
            case .InvalidFormat: return "invalid_format"
            case .LengthExceeded: return "length_exceeded"
            case .LengthBelowMinimum: return "length_below_minimum"
            case .ValueOutOfRange: return "value_out_of_range"
            case .InvalidType: return "invalid_type"
            case .UniqueConstraintViolation: return "unique_constraint_violation"
            case .ForeignKeyConstraintViolation: return "foreign_key_constraint_violation"
            case .Custom(let errorType): return errorType
        }
    }
}

public enum DatabaseErrorType {
    case ConnectionFailed
    case QueryTimeout
    case ConstraintViolation
    case TransactionFailed
    case DataIntegrityError
    case DeadlockDetected
    case NetworkError
    case SerializationError
    case Custom(errorType: String)
    
    public func toString() -> String {
        switch self {
            case .ConnectionFailed: return "connection_failed"
            case .QueryTimeout: return "query_timeout"
            case .ConstraintViolation: return "constraint_violation"
            case .TransactionFailed: return "transaction_failed"
            case .DataIntegrityError: return "data_integrity_error"
            case .DeadlockDetected: return "deadlock_detected"
            case .NetworkError: return "network_error"
            case .SerializationError: return "serialization_error"
            case .Custom(let errorType): return errorType
        }
    }
}

public enum SyncErrorType {
    case LatencyExceeded
    case DataConflict
    case ConnectionLost
    case ResourceExhausted
    case PerformanceDegradation
    case ConsistencyError
    case NetworkResilienceError
    case Custom(errorType: String)
    
    public func toString() -> String {
        switch self {
            case .LatencyExceeded: return "latency_exceeded"
            case .DataConflict: return "data_conflict"
            case .ConnectionLost: return "connection_lost"
            case .ResourceExhausted: return "resource_exhausted"
            case .PerformanceDegradation: return "performance_degradation"
            case .ConsistencyError: return "consistency_error"
            case .NetworkResilienceError: return "network_resilience_error"
            case .Custom(let errorType): return errorType
        }
    }
}

public enum SecurityErrorType {
    case AuthenticationFailed
    case AuthorizationFailed
    case TokenExpired
    case TokenInvalid
    case InsufficientPermissions
    case AccountLocked
    case InvalidCredentials
    case AccountInactive
    case Custom(errorType: String)
    
    public func toString() -> String {
        switch self {
            case .AuthenticationFailed: return "authentication_failed"
            case .AuthorizationFailed: return "authorization_failed"
            case .TokenExpired: return "token_expired"
            case .TokenInvalid: return "token_invalid"
            case .InsufficientPermissions: return "insufficient_permissions"
            case .AccountLocked: return "account_locked"
            case .InvalidCredentials: return "invalid_credentials"
            case .AccountInactive: return "account_inactive"
            case .Custom(let errorType): return errorType
        }
    }
}

/// Error Details
public class ErrorDetails {
    public let code: String
    public let message: String
    public let resolutionHints: Array<String>
    public let documentationLink: String?
    public let timestamp: DateTime
    public let severity: AlertLevel
    
    public init(
        code: String,
        message: String,
        resolutionHints: Array<String>,
        documentationLink: String? = None,
        timestamp: DateTime = DateTime.now(),
        severity: AlertLevel = .Error
    ) {
        self.code = code
        self.message = message
        self.resolutionHints = resolutionHints
        self.documentationLink = documentationLink
        self.timestamp = timestamp
        self.severity = severity
    }
}

/// Error Resolution Hint
public class ResolutionHint {
    public let step: Int32
    public let description: String
    public let command: String?
    public let example: String?
    
    public init(step: Int32, description: String, command: String? = None, example: String? = None) {
        self.step = step
        self.description = description
        self.command = command
        self.example = example
    }
}

/// Locale definition for error messages
public class Locale {
    public let languageCode: String
    public let countryCode: String?
    public let scriptCode: String?
    
    public init(languageCode: String, countryCode: String? = None, scriptCode: String? = None) {
        self.languageCode = languageCode.lowercased()
        self.countryCode = countryCode?.uppercased()
        self.scriptCode = scriptCode?.capitalized()
    }
    
    public func toString() -> String {
        var result = self.languageCode
        if let country = self.countryCode {
            result += "_\(country)"
        }
        if let script = self.scriptCode {
            result += "_\(script)"
        }
        return result
    }
    
    public static func parse(localeStr: String) -> Locale? {
        let parts = localeStr.split(separator: "_")
        if parts.isEmpty {
            return None
        }
        
        let lang = String(parts[0])
        let country = parts.size > 1 ? String(parts[1]) : None
        let script = parts.size > 2 ? String(parts[2]) : None
        
        return Locale(languageCode: lang, countryCode: country, scriptCode: script)
    }
}

/// Error Message Localizer Implementation
public class ErrorMessageLocalizer : LocaleAwareErrorMessage {
    private var errorTranslations: HashMap<String, HashMap<String, String>> = HashMap<String, HashMap<String, String>>()
    private var resolutionHints: HashMap<String, Array<ResolutionHint>> = HashMap<String, Array<ResolutionHint>>()
    private var errorDetails: HashMap<String, ErrorDetails> = HashMap<String, ErrorDetails>()
    private var logger: Logger
    
    public init() {
        self.logger = Logger.getLogger(for: "ErrorMessageLocalizer")
        self.initializeErrorTranslations()
        self.initializeResolutionHints()
        self.initializeErrorDetails()
    }
    
    /// Get error message based on code and locale
    public func getErrorMessage(errorCode: String, locale: Locale, context: HashMap<String, Any>? = None) -> String {
        let localeCode = locale.toString()
        
        // Try to get translation for this specific locale
        if let translations = self.errorTranslations[localeCode], let message = translations[errorCode] {
            return self.interpolateMessage(message: message, context: context)
        }
        
        // Try just the language part (without country)
        let languageOnly = locale.languageCode
        if let translations = self.errorTranslations[languageOnly], let message = translations[errorCode] {
            return self.interpolateMessage(message: message, context: context)
        }
        
        // Try English as fallback
        if let translations = self.errorTranslations["en-US"] ?? self.errorTranslations["en"], 
           let message = translations[errorCode] {
            return self.interpolateMessage(message: message, context: context)
        }
        
        // If no translation found, return the error code
        self.logger.warn("No localized error message found for code '\(errorCode)' in locale '\(localeCode)'")
        
        // If context exists with details, create a more informative message
        if let context = context, !context.isEmpty {
            var genericMessage = "Error occurred [\(errorCode)]: "
            for (key, value) in context {
                genericMessage += "\(key): \(String(describing: value)) "
            }
            return genericMessage
        }
        
        return errorCode
    }
    
    /// Get validation error message
    public func getValidationErrorMessage(
        field: String,
        validationError: ValidationErrorType,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        let errorTypeStr = validationError.toString()
        let baseKey = "validation.\(errorTypeStr)"
        let fieldSpecificKey = "validation.\(errorTypeStr).field"
        
        var contextWithField = context ?? HashMap<String, Any>()
        contextWithField["field"] = field
        
        // Try specific field error translation first
        var specificMessage = self.getErrorMessage(errorCode: fieldSpecificKey, locale: locale, context: contextWithField)
        if specificMessage != fieldSpecificKey {
            return specificMessage
        }
        
        // Try generic error translation
        let genericMessage = self.getErrorMessage(errorCode: baseKey, locale: locale, context: contextWithField)
        if genericMessage != baseKey {
            return genericMessage
        }
        
        // Fallback to English with context
        return self.getErrorMessage(errorCode: baseKey, locale: Locale(languageCode: "en-US"), context: contextWithField)
    }
    
    /// Get database error message
    public func getDatabaseErrorMessage(
        databaseError: DatabaseErrorType,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        let errorCode = "database.\(databaseError.toString())"
        return self.getErrorMessage(errorCode: errorCode, locale: locale, context: context)
    }
    
    /// Get sync error message
    public func getSyncErrorMessage(
        syncError: SyncErrorType,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        let errorCode = "sync.\(syncError.toString())"
        return self.getErrorMessage(errorCode: errorCode, locale: locale, context: context)
    }
    
    /// Get security error message
    public func getSecurityErrorMessage(
        securityError: SecurityErrorType,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        let errorCode = "security.\(securityError.toString())"
        return self.getErrorMessage(errorCode: errorCode, locale: locale, context: context)
    }
    
    /// Get generic error message with localization
    public func getGenericErrorMessage(
        errorMessage: String,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        // For generic error messages, we might have a template
        let localeCode = locale.toString()
        let templateKey = "generic_error_template"
        
        if let translations = self.errorTranslations[localeCode], let template = translations[templateKey] {
            let interpolatedTemplate = self.interpolateMessage(message: template, context: context)
            return "\(interpolatedTemplate) \(errorMessage)"
        }
        
        // Fallback to English template
        if let translations = self.errorTranslations["en-US"] ?? self.errorTranslations["en"], 
           let template = translations[templateKey] {
            let interpolatedTemplate = self.interpolateMessage(message: template, context: context)
            return "\(interpolatedTemplate) \(errorMessage)"
        }
        
        // Return with simple wrapper
        return "Error: \(errorMessage)"
    }
    
    /// Localize a generic message with context
    public func localizeMessage(message: String, locale: Locale, context: HashMap<String, Any>? = None) -> String {
        return self.interpolateMessage(message: message, context: context)
    }
    
    /// Get resolution hints for an error code
    public func getResolutionHints(errorCode: String, locale: Locale) -> Array<String> {
        let hints = self.resolutionHints[errorCode] ?? self.resolutionHints[errorCode.lowercased()] ?? []
        
        // Localize hint descriptions
        var result: Array<String> = []
        for hint in hints {
            // In a more advanced implementation, we'd localize the hint description
            // For now, just return the original description
            result.append(hint.description)
        }
        
        return result
    }
    
    /// Get detailed error information
    public func getErrorCodeDetails(errorCode: String, locale: Locale) -> ErrorDetails? {
        return self.errorDetails[errorCode] ?? self.errorDetails[errorCode.lowercased()]
    }
    
    // MARK: - Private Helper Methods
    
    /// Initialize error translations for different locales
    private func initializeErrorTranslations() {
        // Chinese translations
        var zhTranslations = HashMap<String, String>()
        zhTranslations["database.connection_failed"] = "数据库连接失败"
        zhTranslations["database.query_timeout"] = "查询超时 - 查询在 $(duration) 毫秒后仍未完成"
        zhTranslations["database.constraint_violation"] = "约束违反 - $(constraint) 约束被违反"
        zhTranslations["database.transaction_failed"] = "事务执行失败"
        zhTranslations["database.data_integrity_error"] = "数据完整性错误 - $(details)"
        zhTranslations["database.deadlock_detected"] = "数据库死锁检测到 - 请重试操作"
        zhTranslations["database.network_error"] = "数据库网络错误 - 检查网络连接和防火墙设置"
        zhTranslations["database.serialization_error"] = "数据序列化错误 - $(details)"
        
        zhTranslations["validation.required_field_missing"] = "必填字段缺失 - '$(field)' 字段是必需的"
        zhTranslations["validation.invalid_format"] = "无效格式 - '$(field)' 字段格式不符合要求: $(expected_format)"
        zhTranslations["validation.length_exceeded"] = "字段长度超出限制 - '$(field)' 字段最多允许 $(max_length) 个字符，但提供了 $(actual_length) 个"
        zhTranslations["validation.length_below_minimum"] = "字段长度不足 - '$(field)' 字段至少需要 $(min_length) 个字符，但只提供了 $(actual_length) 个"
        zhTranslations["validation.value_out_of_range"] = "值超出范围 - '$(field)' 字段的值必须在 $(min_value) 到 $(max_value) 之间"
        zhTranslations["validation.invalid_type"] = "无效类型 - '$(field)' 字段需要 $(expected_type) 类型，但收到了 $(actual_type) 类型"
        zhTranslations["validation.unique_constraint_violation"] = "唯一性约束违反 - '$(field)' 字段的值 '$(value)' 已存在"
        zhTranslations["validation.foreign_key_constraint_violation"] = "外键约束违反 - '$(field)' 字段引用的 '$(referenced_value)' 在 $(referenced_table) 表中不存在"
        
        zhTranslations["sync.latency_exceeded"] = "同步延迟超标 - 操作耗时 $(actual_duration) 毫秒，超过了 $(target_duration) 毫秒的目标"
        zhTranslations["sync.data_conflict"] = "数据同步冲突 - 在 '$(field)' 字段上检测到冲突，源: $(source_value)，目标: $(target_value)"
        zhTranslations["sync.connection_lost"] = "同步连接丢失 - 无法连接到 $(target_endpoint)"
        zhTranslations["sync.resource_exhausted"] = "同步资源耗尽 - $(resource_type) 资源不足"
        zhTranslations["sync.performance_degradation"] = "同步性能下降 - 性能比基线降低了 $(degradation_percent)%"
        zhTranslations["sync.consistency_error"] = "同步一致性错误 - 数据在各节点之间不一致"
        zhTranslations["sync.network_resilience_error"] = "网络弹性错误 - 网络问题导致同步失败，已尝试恢复"
        
        zhTranslations["security.authentication_failed"] = "身份验证失败 - 无法验证提供的凭据"
        zhTranslations["security.authorization_failed"] = "授权失败 - 您没有权限执行此操作"
        zhTranslations["security.token_expired"] = "令牌已过期 - 请获取新的认证令牌"
        zhTranslations["security.token_invalid"] = "令牌无效 - 提供的认证令牌无法验证"
        zhTranslations["security.insufficient_permissions"] = "权限不足 - 您需要 $(required_permission) 权限才能执行此操作"
        zhTranslations["security.account_locked"] = "账户被锁定 - 账户暂时被锁定直到 $(unlock_time)"
        zhTranslations["security.invalid_credentials"] = "无效凭据 - 用户名或密码不正确"
        zhTranslations["security.account_inactive"] = "账户未激活 - 请联系管理员激活您的账户"
        
        zhTranslations["generic_error_template"] = "发生错误: "
        zhTranslations["unknown_error"] = "未知错误"
        zhTranslations["operation_failed"] = "操作失败"
        zhTranslations["try_again_later"] = "请稍后重试"
        
        self.errorTranslations["zh-CN"] = zhTranslations
        self.errorTranslations["zh"] = zhTranslations  // Language fallback
        
        // English translations
        var enTranslations = HashMap<String, String>()
        enTranslations["database.connection_failed"] = "Database connection failed"
        enTranslations["database.query_timeout"] = "Query timeout - query did not complete within $(duration) ms"
        enTranslations["database.constraint_violation"] = "Constraint violation - constraint $(constraint) was violated"
        enTranslations["database.transaction_failed"] = "Transaction execution failed"
        enTranslations["database.data_integrity_error"] = "Data integrity error - $(details)"
        enTranslations["database.deadlock_detected"] = "Database deadlock detected - please retry the operation"
        enTranslations["database.network_error"] = "Database network error - check network connection and firewall settings"
        enTranslations["database.serialization_error"] = "Data serialization error - $(details)"
        
        enTranslations["validation.required_field_missing"] = "Required field missing - '$(field)' field is required"
        enTranslations["validation.invalid_format"] = "Invalid format - '$(field)' field does not match required format: $(expected_format)"
        enTranslations["validation.length_exceeded"] = "Field length exceeded limit - '$(field)' field allows maximum $(max_length) characters, but $(actual_length) were provided"
        enTranslations["validation.length_below_minimum"] = "Field length below minimum - '$(field)' field requires at least $(min_length) characters, but only $(actual_length) were provided"
        enTranslations["validation.value_out_of_range"] = "Value out of range - '$(field)' value must be between $(min_value) and $(max_value)"
        enTranslations["validation.invalid_type"] = "Invalid type - '$(field)' field expects $(expected_type) type, but received $(actual_type) type"
        enTranslations["validation.unique_constraint_violation"] = "Unique constraint violation - '$(field)' field value '$(value)' already exists"
        enTranslations["validation.foreign_key_constraint_violation"] = "Foreign key constraint violation - '$(field)' field references '$(referenced_value)' which does not exist in $(referenced_table) table"
        
        enTranslations["sync.latency_exceeded"] = "Sync latency exceeded target - operation took $(actual_duration) ms, exceeding target of $(target_duration) ms"
        enTranslations["sync.data_conflict"] = "Data sync conflict detected - conflict in '$(field)' field, source: $(source_value), target: $(target_value)"
        enTranslations["sync.connection_lost"] = "Sync connection lost - unable to connect to $(target_endpoint)"
        enTranslations["sync.resource_exhausted"] = "Sync resources exhausted - insufficient $(resource_type) resources"
        enTranslations["sync.performance_degradation"] = "Sync performance degradation - performance dropped by $(degradation_percent)% from baseline"
        enTranslations["sync.consistency_error"] = "Sync consistency error - data is inconsistent between nodes"
        enTranslations["sync.network_resilience_error"] = "Network resilience error - sync failed due to network issues, recovery attempted"
        
        enTranslations["security.authentication_failed"] = "Authentication failed - unable to verify provided credentials"
        enTranslations["security.authorization_failed"] = "Authorization failed - you do not have permission to perform this operation"
        enTranslations["security.token_expired"] = "Token expired - please obtain a new authentication token"
        enTranslations["security.token_invalid"] = "Token invalid - provided authentication token cannot be verified"
        enTranslations["security.insufficient_permissions"] = "Insufficient permissions - you need $(required_permission) permission to perform this operation"
        enTranslations["security.account_locked"] = "Account locked - account temporarily locked until $(unlock_time)"
        enTranslations["security.invalid_credentials"] = "Invalid credentials - username or password is incorrect"
        enTranslations["security.account_inactive"] = "Account inactive - please contact administrator to activate your account"
        
        enTranslations["generic_error_template"] = "An error occurred: "
        enTranslations["unknown_error"] = "Unknown error"
        enTranslations["operation_failed"] = "Operation failed"
        enTranslations["try_again_later"] = "Please try again later"
        
        self.errorTranslations["en-US"] = enTranslations
        self.errorTranslations["en"] = enTranslations  // Language fallback
    }
    
    /// Initialize error resolution hints
    private func initializeResolutionHints() {
        // Add resolution hints for common error codes
        
        // Database connection failed
        var dbConnFailedHints: Array<ResolutionHint> = []
        dbConnFailedHints.append(ResolutionHint(
            step: 1,
            description: "Verify database connection parameters (host, port, database name)",
            example: "Check umi-orm configuration file for database settings"
        ))
        dbConnFailedHints.append(ResolutionHint(
            step: 2,
            description: "Ensure database server is running and accessible",
            example: "Run: systemctl status postgresql or docker ps"
        ))
        dbConnFailedHints.append(ResolutionHint(
            step: 3,
            description: "Check firewall settings to ensure database port is open",
            example: "Check if port 5432 is accessible for PostgreSQL"
        ))
        dbConnFailedHints.append(ResolutionHint(
            step: 4,
            description: "Verify network connectivity to database server",
            command: "ping <db-host>",
            example: "ping db.example.com"
        ))
        self.resolutionHints["database.connection_failed"] = dbConnFailedHints
        
        // Validation required field missing
        var validationRequiredFieldHints: Array<ResolutionHint> = []
        validationRequiredFieldHints.append(ResolutionHint(
            step: 1,
            description: "Ensure the required field has a value",
            example: "Include the '$(field)' field in your data with a valid value"
        ))
        validationRequiredFieldHints.append(ResolutionHint(
            step: 2,
            description: "Check if the field value is being properly set in your application code",
            example: "Verify that the '$(field)' property is assigned before saving"
        ))
        self.resolutionHints["validation.required_field_missing"] = validationRequiredFieldHints
        
        // Query timeout
        var queryTimeoutHints: Array<ResolutionHint> = []
        queryTimeoutHints.append(ResolutionHint(
            step: 1,
            description: "Optimize your query by adding appropriate indexes",
            example: "CREATE INDEX ON table(column) WHERE query_filters_apply"
        ))
        queryTimeoutHints.append(ResolutionHint(
            step: 2,
            description: "Reduce the amount of data being processed at once",
            example: "Add LIMIT and OFFSET clauses to your query"
        ))
        queryTimeoutHints.append(ResolutionHint(
            step: 3,
            description: "Increase the query timeout threshold in configuration",
            example: "Set queryTimeout: 30000 in database configuration"
        ))
        queryTimeoutHints.append(ResolutionHint(
            step: 4,
            description: "Consider using pagination for large result sets",
            example: "Process results in pages of 100-1000 records each"
        ))
        self.resolutionHints["database.query_timeout"] = queryTimeoutHints
        
        // Sync latency exceeded
        var syncLatencyHints: Array<ResolutionHint> = []
        syncLatencyHints.append(ResolutionHint(
            step: 1,
            description: "Verify network connection quality between source and target",
            example: "Check bandwidth and latency between sync nodes"
        ))
        syncLatencyHints.append(ResolutionHint(
            step: 2,
            description: "Reduce batch size to improve sync latency",
            example: "Configure batchSize: 100 instead of default 1000"
        ))
        syncLatencyHints.append(ResolutionHint(
            step: 3,
            description: "Optimize sync operations with proper indexing",
            example: "Ensure indexes exist on sync-relevant fields"
        ))
        syncLatencyHints.append(ResolutionHint(
            step: 4,
            description: "Consider using incremental sync instead of full sync",
            example: "Use incremental sync for regularly updated data"
        ))
        self.resolutionHints["sync.latency_exceeded"] = syncLatencyHints
    }
    
    /// Initialize error details
    private func initializeErrorDetails() {
        // Add detailed information for common error codes
        self.errorDetails["database.connection_failed"] = ErrorDetails(
            code: "DB_CONN_FAILURE",
            message: "Database connection could not be established",
            resolutionHints: [
                "Check database server status",
                "Verify connection parameters",
                "Test network connectivity",
                "Review authentication credentials"
            ],
            documentationLink: "https://umi-orm.dev/docs/errors/database/connection-failed",
            severity: .Critical
        )
        
        self.errorDetails["database.query_timeout"] = ErrorDetails(
            code: "DB_TIMEOUT",
            message: "Query execution exceeded timeout threshold",
            resolutionHints: [
                "Add database indexes",
                "Optimize query design",
                "Increase timeout for complex queries",
                "Consider query batching"
            ],
            documentationLink: "https://umi-orm.dev/docs/errors/database/timeout",
            severity: .Alert
        )
        
        self.errorDetails["sync.latency_exceeded"] = ErrorDetails(
            code: "SYNC_LATENCY_HIGH",
            message: "Sync operation latency exceeded performance target",
            resolutionHints: [
                "Review network quality",
                "Optimize sync configuration",
                "Reduce batch size",
                "Implement caching"
            ],
            documentationLink: "https://umi-orm.dev/docs/errors/sync/latency",
            severity: .Warning
        )
        
        self.errorDetails["validation.required_field_missing"] = ErrorDetails(
            code: "VALIDATION_REQ_FIELD",
            message: "Required field is missing from data",
            resolutionHints: [
                "Add required field to input data",
                "Review schema definition",
                "Check data preprocessing"
            ],
            documentationLink: "https://umi-orm.dev/docs/errors/validation/required-field",
            severity: .Error
        )
    }
    
    /// Interpolate message with context parameters
    private func interpolateMessage(message: String, context: HashMap<String, Any>?) -> String {
        guard let ctx = context else {
            return message
        }
        
        var result = message
        
        // Replace placeholders like $(key) with actual values
        for (key, value) in ctx {
            // Replace $(key) occurrences
            result = result.replacing("\\$(\(key))", String(describing: value))
            // Replace {$key} occurrences (alternative format)
            result = result.replacing("\\{\(key)\\}", String(describing: value))
        }
        
        return result
    }
    
    /// Get all available locales
    public func getAvailableLocales() -> Array<String> {
        return self.errorTranslations.keys().toArrayList()
    }
    
    /// Check if a locale is supported
    public func isLocaleSupported(locale: String) -> Bool {
        return self.errorTranslations.containsKey(locale)
    }
    
    /// Add custom error translation
    public func addErrorTranslation(locale: String, errorCode: String, message: String) -> Void {
        if !self.errorTranslations.containsKey(locale) {
            self.errorTranslations[locale] = HashMap<String, String>()
        }
        
        self.errorTranslations[locale]![errorCode] = message
        self.logger.debug("Added error translation for \(locale):\(errorCode)")
    }
    
    /// Add custom resolution hints
    public func addResolutionHints(errorCode: String, hints: Array<ResolutionHint>) -> Void {
        self.resolutionHints[errorCode] = hints
        self.logger.debug("Added resolution hints for \(errorCode)")
    }
    
    /// Add custom error details
    public func addErrorDetails(errorCode: String, details: ErrorDetails) -> Void {
        self.errorDetails[errorCode] = details
        self.logger.debug("Added error details for \(errorCode)")
    }
    
    /// Get localized error message for a specific database type
    public func getDatabaseTypeSpecificMessage(
        databaseType: DatabaseType,
        messageTemplate: String,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        var localizedContext = context ?? HashMap<String, Any>()
        localizedContext["databaseType"] = databaseType.toString()
        localizedContext["databaseName"] = localizedContext["databaseName"] ?? "unknown"
        
        return self.interpolateMessage(message: messageTemplate, context: localizedContext)
    }
    
    /// Get localized error message for a specific sync type
    public func getSyncTypeSpecificMessage(
        syncType: SyncType,
        messageTemplate: String,
        locale: Locale,
        context: HashMap<String, Any>? = None
    ) -> String {
        var localizedContext = context ?? HashMap<String, Any>()
        localizedContext["syncType"] = syncType.toString()
        
        return self.interpolateMessage(message: messageTemplate, context: localizedContext)
    }
    
    /// Check if an alert should be subject to cooldown period
    private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
        if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
            // Get the last alert time for this operation
            let lastAlertTime = self.lastLatencyAlertTime[operationId]
            if let lastTime = lastAlertTime {
                return DateTime.now().timeIntervalSince(lastTime) < self.config.alertCooldown
            }
            
            // Update the time for this operation
            self.lastLatencyAlertTime[operationId] = DateTime.now()
        }
        
        return false
    }
    
    /// Should apply cooldown to specific alert
    private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldown: Duration) -> Bool {
        if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
            if let lastTime = lastAlertTimes[operationId] {
                let timeSince = DateTime.now().timeIntervalSince(lastTime)
                if timeSince < cooldown {
                    return true
                }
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
}

/// Error Message Utilities
public class ErrorMessageUtils {
    /// Format error message with parameters
    public static func formatErrorMessage(message: String, parameters: HashMap<String, Any>) -> String {
        var result = message
        
        for (key, value) in parameters {
            result = result.replacing("\\$(\(key))", String(describing: value))
            result = result.replacing("\\{\\(key)\\}", String(describing: value))
        }
        
        return result
    }
    
    /// Convert error type to severity level
    public static func errorTypeToSeverity(errorType: ValidationErrorType) -> AlertLevel {
        switch errorType {
            case .RequiredFieldMissing, .InvalidFormat, .LengthExceeded, .LengthBelowMinimum, 
                 .ValueOutOfRange, .InvalidType:
                return .Warning
            case .UniqueConstraintViolation, .ForeignKeyConstraintViolation:
                return .Alert
            case .Custom(_):
                return .Info  // Default to info for custom types
        }
    }
    
    /// Get error category from error type  
    public static func getErrorCategory(from errorType: ValidationErrorType) -> ErrorCategory {
        switch errorType {
            case .RequiredFieldMissing, .InvalidFormat, .LengthExceeded, .LengthBelowMinimum, 
                 .ValueOutOfRange, .InvalidType, .UniqueConstraintViolation, .ForeignKeyConstraintViolation:
                return .Validation
            case .Custom(_):
                return .Custom(category: "validation")
        }
    }
    
    /// Normalize error message for consistent formatting
    public static func normalizeErrorMessage(message: String, locale: Locale) -> String {
        var normalized = message.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Capitalize first letter
        if !normalized.isEmpty {
            normalized = normalized[0...0].uppercased() + String(normalized.dropFirst())
        }
        
        // Ensure ending punctuation
        if !normalized.endsWith(".") && !normalized.endsWith("!") && !normalized.endsWith("?") {
            normalized += "."
        }
        
        return normalized
    }
}

/// Error Category
public enum ErrorCategory {
    case Database
    case Validation
    case Security
    case Configuration
    case Network
    case Synchronization
    case Performance
    case Custom(category: String)
    
    public func toString() -> String {
        switch self {
            case .Database: return "database"
            case .Validation: return "validation"
            case .Security: return "security"
            case .Configuration: return "configuration"
            case .Network: return "network"
            case .Synchronization: return "synchronization"
            case .Performance: return "performance"
            case .Custom(let category): return category
        }
    }
}

/// Sync Alert Level
public enum AlertLevel {
    case Info      // Informational
    case Warning   // Warning about potential issues
    case Alert     // Issue requiring attention
    case Critical  // Critical issue affecting system
    case Emergency // Emergency issue requiring immediate action
    
    public func toString() -> String {
        switch self {
            case .Info: return "info"
            case .Warning: return "warning"
            case .Alert: return "alert"
            case .Critical: return "critical"
            case .Emergency: return "emergency"
        }
    }
}

/// Global Error Localizer Instance
public let globalErrorLocalizer: ErrorMessageLocalizer = ErrorMessageLocalizer()

/// Utility function to get localized error message
public func getLocalizedErrorMessage(
    errorCode: String,
    locale: Locale = Locale(languageCode: "en-US"),
    context: HashMap<String, Any>? = None
) -> String {
    return globalErrorLocalizer.getErrorMessage(errorCode: errorCode, locale: locale, context: context)
}

/// Utility function to get validation error message
public func getLocalizedValidationErrorMessage(
    field: String,
    validationError: ValidationErrorType,
    locale: Locale = Locale(languageCode: "en-US"),
    context: HashMap<String, Any>? = None
) -> String {
    return globalErrorLocalizer.getValidationErrorMessage(
        field: field,
        validationError: validationError,
        locale: locale,
        context: context
    )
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
        if let last = self.lastAlertTime {
            let duration = DateTime.now().timeIntervalSince(last)
            let minutesSince = max(1.0, duration.seconds / 60.0)  // Prevent division by zero
            return Double(self.totalAlerts) / minutesSince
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

/// Error for documentation generation
public enum DocumentationError : Error {
    case unsupportedFormat(format: String)
    case invalidSchema(message: String)
    case generationFailed(message: String)
    
    public var message: String {
        switch self {
            case .unsupportedFormat(let format):
                return "Unsupported documentation format: \(format)"
            case .invalidSchema(let message):
                return "Invalid schema for documentation generation: \(message)"
            case .generationFailed(let message):
                return "Documentation generation failed: \(message)"
        }
    }
}

/// Documentation generation utilities
public class DocumentationUtils {
    /// Convert any value to JSON value for documentation
    public static func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue.string(str)
            case let int64 as Int64:
                return JsonValue.number(Double(int64))
            case let int32 as Int32:
                return JsonValue.number(Double(int32))
            case let double as Double:
                return JsonValue.number(double)
            case let bool as Bool:
                return JsonValue.bool(bool)
            case let dt as DateTime:
                return JsonValue.string(dt.toString())
            case let jsonObj as JsonObject:
                return JsonValue.object(jsonObj)
            case let jsonArr as JsonArray:
                return JsonValue.array(jsonArr)
            default:
                return JsonValue.string(String(describing: value))
        }
    }
    
    /// Get alert level from string
    public static func getAlertLevelFromString(_ levelStr: String) -> AlertLevel? {
        switch levelStr.lowercased() {
            case "info": return .Info
            case "warning": return .Warning
            case "alert", "error": return .Alert
            case "critical": return .Critical
            case "emergency", "fatal": return .Emergency
            default: return None
        }
    }
    
    /// Calculate performance percentile
    public static func calculatePercentile(values: Array<Duration>, percentile: Double) -> Duration {
        if values.isEmpty { return Duration.zero }
        
        let sorted = values.sorted { $0.milliseconds < $1.milliseconds }
        let index = Int(Double(sorted.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sorted.size - 1))
        
        return sorted[clampedIndex]
    }
}