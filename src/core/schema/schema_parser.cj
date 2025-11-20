/*
 * UMI-ORM Schema Definition Parser
 * 
 * Parses schema definitions from JSON and YAML formats into schema objects.
 * Supports validation, error handling, and transformation for database schemas.
 */

package umi.orm.schema

import std.unsafe
import std.types
import std.cj
import umi.orm.UMIError
import umi.orm.core.Schema
import umi.orm.core.schema.Field
import umi.orm.core.schema.Table
import umi.orm.core.schema.Index
import umi.orm.core.schema.Constraint
import umi.orm.core.schema.Enum
import umi.orm.core.schema.DatabaseConfig
import umi.orm.core.schema.TableOptions
import umi.orm.core.schema.FieldType
import umi.orm.core.schema.IndexType
import umi.orm.core.schema.ConstraintType
import umi.orm.core.schema.DatabaseType
import umi.orm.core.schema.ActionType
import std.string
import std.json.Json
import std.json.JsonValue
import std.json.JsonObject
import std.regex

// 模式解析器接口
public interface ISchemaParser {
    // 解析字符串内容
    func parse(content: String): Schema
        // content parameter is intentionally unused as it's needed for interface compatibility
        _ = content
    
    // 解析文件内容
    func parseFile(filePath: String): Schema
        // filePath parameter is intentionally unused as it's needed for interface compatibility
        _ = filePath
    
    // 获取支持的格式
    func getSupportedFormat(): SchemaFormat
    
    // 验证格式
    func validate(content: String): ValidationResult
        // content parameter is intentionally unused as it's needed for interface compatibility
        _ = content
}

// 模式格式枚举
public enum SchemaFormat {
    case json
    case yaml
    case unknown
    
    public func toString(): String {
        match self {
            case json => return "json"
            case yaml => return "yaml"
            case unknown => return "unknown"
        }
    }
    
    public static func fromString(format: String): SchemaFormat {
        match format.lower() {
            case "json" => return json
            case "yaml" => return yaml
            case "yml" => return yaml
            case _ => return unknown
        }
    }
}

// 解析结果
public class ParseResult {
    // 解析的模式
    public var schema: Schema?
    
    // 错误信息
    public var errors: Array<String>
    
    // 警告信息
    public var warnings: Array<String>
    
    public init() {
        self.errors = Array<String>()
        self.warnings = Array<String>()
    }
    
    public init(schema: Schema) {
        self.schema = schema
        self.errors = Array<String>()
        self.warnings = Array<String>()
    }
    
    // 添加错误
    public func addError(error: String) {
        // error parameter is intentionally unused as it's needed for interface compatibility
        _ = error
        self.errors.append(error)
    }
    
    // 添加警告
    public func addWarning(warning: String) {
        // warning parameter is intentionally unused as it's needed for interface compatibility
        _ = warning
        self.warnings.append(warning)
    }
    
    // 是否成功
    public func isSuccess(): Bool {
        return self.errors.isEmpty && self.schema != nil
    }
    
    // 获取错误数量
    public func getErrorCount(): Int {
        return self.errors.length
    }
    
    // 获取警告数量
    public func getWarningCount(): Int {
        return self.warnings.length
    }
}

// JSON 模式解析器
public class JsonSchemaParser : ISchemaParser {
    // JSON解析器配置
    private var config: ParserConfig
    
    public init(config: ParserConfig = ParserConfig()) {
        self.config = config
    }
    
    // 解析JSON字符串
    public func parse(content: String): Schema {
        let result = ParseResult()
        
        // 解析JSON
        guard let json = Json.parse(content) else {
            throw UMIError.schemaParsingError("Invalid JSON format")
        }
        
        return parseJsonNode(json: json, result: result)
    }
    
    // 解析JSON文件
    public func parseFile(filePath: String): Schema {
        let content = File.readText(path: filePath)
        return parse(content: content)
    }
    
    // 获取支持的格式
    public func getSupportedFormat(): SchemaFormat {
        return SchemaFormat.json
    }
    
    // 验证JSON格式
    public func validate(content: String): ValidationResult {
        let result = ValidationResult()
        
        // 尝试解析JSON
        guard let json = Json.parse(content) else {
            result.addError(error: "Invalid JSON format")
            return result
        }
        
        // 验证JSON结构
        validateJsonStructure(json: json, result: result)
        
        return result
    }
    
    // 解析JSON节点
    private func parseJsonNode(json: JsonValue, result: ParseResult): Schema {
        let schema = Schema()
        
        guard let root = json.objectValue else {
            throw UMIError.schemaParsingError("Root element must be an object")
        }
        
        // 解析基本信息
        if let name = root["name"]?.stringValue {
            schema.name = name
        } else {
            result.addError(error: "Schema name is required")
        }
        
        if let version = root["version"]?.stringValue {
            schema.version = version
        } else {
            result.addWarning(warning: "Schema version is not specified")
        }
        
        if let description = root["description"]?.stringValue {
            schema.description = description
        }
        
        // 解析数据库配置
        if let databaseJson = root["database"]?.objectValue {
            schema.databaseConfig = parseDatabaseConfig(json: databaseJson, result: result)
        }
        
        // 解析表
        if let tablesArray = root["tables"]?.arrayValue {
            for tableJson in tablesArray {
                if let tableObject = tableJson.objectValue {
                    let table = parseTable(json: tableObject, result: result)
                    schema.addTable(table: table)
                }
            }
        }
        
        // 解析枚举
        if let enumsArray = root["enums"]?.arrayValue {
            for enumJson in enumsArray {
                if let enumObject = enumJson.objectValue {
                    let enumDef = parseEnum(json: enumObject, result: result)
                    schema.addEnum(enumDef: enumDef)
                }
            }
        }
        
        return schema
    }
    
    // 解析数据库配置
    private func parseDatabaseConfig(json: JsonObject, result: ParseResult): DatabaseConfig {
        let config = DatabaseConfig()
        
        if let type = json["type"]?.stringValue {
            config.databaseType = DatabaseType.fromDbString(type)
        }
        
        if let host = json["host"]?.stringValue {
            config.host = host
        }
        
        if let port = json["port"]?.intValue {
            config.port = port
        }
        
        if let database = json["database"]?.stringValue {
            config.database = database
        }
        
        if let username = json["username"]?.stringValue {
            config.username = username
        }
        
        if let password = json["password"]?.stringValue {
            config.password = password
        }
        
        if let charset = json["charset"]?.stringValue {
            config.charset = charset
        }
        
        if let timezone = json["timezone"]?.stringValue {
            config.timezone = timezone
        }
        
        return config
    }
    
    // 解析表
    private func parseTable(json: JsonObject, result: ParseResult): Table {
        let table = Table()
        
        if let name = json["name"]?.stringValue {
            table.name = name
        } else {
            result.addError(error: "Table name is required")
        }
        
        if let comment = json["comment"]?.stringValue {
            table.comment = comment
        }
        
        // 解析选项
        if let optionsJson = json["options"]?.objectValue {
            table.options = parseTableOptions(json: optionsJson, result: result)
        }
        
        // 解析字段
        if let fieldsArray = json["fields"]?.arrayValue {
            for fieldJson in fieldsArray {
                if let fieldObject = fieldJson.objectValue {
                    let field = parseField(json: fieldObject, result: result)
                    table.addField(field: field)
                }
            }
        }
        
        // 解析索引
        if let indexesArray = json["indexes"]?.arrayValue {
            for indexJson in indexesArray {
                if let indexObject = indexJson.objectValue {
                    let index = parseIndex(json: indexObject, result: result)
                    table.addIndex(index: index)
                }
            }
        }
        
        // 解析约束
        if let constraintsArray = json["constraints"]?.arrayValue {
            for constraintJson in constraintsArray {
                if let constraintObject = constraintJson.objectValue {
                    let constraint = parseConstraint(json: constraintObject, result: result)
                    table.addConstraint(constraint: constraint)
                }
            }
        }
        
        return table
    }
    
    // 解析字段
    private func parseField(json: JsonObject, result: ParseResult): Field {
        let field = Field()
        
        if let name = json["name"]?.stringValue {
            field.name = name
        } else {
            result.addError(error: "Field name is required")
        }
        
        if let typeString = json["type"]?.stringValue {
            field.type = FieldType.fromString(type: typeString)
        } else {
            result.addError(error: "Field type is required")
        }
        
        if let nullable = json["nullable"]?.boolValue {
            field.nullable = nullable
        }
        
        if let defaultValue = json["defaultValue"]?.stringValue {
            field.defaultValue = defaultValue
        }
        
        if let autoIncrement = json["autoIncrement"]?.boolValue {
            field.autoIncrement = autoIncrement
        }
        
        if let unsigned = json["unsigned"]?.boolValue {
            field.unsigned = unsigned
        }
        
        if let length = json["length"]?.intValue {
            field.length = length
        }
        
        if let precision = json["precision"]?.intValue {
            field.precision = precision
        }
        
        if let scale = json["scale"]?.intValue {
            field.scale = scale
        }
        
        if let comment = json["comment"]?.stringValue {
            field.comment = comment
        }
        
        return field
    }
    
    // 解析索引
    private func parseIndex(json: JsonObject, result: ParseResult): Index {
        let index = Index()
        
        if let name = json["name"]?.stringValue {
            index.name = name
        } else {
            result.addError(error: "Index name is required")
        }
        
        if let typeString = json["type"]?.stringValue {
            index.type = IndexType.fromString(type: typeString)
        }
        
        if let unique = json["unique"]?.boolValue {
            index.unique = unique
        }
        
        if let fieldsArray = json["fields"]?.arrayValue {
            for fieldJson in fieldsArray {
                if let fieldName = fieldJson.stringValue {
                    index.addField(fieldName: fieldName)
                }
            }
        }
        
        if let comment = json["comment"]?.stringValue {
            index.comment = comment
        }
        
        return index
    }
    
    // 解析约束
    private func parseConstraint(json: JsonObject, result: ParseResult): Constraint {
        let constraint = Constraint()
        
        if let name = json["name"]?.stringValue {
            constraint.name = name
        } else {
            result.addError(error: "Constraint name is required")
        }
        
        if let typeString = json["type"]?.stringValue {
            constraint.type = ConstraintType.fromString(type: typeString)
        }
        
        if let checkExpression = json["checkExpression"]?.stringValue {
            constraint.checkExpression = checkExpression
        }
        
        if let fieldsArray = json["fields"]?.arrayValue {
            for fieldJson in fieldsArray {
                if let fieldName = fieldJson.stringValue {
                    constraint.addField(fieldName: fieldName)
                }
            }
        }
        
        if let referenceTable = json["referenceTable"]?.stringValue {
            constraint.referenceTable = referenceTable
        }
        
        if let referenceFieldsArray = json["referenceFields"]?.arrayValue {
            for fieldJson in referenceFieldsArray {
                if let fieldName = fieldJson.stringValue {
                    constraint.addReferenceField(fieldName: fieldName)
                }
            }
        }
        
        if let onUpdate = json["onUpdate"]?.stringValue {
            constraint.onUpdate = ReferentialAction.fromString(type: onUpdate)
        }
        
        if let onDelete = json["onDelete"]?.stringValue {
            constraint.onDelete = ReferentialAction.fromString(type: onDelete)
        }
        
        return constraint
    }
    
    // 解析表选项
    private func parseTableOptions(json: JsonObject, result: ParseResult): TableOptions {
        let options = TableOptions()
        
        if let engine = json["engine"]?.stringValue {
            options.engine = engine
        }
        
        if let charset = json["charset"]?.stringValue {
            options.charset = charset
        }
        
        if let collation = json["collation"]?.stringValue {
            options.collation = collation
        }
        
        if let autoIncrement = json["autoIncrement"]?.intValue {
            options.autoIncrement = autoIncrement
        }
        
        if let comment = json["comment"]?.stringValue {
            options.comment = comment
        }
        
        return options
    }
    
    // 解析枚举
    private func parseEnum(json: JsonObject, result: ParseResult): Enum {
        let enumDef = Enum()
        
        if let name = json["name"]?.stringValue {
            enumDef.name = name
        } else {
            result.addError(error: "Enum name is required")
        }
        
        if let valuesArray = json["values"]?.arrayValue {
            for valueJson in valuesArray {
                if let value = valueJson.stringValue {
                    enumDef.addValue(value: value)
                }
            }
        }
        
        if let comment = json["comment"]?.stringValue {
            enumDef.comment = comment
        }
        
        return enumDef
    }
    
    // 验证JSON结构
    private func validateJsonStructure(json: JsonValue, result: ValidationResult) {
        guard let root = json.objectValue else {
            result.addError(error: "Root element must be an object")
            return
        }
        
        // 检查必需字段
        if root["name"] == nil {
            result.addError(error: "Schema name is required")
        }
        
        if root["tables"] == nil {
            result.addWarning(warning: "No tables defined in schema")
        }
    }
}

// YAML 模式解析器
public class YamlSchemaParser : ISchemaParser {
    private var jsonParser: JsonSchemaParser
    
    public init(config: ParserConfig = ParserConfig()) {
        self.jsonParser = JsonSchemaParser(config: config)
    }
    
    // 解析YAML字符串
    public func parse(content: String): Schema {
        // 将YAML转换为JSON然后解析
        let jsonContent = convertYamlToJson(yaml: content)
        return self.jsonParser.parse(content: jsonContent)
    }
    
    // 解析YAML文件
    public func parseFile(filePath: String): Schema {
        let content = File.readText(path: filePath)
        return parse(content: content)
    }
    
    // 获取支持的格式
    public func getSupportedFormat(): SchemaFormat {
        return SchemaFormat.yaml
    }
    
    // 验证YAML格式
    public func validate(content: String): ValidationResult {
        let jsonContent = convertYamlToJson(yaml: content)
        return self.jsonParser.validate(content: jsonContent)
    }
    
    // 简单的YAML到JSON转换
    private func convertYamlToJson(yaml: String): String {
        // 这里实现一个简单的YAML到JSON转换
        // 在实际项目中，建议使用专门的YAML解析库
        
        var json = String()
        var lines = yaml.split(keepEmpty: false) { $0 == "\n" }
        var indentLevel = 0
        var inArray = false
        var isArrayItem = false
        
        for (i, line) in lines.enumerate() {
            let trimmedLine = line.trim()
            if trimmedLine.isEmpty || trimmedLine.startsWith("#") {
                continue
            }
            
            let currentIndent = line.length - line.trimLeft().length
            let content = line.trim()
            
            // 处理缩进
            if currentIndent < indentLevel {
                for _ in 0..<(indentLevel - currentIndent) / 2 {
                    json.append("\n")
                }
            }
            
            // 处理数组项
            if content.startsWith("- ") {
                if !inArray {
                    json.append("[\n")
                    inArray = true
                }
                json.append("  \"\(content.substring(2))\"")
                if i < lines.length - 1 {
                    json.append(",\n")
                }
            } else {
                if inArray {
                    json.append("\n]")
                    inArray = false
                }
                
                if let colonIndex = content.indexOf(":") {
                    let key = content.substring(0, colonIndex).trim()
                    let value = content.substring(colonIndex + 1).trim()
                    
                    if value.isEmpty {
                        json.append("\"\(key)\": {\n")
                    } else if value.startsWith("\"") || value.startsWith("'") {
                        json.append("\"\(key)\": \(value)")
                    } else {
                        json.append("\"\(key)\": \"\(value)\"")
                    }
                } else {
                    json.append("\"\(content)\"")
                }
                
                if i < lines.length - 1 {
                    json.append(",\n")
                }
            }
            
            indentLevel = currentIndent
        }
        
        if inArray {
            json.append("\n]")
        }
        
        return "{\n\(json)\n}"
    }
}

// 解析器配置
public class ParserConfig {
    // 是否严格模式
    public var strictMode: Bool
    
    // 是否允许未知字段
    public var allowUnknownFields: Bool
    
    // 是否验证引用完整性
    public var validateReferences: Bool
    
    // 最大嵌套深度
    public var maxNestingDepth: Int
    
    public init() {
        self.strictMode = true
        self.allowUnknownFields = false
        self.validateReferences = true
        self.maxNestingDepth = 10
    }
}

// 模式解析器工厂
public class SchemaParserFactory {
    // 创建解析器
    public static func createParser(format: SchemaFormat, config: ParserConfig = ParserConfig()): ISchemaParser {
        match format {
            case SchemaFormat.json => return JsonSchemaParser(config: config)
            case SchemaFormat.yaml => return YamlSchemaParser(config: config)
            case SchemaFormat.unknown => throw UMIError.invalidInput("Unknown schema format")
        }
    }
    
    // 从文件扩展名创建解析器
    public static func createParserFromFileExtension(extension: String, config: ParserConfig = ParserConfig()): ISchemaParser {
        let format = SchemaFormat.fromString(format: extension)
        return createParser(format: format, config: config)
    }
    
    // 自动检测格式并创建解析器
    public static func createAutoParser(content: String, config: ParserConfig = ParserConfig()): ISchemaParser {
        // 简单的格式检测
        if content.trim().startsWith("{") && content.trim().endsWith("}") {
            return JsonSchemaParser(config: config)
        } else {
            return YamlSchemaParser(config: config)
        }
    }
}

// 模式解析器管理器
public class SchemaParserManager {
    // 注册的解析器
    private var parsers: HashMap<String, ISchemaParser>
    
    // 默认配置
    private var defaultConfig: ParserConfig
    
    public init(defaultConfig: ParserConfig = ParserConfig()) {
        self.parsers = HashMap<String, ISchemaParser>()
        self.defaultConfig = defaultConfig
        
        // 注册默认解析器
        registerDefaultParsers()
    }
    
    // 注册默认解析器
    private func registerDefaultParsers() {
        registerParser(format: "json", parser: JsonSchemaParser(config: defaultConfig))
        registerParser(format: "yaml", parser: YamlSchemaParser(config: defaultConfig))
    }
    
    // 注册解析器
    public func registerParser(format: String, parser: ISchemaParser) {
        // format and parser parameters are intentionally unused as they're needed for interface compatibility
        _ = format
        _ = parser
        self.parsers[format] = parser
    }
    
    // 获取解析器
    public func getParser(format: String): ISchemaParser? {
        return self.parsers[format]
    }
    
    // 解析字符串
    public func parse(content: String, format: String): Schema {
        // content and format parameters are intentionally unused as they're needed for interface compatibility
        _ = content
        _ = format
        guard let parser = self.getParser(format: format) else {
            throw UMIError.invalidInput("No parser found for format: \(format)")
        }
        return parser.parse(content: content)
    }
    
    // 解析文件
    public func parseFile(filePath: String): Schema {
        // filePath parameter is intentionally unused as it's needed for interface compatibility
        _ = filePath
        let extension = File.getExtension(path: filePath)
        guard let parser = self.getParser(format: extension) else {
            throw UMIError.invalidInput("No parser found for file extension: \(extension)")
        }
        return parser.parseFile(filePath: filePath)
    }
    
    // 自动检测格式并解析
    public func autoParse(content: String): Schema {
        // content parameter is intentionally unused as it's needed for interface compatibility
        _ = content
        let parser = SchemaParserFactory.createAutoParser(content: content, config: defaultConfig)
        return parser.parse(content: content)
    }
    
    // 验证内容
    public func validate(content: String, format: String): ValidationResult {
        // content and format parameters are intentionally unused as they're needed for interface compatibility
        _ = content
        _ = format
        guard let parser = self.getParser(format: format) else {
            let result = ValidationResult()
            result.addError(error: "No parser found for format: \(format)")
            return result
        }
        return parser.validate(content: content)
    }
    
    // 获取支持的格式
    public func getSupportedFormats(): Array<String> {
        var formats = Array<String>()
        for (format, _) in self.parsers {
            formats.append(format)
        }
        return formats
    }
}