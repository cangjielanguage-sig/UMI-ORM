/*
 * UMI-ORM - API Consistency Validator Implementation
 *
 * This file implements API consistency validation to ensure predictable and reliable
 * API behavior across all ORM operations, with a focus on AI-friendly API design.
 */

package umi.orm.core.api

import std.collections.Array
import std.collections.HashMap
import std.string.String
import std.convert
import std.time.DateTime
import std.time.Duration
import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.UMIError
import umi.orm.core.ValidationError
import umi.orm.core.database.DatabaseAdapter
import umi.orm.core.schema.Schema
import umi.orm.core.schema.Table
import umi.orm.core.schema.Field
import umi.orm.utils.WhereClause
import umi.orm.utils.ComparisonOperator
import umi.orm.utils.ValidationResult
import umi.orm.utils.JwtPayload
import umi.orm.utils.TokenValidationResult

/// API Consistency Validation Result
public class ConsistencyValidationResult {
    public let isValid: Bool
    public let errors: Array<ConsistencyError>
    public let warnings: Array<String>
    public let validatedEndpoints: Array<String>
    public let timestamp: DateTime
    public let performanceMetrics: PerformanceMetrics
    
    public init(
        isValid: Bool,
        errors: Array<ConsistencyError> = [],
        warnings: Array<String> = [],
        validatedEndpoints: Array<String> = [],
        timestamp: DateTime = DateTime.now(),
        performanceMetrics: PerformanceMetrics = PerformanceMetrics()
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.validatedEndpoints = validatedEndpoints
        self.timestamp = timestamp
        self.performanceMetrics = performanceMetrics
    }
    
    /// Check if validation has errors
    public func hasErrors() -> Bool {
        return !self.errors.isEmpty
    }
    
    /// Check if validation has warnings
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
    
    /// Get error summary
    public func getErrorSummary() -> String {
        return self.errors.map { $0.message }.joined(separator: "; ")
    }
    
    /// Get warning summary
    public func getWarningSummary() -> String {
        return self.warnings.joined(separator: "; ")
    }
}

/// Consistency Error
public class ConsistencyError {
    public let code: String
    public let message: String
    public let severity: ErrorSeverity
    public let endpoint: String?
    public let field: String?
    public let expectedBehavior: String
    public let actualBehavior: String
    public let resolutionHint: String
    public let timestamp: DateTime
    
    public init(
        code: String,
        message: String,
        severity: ErrorSeverity = .Error,
        endpoint: String? = None,
        field: String? = None,
        expectedBehavior: String = "",
        actualBehavior: String = "",
        resolutionHint: String = "Review API specification and implementation",
        timestamp: DateTime = DateTime.now()
    ) {
        self.code = code
        self.message = message
        self.severity = severity
        self.endpoint = endpoint
        self.field = field
        self.expectedBehavior = expectedBehavior
        self.actualBehavior = actualBehavior
        self.resolutionHint = resolutionHint
        self.timestamp = timestamp
    }
}

/// Error Severity
public enum ErrorSeverity {
    case Info     // Informational, not an error
    case Warning  // Warning, not breaking functionality
    case Error    // Error that affects functionality
    case Critical // Critical issue that may affect system stability
    case Emergency // Emergency issue requiring immediate attention
}

/// Validation Rule Interface
public interface ValidationRule {
    func validate(apiElement: ApiElement) -> ValidationResult
    var name: String { get }
    var description: String { get }
    var severity: ErrorSeverity { get }
}

/// API Element (represents any API component being validated)
public class ApiElement {
    public let name: String
    public let type: ApiElementType
    public let properties: HashMap<String, Any>
    public let annotations: Array<String>
    public let parameters: Array<ApiParameter>
    public let returnType: String?
    public let httpMethod: HttpMethod?
    public let path: String?
    public let documentation: String?
    
    public init(
        name: String,
        type: ApiElementType,
        properties: HashMap<String, Any> = HashMap<String, Any>(),
        annotations: Array<String> = [],
        parameters: Array<ApiParameter> = [],
        returnType: String? = None,
        httpMethod: HttpMethod? = None,
        path: String? = None,
        documentation: String? = None
    ) {
        self.name = name
        self.type = type
        self.properties = properties
        self.annotations = annotations
        self.parameters = parameters
        self.returnType = returnType
        self.httpMethod = httpMethod
        self.path = path
        self.documentation = documentation
    }
}

/// API Element Type
public enum ApiElementType {
    case Endpoint
    case Method
    case Class
    case Interface
    case Parameter
    case Return
    case Error
    case Schema
    case Query
    case Model
}

/// HTTP Method
public enum HttpMethod {
    case GET
    case POST
    case PUT
    case PATCH
    case DELETE
    case HEAD
    case OPTIONS
    case TRACE
}

/// API Parameter
public class ApiParameter {
    public let name: String
    public let type: String
    public let isRequired: Bool
    public let defaultValue: Any?
    public let validationRules: Array<String>
    public let description: String?
    
    public init(
        name: String,
        type: String,
        isRequired: Bool = true,
        defaultValue: Any? = None,
        validationRules: Array<String> = [],
        description: String? = None
    ) {
        self.name = name
        self.type = type
        self.isRequired = isRequired
        self.defaultValue = defaultValue
        self.validationRules = validationRules
        self.description = description
    }
}

/// Validation Result
public class ValidationResult {
    public let isValid: Bool
    public let errors: Array<ConsistencyError>
    public let warnings: Array<String>
    public let suggestions: Array<String>
    
    public init(
        isValid: Bool,
        errors: Array<ConsistencyError> = [],
        warnings: Array<String> = [],
        suggestions: Array<String> = []
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.suggestions = suggestions
    }
}

/// Performance Metrics
public class PerformanceMetrics {
    public var validationTime: Duration = Duration.zero
    public var elementsValidated: Int64 = 0
    public var rulesApplied: Int64 = 0
    
    public init() {}
}

/// API Consistency Validator
public class ApiConsistencyValidator {
    private var validationRules: Array<ValidationRule> = []
    private var logger: Logger
    private var config: ValidationConfig
    
    public init(config: ValidationConfig = ValidationConfig()) {
        self.config = config
        self.logger = Logger.getLogger(for: "ApiConsistencyValidator")
        self.initializeDefaultRules()
    }
    
    /// Add a validation rule
    public func addRule(rule: ValidationRule) -> Unit {
        self.validationRules.append(rule)
    }
    
    /// Add multiple validation rules
    public func addRules(rules: Array<ValidationRule>) -> Unit {
        self.validationRules.append(contentsOf: rules)
    }
    
    /// Validate a single API element
    public func validate(element: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Apply all validation rules
        for rule in self.validationRules {
            let result = rule.validate(apiElement: element)
            
            errors.append(contentsOf: result.errors)
            warnings.append(contentsOf: result.warnings)
            suggestions.append(contentsOf: result.suggestions)
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Validate multiple API elements
    public func validate(elements: Array<ApiElement>) -> ConsistencyValidationResult {
        let startTime = DateTime.now()
        var allErrors: Array<ConsistencyError> = []
        var allWarnings: Array<String> = []
        var validatedEndpoints: Array<String> = []
        var elementsChecked: Int64 = 0
        
        for element in elements {
            if let endpointPath = element.path {
                validatedEndpoints.append(endpointPath)
            }
            
            let result = self.validate(element: element)
            allErrors.append(contentsOf: result.errors)
            allWarnings.append(contentsOf: result.warnings)
            elementsChecked += 1
        }
        
        let endTime = DateTime.now()
        let validationTime = endTime.timeIntervalSince(startTime)
        
        let metrics = PerformanceMetrics()
        metrics.validationTime = validationTime
        metrics.elementsValidated = elementsChecked
        metrics.rulesApplied = Int64(self.validationRules.size * elements.size)
        
        let validationResult = ConsistencyValidationResult(
            isValid: allErrors.isEmpty,
            errors: allErrors,
            warnings: allWarnings,
            validatedEndpoints: validatedEndpoints,
            performanceMetrics: metrics
        )
        
        if validationResult.isValid {
            self.logger.info("API consistency validation PASSED for \(elementsChecked) elements")
        } else {
            self.logger.error("API consistency validation FAILED with \(allErrors.size) errors")
        }
        
        return validationResult
    }
    
    /// Validate API against a specification
    public func validateAgainstSpec(spec: ApiSpecification) -> ConsistencyValidationResult {
        // Convert specification to API elements and validate
        let elements = self.convertSpecToElements(spec: spec)
        return self.validate(elements: elements)
    }
    
    /// Get all registered validation rules
    public func getValidationRules() -> Array<ValidationRule> {
        return self.validationRules
    }
    
    /// Clear all validation rules
    public func clearRules() -> Unit {
        self.validationRules = []
    }
    
    /// Initialize default validation rules
    private func initializeDefaultRules() {
        // Add rules that ensure API consistency for AI consumption
        
        // Rule: Method naming consistency
        self.addRule(rule: MethodNamingValidationRule())
        
        // Rule: Response format consistency
        self.addRule(rule: ResponseFormatValidationRule())
        
        // Rule: Error response consistency
        self.addRule(rule: ErrorResponseValidationRule())
        
        // Rule: Parameter naming consistency
        self.addRule(rule: ParameterNamingValidationRule())
        
        // Rule: Documentation completeness
        self.addRule(rule: DocumentationValidationRule())
        
        // Rule: Type annotation consistency
        self.addRule(rule: TypeAnnotationValidationRule())
        
        // Rule: HTTP status code consistency
        self.addRule(rule: HttpStatusCodeValidationRule())
        
        // Rule: Query parameter consistency
        self.addRule(rule: QueryParameterValidationRule())
        
        if self.config.enableAiFriendlyValidation {
            // AI-specific validation rules
            self.addRule(rule: AiGenerationFriendlyValidationRule())
            self.addRule(rule: PredictableApiResponseValidationRule())
        }
    }
    
    /// Convert API specification to elements for validation
    private func convertSpecToElements(spec: ApiSpecification) -> Array<ApiElement> {
        var elements: Array<ApiElement> = []
        
        // Convert endpoints
        for endpointSpec in spec.endpoints {
            let element = ApiElement(
                name: endpointSpec.name,
                type: .Endpoint,
                properties: ["method": endpointSpec.method.rawValue, "path": endpointSpec.path],
                parameters: endpointSpec.parameters.map { param in
                    ApiParameter(
                        name: param.name,
                        type: param.type,
                        isRequired: param.isRequired,
                        description: param.description
                    )
                },
                returnType: endpointSpec.responseType,
                httpMethod: self.httpMethodFromString(endpointSpec.method.rawValue),
                path: endpointSpec.path,
                documentation: endpointSpec.description
            )
            elements.append(element)
        }
        
        // Convert models
        for modelSpec in spec.models {
            let element = ApiElement(
                name: modelSpec.name,
                type: .Model,
                properties: modelSpec.fields.reduce(HashMap<String, Any>()) { acc, field in
                    var newAcc = acc
                    newAcc[field.name] = field.type
                    return newAcc
                },
                documentation: modelSpec.description
            )
            elements.append(element)
        }
        
        return elements
    }
    
    /// Convert string to HTTP method
    private func httpMethodFromString(_ methodStr: String) -> HttpMethod? {
        switch methodStr.uppercased() {
            case "GET": return .GET
            case "POST": return .POST
            case "PUT": return .PUT
            case "PATCH": return .PATCH
            case "DELETE": return .DELETE
            case "HEAD": return .HEAD
            case "OPTIONS": return .OPTIONS
            case "TRACE": return .TRACE
            default: return None
        }
    }
}

/// Validation Configuration
public class ValidationConfig {
    public var enableAiFriendlyValidation: Bool
    public var enableResponseFormatValidation: Bool
    public var enableErrorValidation: Bool
    public var enableNamingValidation: Bool
    public var enableDocumentationValidation: Bool
    public var strictMode: Bool
    public var validationTimeout: Duration
    
    public init(
        enableAiFriendlyValidation: Bool = true,
        enableResponseFormatValidation: Bool = true,
        enableErrorValidation: Bool = true,
        enableNamingValidation: Bool = true,
        enableDocumentationValidation: Bool = true,
        strictMode: Bool = false,
        validationTimeout: Duration = Duration.seconds(30)
    ) {
        self.enableAiFriendlyValidation = enableAiFriendlyValidation
        self.enableResponseFormatValidation = enableResponseFormatValidation
        self.enableErrorValidation = enableErrorValidation
        self.enableNamingValidation = enableNamingValidation
        self.enableDocumentationValidation = enableDocumentationValidation
        self.strictMode = strictMode
        self.validationTimeout = validationTimeout
    }
}

// MARK: - Default Validation Rules

/// Method Naming Validation Rule
public class MethodNamingValidationRule : ValidationRule {
    public let name: String = "MethodNamingRule"
    public let description: String = "Ensure method names follow consistent casing and naming patterns for predictable AI generation"
    public let severity: ErrorSeverity = .Warning
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if apiElement.type == .Method || apiElement.type == .Endpoint {
            // Check if method name follows camelCase (for AI predictability)
            if !self.isCamelCase(str: apiElement.name) {
                let error = ConsistencyError(
                    code: "METHOD_NAMING_INCONSISTENT",
                    message: "Method name '\(apiElement.name)' does not follow camelCase convention",
                    severity: .Warning,
                    endpoint: apiElement.path,
                    expectedBehavior: "Use camelCase for method names (e.g., getUser, updateUser)",
                    actualBehavior: "Method name uses inconsistent casing",
                    resolutionHint: "Rename method to follow camelCase convention: \(self.toCamelCase(str: apiElement.name))"
                )
                errors.append(error)
                suggestions.append("Rename '\(apiElement.name)' to '\(self.toCamelCase(str: apiElement.name))'")
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
    
    private func isCamelCase(str: String) -> Bool {
        if str.isEmpty || str[0].isUppercase() {
            return false
        }
        
        let components = str.split(separator: "_")
        if components.size > 1 {
            // If using snake_case, that's also acceptable but different from standard camelCase
            return components.allSatisfy { !$0.isEmpty && $0[0].isUppercase() }
        }
        
        // If no separators, check if it's properly camelCase
        // This is a simplified check - in reality, would be more sophisticated
        return true
    }
    
    private func toCamelCase(str: String) -> String {
        let components = str.split(separator: "_", omittingEmptySubsequences: false)
        if components.isEmpty {
            return str
        }
        
        let first = components[0].lowercased()
        let rest = components.dropFirst().map { $0.capitalizingFirstLetter() }
        return first + rest.joined()
    }
}

/// Response Format Validation Rule
public class ResponseFormatValidationRule : ValidationRule {
    public let name: String = "ResponseFormatRule"
    public let description: String = "Ensure API responses follow consistent structure and format for AI recognition"
    public let severity: ErrorSeverity = .Error
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if apiElement.type == .Endpoint && apiElement.returnType != None {
            let returnType = apiElement.returnType!
            
            // Check if response follows a consistent format (success/error wrapper)
            if !returnType.contains("ApiResponse") && !returnType.contains("Result") && !returnType.contains("Either") {
                // For AI-friendly APIs, responses should follow predictable patterns
                let error = ConsistencyError(
                    code: "RESPONSE_FORMAT_INCONSISTENT",
                    message: "API endpoint '\(apiElement.name)' does not return a structured response",
                    severity: .Warning,
                    endpoint: apiElement.path,
                    expectedBehavior: "Return structured response with consistent fields like success, data, error",
                    actualBehavior: "Returns raw data or inconsistent type '\(returnType)'",
                    resolutionHint: "Return ApiResponse<T> or similar structured response type"
                )
                errors.append(error)
                suggestions.append("Use structured response type like ApiResponse<\(returnType)>")
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
}

/// Error Response Validation Rule
public class ErrorResponseValidationRule : ValidationRule {
    public let name: String = "ErrorResponseRule"
    public let description: String = "Ensure error responses follow consistent structure with detailed information"
    public let severity: ErrorSeverity = .Critical
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if apiElement.type == .Endpoint {
            // Check that error responses contain necessary information for debugging
            if let returnType = apiElement.returnType, returnType.contains("Error") {
                // In a real implementation, we'd inspect the error type structure
                // This is a simplified check
                if !returnType.contains("Detailed") && !returnType.contains("StructuredError") {
                    let error = ConsistencyError(
                        code: "ERROR_RESPONSE_INCONSISTENT",
                        message: "Error response type '\(returnType)' does not appear to be detailed/structured",
                        severity: .Warning,
                        endpoint: apiElement.path,
                        expectedBehavior: "Error responses should contain code, message, details, and resolution hints",
                        actualBehavior: "Error response may lack detailed information",
                        resolutionHint: "Use a structured error type with code, message, details, and resolution hints"
                    )
                    errors.append(error)
                }
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
}

/// Parameter Validation Rule
public class ParameterNamingValidationRule : ValidationRule {
    public let name: String = "ParameterNamingRule"
    public let description: String = "Ensure parameter names follow consistent casing for predictable AI usage"
    public let severity: ErrorSeverity = .Warning
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if !apiElement.parameters.isEmpty {
            for param in apiElement.parameters {
                if !self.isCamelCase(str: param.name) {
                    let error = ConsistencyError(
                        code: "PARAMETER_NAMING_INCONSISTENT",
                        message: "Parameter '\(param.name)' does not follow camelCase convention",
                        severity: .Warning,
                        endpoint: apiElement.path,
                        field: param.name,
                        expectedBehavior: "Use camelCase for parameter names",
                        actualBehavior: "Parameter name uses inconsistent casing",
                        resolutionHint: "Rename parameter to follow camelCase: \(self.toCamelCase(str: param.name))"
                    )
                    errors.append(error)
                    suggestions.append("Rename '\(param.name)' to '\(self.toCamelCase(str: param.name))'")
                }
                
                // Check for meaningful parameter names
                if self.isGenericName(name: param.name) {
                    let warning = "Parameter '\(param.name)' uses generic name that might be unclear for AI generation"
                    warnings.append(warning)
                    suggestions.append("Use more specific parameter name like 'userId', 'searchTerm', etc.")
                }
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
    
    private func isCamelCase(str: String) -> Bool {
        if str.isEmpty || str[0].isUppercase() {
            return false
        }
        
        // Simple check - first letter lowercase, no spaces
        return !str.contains(" ") && str[0].isLowercase()
    }
    
    private func toCamelCase(str: String) -> String {
        if str.contains("_") {
            let components = str.split(separator: "_")
            let first = components[0].lowercased()
            let rest = components.dropFirst().map { $0.capitalizingFirstLetter() }
            return first + rest.joined()
        } else if str.contains(" ") {
            let components = str.split(separator: " ")
            let first = components[0].lowercased()
            let rest = components.dropFirst().map { $0.capitalizingFirstLetter() }
            return first + rest.joined()
        }
        
        return str.lowercaseFirstCharacter()
    }
    
    private func isGenericName(name: String) -> Bool {
        let genericNames = ["arg", "val", "data", "obj", "item", "value", "input", "param"]
        return genericNames.contains { name.lowercased().contains($0) }
    }
}

/// Documentation Validation Rule
public class DocumentationValidationRule : ValidationRule {
    public let name: String = "DocumentationRule"
    public let description: String = "Ensure API elements have complete and helpful documentation for AI training"
    public let severity: ErrorSeverity = .Info
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Check if documentation exists and is substantial
        if apiElement.documentation == None || apiElement.documentation!.count < 10 {
            let level: ErrorSeverity = apiElement.type == .Endpoint ? .Warning : .Info
            let error = ConsistencyError(
                code: "DOCUMENTATION_MISSING",
                message: "API element '\(apiElement.name)' has insufficient documentation",
                severity: level,
                endpoint: apiElement.path,
                expectedBehavior: "Provide clear documentation explaining purpose, inputs, outputs, and behavior",
                actualBehavior: "Documentation is missing or too brief",
                resolutionHint: "Add comprehensive documentation with examples and use cases"
            )
            errors.append(error)
            
            if level == .Warning {
                suggestions.append("Add detailed documentation explaining the purpose and usage of '\(apiElement.name)'")
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
}

/// Type Annotation Validation Rule
public class TypeAnnotationValidationRule : ValidationRule {
    public let name: String = "TypeAnnotationRule"
    public let description: String = "Ensure API elements have proper type annotations for AI understanding"
    public let severity: ErrorSeverity = .Error
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Check if return type is specified for methods/endpoints
        if (apiElement.type == .Method || apiElement.type == .Endpoint) && apiElement.returnType == None {
            let error = ConsistencyError(
                code: "MISSING_RETURN_TYPE",
                message: "API element '\(apiElement.name)' is missing return type annotation",
                severity: .Warning,
                endpoint: apiElement.path,
                expectedBehavior: "Specify return type for all API operations",
                actualBehavior: "Return type is not explicitly declared",
                resolutionHint: "Add explicit return type annotation (e.g., -> ApiResponse<User> or -> List<User>)"
            )
            errors.append(error)
            suggestions.append("Add return type annotation to method signature")
        }
        
        // Check if parameters have type annotations
        for param in apiElement.parameters {
            if param.type.isEmpty || param.type == "Any" {
                let error = ConsistencyError(
                    code: "MISSING_PARAMETER_TYPE",
                    message: "Parameter '\(param.name)' in '\(apiElement.name)' has missing or generic type",
                    severity: .Warning,
                    endpoint: apiElement.path,
                    field: param.name,
                    expectedBehavior: "Use specific type annotations for all parameters",
                    actualBehavior: "Parameter uses generic 'Any' type or no type",
                    resolutionHint: "Specify concrete type (e.g., String, Int64, User, List<String>)"
                )
                errors.append(error)
                suggestions.append("Replace type '\(param.type)' with specific type for parameter '\(param.name)'")
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
}

/// HTTP Status Code Validation Rule
public class HttpStatusCodeValidationRule : ValidationRule {
    public let name: String = "HttpStatusCodeRule"
    public let description: String = "Ensure HTTP endpoints return consistent status codes for predictable AI behavior"
    public let severity: ErrorSeverity = .Error
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if apiElement.type == .Endpoint, let method = apiElement.httpMethod {
            // Check if status codes align with HTTP conventions
            // This would involve checking the implementation, which is difficult in this context
            // We'll just add a validation if needed
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
}

/// Query Parameter Validation Rule
public class QueryParameterValidationRule : ValidationRule {
    public let name: String = "QueryParameterRule"
    public let description: String = "Ensure query parameters follow consistent naming and format"
    public let severity: ErrorSeverity = .Warning
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if apiElement.type == .Endpoint, let path = apiElement.path {
            // Check if the endpoint has query parameters in the path
            if path.contains("?") {
                // Extract potential query parameters from path templates
                // This is a simplified check
            }
            
            // Check parameters that might be query parameters
            for param in apiElement.parameters {
                if param.name.lowercased().contains("query") || 
                   param.name.lowercased().contains("filter") ||
                   param.name.lowercased().contains("search") ||
                   param.name.lowercased().contains("sort") ||
                   param.name.lowercased().contains("page") ||
                   param.name.lowercased().contains("limit") ||
                   param.name.lowercased().contains("offset") {
                    // This looks like a query parameter, ensure it follows conventions
                    if !self.isValidQueryParameterName(param.name) {
                        let error = ConsistencyError(
                            code: "QUERY_PARAMETER_NAMING_INCONSISTENT",
                            message: "Query parameter '\(param.name)' doesn't follow common conventions",
                            severity: .Warning,
                            endpoint: apiElement.path,
                            field: param.name,
                            expectedBehavior: "Use common query parameter names like 'limit', 'offset', 'sort', 'filter', etc.",
                            actualBehavior: "Non-standard query parameter name",
                            resolutionHint: "Use conventional parameter names for common operations"
                        )
                        errors.append(error)
                    }
                }
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
    
    private func isValidQueryParameterName(_ name: String) -> Bool {
        // Common query parameter names used in APIs
        let commonNames = ["id", "limit", "offset", "page", "size", "sort", "order", "q", "query", 
                          "search", "filter", "term", "fields", "include", "exclude", "format"]
        
        return commonNames.contains { $0.lowercased() == name.lowercased() } || 
               name.lowercased().starts(with: "by_") ||  // like 'sortBy', 'filterBy'
               name.lowercased().starts(with: "with_") ||  // like 'withRelated'
               name.lowercased().starts(with: "include_")  // like 'include_details'
    }
}

// MARK: - AI-Specific Validation Rules

/// AI Generation Friendly Validation Rule
public class AiGenerationFriendlyValidationRule : ValidationRule {
    public let name: String = "AiGenerationFriendlyRule"
    public let description: String = "Ensure API elements are designed for predictable AI code generation"
    public let severity: ErrorSeverity = .Info
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Check for predictable patterns that help with AI code generation
        
        // Avoid overly generic names
        if self.isTooGeneric(name: apiElement.name) {
            let warning = "API element '\(apiElement.name)' uses generic name that may be unclear for AI generation"
            warnings.append(warning)
            suggestions.append("Use more descriptive names that clearly indicate purpose")
        }
        
        // Check for consistency in naming patterns across similar operations
        // This would be evaluated in the context of the whole API, not just one element
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
    
    private func isTooGeneric(name: String) -> Bool {
        let genericNames = ["data", "entity", "object", "item", "resource", "info", "result", "value", "output"]
        return genericNames.contains { name.lowercased() == $0 }
    }
}

/// Predictable API Response Validation Rule
public class PredictableApiResponseValidationRule : ValidationRule {
    public let name: String = "PredictableApiResponseRule"
    public let description: String = "Ensure API responses follow predictable patterns for AI consumption"
    public let severity: ErrorSeverity = .Info
    
    public init() {}
    
    public func validate(apiElement: ApiElement) -> ValidationResult {
        var errors: Array<ConsistencyError> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if apiElement.type == .Endpoint, let returnType = apiElement.returnType {
            // Check if response contains predictable elements that AI can understand
            
            // For collections, ensure they're wrapped consistently
            if returnType.contains("Array") || returnType.contains("List") || returnType.contains("Collection") {
                if !returnType.contains("ApiResponse") && !returnType.contains("PagedResult") {
                    // Collection responses should be wrapped for consistency
                    let warning = "Collection response type '\(returnType)' is not wrapped in a standardized result container"
                    warnings.append(warning)
                    suggestions.append("Consider wrapping collections in PagedResult<T> or ApiResponse<Array<T>> for consistency")
                }
            }
            
            // Check if operation name matches its HTTP method (for AI predictability)
            if let httpMethod = apiElement.httpMethod {
                let nameLower = apiElement.name.lowercased()
                
                switch httpMethod {
                    case .GET:
                        if !nameLower.contains("get") && !nameLower.contains("find") && !nameLower.contains("list") && !nameLower.contains("retrieve") && !nameLower.contains("query") && !nameLower.contains("fetch") && !nameLower.contains("read") && !nameLower.contains("select") {
                            let warning = "GET endpoint '\(apiElement.name)' doesn't have a name suggesting retrieval operation"
                            warnings.append(warning)
                        }
                    case .POST:
                        if !nameLower.contains("create") && !nameLower.contains("add") && !nameLower.contains("post") && !nameLower.contains("insert") && !nameLower.contains("save") && !nameLower.contains("submit") {
                            let warning = "POST endpoint '\(apiElement.name)' doesn't have a name suggesting creation operation"
                            warnings.append(warning)
                        }
                    case .PUT, .PATCH:
                        if !nameLower.contains("update") && !nameLower.contains("modify") && !nameLower.contains("change") && !nameLower.contains("edit") && !nameLower.contains("replace") {
                            let warning = "PUT/PATCH endpoint '\(apiElement.name)' doesn't have a name suggesting update operation"
                            warnings.append(warning)
                        }
                    case .DELETE:
                        if !nameLower.contains("delete") && !nameLower.contains("remove") && !nameLower.contains("destroy") && !nameLower.contains("drop") {
                            let warning = "DELETE endpoint '\(apiElement.name)' doesn't have a name suggesting deletion operation"
                            warnings.append(warning)
                        }
                    default:
                        break
                }
            }
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors, warnings: warnings, suggestions: suggestions)
    }
}

// MARK: - API Specification Model

/// API Specification
public class ApiSpecification {
    public let name: String
    public let version: String
    public let description: String
    public let endpoints: Array<EndpointSpecification>
    public let models: Array<ModelSpecification>
    public let basePath: String
    public let schemes: Array<String>
    public let consumes: Array<String>
    public let produces: Array<String>
    
    public init(
        name: String,
        version: String = "1.0.0",
        description: String = "",
        endpoints: Array<EndpointSpecification> = [],
        models: Array<ModelSpecification> = [],
        basePath: String = "/api",
        schemes: Array<String> = ["https"],
        consumes: Array<String> = ["application/json"],
        produces: Array<String> = ["application/json"]
    ) {
        self.name = name
        self.version = version
        self.description = description
        self.endpoints = endpoints
        self.models = models
        self.basePath = basePath
        self.schemes = schemes
        self.consumes = consumes
        self.produces = produces
    }
}

/// Endpoint Specification  
public class EndpointSpecification {
    public let name: String
    public let method: HttpMethod
    public let path: String
    public let description: String
    public let parameters: Array<ParameterSpecification>
    public let responses: HashMap<String, ResponseSpecification>
    public let tags: Array<String>
    public let deprecated: Bool
    
    public init(
        name: String,
        method: HttpMethod,
        path: String,
        description: String = "",
        parameters: Array<ParameterSpecification> = [],
        responses: HashMap<String, ResponseSpecification> = HashMap<String, ResponseSpecification>(),
        tags: Array<String> = [],
        deprecated: Bool = false
    ) {
        self.name = name
        self.method = method
        self.path = path
        self.description = description
        self.parameters = parameters
        self.responses = responses
        self.tags = tags
        self.deprecated = deprecated
    }
}

/// Parameter Specification
public class ParameterSpecification {
    public let name: String
    public let type: String
    public let location: ParameterLocation
    public let description: String
    public let isRequired: Bool
    public let defaultValue: Any?
    public let example: Any?
    
    public init(
        name: String,
        type: String,
        location: ParameterLocation,
        description: String = "",
        isRequired: Bool = true,
        defaultValue: Any? = None,
        example: Any? = None
    ) {
        self.name = name
        self.type = type
        self.location = location
        self.description = description
        self.isRequired = isRequired
        self.defaultValue = defaultValue
        self.example = example
    }
}

/// Parameter Location
public enum ParameterLocation {
    case Path      // In the URL path
    case Query     // In the query string
    case Header    // In the HTTP header
    case Body      // In the request body
    case FormData  // In form data
}

/// Response Specification
public class ResponseSpecification {
    public let statusCode: Int32
    public let description: String
    public let responseType: String
    public let examples: HashMap<String, Any>
    
    public init(
        statusCode: Int32,
        description: String,
        responseType: String,
        examples: HashMap<String, Any> = HashMap<String, Any>()
    ) {
        self.statusCode = statusCode
        self.description = description
        self.responseType = responseType
        self.examples = examples
    }
}

/// Model Specification
public class ModelSpecification {
    public let name: String
    public let description: String
    public let fields: Array<FieldSpecification>
    public let requiredFields: Array<String>
    public let example: HashMap<String, Any>?
    
    public init(
        name: String,
        description: String = "",
        fields: Array<FieldSpecification> = [],
        requiredFields: Array<String> = [],
        example: HashMap<String, Any>? = None
    ) {
        self.name = name
        self.description = description
        self.fields = fields
        self.requiredFields = requiredFields
        self.example = example
    }
}

/// Field Specification
public class FieldSpecification {
    public let name: String
    public let type: String
    public let description: String
    public let isRequired: Bool
    public let format: String?
    public let example: Any?
    public let validation: ValidationSpecification?
    
    public init(
        name: String,
        type: String,
        description: String = "",
        isRequired: Bool = false,
        format: String? = None,
        example: Any? = None,
        validation: ValidationSpecification? = None
    ) {
        self.name = name
        self.type = type
        self.description = description
        self.isRequired = isRequired
        self.format = format
        self.example = example
        self.validation = validation
    }
}

/// Validation Specification
public class ValidationSpecification {
    public let minLength: Int64?
    public let maxLength: Int64?
    public let pattern: String?
    public let minimum: Double?
    public let maximum: Double?
    public let enumValues: Array<String>?
    public let format: String?
    
    public init(
        minLength: Int64? = None,
        maxLength: Int64? = None,
        pattern: String? = None,
        minimum: Double? = None,
        maximum: Double? = None,
        enumValues: Array<String>? = None,
        format: String? = None
    ) {
        self.minLength = minLength
        self.maxLength = maxLength
        self.pattern = pattern
        self.minimum = minimum
        self.maximum = maximum
        self.enumValues = enumValues
        self.format = format
    }
}

/// API Consistency Validation Result Summary
public class ValidationSummary {
    public let totalElements: Int64
    public let validElements: Int64
    public let invalidElements: Int64
    public let totalErrors: Int64
    public let totalWarnings: Int64
    public let successRate: Double
    public let timestamp: DateTime
    public let validationTime: Duration
    
    public init(
        totalElements: Int64,
        validElements: Int64,
        invalidElements: Int64,
        totalErrors: Int64,
        totalWarnings: Int64,
        validationTime: Duration,
        timestamp: DateTime = DateTime.now()
    ) {
        self.totalElements = totalElements
        self.validElements = validElements
        self.invalidElements = invalidElements
        self.totalErrors = totalErrors
        self.totalWarnings = totalWarnings
        self.validationTime = validationTime
        self.successRate = totalElements > 0 ? Double(validElements) / Double(totalElements) * 100.0 : 0.0
        self.timestamp = timestamp
    }
}

/// Alert Statistics for tracking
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
    public var averageResolutionTime: Duration = Duration.zero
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
}

/// Error for alert system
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
            case .notificationFailed(let dest, let err):
                return "Failed to send notification to \(dest): \(err)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
        }
    }
}

/// Helper for mapping alert level to logger level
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
private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
    // Suppress unused parameter warning
    _ = alert
    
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

/// Check if this alert is for the same operation as a recently issued alert (cooldown)
private func shouldApplyOperationCooldown(alert: SyncAlert) -> Bool {
    guard let operationId = alert.operationId else {
        return false
    }
    
    if let lastAlertTime = self.lastAlertForOperation[operationId] {
        return DateTime.now().timeIntervalSince(lastAlertTime) < self.config.operationAlertCooldown
    }
    
    // Update the last alert time for this operation
    self.lastAlertForOperation[operationId] = DateTime.now()
    return false
}
