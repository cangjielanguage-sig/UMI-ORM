/*
 * UMI-ORM Cangjie Code Generator
 * 
 * Generates type-safe Cangjie code from database schemas for models,
 * services, and data transfer objects with proper annotations and patterns.
 */

package umi.orm.codegen.generators

import std.unsafe.Pointer
import std.unsafe.Size
import std.types.Any
import std.cj.toString
import umi.orm.core.schema.Schema
import umi.orm.core.schema.Table
import umi.orm.core.schema.Field
import umi.orm.core.schema.FieldType
import umi.orm.core.schema.Constraint
import umi.orm.core.schema.ConstraintType
import umi.orm.core.schema.Relationship
import umi.orm.core.schema.RelationshipType
import umi.orm.core.codegen.ICodeGenerator
import umi.orm.core.codegen.GeneratorInfo
import umi.orm.core.codegen.TemplateVariables
import umi.orm.core.codegen.TemplateEngine
import std.string.String
import std.string.toString

// Cangjie代码生成器
public class CangjieCodeGenerator : ICodeGenerator {
    // 生成器信息
    private let info: GeneratorInfo
    
    // 模板引擎
    private let templateEngine: TemplateEngine
    
    // 代码生成配置
    private var config: CodeGenerationConfig
    
    public init(config: CodeGenerationConfig = CodeGenerationConfig("")) {
        self.config = config
        self.info = GeneratorInfo(
            name: "Cangjie ORM Generator",
            targetLanguage: "cangjie",
            supportedVersions: ["0.53.4", "0.54.0"],
            fileExtension: "cj",
            templateVersion: "1.0.0"
        )
        self.templateEngine = TemplateEngine()
        setupTemplates()
    }
    
    // 生成模型代码
    public func generateModel(schema: Schema, table: Table): String {
        let variables = createModelVariables(schema: schema, table: table)
        let template = self.templateEngine.getTemplate(name: "model") ?? getDefaultModelTemplate()
        return self.templateEngine.render(template: template, variables: variables)
    }
    
    // 生成服务代码
    public func generateService(schema: Schema, table: Table): String {
        let variables = createServiceVariables(schema: schema, table: table)
        let template = self.templateEngine.getTemplate(name: "service") ?? getDefaultServiceTemplate()
        return self.templateEngine.render(template: template, variables: variables)
    }
    
    // 生成DTO代码
    public func generateDTO(schema: Schema, table: Table): String {
        let variables = createDTOVariables(schema: schema, table: table)
        let template = self.templateEngine.getTemplate(name: "dto") ?? getDefaultDTOTemplate()
        return self.templateEngine.render(template: template, variables: variables)
    }
    
    // 获取生成器信息
    public func getGeneratorInfo(): GeneratorInfo {
        return self.info
    }
    
    // 创建模型模板变量
    private func createModelVariables(schema: Schema, table: Table): TemplateVariables {
        let variables = TemplateVariables()
        
        // 基本信息
        variables.set(key: "className", value: self.config.namingConvention.convert(text: table.name))
        variables.set(key: "tableName", value: table.name)
        variables.set(key: "schemaName", value: schema.name)
        variables.set(key: "tableComment", value: table.comment)
        
        // 字段信息
        var fields = Array<String>()
        var properties = Array<String>()
        var constructorParams = Array<String>()
        var constructorInit = Array<String>()
        var validationRules = Array<String>()
        
        for field in table.fields {
            let fieldName = self.config.namingConvention.convert(text: field.name)
            let fieldType = getCangjieType(fieldType: field.type, nullable: field.nullable)
            let dbColumnName = field.name
            
            // 字段声明
            fields.append("    // \(field.comment)")
            fields.append("    @Column(name: \"\(dbColumnName)\")")
            if field.nullable {
                fields.append("    public var \(fieldName): \(fieldType)?")
            } else {
                fields.append("    public var \(fieldName): \(fieldType)")
            }
            fields.append("")
            
            // 构造函数参数
            let paramType = getCangjieType(fieldType: field.type, nullable: true)
            if field.nullable {
                constructorParams.append("        \(fieldName): \(paramType)? = nil")
                constructorInit.append("        self.\(fieldName) = \(fieldName)")
            } else {
                constructorParams.append("        \(fieldName): \(paramType)")
                constructorInit.append("        self.\(fieldName) = \(fieldName) ?? \(getDefaultValue(field: field))")
            }
            
            // 验证规则
            if !field.nullable {
                validationRules.append("        if \(fieldName) == nil {")
                validationRules.append("            throw UMIError.validationError(\"Field \(fieldName) cannot be null\")")
                validationRules.append("        }")
            }
            
            if field.type == FieldType.varchar && field.length > 0 {
                validationRules.append("        if let value = \(fieldName), value.length > \(field.length) {")
                validationRules.append("            throw UMIError.validationError(\"Field \(fieldName) exceeds maximum length of \(field.length)\")")
                validationRules.append("        }")
            }
        }
        
        variables.set(key: "fields", value: fields.join("\n"))
        variables.set(key: "constructorParams", value: constructorParams.join("\n"))
        variables.set(key: "constructorInit", value: constructorInit.join("\n"))
        variables.set(key: "validationRules", value: validationRules.join("\n"))
        
        // 主键信息
        let primaryKeyConstraint = table.constraints.first { $0.type == ConstraintType.primaryKey }
        if let pk = primaryKeyConstraint, !pk.fields.isEmpty {
            let pkField = pk.fields[0]
            let pkFieldName = self.config.namingConvention.convert(text: pkField)
            variables.set(key: "primaryKeyField", value: pkFieldName)
            variables.set(key: "primaryKeyType", value: getCangjieType(fieldType: getFieldType(table: table, field: pkField), nullable: false))
        }
        
        // 关系信息
        var relationships = Array<String>()
        for relationship in table.relationships {
            if relationship.type == RelationshipType.oneToMany {
                let targetClass = self.config.namingConvention.convert(text: relationship.targetTable)
                let propertyName = self.config.namingConvention.convert(text: relationship.targetTable) + "s"
                relationships.append("    // One-to-many relationship with \(targetClass)")
                relationships.append("    @OneToMany(targetEntity: \(targetClass).class)")
                relationships.append("    public var \(propertyName): Array<\(targetClass)> = Array<\(targetClass)>()")
                relationships.append("")
            }
        }
        variables.set(key: "relationships", value: relationships.join("\n"))
        
        return variables
    }
    
    // 创建服务模板变量
    private func createServiceVariables(schema: Schema, table: Table): String {
        let variables = TemplateVariables()
        let className = self.config.namingConvention.convert(text: table.name)
        let modelClass = className
        
        // 基本信息
        variables.set(key: "className", value: className + "Service")
        variables.set(key: "modelClass", value: modelClass)
        variables.set(key: "tableName", value: table.name)
        variables.set(key: "schemaName", value: schema.name)
        
        // 主键信息
        let primaryKeyConstraint = table.constraints.first { $0.type == ConstraintType.primaryKey }
        if let pk = primaryKeyConstraint, !pk.fields.isEmpty {
            let pkField = pk.fields[0]
            let pkFieldName = self.config.namingConvention.convert(text: pkField)
            let pkType = getCangjieType(fieldType: getFieldType(table: table, field: pkField), nullable: false)
            variables.set(key: "primaryKeyField", value: pkFieldName)
            variables.set(key: "primaryKeyType", value: pkType)
        }
        
        // 查询字段
        var queryFields = Array<String>()
        for field in table.fields {
            let fieldName = self.config.namingConvention.convert(text: field.name)
            let fieldType = getCangjieType(fieldType: field.type, nullable: field.nullable)
            queryFields.append("    // Query by \(field.name)")
            queryFields.append("    public func findBy\(fieldName.capitalize())(\(fieldName): \(fieldType)): \(modelClass)? {")
            queryFields.append("        return this.repository.findWhere(\"\(field.name) = ?\", [\(fieldName)])")
            queryFields.append("    }")
            queryFields.append("")
        }
        variables.set(key: "queryMethods", value: queryFields.join("\n"))
        
        // CRUD方法
        var crudMethods = Array<String>()
        
        // Create
        crudMethods.append("    // Create new record")
        crudMethods.append("    public func create(entity: \(modelClass)): \(modelClass) {")
        crudMethods.append("        entity.validate()")
        crudMethods.append("        return this.repository.save(entity: entity)")
        crudMethods.append("    }")
        crudMethods.append("")
        
        // Read
        crudMethods.append("    // Read by ID")
        crudMethods.append("    public func findById(id: {{primaryKeyType}}): \(modelClass)? {")
        crudMethods.append("        return this.repository.findById(id: id)")
        crudMethods.append("    }")
        crudMethods.append("")
        
        crudMethods.append("    // Read all records")
        crudMethods.append("    public func findAll(): Array<\(modelClass)> {")
        crudMethods.append("        return this.repository.findAll()")
        crudMethods.append("    }")
        crudMethods.append("")
        
        // Update
        crudMethods.append("    // Update existing record")
        crudMethods.append("    public func update(entity: \(modelClass)): \(modelClass) {")
        crudMethods.append("        entity.validate()")
        crudMethods.append("        return this.repository.update(entity: entity)")
        crudMethods.append("    }")
        crudMethods.append("")
        
        // Delete
        crudMethods.append("    // Delete by ID")
        crudMethods.append("    public func deleteById(id: {{primaryKeyType}}): Bool {")
        crudMethods.append("        return this.repository.deleteById(id: id)")
        crudMethods.append("    }")
        crudMethods.append("")
        
        // Batch operations
        crudMethods.append("    // Batch create")
        crudMethods.append("    public func createBatch(entities: Array<\(modelClass)>): Array<\(modelClass)> {")
        crudMethods.append("        for entity in entities {")
        crudMethods.append("            entity.validate()")
        crudMethods.append("        }")
        crudMethods.append("        return this.repository.saveBatch(entities: entities)")
        crudMethods.append("    }")
        crudMethods.append("")
        
        variables.set(key: "crudMethods", value: crudMethods.join("\n"))
        
        return variables
    }
    
    // 创建DTO模板变量
    private func createDTOVariables(schema: Schema, table: Table): String {
        let variables = TemplateVariables()
        let className = self.config.namingConvention.convert(text: table.name)
        
        // 基本信息
        variables.set(key: "className", value: className + "DTO")
        variables.set(key: "modelClass", value: className)
        variables.set(key: "tableName", value: table.name)
        
        // 字段信息
        var fields = Array<String>()
        var constructorParams = Array<String>()
        var constructorInit = Array<String>()
        var fromModelMethods = Array<String>()
        var toModelMethods = Array<String>()
        
        for field in table.fields {
            let fieldName = self.config.namingConvention.convert(text: field.name)
            let fieldType = getCangjieType(fieldType: field.type, nullable: field.nullable)
            
            // 字段声明
            fields.append("    // \(field.comment)")
            if field.nullable {
                fields.append("    public var \(fieldName): \(fieldType)?")
            } else {
                fields.append("    public var \(fieldName): \(fieldType)")
            }
            fields.append("")
            
            // 构造函数参数
            let paramType = getCangjieType(fieldType: field.type, nullable: true)
            constructorParams.append("        \(fieldName): \(paramType)? = nil")
            
            if field.nullable {
                constructorInit.append("        self.\(fieldName) = \(fieldName)")
            } else {
                constructorInit.append("        self.\(fieldName) = \(fieldName) ?? \(getDefaultValue(field: field))")
            }
            
            // 模型转换方法
            fromModelMethods.append("        dto.\(fieldName) = model.\(fieldName)")
            toModelMethods.append("        model.\(fieldName) = dto.\(fieldName)")
        }
        
        variables.set(key: "fields", value: fields.join("\n"))
        variables.set(key: "constructorParams", value: constructorParams.join("\n"))
        variables.set(key: "constructorInit", value: constructorInit.join("\n"))
        variables.set(key: "fromModelMethods", value: fromModelMethods.join("\n"))
        variables.set(key: "toModelMethods", value: toModelMethods.join("\n"))
        
        return variables
    }
    
    // 获取Cangjie类型
    private func getCangjieType(fieldType: FieldType, nullable: Bool) -> String {
        let baseType = match fieldType {
            case FieldType.tinyInt => "Int8"
            case FieldType.smallInt => "Int16"
            case FieldType.int => "Int32"
            case FieldType.bigInt => "Int64"
            case FieldType.float => "Float32"
            case FieldType.double => "Float64"
            case FieldType.decimal, FieldType.numeric => "Decimal"
            case FieldType.char, FieldType.varchar => "String"
            case FieldType.text => "String"
            case FieldType.boolean => "Bool"
            case FieldType.date => "Date"
            case FieldType.datetime, FieldType.timestamp => "DateTime"
            case FieldType.time => "Time"
            case FieldType.json => "Json"
            case FieldType.uuid => "Uuid"
            case FieldType.binary => "Array<UInt8>"
            case _ => "String"
        }
        
        if nullable {
            return baseType + "?"
        } else {
            return baseType
        }
    }
    
    // 获取字段类型
    private func getFieldType(table: Table, field: String) -> FieldType {
        let fieldObj = table.fields.first { $0.name == field }
        return fieldObj?.type ?? FieldType.varchar
    }
    
    // 获取默认值
    private func getDefaultValue(field: Field) -> String {
        if let defaultValue = field.defaultValue, !defaultValue.isEmpty {
            return "\"\(defaultValue)\""
        }
        
        if field.nullable {
            return "nil"
        }
        
        return match field.type {
            case FieldType.tinyInt, FieldType.smallInt, FieldType.int, FieldType.bigInt => "0"
            case FieldType.float, FieldType.double => "0.0"
            case FieldType.decimal, FieldType.numeric => "Decimal(0)"
            case FieldType.char, FieldType.varchar => "\"\""
            case FieldType.text => "\"\""
            case FieldType.boolean => "false"
            case FieldType.date, FieldType.datetime, FieldType.timestamp => "DateTime.now()"
            case FieldType.time => "Time.now()"
            case FieldType.json => "Json.object()"
            case FieldType.uuid => "Uuid.generate()"
            case FieldType.binary => "Array<UInt8>()"
            case _ => "\"\""
        }
    }
    
    // 设置默认模板
    private func setupTemplates() {
        self.templateEngine.loadTemplate(name: "model", template: getDefaultModelTemplate())
        self.templateEngine.loadTemplate(name: "service", template: getDefaultServiceTemplate())
        self.templateEngine.loadTemplate(name: "dto", template: getDefaultDTOTemplate())
    }
    
    // 默认模型模板
    private func getDefaultModelTemplate() -> String {
        return """
/*
 * {{className}} Model
 * 
 * Generated by UMI-ORM Cangjie Generator
 * Schema: {{schemaName}}
 * Table: {{tableName}}
 * {{tableComment}}
 */

package {{schemaName}}.models

import umi.orm.*
import umi.orm.annotations.*
import std.unsafe.*
import std.types.*
import std.cj.*
import std.string.*

@OrmEntity(table: "{{tableName}}")
public class {{className}} {
{{fields}}
{{relationships}}

    // Default constructor
    public init() {
        // Initialize default values
    }

    // Parameterized constructor
    public init(
{{constructorParams}}
    ) {
{{constructorInit}}
    }

    // Validate entity
    public func validate() {
{{validationRules}}
    }

    // Get primary key value
    public func getId(): {{primaryKeyType}}? {
        return self.{{primaryKeyField}}
    }

    // Set primary key value
    public func setId(id: {{primaryKeyType}}) {
        self.{{primaryKeyField}} = id
    }

    // Convert to string representation
    public func toString(): String {
        return "{{className}}(id: \\(self.{{primaryKeyField}}))"
    }

    // Check equality
    public func equals(other: {{className}}): Bool {
        return self.{{primaryKeyField}} == other.{{primaryKeyField}}
    }

    // Generate hash code
    public func hashCode(): Int {
        return self.{{primaryKeyField}}.hashCode()
    }
}
"""
    }
    
    // 默认服务模板
    private func getDefaultServiceTemplate() -> String {
        return """
/*
 * {{className}} Service
 * 
 * Generated by UMI-ORM Cangjie Generator
 * Schema: {{schemaName}}
 * Table: {{tableName}}
 */

package {{schemaName}}.services

import umi.orm.*
import umi.orm.repositories.*
import {{schemaName}}.models.*
import std.unsafe.*
import std.types.*
import std.cj.*

public class {{className}} {
    // Repository instance
    private let repository: IGenericRepository<{{modelClass}}>

    // Constructor
    public init(databaseConnection: IDatabaseConnection) {
        self.repository = GenericRepository<{{modelClass}}>(connection: databaseConnection)
    }

{{crudMethods}}

{{queryMethods}}

    // Custom query with conditions
    public func findWhere(condition: String, parameters: Array<Any> = []): Array<{{modelClass}}> {
        return this.repository.findWhere(condition: condition, parameters: parameters)
    }

    // Count records
    public func count(): Int {
        return this.repository.count()
    }

    // Count with condition
    public func countWhere(condition: String, parameters: Array<Any> = []): Int {
        return this.repository.countWhere(condition: condition, parameters: parameters)
    }

    // Check if record exists
    public func exists(id: {{primaryKeyType}}): Bool {
        return this.repository.exists(id: id)
    }

    // Find with pagination
    public func findWithPagination(page: Int, pageSize: Int): PaginationResult<{{modelClass}}> {
        return this.repository.findWithPagination(page: page, pageSize: pageSize)
    }

    // Execute custom query
    public func executeQuery(query: String, parameters: Array<Any> = []): Array<{{modelClass}}> {
        return this.repository.executeQuery(query: query, parameters: parameters)
    }

    // Execute scalar query
    public func executeScalar(query: String, parameters: Array<Any> = []): Any? {
        return this.repository.executeScalar(query: query, parameters: parameters)
    }

    // Begin transaction
    public func beginTransaction() -> ITransaction {
        return this.repository.beginTransaction()
    }

    // Commit transaction
    public func commitTransaction(transaction: ITransaction) {
        this.repository.commitTransaction(transaction: transaction)
    }

    // Rollback transaction
    public func rollbackTransaction(transaction: ITransaction) {
        this.repository.rollbackTransaction(transaction: transaction)
    }
}
"""
    }
    
    // 默认DTO模板
    private func getDefaultDTOTemplate() -> String {
        return """
/*
 * {{className}} Data Transfer Object
 * 
 * Generated by UMI-ORM Cangjie Generator
 * Schema: {{schemaName}}
 * Table: {{tableName}}
 */

package {{schemaName}}.dto

import {{schemaName}}.models.*
import std.unsafe.*
import std.types.*
import std.cj.*

public class {{className}} {
{{fields}}

    // Default constructor
    public init() {
        // Initialize default values
    }

    // Parameterized constructor
    public init(
{{constructorParams}}
    ) {
{{constructorInit}}
    }

    // Convert from model
    public static func fromModel(model: {{modelClass}}): {{className}} {
        let dto = {{className}}()
{{fromModelMethods}}
        return dto
    }

    // Convert to model
    public func toModel(): {{modelClass}} {
        let model = {{modelClass}}()
{{toModelMethods}}
        return model
    }

    // Convert to string representation
    public func toString(): String {
        return "{{className}}()"
    }

    // Check equality
    public func equals(other: {{className}}): Bool {
        // Implement equality comparison based on business logic
        return true
    }

    // Generate hash code
    public func hashCode(): Int {
        // Implement hash code generation
        return 0
    }

    // Validate DTO
    public func validate() -> ValidationResult {
        let result = ValidationResult()
        
        // Add validation logic here
        
        return result
    }
}
"""
    }
}