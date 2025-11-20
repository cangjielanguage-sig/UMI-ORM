/*
 * UMI-ORM TypeScript Code Generator
 * 
 * Generates type-safe TypeScript code from database schemas for models,
 * services, and interfaces with proper typing and patterns.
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

// TypeScript代码生成器
public class TypeScriptCodeGenerator : ICodeGenerator {
    // 生成器信息
    private let info: GeneratorInfo
    
    // 模板引擎
    private let templateEngine: TemplateEngine
    
    // 代码生成配置
    private var config: CodeGenerationConfig
    
    public init(config: CodeGenerationConfig = CodeGenerationConfig("")) {
        self.config = config
        self.info = GeneratorInfo(
            name: "TypeScript ORM Generator",
            targetLanguage: "typescript",
            supportedVersions: ["4.5", "4.6", "4.7", "4.8", "5.0"],
            fileExtension: "ts",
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
        variables.set(key: "className", value: toPascalCase(text: table.name))
        variables.set(key: "tableName", value: table.name)
        variables.set(key: "schemaName", value: schema.name)
        variables.set(key: "tableComment", value: table.comment)
        
        // 字段信息
        var fields = Array<String>()
        var constructorParams = Array<String>()
        var constructorInit = Array<String>()
        var validationMethods = Array<String>()
        var interfaces = Array<String>()
        
        for field in table.fields {
            let fieldName = toCamelCase(text: field.name)
            let fieldType = getTypeScriptType(fieldType: field.type, nullable: field.nullable)
            let dbColumnName = field.name
            
            // 接口字段
            interfaces.append("  /** \(field.comment) */")
            if field.nullable {
                interfaces.append("  \(fieldName)?: \(fieldType);")
            } else {
                interfaces.append("  \(fieldName): \(fieldType);")
            }
            
            // 字段声明（带装饰器）
            fields.append("  /** \(field.comment) */")
            fields.append("  @Column({ name: \"\(dbColumnName)\" })")
            if field.nullable {
                fields.append("  private _\(fieldName): \(fieldType) | undefined;")
            } else {
                fields.append("  private _\(fieldName): \(fieldType);")
            }
            fields.append("")
            
            // 构造函数参数
            let paramType = getTypeScriptType(fieldType: field.type, nullable: true)
            if field.nullable {
                constructorParams.append("    \(fieldName)?: \(paramType)")
                constructorInit.append("    this._\(fieldName) = \(fieldName);")
            } else {
                constructorParams.append("    \(fieldName): \(paramType)")
                constructorInit.append("    this._\(fieldName) = \(fieldName) ?? \(getDefaultValue(field: field));")
            }
            
            // Getter/Setter
            fields.append("  /** Get \(field.name) */")
            fields.append("  get \(fieldName)(): \(fieldType) {")
            fields.append("    return this._\(fieldName)!;")
            fields.append("  }")
            fields.append("")
            
            fields.append("  /** Set \(field.name) */")
            fields.append("  set \(fieldName)(value: \(fieldType)) {")
            if !field.nullable {
                fields.append("    if (value === undefined || value === null) {")
                fields.append("      throw new ValidationError('Field \(fieldName) cannot be null');")
                fields.append("    }")
            }
            fields.append("    this._\(fieldName) = value;")
            fields.append("  }")
            fields.append("")
            
            // 验证方法
            if !field.nullable {
                validationMethods.append("    if (this._\(fieldName) === undefined || this._\(fieldName) === null) {")
                validationMethods.append("      errors.push('Field \(fieldName) cannot be null');")
                validationMethods.append("    }")
            }
            
            if field.type == FieldType.varchar && field.length > 0 {
                validationMethods.append("    if (this._\(fieldName) && this._\(fieldName).length > \(field.length)) {")
                validationMethods.append("      errors.push('Field \(fieldName) exceeds maximum length of \(field.length)');")
                validationMethods.append("    }")
            }
        }
        
        variables.set(key: "interfaceFields", value: interfaces.join("\n"))
        variables.set(key: "fields", value: fields.join("\n"))
        variables.set(key: "constructorParams", value: constructorParams.join("\n"))
        variables.set(key: "constructorInit", value: constructorInit.join("\n"))
        variables.set(key: "validationMethods", value: validationMethods.join("\n"))
        
        // 主键信息
        let primaryKeyConstraint = table.constraints.first { $0.type == ConstraintType.primaryKey }
        if let pk = primaryKeyConstraint, !pk.fields.isEmpty {
            let pkField = pk.fields[0]
            let pkFieldName = toCamelCase(text: pkField)
            variables.set(key: "primaryKeyField", value: pkFieldName)
            variables.set(key: "primaryKeyType", value: getTypeScriptType(fieldType: getFieldType(table: table, field: pkField), nullable: false))
        }
        
        // 关系信息
        var relationships = Array<String>()
        for relationship in table.relationships {
            if relationship.type == RelationshipType.oneToMany {
                let targetClass = toPascalCase(text: relationship.targetTable)
                let propertyName = toCamelCase(text: relationship.targetTable) + "s"
                relationships.append("  /** One-to-many relationship with \(targetClass) */")
                relationships.append("  @OneToMany({ targetEntity: () => \(targetClass) })")
                relationships.append("  private _\(propertyName): \(targetClass)[] = [];")
                relationships.append("")
                
                relationships.append("  /** Get \(propertyName) */")
                relationships.append("  get \(propertyName)(): \(targetClass)[] {")
                relationships.append("    return this._\(propertyName);")
                relationships.append("  }")
                relationships.append("")
            }
        }
        variables.set(key: "relationships", value: relationships.join("\n"))
        
        return variables
    }
    
    // 创建服务模板变量
    private func createServiceVariables(schema: Schema, table: Table): String {
        let variables = TemplateVariables()
        let className = toPascalCase(text: table.name)
        let modelClass = className
        
        // 基本信息
        variables.set(key: "className", value: className + "Service")
        variables.set(key: "modelClass", value: modelClass)
        variables.set(key: "interfaceName", value: "I" + className)
        variables.set(key: "tableName", value: table.name)
        variables.set(key: "schemaName", value: schema.name)
        
        // 主键信息
        let primaryKeyConstraint = table.constraints.first { $0.type == ConstraintType.primaryKey }
        if let pk = primaryKeyConstraint, !pk.fields.isEmpty {
            let pkField = pk.fields[0]
            let pkFieldName = toCamelCase(text: pkField)
            let pkType = getTypeScriptType(fieldType: getFieldType(table: table, field: pkField), nullable: false)
            variables.set(key: "primaryKeyField", value: pkFieldName)
            variables.set(key: "primaryKeyType", value: pkType)
        }
        
        // 查询字段
        var queryMethods = Array<String>()
        for field in table.fields {
            let fieldName = toCamelCase(text: field.name)
            let fieldType = getTypeScriptType(fieldType: field.type, nullable: field.nullable)
            let methodName = "findBy" + toPascalCase(text: fieldName)
            
            queryMethods.append("  /** Find by \(field.name) */")
            queryMethods.append("  async \(methodName)(\(fieldName): \(fieldType)): Promise<\(modelClass) | null> {")
            queryMethods.append("    return this.repository.findOneWhere('\(field.name) = ?', [\(fieldName)]);")
            queryMethods.append("  }")
            queryMethods.append("")
        }
        variables.set(key: "queryMethods", value: queryMethods.join("\n"))
        
        // CRUD方法
        var crudMethods = Array<String>()
        
        // Create
        crudMethods.append("  /** Create new record */")
        crudMethods.append("  async create(entity: Omit<\(modelClass), 'id'>): Promise<\(modelClass)> {")
        crudMethods.append("    await entity.validate();")
        crudMethods.append("    return this.repository.save(entity);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        // Read
        crudMethods.append("  /** Read by ID */")
        crudMethods.append("  async findById(id: {{primaryKeyType}}): Promise<\(modelClass) | null> {")
        crudMethods.append("    return this.repository.findById(id);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        crudMethods.append("  /** Read all records */")
        crudMethods.append("  async findAll(): Promise<\(modelClass)[]> {")
        crudMethods.append("    return this.repository.findAll();")
        crudMethods.append("  }")
        crudMethods.append("")
        
        // Update
        crudMethods.append("  /** Update existing record */")
        crudMethods.append("  async update(entity: \(modelClass)): Promise<\(modelClass)> {")
        crudMethods.append("    await entity.validate();")
        crudMethods.append("    return this.repository.update(entity);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        // Delete
        crudMethods.append("  /** Delete by ID */")
        crudMethods.append("  async deleteById(id: {{primaryKeyType}}): Promise<boolean> {")
        crudMethods.append("    return this.repository.deleteById(id);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        // Batch operations
        crudMethods.append("  /** Batch create */")
        crudMethods.append("  async createBatch(entities: Omit<\(modelClass), 'id'>[]): Promise<\(modelClass)[]> {")
        crudMethods.append("    for (const entity of entities) {")
        crudMethods.append("      await entity.validate();")
        crudMethods.append("    }")
        crudMethods.append("    return this.repository.saveBatch(entities);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        crudMethods.append("  /** Batch update */")
        crudMethods.append("  async updateBatch(entities: \(modelClass)[]): Promise<\(modelClass)[]> {")
        crudMethods.append("    for (const entity of entities) {")
        crudMethods.append("      await entity.validate();")
        crudMethods.append("    }")
        crudMethods.append("    return this.repository.updateBatch(entities);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        crudMethods.append("  /** Batch delete */")
        crudMethods.append("  async deleteBatch(ids: {{primaryKeyType}}[]): Promise<boolean> {")
        crudMethods.append("    return this.repository.deleteBatch(ids);")
        crudMethods.append("  }")
        crudMethods.append("")
        
        variables.set(key: "crudMethods", value: crudMethods.join("\n"))
        
        return variables
    }
    
    // 创建DTO模板变量
    private func createDTOVariables(schema: Schema, table: Table): String {
        let variables = TemplateVariables()
        let className = toPascalCase(text: table.name)
        
        // 基本信息
        variables.set(key: "className", value: className + "DTO")
        variables.set(key: "modelClass", value: className)
        variables.set(key: "interfaceName", value: "I" + className + "DTO")
        variables.set(key: "tableName", value: table.name)
        
        // 字段信息
        var interfaceFields = Array<String>()
        var fields = Array<String>()
        var constructorParams = Array<String>()
        var constructorInit = Array<String>()
        var fromModelMethods = Array<String>()
        var toModelMethods = Array<String>()
        
        for field in table.fields {
            let fieldName = toCamelCase(text: field.name)
            let fieldType = getTypeScriptType(fieldType: field.type, nullable: field.nullable)
            
            // 接口字段
            interfaceFields.append("  /** \(field.comment) */")
            if field.nullable {
                interfaceFields.append("  \(fieldName)?: \(fieldType);")
            } else {
                interfaceFields.append("  \(fieldName): \(fieldType);")
            }
            
            // 字段声明
            fields.append("  /** \(field.comment) */")
            if field.nullable {
                fields.append("  public \(fieldName)?: \(fieldType);")
            } else {
                fields.append("  public \(fieldName): \(fieldType);")
            }
            fields.append("")
            
            // 构造函数参数
            let paramType = getTypeScriptType(fieldType: field.type, nullable: true)
            constructorParams.append("    \(fieldName)?: \(paramType)")
            constructorInit.append("    this.\(fieldName) = \(fieldName) ?? \(getDefaultValue(field: field));")
            
            // 模型转换方法
            fromModelMethods.append("    dto.\(fieldName) = entity.\(fieldName);")
            toModelMethods.append("    entity.\(fieldName) = dto.\(fieldName);")
        }
        
        variables.set(key: "interfaceFields", value: interfaceFields.join("\n"))
        variables.set(key: "fields", value: fields.join("\n"))
        variables.set(key: "constructorParams", value: constructorParams.join("\n"))
        variables.set(key: "constructorInit", value: constructorInit.join("\n"))
        variables.set(key: "fromModelMethods", value: fromModelMethods.join("\n"))
        variables.set(key: "toModelMethods", value: toModelMethods.join("\n"))
        
        return variables
    }
    
    // 获取TypeScript类型
    private func getTypeScriptType(fieldType: FieldType, nullable: Bool) -> String {
        let baseType = match fieldType {
            case FieldType.tinyInt, FieldType.smallInt, FieldType.int => "number"
            case FieldType.bigInt => "bigint"
            case FieldType.float, FieldType.double, FieldType.decimal, FieldType.numeric => "number"
            case FieldType.char, FieldType.varchar, FieldType.text => "string"
            case FieldType.boolean => "boolean"
            case FieldType.date, FieldType.datetime, FieldType.timestamp => "Date"
            case FieldType.time => "string"
            case FieldType.json => "object"
            case FieldType.uuid => "string"
            case FieldType.binary => "Buffer"
            case _ => "string"
        }
        
        if nullable {
            return baseType + " | null | undefined"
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
            if isNumericType(fieldType: field.type) {
                return defaultValue
            } else {
                return "\"\(defaultValue)\""
            }
        }
        
        if field.nullable {
            return "null"
        }
        
        return match field.type {
            case FieldType.tinyInt, FieldType.smallInt, FieldType.int, FieldType.bigInt => "0"
            case FieldType.bigInt => "0n"
            case FieldType.float, FieldType.double, FieldType.decimal, FieldType.numeric => "0"
            case FieldType.char, FieldType.varchar, FieldType.text => "\"\""
            case FieldType.boolean => "false"
            case FieldType.date, FieldType.datetime, FieldType.timestamp => "new Date()"
            case FieldType.time => "\"00:00:00\""
            case FieldType.json => "{}"
            case FieldType.uuid => "\"00000000-0000-0000-0000-000000000000\""
            case FieldType.binary => "Buffer.alloc(0)"
            case _ => "\"\""
        }
    }
    
    // 检查是否为数字类型
    private func isNumericType(fieldType: FieldType) -> Bool {
        return fieldType == FieldType.tinyInt || fieldType == FieldType.smallInt || 
               fieldType == FieldType.int || fieldType == FieldType.bigInt ||
               fieldType == FieldType.float || fieldType == FieldType.double
    }
    
    // 转换为PascalCase
    private func toPascalCase(text: String) -> String {
        let words = text.split(keepEmpty: false) { char => 
            char == '_' || char == '-' || char == ' ' 
        }
        var result = String()
        for word in words {
            if !word.isEmpty {
                result.append(word.first.upper())
                if word.length > 1 {
                    result.append(word.substring(start: 1).lower())
                }
            }
        }
        return result
    }
    
    // 转换为camelCase
    private func toCamelCase(text: String) -> String {
        let pascal = toPascalCase(text: text)
        if pascal.isEmpty {
            return pascal
        }
        return pascal.first.lower() + pascal.substring(start: 1)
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
/**
 * {{className}} Model
 * 
 * Generated by UMI-ORM TypeScript Generator
 * Schema: {{schemaName}}
 * Table: {{tableName}}
 * {{tableComment}}
 */

import { Entity, Column, OneToMany, OrmEntity } from 'umi-orm';
import { ValidationError } from 'umi-orm-errors';

export interface I{{className}} {
{{interfaceFields}}
}

@Entity({ tableName: '{{tableName}}' })
export class {{className}} implements I{{className}} {
{{fields}}
{{relationships}}

  /**
   * Default constructor
   */
  constructor() {
    // Initialize with default values
  }

  /**
   * Parameterized constructor
   */
  constructor({
{{constructorParams}}
  }) {
{{constructorInit}}
  }

  /**
   * Validate entity
   */
  async validate(): Promise<void> {
    const errors: string[] = [];
    
{{validationMethods}}

    if (errors.length > 0) {
      throw new ValidationError(errors.join(', '));
    }
  }

  /**
   * Get primary key value
   */
  getId(): {{primaryKeyType}} {
    return this.{{primaryKeyField}};
  }

  /**
   * Set primary key value
   */
  setId(id: {{primaryKeyType}}): void {
    this.{{primaryKeyField}} = id;
  }

  /**
   * Convert to JSON
   */
  toJSON(): I{{className}} {
    return {
{{interfaceFields}}
    };
  }

  /**
   * Create from JSON
   */
  static fromJSON(json: any): {{className}} {
    const entity = new {{className}}();
    Object.assign(entity, json);
    return entity;
  }

  /**
   * Convert to string representation
   */
  toString(): string {
    return `{{className}}(id: ${this.getId()})`;
  }

  /**
   * Check equality
   */
  equals(other: {{className}}): boolean {
    return this.getId() === other.getId();
  }
}
"""
    }
    
    // 默认服务模板
    private func getDefaultServiceTemplate() -> String {
        return """
/**
 * {{className}} Service
 * 
 * Generated by UMI-ORM TypeScript Generator
 * Schema: {{schemaName}}
 * Table: {{tableName}}
 */

import { Repository, IGenericRepository, Transaction } from 'umi-orm';
import { {{modelClass}} } from '../models/{{modelClass}}';
import { I{{modelClass}} } from '../models/{{modelClass}}';

export class {{className}} {
  private repository: IGenericRepository<{{modelClass}}>;

  /**
   * Constructor
   */
  constructor(repository: IGenericRepository<{{modelClass}}>) {
    this.repository = repository;
  }

{{crudMethods}}

{{queryMethods}}

  /**
   * Find with conditions
   */
  async findWhere(condition: string, parameters: any[] = []): Promise<{{modelClass}}[]> {
    return this.repository.findWhere(condition, parameters);
  }

  /**
   * Find one with conditions
   */
  async findOneWhere(condition: string, parameters: any[] = []): Promise<{{modelClass}} | null> {
    return this.repository.findOneWhere(condition, parameters);
  }

  /**
   * Count records
   */
  async count(): Promise<number> {
    return this.repository.count();
  }

  /**
   * Count with conditions
   */
  async countWhere(condition: string, parameters: any[] = []): Promise<number> {
    return this.repository.countWhere(condition, parameters);
  }

  /**
   * Check if record exists
   */
  async exists(id: {{primaryKeyType}}): Promise<boolean> {
    return this.repository.exists(id);
  }

  /**
   * Find with pagination
   */
  async findWithPagination(page: number, pageSize: number): Promise<{
    data: {{modelClass}}[];
    total: number;
    page: number;
    pageSize: number;
    totalPages: number;
  }> {
    return this.repository.findWithPagination(page, pageSize);
  }

  /**
   * Execute custom query
   */
  async executeQuery<T = any>(query: string, parameters: any[] = []): Promise<T[]> {
    return this.repository.executeQuery<T>(query, parameters);
  }

  /**
   * Execute scalar query
   */
  async executeScalar<T = any>(query: string, parameters: any[] = []): Promise<T | null> {
    return this.repository.executeScalar<T>(query, parameters);
  }

  /**
   * Begin transaction
   */
  async beginTransaction(): Promise<Transaction> {
    return this.repository.beginTransaction();
  }

  /**
   * Execute with transaction
   */
  async executeWithTransaction<T>(
    operation: (transaction: Transaction) => Promise<T>
  ): Promise<T> {
    const transaction = await this.beginTransaction();
    try {
      const result = await operation(transaction);
      await transaction.commit();
      return result;
    } catch (error) {
      await transaction.rollback();
      throw error;
    }
  }

  /**
   * Bulk operations with transaction
   */
  async bulkCreate(entities: Omit<I{{modelClass}}, 'id'>[]): Promise<{{modelClass}}[]> {
    return this.executeWithTransaction(async (transaction) => {
      const results: {{modelClass}}[] = [];
      for (const entity of entities) {
        const result = await this.create(entity);
        results.push(result);
      }
      return results;
    });
  }

  /**
   * Bulk update with transaction
   */
  async bulkUpdate(entities: {{modelClass}}[]): Promise<{{modelClass}}[]> {
    return this.executeWithTransaction(async (transaction) => {
      const results: {{modelClass}}[] = [];
      for (const entity of entities) {
        const result = await this.update(entity);
        results.push(result);
      }
      return results;
    });
  }
}
"""
    }
    
    // 默认DTO模板
    private func getDefaultDTOTemplate() -> String {
        return """
/**
 * {{className}} Data Transfer Object
 * 
 * Generated by UMI-ORM TypeScript Generator
 * Schema: {{schemaName}}
 * Table: {{tableName}}
 */

import { {{modelClass}} } from '../models/{{modelClass}}';

export interface I{{className}} {
{{interfaceFields}}
}

export class {{className}} implements I{{className}} {
{{fields}}

  /**
   * Default constructor
   */
  constructor() {
    // Initialize with default values
  }

  /**
   * Parameterized constructor
   */
  constructor({
{{constructorParams}}
  }) {
{{constructorInit}}
  }

  /**
   * Convert from model
   */
  static fromModel(entity: {{modelClass}}): {{className}} {
    const dto = new {{className}}();
{{fromModelMethods}}
    return dto;
  }

  /**
   * Convert to model
   */
  toModel(): {{modelClass}} {
    const entity = new {{modelClass}}();
{{toModelMethods}}
    return entity;
  }

  /**
   * Convert to JSON
   */
  toJSON(): I{{className}} {
    return {
{{interfaceFields}}
    };
  }

  /**
   * Create from JSON
   */
  static fromJSON(json: any): {{className}} {
    const dto = new {{className}}();
    Object.assign(dto, json);
    return dto;
  }

  /**
   * Convert to string representation
   */
  toString(): string {
    return `{{className}}(${JSON.stringify(this.toJSON())})`;
  }

  /**
   * Check equality
   */
  equals(other: {{className}}): boolean {
    // Implement equality comparison based on business logic
    return JSON.stringify(this.toJSON()) === JSON.stringify(other.toJSON());
  }

  /**
   * Validate DTO
   */
  validate(): ValidationResult {
    const result: ValidationResult = {
      isValid: true,
      errors: [],
      warnings: []
    };
    
    // Add validation logic here
    
    return result;
  }

  /**
   * Clone DTO
   */
  clone(): {{className}} {
    return {{className}}.fromJSON(this.toJSON());
  }
}

/**
 * Validation result interface
 */
export interface ValidationResult {
  isValid: boolean;
  errors: string[];
  warnings: string[];
}
"""
    }
}