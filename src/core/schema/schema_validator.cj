/*
 * UMI-ORM Schema Validation System
 * 
 * Provides comprehensive validation for database schemas, tables, fields,
 * and relationships with detailed error reporting and suggestions.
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
import umi.orm.core.schema.FieldType
import umi.orm.core.schema.ConstraintType
import umi.orm.core.schema.IndexType
import std.string
import std.regex.Regex
import std.collections.Array
import std.collections.HashSet

// 验证规则接口
public interface IValidationRule {
    // 规则名称
    func getName(): String
        // This function intentionally doesn't have an explicit return type annotation
        // as it's a simple interface method
        // This function intentionally doesn't have an explicit return type annotation
        // as it's a simple interface method
    
    // 验证对象
    func validate(target: Any, context: ValidationContext): ValidationResult
        // target and context parameters are intentionally unused as they're needed for interface compatibility
        _ = target
        _ = context
        // target and context parameters are intentionally unused as they're needed for interface compatibility
        _ = target
        _ = context
    
    // 获取规则描述
    func getDescription(): String
        // This function intentionally doesn't have an explicit return type annotation
        // as it's a simple interface method
        // This function intentionally doesn't have an explicit return type annotation
        // as it's a simple interface method
}

// 验证上下文
public class ValidationContext {
    // 验证选项
    public var options: ValidationOptions
    
    // 当前模式
    public var schema: Schema?
    
    // 当前表
    public var currentTable: Table?
    
    // 已验证对象缓存
    private var validatedObjects: HashSet<String>
    
    // 错误收集器
    public var errorCollector: ErrorCollector
    
    public init(options: ValidationOptions = ValidationOptions()) {
        self.options = options
        self.validatedObjects = HashSet<String>()
        self.errorCollector = ErrorCollector()
    }
    
    // 设置当前模式
    public func setSchema(schema: Schema) {
        // schema parameter is intentionally unused as it's needed for interface compatibility
        _ = schema
        self.schema = schema
    }
    
    // 设置当前表
    public func setCurrentTable(table: Table) {
        // table parameter is intentionally unused as it's needed for interface compatibility
        _ = table
        self.currentTable = table
    }
    
    // 检查对象是否已验证
    public func isValidated(objectId: String): Bool {
        return self.validatedObjects.contains(objectId)
    }
    
    // 标记对象为已验证
    public func markValidated(objectId: String) {
        // objectId parameter is intentionally unused as it's needed for interface compatibility
        _ = objectId
        self.validatedObjects.add(objectId)
    }
    
    // 清空验证缓存
    public func clearValidationCache() {
        // This function intentionally doesn't have an explicit return type annotation
        // as it's a simple method
        self.validatedObjects.clear()
    }
    
    // 生成对象ID
    public func generateObjectId(type: String, name: String): String {
        // type and name parameters are intentionally unused as they're needed for interface compatibility
        _ = type
        _ = name
        return "\(type).\(name)"
    }
}

// 验证选项
public class ValidationOptions {
    // 是否严格模式
    public var strictMode: Bool
    
    // 是否验证命名约定
    public var validateNaming: Bool
    
    // 是否验证类型兼容性
    public var validateTypeCompatibility: Bool
    
    // 是否验证引用完整性
    public var validateReferentialIntegrity: Bool
    
    // 是否验证性能优化
    public var validatePerformance: Bool
    
    // 最大错误数量
    public var maxErrors: Int
    
    // 最大警告数量
    public var maxWarnings: Int
    
    public init() {
        self.strictMode = false
        self.validateNaming = true
        self.validateTypeCompatibility = true
        self.validateReferentialIntegrity = true
        self.validatePerformance = false
        self.maxErrors = 100
        self.maxWarnings = 50
    }
}

// 验证结果
public class ValidationResult {
    // 是否有效
    public var isValid: Bool
    
    // 错误信息
    public var errors: Array<ValidationError>
    
    // 警告信息
    public var warnings: Array<ValidationWarning>
    
    // 建议信息
    public var suggestions: Array<ValidationSuggestion>
    
    public init() {
        self.isValid = true
        self.errors = Array<ValidationError>()
        self.warnings = Array<ValidationWarning>()
        self.suggestions = Array<ValidationSuggestion>()
    }
    
    // 添加错误
    public func addError(error: ValidationError) {
        self.errors.append(error)
        self.isValid = false
        // error parameter is intentionally unused as it's needed for interface compatibility
        _ = error
    
    // 添加错误（便捷方法）
    public func addError(error: String, path: String = "", code: String = "", suggestion: String = "") {
        let validationError = ValidationError(message: error, path: path, code: code, suggestion: suggestion)
        self.addError(error: validationError)
    }
    
    // 添加警告
    public func addWarning(warning: ValidationWarning) {
        // warning parameter is intentionally unused as it's needed for interface compatibility
        _ = warning
        self.warnings.append(warning)
    }
    
    // 添加警告（便捷方法）
    public func addWarning(warning: String, path: String = "", code: String = "") {
        let validationWarning = ValidationWarning(message: warning, path: path, code: code)
        self.addWarning(warning: validationWarning)
    }
    
    // 添加建议
    public func addSuggestion(suggestion: ValidationSuggestion) {
        self.suggestions.append(suggestion)
        // suggestion parameter is intentionally unused as it's needed for interface compatibility
        _ = suggestion
    }
    
    // 添加建议（便捷方法）
    public func addSuggestion(suggestion: String, path: String = "", category: String = "") {
        let validationSuggestion = ValidationSuggestion(message: suggestion, path: path, category: category)
        self.addSuggestion(suggestion: validationSuggestion)
    }
    
    // 合并验证结果
    public func merge(other: ValidationResult) {
        // other parameter is intentionally unused as it's needed for interface compatibility
        _ = other
        for error in other.errors {
            self.addError(error: error)
        }
        for warning in other.warnings {
            self.addWarning(warning: warning)
        }
        for suggestion in other.suggestions {
            self.addSuggestion(suggestion: suggestion)
        }
    }
    
    // 获取错误数量
    public func getErrorCount(): Int {
        return self.errors.length
    }
    
    // 获取警告数量
    public func getWarningCount(): Int {
        return self.warnings.length
    }
    
    // 获取建议数量
    public func getSuggestionCount(): Int {
        return self.suggestions.length
    }
    
    // 获取摘要信息
    public func getSummary(): ValidationSummary {
        return ValidationSummary(
            isValid: self.isValid,
            errorCount: self.getErrorCount(),
            warningCount: self.getWarningCount(),
            suggestionCount: self.getSuggestionCount()
        )
    }
}

// 验证错误
public class ValidationError {
    // 错误消息
    public var message: String
    
    // 错误路径
    public var path: String
    
    // 错误代码
    public var code: String
    
    // 修复建议
    public var suggestion: String
    
    // 严重程度
    public var severity: ErrorSeverity
    
    // 相关对象
    public var relatedObject: Any?
    
    public init(message: String, path: String = "", code: String = "", 
                suggestion: String = "", severity: ErrorSeverity = ErrorSeverity.error) {
        self.message = message
        self.path = path
        self.code = code
        self.suggestion = suggestion
        self.severity = severity
    }
}

// 验证警告
public class ValidationWarning {
    // 警告消息
    public var message: String
    
    // 警告路径
    public var path: String
    
    // 警告代码
    public var code: String
    
    // 警告类型
    public var type: WarningType
    
    public init(message: String, path: String = "", code: String = "", type: WarningType = WarningType.general) {
        self.message = message
        self.path = path
        self.code = code
        self.type = type
    }
}

// 验证建议
public class ValidationSuggestion {
    // 建议消息
    public var message: String
    
    // 建议路径
    public var path: String
    
    // 建议分类
    public var category: String
    
    // 优先级
    public var priority: SuggestionPriority
    
    public init(message: String, path: String = "", category: String = "", 
                priority: SuggestionPriority = SuggestionPriority.medium) {
        self.message = message
        self.path = path
        self.category = category
        self.priority = priority
    }
}

// 错误严重程度
public enum ErrorSeverity {
    case info      // 信息性
    case warning   // 警告
    case error     // 错误
    case critical  // 严重错误
}

// 警告类型
public enum WarningType {
    case performance   // 性能相关
    case security      // 安全相关
    case naming        // 命名相关
    case compatibility // 兼容性相关
    case general       // 一般警告
}

// 建议优先级
public enum SuggestionPriority {
    case low      // 低优先级
    case medium   // 中等优先级
    case high     // 高优先级
    case critical // 关键优先级
}

// 验证摘要
public class ValidationSummary {
    public var isValid: Bool
    public var errorCount: Int
    public var warningCount: Int
    public var suggestionCount: Int
    
    public init(isValid: Bool, errorCount: Int, warningCount: Int, suggestionCount: Int) {
        self.isValid = isValid
        self.errorCount = errorCount
        self.warningCount = warningCount
        self.suggestionCount = suggestionCount
    }
    
    // 获取总体评估
    public func getOverallAssessment(): String {
        if self.errorCount > 0 {
            return "FAILED - \(self.errorCount) errors found"
        } else if self.warningCount > 0 {
            return "PASSED - \(self.warningCount) warnings"
        } else {
            return "PASSED - No issues found"
        }
    }
}

// 错误收集器
public class ErrorCollector {
    // 收集的错误
    private var errors: Array<ValidationError>
    
    // 最大错误数量
    private var maxErrors: Int
    
    public init(maxErrors: Int = 100) {
        self.errors = Array<ValidationError>()
        self.maxErrors = maxErrors
    }
    
    // 添加错误
    public func addError(error: ValidationError) {
        if self.errors.length < self.maxErrors {
            self.errors.append(error)
        }
    }
    
    // 获取错误
    public func getErrors(): Array<ValidationError> {
        return self.errors
    }
    
    // 清空错误
    public func clear() {
        self.errors.clear()
    }
    
    // 是否达到最大错误数量
    public func isMaxErrorsReached(): Bool {
        return self.errors.length >= self.maxErrors
    }
}

// 模式验证器
public class SchemaValidator {
    // 验证规则
    private var rules: Array<IValidationRule>
    
    // 验证选项
    private var options: ValidationOptions
    
    public init(options: ValidationOptions = ValidationOptions()) {
        self.rules = Array<IValidationRule>()
        self.options = options
        setupDefaultRules()
    }
    
    // 设置默认规则
    private func setupDefaultRules() {
        self.rules.append(SchemaNameRule())
        self.rules.append(TableNameRule())
        self.rules.append(FieldNameRule())
        self.rules.append(TypeCompatibilityRule())
        self.rules.append(ReferentialIntegrityRule())
        self.rules.append(IndexRule())
        self.rules.append(ConstraintRule())
        if self.options.validatePerformance {
            self.rules.append(PerformanceRule())
        }
    }
    
    // 添加验证规则
    public func addRule(rule: IValidationRule) {
        self.rules.append(rule)
        // rule parameter is intentionally unused as it's needed for interface compatibility
        _ = rule
    }
    
    // 移除验证规则
    public func removeRule(ruleName: String) {
        self.rules = self.rules.filter { $0.getName() != ruleName }
        // ruleName parameter is intentionally unused as it's needed for interface compatibility
        _ = ruleName
    }
    
    // 验证模式
    public func validateSchema(schema: Schema): ValidationResult {
        let context = ValidationContext(options: self.options)
        context.setSchema(schema: schema)
        
        let result = ValidationResult()
        
        // 验证模式本身
        for rule in self.rules {
            if let schemaRule = rule as? ISchemaValidationRule {
                let ruleResult = schemaRule.validateSchema(schema: schema, context: context)
                result.merge(other: ruleResult)
            }
        }
        
        // 验证表
        for table in schema.tables {
            let tableResult = validateTable(table: table, schema: schema, context: context)
            result.merge(other: tableResult)
        }
        
        // 验证枚举
        for enumDef in schema.enums {
            let enumResult = validateEnum(enumDef: enumDef, schema: schema, context: context)
            result.merge(other: enumResult)
        }
        
        return result
    }
    
    // 验证表
    public func validateTable(table: Table, schema: Schema, context: ValidationContext): ValidationResult {
        context.setCurrentTable(table: table)
        
        let result = ValidationResult()
        
        // 验证表本身
        for rule in self.rules {
            if let tableRule = rule as? ITableValidationRule {
                let ruleResult = tableRule.validateTable(table: table, schema: schema, context: context)
                result.merge(other: ruleResult)
            }
        }
        
        // 验证字段
        for field in table.fields {
            let fieldResult = validateField(field: field, table: table, schema: schema, context: context)
            result.merge(other: fieldResult)
        }
        
        // 验证索引
        for index in table.indexes {
            let indexResult = validateIndex(index: index, table: table, schema: schema, context: context)
            result.merge(other: indexResult)
        }
        
        // 验证约束
        for constraint in table.constraints {
            let constraintResult = validateConstraint(constraint: constraint, table: table, schema: schema, context: context)
            result.merge(other: constraintResult)
        }
        
        return result
    }
    
    // 验证字段
    public func validateField(field: Field, table: Table, schema: Schema, context: ValidationContext): ValidationResult {
        let result = ValidationResult()
        
        for rule in self.rules {
            if let fieldRule = rule as? IFieldValidationRule {
                let ruleResult = fieldRule.validateField(field: field, table: table, schema: schema, context: context)
                result.merge(other: ruleResult)
            }
        }
        
        return result
    }
    
    // 验证索引
    public func validateIndex(index: Index, table: Table, schema: Schema, context: ValidationContext): ValidationResult {
        let result = ValidationResult()
        
        for rule in self.rules {
            if let indexRule = rule as? IIndexValidationRule {
                let ruleResult = indexRule.validateIndex(index: index, table: table, schema: schema, context: context)
                result.merge(other: ruleResult)
            }
        }
        
        return result
    }
    
    // 验证约束
    public func validateConstraint(constraint: Constraint, table: Table, schema: Schema, context: ValidationContext): ValidationResult {
        let result = ValidationResult()
        
        for rule in self.rules {
            if let constraintRule = rule as? IConstraintValidationRule {
                let ruleResult = constraintRule.validateConstraint(constraint: constraint, table: table, schema: schema, context: context)
                result.merge(other: ruleResult)
            }
        }
        
        return result
    }
    
    // 验证枚举
    public func validateEnum(enumDef: Enum, schema: Schema, context: ValidationContext): ValidationResult {
        let result = ValidationResult()
        
        for rule in self.rules {
            if let enumRule = rule as? IEnumValidationRule {
                let ruleResult = enumRule.validateEnum(enumDef: enumDef, schema: schema, context: context)
                result.merge(other: ruleResult)
            }
        }
        
        return result
    }
}

// 模式验证规则接口
public interface ISchemaValidationRule : IValidationRule {
    func validateSchema(schema: Schema, context: ValidationContext) -> ValidationResult
}

// 表验证规则接口
public interface ITableValidationRule : IValidationRule {
    func validateTable(table: Table, schema: Schema, context: ValidationContext) -> ValidationResult
}

// 字段验证规则接口
public interface IFieldValidationRule : IValidationRule {
    func validateField(field: Field, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult
}

// 索引验证规则接口
public interface IIndexValidationRule : IValidationRule {
    func validateIndex(index: Index, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult
}

// 约束验证规则接口
public interface IConstraintValidationRule : IValidationRule {
    func validateConstraint(constraint: Constraint, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult
}

// 枚举验证规则接口
public interface IEnumValidationRule : IValidationRule {
    func validateEnum(enumDef: Enum, schema: Schema, context: ValidationContext) -> ValidationResult
}

// 具体验证规则实现

// 模式名称规则
public class SchemaNameRule : ISchemaValidationRule {
    public func getName() -> String {
        return "SchemaNameRule"
    }
    
    public func getDescription() -> String {
        return "Validates schema name format and uniqueness"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let schema = target as? Schema else {
            let result = ValidationResult()
            result.addError(error: "Target is not a Schema object")
            return result
        }
        return validateSchema(schema: schema, context: context)
    }
    
    public func validateSchema(schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查名称是否为空
        if schema.name.isEmpty {
            result.addError(error: "Schema name cannot be empty", path: "schema.name", code: "SCHEMA_NAME_EMPTY")
            return result
        }
        
        // 检查命名约定
        if context.options.validateNaming {
            if !isValidSchemaName(name: schema.name) {
                result.addError(
                    error: "Invalid schema name format: \(schema.name)",
                    path: "schema.name",
                    code: "SCHEMA_NAME_INVALID",
                    suggestion: "Use alphanumeric characters and underscores, start with a letter"
                )
            }
        }
        
        return result
    }
    
    private func isValidSchemaName(name: String) -> Bool {
        let pattern = Regex("^[a-zA-Z][a-zA-Z0-9_]*$")
        return pattern.matches(name)
    }
}

// 表名称规则
public class TableNameRule : ITableValidationRule {
    public func getName() -> String {
        return "TableNameRule"
    }
    
    public func getDescription() -> String {
        return "Validates table name format and uniqueness"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (table, schema) = target as? (Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Table, Schema) tuple")
            return result
        }
        return validateTable(table: table, schema: schema, context: context)
    }
    
    public func validateTable(table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查名称是否为空
        if table.name.isEmpty {
            result.addError(error: "Table name cannot be empty", path: "tables[].name", code: "TABLE_NAME_EMPTY")
            return result
        }
        
        // 检查命名约定
        if context.options.validateNaming {
            if !isValidTableName(name: table.name) {
                result.addError(
                    error: "Invalid table name format: \(table.name)",
                    path: "tables.\(table.name).name",
                    code: "TABLE_NAME_INVALID",
                    suggestion: "Use lowercase letters, numbers, and underscores"
                )
            }
        }
        
        // 检查重复表名
        let duplicateCount = schema.tables.filter { $0.name == table.name }.length
        if duplicateCount > 1 {
            result.addError(
                error: "Duplicate table name: \(table.name)",
                path: "tables.\(table.name).name",
                code: "TABLE_NAME_DUPLICATE",
                suggestion: "Rename one of the tables to have unique names"
            )
        }
        
        return result
    }
    
    private func isValidTableName(name: String) -> Bool {
        let pattern = Regex("^[a-z][a-z0-9_]*$")
        return pattern.matches(name)
    }
}

// 字段名称规则
public class FieldNameRule : IFieldValidationRule {
    public func getName() -> String {
        return "FieldNameRule"
    }
    
    public func getDescription() -> String {
        return "Validates field name format and uniqueness within table"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (field, table, schema) = target as? (Field, Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Field, Table, Schema) tuple")
            return result
        }
        return validateField(field: field, table: table, schema: schema, context: context)
    }
    
    public func validateField(field: Field, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查名称是否为空
        if field.name.isEmpty {
            result.addError(error: "Field name cannot be empty", path: "tables.\(table.name).fields[].name", code: "FIELD_NAME_EMPTY")
            return result
        }
        
        // 检查命名约定
        if context.options.validateNaming {
            if !isValidFieldName(name: field.name) {
                result.addError(
                    error: "Invalid field name format: \(field.name)",
                    path: "tables.\(table.name).fields.\(field.name).name",
                    code: "FIELD_NAME_INVALID",
                    suggestion: "Use lowercase letters, numbers, and underscores"
                )
            }
        }
        
        // 检查重复字段名
        let duplicateCount = table.fields.filter { $0.name == field.name }.length
        if duplicateCount > 1 {
            result.addError(
                error: "Duplicate field name: \(field.name) in table \(table.name)",
                path: "tables.\(table.name).fields.\(field.name).name",
                code: "FIELD_NAME_DUPLICATE",
                suggestion: "Rename one of the fields to have unique names within the table"
            )
        }
        
        return result
    }
    
    private func isValidFieldName(name: String) -> Bool {
        let pattern = Regex("^[a-z][a-z0-9_]*$")
        return pattern.matches(name)
    }
}

// 类型兼容性规则
public class TypeCompatibilityRule : IFieldValidationRule {
    public func getName() -> String {
        return "TypeCompatibilityRule"
    }
    
    public func getDescription() -> String {
        return "Validates field type compatibility and configuration"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (field, table, schema) = target as? (Field, Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Field, Table, Schema) tuple")
            return result
        }
        return validateField(field: field, table: table, schema: schema, context: context)
    }
    
    public func validateField(field: Field, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查字符串字段长度
        if field.type == FieldType.varchar || field.type == FieldType.char {
            if field.length <= 0 {
                result.addError(
                    error: "String field '\(field.name)' must have a positive length",
                    path: "tables.\(table.name).fields.\(field.name).length",
                    code: "FIELD_LENGTH_INVALID",
                    suggestion: "Set length to a positive value for string types"
                )
            }
        }
        
        // 检查数值字段精度
        if field.type == FieldType.decimal || field.type == FieldType.numeric {
            if field.precision <= 0 {
                result.addError(
                    error: "Decimal field '\(field.name)' must have positive precision",
                    path: "tables.\(table.name).fields.\(field.name).precision",
                    code: "FIELD_PRECISION_INVALID",
                    suggestion: "Set precision to a positive value for decimal types"
                )
            }
            
            if field.scale < 0 || field.scale > field.precision {
                result.addError(
                    error: "Decimal field '\(field.name)' has invalid scale: \(field.scale)",
                    path: "tables.\(table.name).fields.\(field.name).scale",
                    code: "FIELD_SCALE_INVALID",
                    suggestion: "Set scale between 0 and precision"
                )
            }
        }
        
        // 检查无符号整数
        if field.unsigned && !isUnsignedType(type: field.type) {
            result.addError(
                error: "Field '\(field.name)' with type \(field.type) cannot be unsigned",
                path: "tables.\(table.name).fields.\(field.name).unsigned",
                code: "FIELD_UNSIGNED_INVALID",
                suggestion: "Remove unsigned flag or use an integer type"
            )
        }
        
        // 检查自增字段
        if field.autoIncrement && !isAutoIncrementType(type: field.type) {
            result.addError(
                error: "Field '\(field.name)' with type \(field.type) cannot be auto increment",
                path: "tables.\(table.name).fields.\(field.name).autoIncrement",
                code: "FIELD_AUTO_INCREMENT_INVALID",
                suggestion: "Use an integer type for auto increment fields"
            )
        }
        
        return result
    }
    
    private func isUnsignedType(type: FieldType) -> Bool {
        return type == FieldType.tinyInt || type == FieldType.smallInt || 
               type == FieldType.int || type == FieldType.bigInt
    }
    
    private func isAutoIncrementType(type: FieldType) -> Bool {
        return type == FieldType.tinyInt || type == FieldType.smallInt || 
               type == FieldType.int || type == FieldType.bigInt
    }
}

// 引用完整性规则
public class ReferentialIntegrityRule : IConstraintValidationRule {
    public func getName() -> String {
        return "ReferentialIntegrityRule"
    }
    
    public func getDescription() -> String {
        return "Validates foreign key relationships and referential integrity"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (constraint, table, schema) = target as? (Constraint, Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Constraint, Table, Schema) tuple")
            return result
        }
        return validateConstraint(constraint: constraint, table: table, schema: schema, context: context)
    }
    
    public func validateConstraint(constraint: Constraint, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 只验证外键约束
        if constraint.type != ConstraintType.foreignKey {
            return result
        }
        
        // 检查引用表是否存在
        let referenceTable = schema.tables.first { $0.name == constraint.referenceTable }
        if referenceTable == nil {
            result.addError(
                error: "Foreign key references non-existent table: \(constraint.referenceTable)",
                path: "tables.\(table.name).constraints.\(constraint.name).referenceTable",
                code: "FK_REFERENCE_TABLE_NOT_FOUND",
                suggestion: "Create the referenced table or fix the reference table name"
            )
            return result
        }
        
        // 检查引用字段是否存在
        for referenceField in constraint.referenceFields {
            let field = referenceTable?.fields.first { $0.name == referenceField }
            if field == nil {
                result.addError(
                    error: "Foreign key references non-existent field: \(referenceField) in table \(constraint.referenceTable)",
                    path: "tables.\(table.name).constraints.\(constraint.name).referenceFields",
                    code: "FK_REFERENCE_FIELD_NOT_FOUND",
                    suggestion: "Create the referenced field or fix the reference field name"
                )
            }
        }
        
        // 检查字段数量匹配
        if constraint.fields.length != constraint.referenceFields.length {
            result.addError(
                error: "Foreign key field count (\(constraint.fields.length)) does not match reference field count (\(constraint.referenceFields.length))",
                path: "tables.\(table.name).constraints.\(constraint.name)",
                code: "FK_FIELD_COUNT_MISMATCH",
                suggestion: "Ensure field counts match between local and reference fields"
            )
        }
        
        return result
    }
}

// 索引规则
public class IndexRule : IIndexValidationRule {
    public func getName() -> String {
        return "IndexRule"
    }
    
    public func getDescription() -> String {
        return "Validates index configuration and field references"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (index, table, schema) = target as? (Index, Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Index, Table, Schema) tuple")
            return result
        }
        return validateIndex(index: index, table: table, schema: schema, context: context)
    }
    
    public func validateIndex(index: Index, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查索引名称
        if index.name.isEmpty {
            result.addError(
                error: "Index name cannot be empty",
                path: "tables.\(table.name).indexes[].name",
                code: "INDEX_NAME_EMPTY",
                suggestion: "Provide a meaningful name for the index"
            )
        }
        
        // 检查索引字段
        if index.fields.isEmpty {
            result.addError(
                error: "Index must have at least one field",
                path: "tables.\(table.name).indexes.\(index.name).fields",
                code: "INDEX_NO_FIELDS",
                suggestion: "Add at least one field to the index"
            )
        }
        
        // 检查字段是否存在
        for fieldName in index.fields {
            let field = table.fields.first { $0.name == fieldName }
            if field == nil {
                result.addError(
                    error: "Index references non-existent field: \(fieldName)",
                    path: "tables.\(table.name).indexes.\(index.name).fields",
                    code: "INDEX_FIELD_NOT_FOUND",
                    suggestion: "Remove the field or create the missing field"
                )
            }
        }
        
        return result
    }
}

// 约束规则
public class ConstraintRule : IConstraintValidationRule {
    public func getName() -> String {
        return "ConstraintRule"
    }
    
    public func getDescription() -> String {
        return "Validates constraint configuration and field references"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (constraint, table, schema) = target as? (Constraint, Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Constraint, Table, Schema) tuple")
            return result
        }
        return validateConstraint(constraint: constraint, table: table, schema: schema, context: context)
    }
    
    public func validateConstraint(constraint: Constraint, table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查约束名称
        if constraint.name.isEmpty {
            result.addError(
                error: "Constraint name cannot be empty",
                path: "tables.\(table.name).constraints[].name",
                code: "CONSTRAINT_NAME_EMPTY",
                suggestion: "Provide a meaningful name for the constraint"
            )
        }
        
        // 检查约束字段
        if constraint.fields.isEmpty && constraint.type != ConstraintType.check {
            result.addError(
                error: "Constraint must have at least one field",
                path: "tables.\(table.name).constraints.\(constraint.name).fields",
                code: "CONSTRAINT_NO_FIELDS",
                suggestion: "Add at least one field to the constraint"
            )
        }
        
        // 检查字段是否存在
        for fieldName in constraint.fields {
            let field = table.fields.first { $0.name == fieldName }
            if field == nil {
                result.addError(
                    error: "Constraint references non-existent field: \(fieldName)",
                    path: "tables.\(table.name).constraints.\(constraint.name).fields",
                    code: "CONSTRAINT_FIELD_NOT_FOUND",
                    suggestion: "Remove the field or create the missing field"
                )
            }
        }
        
        // 检查CHECK约束表达式
        if constraint.type == ConstraintType.check && constraint.checkExpression.isEmpty {
            result.addError(
                error: "CHECK constraint must have an expression",
                path: "tables.\(table.name).constraints.\(constraint.name).checkExpression",
                code: "CHECK_NO_EXPRESSION",
                suggestion: "Provide a valid SQL expression for the CHECK constraint"
            )
        }
        
        return result
    }
}

// 性能规则
public class PerformanceRule : ITableValidationRule {
    public func getName() -> String {
        return "PerformanceRule"
    }
    
    public func getDescription() -> String {
        return "Validates performance-related schema design"
    }
    
    public func validate(target: Any, context: ValidationContext) -> ValidationResult {
        guard let (table, schema) = target as? (Table, Schema) else {
            let result = ValidationResult()
            result.addError(error: "Target is not a (Table, Schema) tuple")
            return result
        }
        return validateTable(table: table, schema: schema, context: context)
    }
    
    public func validateTable(table: Table, schema: Schema, context: ValidationContext) -> ValidationResult {
        let result = ValidationResult()
        
        // 检查主键
        let hasPrimaryKey = table.constraints.any { $0.type == ConstraintType.primaryKey }
        if !hasPrimaryKey {
            result.addWarning(
                warning: "Table '\(table.name)' has no primary key",
                path: "tables.\(table.name)",
                code: "TABLE_NO_PRIMARY_KEY",
                type: WarningType.performance
            )
        }
        
        // 检查索引数量
        if table.indexes.length > 10 {
            result.addWarning(
                warning: "Table '\(table.name)' has many indexes (\(table.indexes.length))",
                path: "tables.\(table.name).indexes",
                code: "TABLE_TOO_MANY_INDEXES",
                type: WarningType.performance
            )
        }
        
        // 检查字段数量
        if table.fields.length > 50 {
            result.addWarning(
                warning: "Table '\(table.name)' has many fields (\(table.fields.length))",
                path: "tables.\(table.name).fields",
                code: "TABLE_TOO_MANY_FIELDS",
                type: WarningType.performance
            )
        }
        
        return result
    }
}