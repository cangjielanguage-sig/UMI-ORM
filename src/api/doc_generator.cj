/*
 * UMI-ORM - API Documentation Generator for AI Training
 *
 * This file implements an API documentation generator that creates
 * machine-readable documentation specifically designed for AI training
 * and understanding of the API structure.
 */

package umi.orm.api.doc_generator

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
import std.json.JsonValue
import umi.orm.core.HttpMethod
import umi.orm.core.Logger
import umi.orm.core.Future
import umi.orm.core.database.DatabaseAdapter
import umi.orm.core.schema.Schema
import umi.orm.core.query.QueryResult
import umi.orm.core.query.QueryError
import umi.orm.utils.ConfigManager

/// Documentation Format for AI Consumption
public enum DocumentationFormat {
    case OpenApi3          // OpenAPI 3.0 specification
    case AsyncApi2         // AsyncAPI 2.0 specification  
    case GraphQLSchema     // GraphQL schema format
    case JsonSchema        // JSON schema format
    case RAML              // RAML specification
    case Protobuf          // Protocol Buffers
    case Custom(formatName: String) // Custom format
    
    public func getFileExtension() -> String {
        switch self {
            case .OpenApi3: return "yaml"
            case .AsyncApi2: return "yaml"
            case .GraphQLSchema: return "graphql"
            case .JsonSchema: return "json"
            case .RAML: return "raml"
            case .Protobuf: return "proto"
            case .Custom(_): return "txt"
        }
    }
}

/// Component Type for documentation
public enum ComponentType {
    case Endpoint
    case Model
    case Enum
    case Interface
    case Function
    case Class
    case Module
    case Package
}

/// Documentation Component
public class DocumentationComponent {
    public let type: ComponentType
    public let name: String
    public let description: String
    public let properties: Array<DocumentationProperty>?
    public let methods: Array<DocumentationMethod>?
    public let parameters: Array<DocumentationParameter>?
    public let returnType: String?
    public let path: String?
    public let httpMethod: HttpMethod?
    public let tags: Array<String>
    public let examples: Array<DocumentationExample>
    public let relatedComponents: Array<String>
    public let version: String
    public let deprecated: Bool
    public let deprecationReason: String?
    
    public init(
        type: ComponentType,
        name: String,
        description: String = "",
        properties: Array<DocumentationProperty>? = None,
        methods: Array<DocumentationMethod>? = None,
        parameters: Array<DocumentationParameter>? = None,
        returnType: String? = None,
        path: String? = None,
        httpMethod: HttpMethod? = None,
        tags: Array<String> = [],
        examples: Array<DocumentationExample> = [],
        relatedComponents: Array<String> = [],
        version: String = "1.0.0",
        deprecated: Bool = false,
        deprecationReason: String? = None
    ) {
        self.type = type
        self.name = name
        self.description = description
        self.properties = properties
        self.methods = methods
        self.parameters = parameters
        self.returnType = returnType
        self.path = path
        self.httpMethod = httpMethod
        self.tags = tags
        self.examples = examples
        self.relatedComponents = relatedComponents
        self.version = version
        self.deprecated = deprecated
        self.deprecationReason = deprecationReason
    }
    
    /// Convert to JSON representation
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "type", value: JsonValue(self.type.toString()))
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "description", value: JsonValue(self.description))
        json.set(key: "version", value: JsonValue(self.version))
        json.set(key: "deprecated", value: JsonValue(self.deprecated))
        
        if let reason = self.deprecationReason {
            json.set(key: "deprecationReason", value: JsonValue(reason))
        }
        
        if let properties = self.properties, !properties.isEmpty {
            let propArray = JsonArray()
            for prop in properties {
                propArray.add(value: prop.toJson())
            }
            json.set(key: "properties", value: JsonValue(propArray))
        }
        
        if let methods = self.methods, !methods.isEmpty {
            let methodArray = JsonArray()
            for method in methods {
                methodArray.add(value: method.toJson())
            }
            json.set(key: "methods", value: JsonValue(methodArray))
        }
        
        if let parameters = self.parameters, !parameters.isEmpty {
            let paramArray = JsonArray()
            for param in parameters {
                paramArray.add(value: param.toJson())
            }
            json.set(key: "parameters", value: JsonValue(paramArray))
        }
        
        if let returnType = self.returnType {
            json.set(key: "returnType", value: JsonValue(returnType))
        }
        
        if let path = self.path {
            json.set(key: "path", value: JsonValue(path))
        }
        
        if let httpMethod = self.httpMethod {
            json.set(key: "httpMethod", value: JsonValue(httpMethod.toString()))
        }
        
        if !self.tags.isEmpty {
            let tagArray = JsonArray()
            for tag in self.tags {
                tagArray.add(value: JsonValue(tag))
            }
            json.set(key: "tags", value: JsonValue(tagArray))
        }
        
        if !self.examples.isEmpty {
            let exampleArray = JsonArray()
            for example in self.examples {
                exampleArray.add(value: example.toJson())
            }
            json.set(key: "examples", value: JsonValue(exampleArray))
        }
        
        if !self.relatedComponents.isEmpty {
            let relArray = JsonArray()
            for rel in self.relatedComponents {
                relArray.add(value: JsonValue(rel))
            }
            json.set(key: "relatedComponents", value: JsonValue(relArray))
        }
        
        return json
    }
}

/// Documentation Property
public class DocumentationProperty {
    public let name: String
    public let type: String
    public let description: String
    public let isRequired: Bool
    public let isNullable: Bool
    public let isUnique: Bool
    public let isIndexed: Bool
    public let defaultValue: Any?
    public let exampleValue: Any?
    public let pattern: String?
    public let minimum: Double?
    public let maximum: Double?
    public let maxLength: Int64?
    public let minLength: Int64?
    public let format: String?
    public let deprecated: Bool
    public let deprecationReason: String?
    
    public init(
        name: String,
        type: String,
        description: String = "",
        isRequired: Bool = true,
        isNullable: Bool = false,
        isUnique: Bool = false,
        isIndexed: Bool = false,
        defaultValue: Any? = None,
        exampleValue: Any? = None,
        pattern: String? = None,
        minimum: Double? = None,
        maximum: Double? = None,
        maxLength: Int64? = None,
        minLength: Int64? = None,
        format: String? = None,
        deprecated: Bool = false,
        deprecationReason: String? = None
    ) {
        self.name = name
        self.type = type
        self.description = description
        self.isRequired = isRequired
        self.isNullable = isNullable
        self.isUnique = isUnique
        self.isIndexed = isIndexed
        self.defaultValue = defaultValue
        self.exampleValue = exampleValue
        self.pattern = pattern
        self.minimum = minimum
        self.maximum = maximum
        self.maxLength = maxLength
        self.minLength = minLength
        self.format = format
        self.deprecated = deprecated
        self.deprecationReason = deprecationReason
    }
    
    /// Convert to JSON representation
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "type", value: JsonValue(self.type))
        json.set(key: "description", value: JsonValue(self.description))
        json.set(key: "isRequired", value: JsonValue(self.isRequired))
        json.set(key: "isNullable", value: JsonValue(self.isNullable))
        json.set(key: "isUnique", value: JsonValue(self.isUnique))
        json.set(key: "isIndexed", value: JsonValue(self.isIndexed))
        json.set(key: "deprecated", value: JsonValue(self.deprecated))
        
        if let defaultValue = self.defaultValue {
            json.set(key: "defaultValue", value: self.anyToJson(value: defaultValue))
        }
        
        if let exampleValue = self.exampleValue {
            json.set(key: "exampleValue", value: self.anyToJson(value: exampleValue))
        }
        
        if let pattern = self.pattern {
            json.set(key: "pattern", value: JsonValue(pattern))
        }
        
        if let minimum = self.minimum {
            json.set(key: "minimum", value: JsonValue(minimum))
        }
        
        if let maximum = self.maximum {
            json.set(key: "maximum", value: JsonValue(maximum))
        }
        
        if let maxLength = self.maxLength {
            json.set(key: "maxLength", value: JsonValue(Double(maxLength)))
        }
        
        if let minLength = self.minLength {
            json.set(key: "minLength", value: JsonValue(Double(minLength)))
        }
        
        if let format = self.format {
            json.set(key: "format", value: JsonValue(format))
        }
        
        if let reason = self.deprecationReason {
            json.set(key: "deprecationReason", value: JsonValue(reason))
        }
        
        return json
    }
    
    /// Convert Any value to JSON value
    private func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(str)
            case let int as Int64:
                return JsonValue(Double(int))
            case let int32 as Int32:
                return JsonValue(Double(int32))
            case let double as Double:
                return JsonValue(double)
            case let float as Float:
                return JsonValue(Double(float))
            case let bool as Bool:
                return JsonValue(bool)
            case let date as DateTime:
                return JsonValue(date.toString())
            default:
                return JsonValue(String(describing: value))
        }
    }
}

/// Documentation Method
public class DocumentationMethod {
    public let name: String
    public let description: String
    public let parameters: Array<DocumentationParameter>
    public let returnType: String
    public let examples: Array<DocumentationExample>
    public let complexity: MethodComplexity
    public let performanceCharacteristics: PerformanceCharacteristics?
    public let tags: Array<String>
    public let deprecated: Bool
    public let deprecationReason: String?
    
    public init(
        name: String,
        description: String = "",
        parameters: Array<DocumentationParameter> = [],
        returnType: String,
        examples: Array<DocumentationExample> = [],
        complexity: MethodComplexity = .Medium,
        performanceCharacteristics: PerformanceCharacteristics? = None,
        tags: Array<String> = [],
        deprecated: Bool = false,
        deprecationReason: String? = None
    ) {
        self.name = name
        self.description = description
        self.parameters = parameters
        self.returnType = returnType
        self.examples = examples
        self.complexity = complexity
        self.performanceCharacteristics = performanceCharacteristics
        self.tags = tags
        self.deprecated = deprecated
        self.deprecationReason = deprecationReason
    }
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "description", value: JsonValue(self.description))
        json.set(key: "returnType", value: JsonValue(self.returnType))
        json.set(key: "complexity", value: JsonValue(self.complexity.toString()))
        json.set(key: "deprecated", value: JsonValue(self.deprecated))
        
        if let perfChars = self.performanceCharacteristics {
            let perfObj = JsonObject()
            perfObj.set(key: "timeComplexity", value: JsonValue(perfChars.timeComplexity))
            perfObj.set(key: "spaceComplexity", value: JsonValue(perfChars.spaceComplexity))
            perfObj.set(key: "averageLatencyMs", value: JsonValue(perfChars.averageLatency.milliseconds))
            perfObj.set(key: "maxLatencyMs", value: JsonValue(perfChars.maxLatency.milliseconds))
            perfObj.set(key: "throughputOpsPerSec", value: JsonValue(perfChars.throughput))
            json.set(key: "performanceCharacteristics", value: JsonValue(perfObj))
        }
        
        if let reason = self.deprecationReason {
            json.set(key: "deprecationReason", value: JsonValue(reason))
        }
        
        if !self.tags.isEmpty {
            let tagArray = JsonArray()
            for tag in self.tags {
                tagArray.add(value: JsonValue(tag))
            }
            json.set(key: "tags", value: JsonValue(tagArray))
        }
        
        if !self.parameters.isEmpty {
            let paramArray = JsonArray()
            for param in self.parameters {
                paramArray.add(value: param.toJson())
            }
            json.set(key: "parameters", value: JsonValue(paramArray))
        }
        
        if !self.examples.isEmpty {
            let exampleArray = JsonArray()
            for example in self.examples {
                exampleArray.add(value: example.toJson())
            }
            json.set(key: "examples", value: JsonValue(exampleArray))
        }
        
        return json
    }
}

/// Documentation Parameter
public class DocumentationParameter {
    public let name: String
    public let type: String
    public let location: ParameterLocation
    public let description: String
    public let isRequired: Bool
    public let defaultValue: Any?
    public let example: Any?
    public let deprecated: Bool
    public let deprecationReason: String?
    
    public init(
        name: String,
        type: String,
        location: ParameterLocation,
        description: String = "",
        isRequired: Bool = true,
        defaultValue: Any? = None,
        example: Any? = None,
        deprecated: Bool = false,
        deprecationReason: String? = None
    ) {
        self.name = name
        self.type = type
        self.location = location
        self.description = description
        self.isRequired = isRequired
        self.defaultValue = defaultValue
        self.example = example
        self.deprecated = deprecated
        self.deprecationReason = deprecationReason
    }
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "type", value: JsonValue(self.type))
        json.set(key: "location", value: JsonValue(self.location.toString()))
        json.set(key: "description", value: JsonValue(self.description))
        json.set(key: "isRequired", value: JsonValue(self.isRequired))
        json.set(key: "deprecated", value: JsonValue(self.deprecated))
        
        if let defaultValue = self.defaultValue {
            json.set(key: "defaultValue", value: DocumentationUtils.anyToJson(value: defaultValue))
        }
        
        if let example = self.example {
            json.set(key: "example", value: DocumentationUtils.anyToJson(value: example))
        }
        
        if let reason = self.deprecationReason {
            json.set(key: "deprecationReason", value: JsonValue(reason))
        }
        
        return json
    }
}

/// Parameter Location
public enum ParameterLocation {
    case Path      // In the URL path 
    case Query     // In the query string
    case Header    // In the HTTP header
    case Body      // In the request body
    case FormData  // In form data
    
    public func toString() -> String {
        switch self {
            case .Path: return "path"
            case .Query: return "query"
            case .Header: return "header"
            case .Body: return "body"
            case .FormData: return "formData"
        }
    }
}

/// Documentation Example
public class DocumentationExample {
    public let title: String
    public let description: String
    public let code: String
    public let language: String
    public let expectedResult: String?
    public let scenario: String?
    
    public init(
        title: String,
        description: String = "",
        code: String,
        language: String = "cangjie",
        expectedResult: String? = None,
        scenario: String? = None
    ) {
        self.title = title
        self.description = description
        self.code = code
        self.language = language
        self.expectedResult = expectedResult
        self.scenario = scenario
    }
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "title", value: JsonValue(self.title))
        json.set(key: "description", value: JsonValue(self.description))
        json.set(key: "code", value: JsonValue(self.code))
        json.set(key: "language", value: JsonValue(self.language))
        
        if let result = self.expectedResult {
            json.set(key: "expectedResult", value: JsonValue(result))
        }
        
        if let scenario = self.scenario {
            json.set(key: "scenario", value: JsonValue(scenario))
        }
        
        return json
    }
}

/// Method Complexity
public enum MethodComplexity {
    case Simple    // O(1) or constant time
    case Low       // O(log n) operations
    case Medium    // O(n) operations
    case High      // O(n log n) or O(n²) operations
    case Complex   // O(n³) or higher operations
    
    public func toString() -> String {
        switch self {
            case .Simple: return "simple"
            case .Low: return "low"
            case .Medium: return "medium"
            case .High: return "high"
            case .Complex: return "complex"
        }
    }
}

/// Performance Characteristics
public class PerformanceCharacteristics {
    public let timeComplexity: String
    public let spaceComplexity: String
    public let averageLatency: Duration
    public let maxLatency: Duration
    public let throughput: Double  // Operations per second
    public let resourceUsage: ResourceUsage
    
    public init(
        timeComplexity: String = "O(1)",
        spaceComplexity: String = "O(1)",
        averageLatency: Duration = Duration.milliseconds(10),
        maxLatency: Duration = Duration.milliseconds(100),
        throughput: Double = 1000.0,  // ops/sec
        resourceUsage: ResourceUsage = ResourceUsage()
    ) {
        self.timeComplexity = timeComplexity
        self.spaceComplexity = spaceComplexity
        self.averageLatency = averageLatency
        self.maxLatency = maxLatency
        self.throughput = throughput
        self.resourceUsage = resourceUsage
    }
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "timeComplexity", value: JsonValue(self.timeComplexity))
        json.set(key: "spaceComplexity", value: JsonValue(self.spaceComplexity))
        json.set(key: "averageLatencyMs", value: JsonValue(self.averageLatency.milliseconds))
        json.set(key: "maxLatencyMs", value: JsonValue(self.maxLatency.milliseconds))
        json.set(key: "throughputOpsPerSec", value: JsonValue(self.throughput))
        json.set(key: "resourceUsage", value: self.resourceUsage.toJson())
        return json
    }
}

/// Resource Usage Metrics
public class ResourceUsage {
    public var cpuUsage: Double = 0.0     // Percentage
    public var memoryUsage: Double = 0.0  // KB
    public var networkUsage: Double = 0.0 // KB/s
    public var diskUsage: Double = 0.0    // KB
    
    public init() {}
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "cpuUsagePercent", value: JsonValue(self.cpuUsage))
        json.set(key: "memoryUsageKB", value: JsonValue(self.memoryUsage))
        json.set(key: "networkUsageKBps", value: JsonValue(self.networkUsage))
        json.set(key: "diskUsageKB", value: JsonValue(self.diskUsage))
        return json
    }
}

/// Documentation Configuration
public class DocumentationConfig {
    public var format: DocumentationFormat
    public var includePrivate: Bool
    public var includeInternal: Bool
    public var includeDeprecated: Bool
    public var outputDirectory: String
    public var fileName: String
    public var version: String
    public var title: String
    public var description: String
    public var license: String?
    public var contact: ContactInfo?
    public var serverUrls: Array<String>
    public var enableAnalytics: Bool
    public var analyticsEndpoint: String?
    public var enableValidation: Bool
    public var validationRules: Array<ValidationRule>
    public var includeExamples: Bool
    public var includePerformance: Bool
    public var includeComplexity: Bool
    public var includeResourceUsage: Bool
    
    public init(
        format: DocumentationFormat = .OpenApi3,
        includePrivate: Bool = false,
        includeInternal: Bool = false,
        includeDeprecated: Bool = true,
        outputDirectory: String = "./docs/",
        fileName: String = "api-docs.json",
        version: String = "1.0.0",
        title: String = "UMI-ORM API Documentation",
        description: String = "AI-friendly API documentation for UMI-ORM",
        license: String? = None,
        contact: ContactInfo? = None,
        serverUrls: Array<String> = ["/"],
        enableAnalytics: Bool = true,
        analyticsEndpoint: String? = None,
        enableValidation: Bool = true,
        validationRules: Array<ValidationRule> = [],
        includeExamples: Bool = true,
        includePerformance: Bool = true,
        includeComplexity: Bool = true,
        includeResourceUsage: Bool = true
    ) {
        self.format = format
        self.includePrivate = includePrivate
        self.includeInternal = includeInternal
        self.includeDeprecated = includeDeprecated
        self.outputDirectory = outputDirectory
        self.fileName = fileName
        self.version = version
        self.title = title
        self.description = description
        self.license = license
        self.contact = contact
        self.serverUrls = serverUrls
        self.enableAnalytics = enableAnalytics
        self.analyticsEndpoint = analyticsEndpoint
        self.enableValidation = enableValidation
        self.validationRules = validationRules
        self.includeExamples = includeExamples
        self.includePerformance = includePerformance
        self.includeComplexity = includeComplexity
        self.includeResourceUsage = includeResourceUsage
    }
}

/// Contact Information
public class ContactInfo {
    public let name: String
    public let email: String
    public let url: String?
    
    public init(name: String, email: String, url: String? = None) {
        self.name = name
        self.email = email
        self.url = url
    }
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "email", value: JsonValue(self.email))
        
        if let url = self.url {
            json.set(key: "url", value: JsonValue(url))
        }
        
        return json
    }
}

/// Validation Rule
public class ValidationRule {
    public let name: String
    public let description: String
    public let validationFunction: (DocumentationComponent) -> ValidationResult
    
    public init(
        name: String,
        description: String,
        validationFunction: @escaping (DocumentationComponent) -> ValidationResult
    ) {
        self.name = name
        self.description = description
        self.validationFunction = validationFunction
    }
}

/// Validation Result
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
}

/// Documentation Generator Interface
public interface DocumentationGenerator {
    func generateDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) throws -> String
    func generateForModel(modelType: Any.Type, config: DocumentationConfig) throws -> String
    func generateForEndpoint(path: String, method: HttpMethod, config: DocumentationConfig) throws -> String
    func generateForModule(moduleName: String, config: DocumentationConfig) throws -> String
    func validateDocumentation(docs: String, config: DocumentationConfig) throws -> ValidationResult
    func exportDocumentation(docs: String, format: DocumentationFormat, outputPath: String) throws
    func createApiSpecification(title: String, version: String, description: String) -> ApiSpecification
}

/// Main Documentation Generator Implementation
public class ApiDocumentationGenerator : DocumentationGenerator {
    private let logger: Logger
    
    public init() {
        self.logger = Logger.getLogger(for: "ApiDocumentationGenerator")
    }
    
    /// Generate documentation for a set of components
    public func generateDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) throws -> String {
        self.logger.info("Starting documentation generation for \(components.size) components in \(config.format.toString()) format")
        
        switch config.format {
            case .OpenApi3:
                return self.generateOpenApiDocumentation(components: components, config: config)
            case .JsonSchema:
                return self.generateJsonSchemaDocumentation(components: components, config: config)
            case .GraphQLSchema:
                return self.generateGraphQlSchemaDocumentation(components: components, config: config)
            case .AsyncApi2:
                return self.generateAsyncApiDocumentation(components: components, config: config)
            case .RAML:
                return self.generateRamlDocumentation(components: components, config: config)
            case .Protobuf:
                return self.generateProtobufDocumentation(components: components, config: config)
            case .Custom(let formatName):
                throw DocumentationError.unsupportedFormat(format: formatName)
        }
    }
    
    /// Generate documentation for a specific model
    public func generateForModel(modelType: Any.Type, config: DocumentationConfig) throws -> String {
        let modelName = String(describing: modelType)
        
        // Create a component representing the model
        let component = DocumentationComponent(
            type: .Model,
            name: modelName,
            description: "Documentation for model \(modelName)",
            version: config.version
        )
        
        return try self.generateDocumentation(components: [component], config: config)
    }
    
    /// Generate documentation for an endpoint
    public func generateForEndpoint(path: String, method: HttpMethod, config: DocumentationConfig) throws -> String {
        let component = DocumentationComponent(
            type: .Endpoint,
            name: "\(method.toString()) \(path)",
            description: "HTTP \(method) endpoint at \(path)",
            path: path,
            httpMethod: method,
            version: config.version
        )
        
        return try self.generateDocumentation(components: [component], config: config)
    }
    
    /// Generate documentation for a module
    public func generateForModule(moduleName: String, config: DocumentationConfig) throws -> String {
        let component = DocumentationComponent(
            type: .Module,
            name: moduleName,
            description: "API documentation for module \(moduleName)",
            version: config.version
        )
        
        return try self.generateDocumentation(components: [component], config: config)
    }
    
    /// Validate generated documentation
    public func validateDocumentation(docs: String, config: DocumentationConfig) throws -> ValidationResult {
        // Parse the documentation string
        guard let parsedDocs = try? JsonValue.parse(jsonString: docs) else {
            return ValidationResult(isValid: false, errors: ["Generated documentation is not valid JSON"])
        }
        
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Validate based on the selected format
        switch config.format {
            case .OpenApi3:
                errors.append(contentsOf: self.validateOpenApiDocument(document: parsedDocs))
            case .JsonSchema:
                errors.append(contentsOf: self.validateJsonSchemaDocument(document: parsedDocs))
            case .GraphQLSchema:
                warnings.append("GraphQL schema validation not implemented")
            case .AsyncApi2:
                errors.append(contentsOf: self.validateAsyncApiDocument(document: parsedDocs))
            case .RAML:
                warnings.append("RAML validation not implemented")
            case .Protobuf:
                warnings.append("Protobuf validation not implemented")
            case .Custom(_):
                warnings.append("Custom format validation not implemented")
        }
        
        if config.enableValidation {
            // Apply custom validation rules
            for rule in config.validationRules {
                // For now, we can't validate individual components from the JSON string
                // This would require parsing components from the JSON document
            }
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Export documentation to file
    public func exportDocumentation(docs: String, format: DocumentationFormat, outputPath: String) throws {
        // Create the output directory if it doesn't exist
        let directory = outputPath.substring(to: outputPath.lastIndexOf("/"))
        if !FileManager.default.fileExists(atPath: directory) {
            try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        }
        
        // Write the documentation to the specified file
        try FileManager.default.write(toFile: outputPath, contents: docs, encoding: .utf8)
        
        self.logger.info("Documentation exported successfully to: \(outputPath)")
    }
    
    /// Create API specification document
    public func createApiSpecification(title: String, version: String, description: String) -> ApiSpecification {
        return ApiSpecification(
            title: title,
            version: version,
            description: description
        )
    }
    
    // MARK: - Documentation Format Generators
    
    /// Generate OpenAPI 3.0 documentation
    private func generateOpenApiDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) -> String {
        let openApiSpec = JsonObject()
        openApiSpec.set(key: "openapi", value: JsonValue("3.0.0"))
        
        // Add info
        let info = JsonObject()
        info.set(key: "title", value: JsonValue(config.title))
        info.set(key: "version", value: JsonValue(config.version))
        info.set(key: "description", value: JsonValue(config.description))
        
        if let license = config.license {
            let licenseObj = JsonObject()
            licenseObj.set(key: "name", value: JsonValue(license))
            info.set(key: "license", value: JsonValue(licenseObj))
        }
        
        if let contact = config.contact {
            let contactObj = JsonObject()
            contactObj.set(key: "name", value: JsonValue(contact.name))
            contactObj.set(key: "email", value: JsonValue(contact.email))
            if let url = contact.url {
                contactObj.set(key: "url", value: JsonValue(url))
            }
            info.set(key: "contact", value: JsonValue(contactObj))
        }
        
        openApiSpec.set(key: "info", value: JsonValue(info))
        
        // Add servers
        let servers = JsonArray()
        for serverUrl in config.serverUrls {
            let server = JsonObject()
            server.set(key: "url", value: JsonValue(serverUrl))
            servers.add(value: JsonValue(server))
        }
        openApiSpec.set(key: "servers", value: JsonValue(servers))
        
        // Process endpoints
        let endpoints = components.filter { $0.type == .Endpoint }
        let paths = JsonObject()
        
        for endpoint in endpoints {
            if let path = endpoint.path, let method = endpoint.httpMethod {
                if !paths.has(key: path) {
                    paths.set(key: path, value: JsonObject())
                }
                
                let pathObj = paths.get(key: path)!.asObject()!
                
                // Create operation object
                let operation = JsonObject()
                operation.set(key: "summary", value: JsonValue(endpoint.name))
                operation.set(key: "description", value: JsonValue(endpoint.description))
                
                // Add parameters if available
                if let params = endpoint.parameters, !params.isEmpty {
                    let paramArray = JsonArray()
                    for param in params {
                        paramArray.add(value: self.openApiParameterFromDocParam(docParam: param))
                    }
                    operation.set(key: "parameters", value: JsonValue(paramArray))
                }
                
                // Add responses
                let responses = JsonObject()
                let response200 = JsonObject()
                response200.set(key: "description", value: JsonValue("Successful response"))
                
                // Add response schema based on return type
                if let returnType = endpoint.returnType {
                    let content = JsonObject()
                    let schema = JsonObject()
                    schema.set(key: "type", value: JsonValue("object"))
                    // In a real implementation, we'd map the return type to the appropriate schema
                    schema.set(key: "description", value: JsonValue("Response of type: \(returnType)"))
                    content.set(key: "schema", value: JsonValue(schema))
                    
                    let mediaType = JsonObject()
                    mediaType.set(key: "application/json", value: JsonValue(content))
                    response200.set(key: "content", value: JsonValue(mediaType))
                }
                
                responses.set(key: "200", value: JsonValue(response200))
                operation.set(key: "responses", value: JsonValue(responses))
                
                // Add tags if available
                if !endpoint.tags.isEmpty {
                    let tagArray = JsonArray()
                    for tag in endpoint.tags {
                        tagArray.add(value: JsonValue(tag))
                    }
                    operation.set(key: "tags", value: JsonValue(tagArray))
                }
                
                pathObj.set(key: method.toString().lowercased(), value: JsonValue(operation))
            }
        }
        
        openApiSpec.set(key: "paths", value: JsonValue(paths))
        
        // Add components (schemas)
        let components = JsonObject()
        let schemas = JsonObject()
        
        let models = components.filter { $0.type == .Model }
        for model in models {
            let schema = JsonObject()
            schema.set(key: "type", value: JsonValue("object"))
            schema.set(key: "description", value: JsonValue(model.description))
            
            if let props = model.properties, !props.isEmpty {
                let properties = JsonObject()
                for prop in props {
                    properties.set(key: prop.name, value: JsonValue(self.openApiSchemaFromDocProp(docProp: prop)))
                }
                schema.set(key: "properties", value: JsonValue(properties))
                
                // Add required fields
                let required = JsonArray()
                for prop in props where prop.isRequired {
                    required.add(value: JsonValue(prop.name))
                }
                
                if !required.isEmpty {
                    schema.set(key: "required", value: JsonValue(required))
                }
            }
            
            schemas.set(key: model.name, value: JsonValue(schema))
        }
        
        components.set(key: "schemas", value: JsonValue(schemas))
        openApiSpec.set(key: "components", value: JsonValue(components))
        
        return openApiSpec.toString(prettyPrint: true)
    }
    
    /// Generate JSON Schema documentation
    private func generateJsonSchemaDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) -> String {
        let schema = JsonObject()
        schema.set(key: "$schema", value: JsonValue("http://json-schema.org/draft-07/schema#"))
        schema.set(key: "title", value: JsonValue(config.title))
        schema.set(key: "description", value: JsonValue(config.description))
        schema.set(key: "version", value: JsonValue(config.version))
        
        // Add definitions for models
        let definitions = JsonObject()
        let models = components.filter { $0.type == .Model }
        
        for model in models {
            let modelSchema = JsonObject()
            modelSchema.set(key: "type", value: JsonValue("object"))
            modelSchema.set(key: "title", value: JsonValue(model.name))
            
            if !model.description.isEmpty {
                modelSchema.set(key: "description", value: JsonValue(model.description))
            }
            
            if let properties = model.properties {
                let props = JsonObject()
                for property in properties {
                    props.set(key: property.name, value: JsonValue(self.jsonSchemaFromDocProp(docProp: property)))
                }
                modelSchema.set(key: "properties", value: JsonValue(props))
                
                // Add required fields
                let required = JsonArray()
                for property in properties where property.isRequired {
                    required.add(value: JsonValue(property.name))
                }
                
                if !required.isEmpty {
                    modelSchema.set(key: "required", value: JsonValue(required))
                }
            }
            
            definitions.set(key: model.name, value: JsonValue(modelSchema))
        }
        
        schema.set(key: "definitions", value: JsonValue(definitions))
        
        return schema.toString(prettyPrint: true)
    }
    
    /// Generate GraphQL Schema documentation
    private func generateGraphQlSchemaDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) -> String {
        var schemaDefinition = "# Auto-generated GraphQL schema for UMI-ORM\n"
        schemaDefinition += "# Version: \(config.version)\n\n"
        
        schemaDefinition += "schema {\n"
        schemaDefinition += "  query: Query\n"
        schemaDefinition += "  mutation: Mutation\n"
        schemaDefinition += "}\n\n"
        
        // Add types for models
        let models = components.filter { $0.type == .Model }
        for model in models {
            schemaDefinition += "type \(model.name.camelCaseToPascalCase()) {\n"
            
            if let properties = model.properties {
                for property in properties {
                    let nullableIndicator = property.isNullable ? "" : "!"
                    schemaDefinition += "  \(property.name): \(self.graphQlType(from: property.type))\(nullableIndicator)\n"
                }
            }
            
            schemaDefinition += "}\n\n"
        }
        
        // Add query types
        schemaDefinition += "type Query {\n"
        for model in models {
            schemaDefinition += "  \(model.name.lowerCamelCasePlural()): [\(model.name.camelCaseToPascalCase())]\n"
            schemaDefinition += "  \(model.name.lowerCamelCase())(id: ID!): \(model.name.camelCaseToPascalCase())\n"
        }
        schemaDefinition += "}\n\n"
        
        // Add mutation types
        schemaDefinition += "type Mutation {\n"
        for model in models {
            schemaDefinition += "  create\(model.name.camelCaseToPascalCase())(input: \(model.name.camelCaseToPascalCase())Input!): \(model.name.camelCaseToPascalCase())\n"
            schemaDefinition += "  update\(model.name.camelCaseToPascalCase())(id: ID!, input: \(model.name.camelCaseToPascalCase())Input!): \(model.name.camelCaseToPascalCase())\n"
            schemaDefinition += "  delete\(model.name.camelCaseToPascalCase())(id: ID!): Boolean\n"
        }
        schemaDefinition += "}\n\n"
        
        // Add input types
        schemaDefinition += "# Input types\n"
        for model in models {
            schemaDefinition += "input \(model.name.camelCaseToPascalCase())Input {\n"
            
            if let properties = model.properties {
                for property in properties {
                    if property.name.lowercased() != "id" {  // Usually don't include ID in input types
                        let nullableIndicator = property.isNullable ? "" : "!"
                        schemaDefinition += "  \(property.name): \(self.graphQlType(from: property.type))\(nullableIndicator)\n"
                    }
                }
            }
            
            schemaDefinition += "}\n\n"
        }
        
        return schemaDefinition
    }
    
    /// Generate AsyncAPI documentation
    private func generateAsyncApiDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) -> String {
        let asyncApi = JsonObject()
        asyncApi.set(key: "asyncapi", value: JsonValue("2.0.0"))
        
        let info = JsonObject()
        info.set(key: "title", value: JsonValue(config.title))
        info.set(key: "version", value: JsonValue(config.version))
        info.set(key: "description", value: JsonValue(config.description))
        asyncApi.set(key: "info", value: JsonValue(info))
        
        let servers = JsonObject()
        for (i, serverUrl) in config.serverUrls.enumerate() {
            let server = JsonObject()
            server.set(key: "url", value: JsonValue(serverUrl))
            server.set(key: "protocol", value: JsonValue("mqtt"))  // Default to MQTT for sync operations
            servers.set(key: "server\(i)", value: JsonValue(server))
        }
        asyncApi.set(key: "servers", value: JsonValue(servers))
        
        let channels = JsonObject()
        // For sync operations, we could model as channels
        let syncOperations = components.filter { $0.type == .Endpoint && $0.name.contains("sync") }
        
        for op in syncOperations {
            let channel = JsonObject()
            let publish = JsonObject()
            publish.set(key: "summary", value: JsonValue(op.description))
            channel.set(key: "publish", value: JsonValue(publish))
            channels.set(key: op.name, value: JsonValue(channel))
        }
        
        asyncApi.set(key: "channels", value: JsonValue(channels))
        
        return asyncApi.toString(prettyPrint: true)
    }
    
    /// Generate RAML documentation
    private func generateRamlDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) -> String {
        var raml = "#%RAML 1.0 DataType\n"
        raml += "title: \(config.title)\n"
        raml += "version: \(config.version)\n"
        raml += "baseUri: /api\n"
        raml += "mediaType: application/json\n\n"
        
        // Create resources
        let endpoints = components.filter { $0.type == .Endpoint }
        for endpoint in endpoints {
            if let path = endpoint.path {
                raml += "/\(path):\n"
                raml += "  displayName: \(endpoint.name)\n"
                raml += "  description: \(endpoint.description)\n"
                
                if let method = endpoint.httpMethod {
                    raml += "  \(method.toString().lowercased()):\n"
                    raml += "    displayName: \(method) Operation\n"
                    raml += "    description: \(endpoint.description)\n"
                }
            }
        }
        
        // Add types for models
        let models = components.filter { $0.type == .Model }
        for model in models {
            raml += "\n\(model.name):\n"
            raml += "  type: object\n"
            raml += "  displayName: \(model.name)\n"
            raml += "  description: \(model.description)\n"
            
            if let properties = model.properties {
                raml += "  properties:\n"
                for property in properties {
                    raml += "    \(property.name):\n"
                    raml += "      type: \(property.type.lowercased())\n"
                    if !property.description.isEmpty {
                        raml += "      description: \(property.description)\n"
                    }
                    if !property.isRequired {
                        raml += "      required: false\n"
                    }
                }
            }
        }
        
        return raml
    }
    
    /// Generate Protobuf documentation
    private func generateProtobufDocumentation(components: Array<DocumentationComponent>, config: DocumentationConfig) -> String {
        var proto = "// Auto-generated protobuf schema for UMI-ORM\n"
        proto += "syntax = \"proto3\";\n\n"
        proto += "package umi.orm_api;\n\n"
        
        // Add models as messages
        let models = components.filter { $0.type == .Model }
        for model in models {
            proto += "// \(model.description)\n"
            proto += "message \(model.name.camelCaseToPascalCase()) {\n"
            
            if let properties = model.properties {
                for (i, property) in properties.enumerate() {
                    let fieldNumber = i + 1
                    let repeatedKeyword = self.isRepeatedType(type: property.type) ? "repeated " : ""
                    let optionalKeyword = property.isNullable ? "optional " : ""
                    
                    proto += "  \(optionalKeyword)\(repeatedKeyword)\(self.protoType(from: property.type)) \(property.name) = \(fieldNumber);\n"
                }
            }
            
            proto += "}\n\n"
        }
        
        // Add service definitions
        proto += "// API Services\n"
        let endpoints = components.filter { $0.type == .Endpoint }
        
        // Group endpoints by service
        var services: HashMap<String, Array<DocumentationComponent>> = HashMap<String, Array<DocumentationComponent>>()
        for endpoint in endpoints {
            let serviceName = self.getServiceName(from: endpoint.name)
            
            if !services.containsKey(serviceName) {
                services[serviceName] = []
            }
            
            services[serviceName]?.append(endpoint)
        }
        
        for (serviceName, serviceEndpoints) in services {
            proto += "service \(serviceName.camelCaseToPascalCase())Service {\n"
            
            for endpoint in serviceEndpoints {
                let rpcName = endpoint.name.replace(" ", "").camelCaseToPascalCase()
                // Simplified for this example
                proto += "  rpc \(rpcName)(\(serviceName.camelCaseToPascalCase())) returns (\(serviceName.camelCaseToPascalCase()));\n"
            }
            
            proto += "}\n\n"
        }
        
        return proto
    }
    
    // MARK: - Validation Methods
    
    /// Validate OpenAPI document
    private func validateOpenApiDocument(document: JsonValue) -> Array<String> {
        var errors: Array<String> = []
        
        if let obj = document.asObject() {
            if !obj.has(key: "openapi") {
                errors.append("OpenAPI specification missing 'openapi' field")
            }
            
            if !obj.has(key: "info") {
                errors.append("OpenAPI specification missing 'info' field")
            }
            
            if !obj.has(key: "paths") {
                errors.append("OpenAPI specification missing 'paths' field")
            }
        } else {
            errors.append("OpenAPI document is not a valid object")
        }
        
        return errors
    }
    
    /// Validate JSON Schema document
    private func validateJsonSchemaDocument(document: JsonValue) -> Array<String> {
        var errors: Array<String> = []
        
        if let obj = document.asObject() {
            if !obj.has(key: "$schema") {
                errors.append("JSON Schema missing '$schema' field")
            }
            
            if !obj.has(key: "title") {
                errors.append("JSON Schema missing 'title' field")
            }
            
            if !obj.has(key: "type") && !obj.has(key: "definitions") {
                errors.append("JSON Schema should have 'type' or 'definitions' field")
            }
        } else {
            errors.append("JSON Schema document is not a valid object")
        }
        
        return errors
    }
    
    /// Validate AsyncAPI document
    private func validateAsyncApiDocument(document: JsonValue) -> Array<String> {
        var errors: Array<String> = []
        
        if let obj = document.asObject() {
            if !obj.has(key: "asyncapi") {
                errors.append("AsyncAPI specification missing 'asyncapi' field")
            }
            
            if !obj.has(key: "info") {
                errors.append("AsyncAPI specification missing 'info' field")
            }
            
            if !obj.has(key: "channels") {
                errors.append("AsyncAPI specification missing 'channels' field")
            }
        } else {
            errors.append("AsyncAPI document is not a valid object")
        }
        
        return errors
    }
    
    // MARK: - Helper Methods
    
    /// Convert documentation parameter to OpenAPI parameter format
    private func openApiParameterFromDocParam(docParam: DocumentationParameter) -> JsonValue {
        let param = JsonObject()
        param.set(key: "name", value: JsonValue(docParam.name))
        param.set(key: "in", value: JsonValue(docParam.location.toString()))
        param.set(key: "description", value: JsonValue(docParam.description))
        param.set(key: "required", value: JsonValue(docParam.isRequired))
        
        let schema = JsonObject()
        schema.set(key: "type", value: JsonValue(docParam.type.lowercased()))
        param.set(key: "schema", value: JsonValue(schema))
        
        if let example = docParam.example {
            param.set(key: "example", value: DocumentationUtils.anyToJson(value: example))
        }
        
        return JsonValue(param)
    }
    
    /// Convert documentation property to OpenAPI schema format
    private func openApiSchemaFromDocProp(docProp: DocumentationProperty) -> JsonValue {
        let schema = JsonObject()
        schema.set(key: "type", value: JsonValue(docProp.type.lowercased()))
        
        if !docProp.description.isEmpty {
            schema.set(key: "description", value: JsonValue(docProp.description))
        }
        
        if docProp.isNullable {
            schema.set(key: "nullable", value: JsonValue(true))
        }
        
        if let pattern = docProp.pattern {
            schema.set(key: "pattern", value: JsonValue(pattern))
        }
        
        if let minimum = docProp.minimum {
            schema.set(key: "minimum", value: JsonValue(minimum))
        }
        
        if let maximum = docProp.maximum {
            schema.set(key: "maximum", value: JsonValue(maximum))
        }
        
        if let maxLength = docProp.maxLength {
            schema.set(key: "maxLength", value: JsonValue(Double(maxLength)))
        }
        
        if let minLength = docProp.minLength {
            schema.set(key: "minLength", value: JsonValue(Double(minLength)))
        }
        
        if let format = docProp.format {
            schema.set(key: "format", value: JsonValue(format))
        }
        
        if let defaultValue = docProp.defaultValue {
            schema.set(key: "default", value: DocumentationUtils.anyToJson(value: defaultValue))
        }
        
        if let exampleValue = docProp.exampleValue {
            schema.set(key: "example", value: DocumentationUtils.anyToJson(value: exampleValue))
        }
        
        return JsonValue(schema)
    }
    
    /// Convert documentation property to JSON Schema format
    private func jsonSchemaFromDocProp(docProp: DocumentationProperty) -> JsonValue {
        // Similar to openApiSchemaFromDocProp but may have different field mappings
        return self.openApiSchemaFromDocProp(docProp: docProp)
    }
    
    /// Map property type to GraphQL type
    private func graphQlType(from type: String) -> String {
        switch type.lowercased() {
            case "string", "varchar", "text", "char", "uuid", "datetime", "date", "time":
                return "String"
            case "integer", "int32", "int64", "smallint", "tinyint", "bigint":
                return "Int"
            case "float", "double", "real", "decimal", "numeric":
                return "Float"
            case "boolean", "bool":
                return "Boolean"
            case "json", "object":
                return "JSONObject"  // Requires scalar definition
            default:
                return type.camelCaseToPascalCase()
        }
    }
    
    /// Map property type to Protobuf type
    private func protoType(from type: String) -> String {
        switch type.lowercased() {
            case "string", "varchar", "text", "char":
                return "string"
            case "integer", "int32", "smallint", "tinyint":
                return "int32"
            case "bigint", "int64":
                return "int64"
            case "float":
                return "float"
            case "double", "real":
                return "double"
            case "boolean", "bool":
                return "bool"
            case "datetime", "date", "time":
                return "string"  // In practice, you might use google.protobuf.Timestamp
            case "json", "object":
                return "google.protobuf.Struct"
            default:
                return type.lowercased()
        }
    }
    
    /// Check if type is repeated (array)
    private func isRepeatedType(type: String) -> Bool {
        return type.starts(with: "Array<") || type.starts(with: "List<") || 
               type.contains("[]") || type.lowercased().contains("array") || 
               type.lowercased().contains("list")
    }
    
    /// Get service name from endpoint name
    private func getServiceName(from endpointName: String) -> String {
        // Simplified extraction - in reality, would need more sophisticated logic
        if let firstSpace = endpointName.indexOf(" ") {
            return String(endpointName[0..<firstSpace])
        }
        return "Default"
    }
    
    /// Helper to update stats when creating a new alert
    private func updateStatsForNewAlert(alert: SyncAlert) {
        // Update statistics based on alert properties
        switch alert.level {
            case .Info:
                self.stats.infoAlerts += 1
            case .Warning:
                self.stats.warningAlerts += 1
            case .Alert:
                self.stats.alertAlerts += 1
            case .Critical:
                self.stats.criticalAlerts += 1
            case .Emergency:
                self.stats.emergencyAlerts += 1
        }
        
        switch alert.alertType {
            case .LatencyExceeded:
                self.stats.latencyAlerts += 1
            case .SyncFailed:
                self.stats.syncFailureAlerts += 1
            case .HighErrorRate:
                self.stats.errorRateAlerts += 1
            case .LowThroughput:
                self.stats.throughputAlerts += 1
            default:
                break
        }
        
        self.stats.totalAlerts += 1
        self.stats.activeAlerts += 1
    }
    
    /// Check if cooldown should apply for this alert
    private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
        if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
            // Check if we've sent an alert for this operation recently
            if let lastAlertTime = self.lastLatencyAlertTime[operationId] {
                let timeSinceLastAlert = DateTime.now().timeIntervalSince(lastAlertTime)
                return timeSinceLastAlert < self.config.alertCooldown
            }
            
            // Update the time for this operation
            self.lastLatencyAlertTime[operationId] = DateTime.now()
        }
        
        return false
    }
    
    /// Convert alert level to logger level
    private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
        switch level {
            case .Info: return .INFO
            case .Warning: return .WARN
            case .Alert: return .ERROR
            case .Critical: return .ERROR
            case .Emergency: return .FATAL
        }
    }
}

/// Documentation Utilities
public class DocumentationUtils {
    /// Convert Any value to JSON value
    public static func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(str)
            case let int as Int64:
                return JsonValue(Double(int))
            case let int32 as Int32:
                return JsonValue(Double(int32))
            case let double as Double:
                return JsonValue(double)
            case let float as Float:
                return JsonValue(Double(float))
            case let bool as Bool:
                return JsonValue(bool)
            case let date as DateTime:
                return JsonValue(date.toString())
            default:
                return JsonValue(String(describing: value))
        }
    }
    
    /// Convert camelCase to PascalCase
    public static func camelCaseToPascalCase(_ str: String) -> String {
        if str.isEmpty {
            return str
        }
        
        return String(str[0]).uppercased() + String(str[1...])
    }
    
    /// Convert PascalCase to camelCase
    public static func pascalCaseToCamelCase(_ str: String) -> String {
        if str.isEmpty {
            return str
        }
        
        return String(str[0]).lowercased() + String(str[1...])
    }
    
    /// Convert to plural form (simplified)
    public static func toPlural(_ str: String) -> String {
        if str.isEmpty {
            return str
        }
        
        if str.ends(with: "s") || str.ends(with: "x") || str.ends(with: "z") || str.ends(with: "ch") || str.ends(with: "sh") {
            return str + "es"
        } else if str.ends(with: "y") && !str.ends(with: "ay") && !str.ends(with: "ey") {
            return String(str[0..<(str.length - 1)]) + "ies"
        } else {
            return str + "s"
        }
    }
    
    /// Get lower camel case plural
    public static func lowerCamelCasePlural(_ str: String) -> String {
        let pascalCase = self.toPascalCase(str)
        let plural = self.toPlural(pascalCase)
        return self.pascalCaseToCamelCase(plural)
    }
    
    /// Get lower camel case singular
    public static func lowerCamelCase(_ str: String) -> String {
        return self.pascalCaseToCamelCase(self.toPascalCase(str))
    }
    
    /// Convert to PascalCase
    public static func toPascalCase(_ str: String) -> String {
        if str.isEmpty {
            return str
        }
        
        var result = ""
        var capitalizeNext = true
        
        for ch in str {
            if ch.isAlphanumeric() {
                if capitalizeNext {
                    result += ch.uppercased()
                    capitalizeNext = false
                } else {
                    result += ch.lowercased()
                }
            } else if ch.isWhitespace() || ch == "_" || ch == "-" {
                capitalizeNext = true
            } else {
                result += ch.lowercased()
            }
        }
        
        return result
    }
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

/// Documentation Error
public enum DocumentationError : Error {
    case unsupportedFormat(format: String)
    case invalidConfiguration(message: String)
    case generationFailed(message: String)
    case exportFailed(message: String)
    case validationFailed(errors: Array<String>)
    
    public var message: String {
        switch self {
            case .unsupportedFormat(let format):
                return "Unsupported documentation format: \(format)"
            case .invalidConfiguration(let message):
                return "Invalid configuration: \(message)"
            case .generationFailed(let message):
                return "Documentation generation failed: \(message)"
            case .exportFailed(let message):
                return "Documentation export failed: \(message)"
            case .validationFailed(let errors):
                return "Documentation validation failed: \(errors.joined(separator: "; "))"
        }
    }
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
    
    public func toString() -> String {
        switch self {
            case .GET: return "GET"
            case .POST: return "POST"
            case .PUT: return "PUT"
            case .PATCH: return "PATCH"
            case .DELETE: return "DELETE"
            case .HEAD: return "HEAD"
            case .OPTIONS: return "OPTIONS"
            case .TRACE: return "TRACE"
        }
    }
}

/// Sort Direction
public enum SortDirection {
    case Ascending
    case Descending
}

/// Comparison Operator
public enum ComparisonOperator {
    case Equals
    case NotEquals
    case GreaterThan
    case GreaterThanOrEqual
    case LessThan
    case LessThanOrEqual
    case Like
    case ILike  // Case-insensitive like
    case In
    case NotIn
    case IsNull
    case IsNotNull
    case Between
    case Exists
    case NotExists
    case Includes  // For array/containment operations
    case Contains  // For string inclusion
    
    public func toString() -> String {
        switch self {
            case .Equals: return "equals"
            case .NotEquals: return "not_equals"
            case .GreaterThan: return "greater_than"
            case .GreaterThanOrEqual: return "greater_than_or_equal"
            case .LessThan: return "less_than"
            case .LessThanOrEqual: return "less_than_or_equal"
            case .Like: return "like"
            case .ILike: return "ilike"
            case .In: return "in"
            case .NotIn: return "not_in"
            case .IsNull: return "is_null"
            case .IsNotNull: return "is_not_null"
            case .Between: return "between"
            case .Exists: return "exists"
            case .NotExists: return "not_exists"
            case .Includes: return "includes"
            case .Contains: return "contains"
        }
    }
}
