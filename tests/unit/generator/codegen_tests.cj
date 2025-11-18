/*
 * UMI-ORM Unit Tests for Code Generation
 * 
 * Comprehensive unit tests for code generation engine and language generators.
 */

package tests.unit.generator

import std.unsafe.*
import std.unsafe.*
import std.types.*
import std.cj.*
import std.test.*
import umi.orm.core.schema.*
import umi.orm.core.codegen.*
import std.string.*

// Code Generation测试�?public class CodeGenTests {
    // 测试代码生成引擎
    @Test
    public func testCodeGenerationEngine() {
        let engine = CodeGenerationEngine()
        
        // 创建测试模式
        let schema = createTestSchema()
        
        // 注册生成�?        let cangjieGenerator = CangjieCodeGenerator()
        let typescriptGenerator = TypeScriptCodeGenerator()
        
        engine.registerGenerator(language: "cangjie", generator: cangjieGenerator)
        engine.registerGenerator(language: "typescript", generator: typescriptGenerator)
        
        // 验证生成器注�?        assertNotNull(engine.getGenerator(language: "cangjie"), message: "Should find Cangjie generator")
        assertNotNull(engine.getGenerator(language: "typescript"), message: "Should find TypeScript generator")
        
        // 测试代码生成
        let cangjieResult = engine.generateCode(schema: schema, language: "cangjie")
        assertTrue(cangjieResult.isSuccess, message: "Cangjie code generation should succeed")
        assertTrue(cangjieResult.getGeneratedFiles().length > 0, message: "Should generate Cangjie files")
        
        let typescriptResult = engine.generateCode(schema: schema, language: "typescript")
        assertTrue(typescriptResult.isSuccess, message: "TypeScript code generation should succeed")
        assertTrue(typescriptResult.getGeneratedFiles().length > 0, message: "Should generate TypeScript files")
    }
    
    // 测试Cangjie代码生成�?    @Test
    public func testCangjieCodeGenerator() {
        let generator = CangjieCodeGenerator()
        let info = generator.getGeneratorInfo()
        
        // 验证生成器信�?        assertEqual(expected: "Cangjie ORM Generator", actual: info.name, message: "Generator name should match")
        assertEqual(expected: "cangjie", actual: info.targetLanguage, message: "Target language should match")
        assertTrue(info.supportedVersions.contains("0.53.4"), message: "Should support Cangjie 0.53.4")
        assertEqual(expected: "cj", actual: info.fileExtension, message: "File extension should be cj")
        
        // 测试代码生成
        let schema = createTestSchema()
        let result = generator.generateModel(schema: schema, table: schema.tables[0])
        
        assertTrue(result.contains("class UsersModel"), message: "Should generate model class")
        assertTrue(result.contains("@OrmEntity"), message: "Should include entity annotation")
        assertTrue(result.contains("public var id: Int64"), message: "Should include primary key field")
        assertTrue(result.contains("public var username: String"), message: "Should include username field")
    }
    
    // 测试TypeScript代码生成�?    @Test
    public func testTypeScriptCodeGenerator() {
        let generator = TypeScriptCodeGenerator()
        let info = generator.getGeneratorInfo()
        
        // 验证生成器信�?        assertEqual(expected: "TypeScript ORM Generator", actual: info.name, message: "Generator name should match")
        assertEqual(expected: "typescript", actual: info.targetLanguage, message: "Target language should match")
        assertTrue(info.supportedVersions.contains("4.5"), message: "Should support TypeScript 4.5")
        assertEqual(expected: "ts", actual: info.fileExtension, message: "File extension should be ts")
        
        // 测试代码生成
        let schema = createTestSchema()
        let result = generator.generateModel(schema: schema, table: schema.tables[0])
        
        assertTrue(result.contains("export class Users"), message: "Should export model class")
        assertTrue(result.contains("id: bigint"), message: "Should include primary key field")
        assertTrue(result.contains("username: string"), message: "Should include username field")
        assertTrue(result.contains("constructor"), message: "Should include constructor")
    }
    
    // 测试模板系统
    @Test
    public func testTemplateEngine() {
        let engine = TemplateEngine()
        let variables = TemplateVariables()
        
        // 设置测试变量
        variables.set(key: "className", value: "UserModel")
        variables.set(key: "tableName", value: "users")
        variables.set(key: "fields", value: "id: Int64\n  username: String")
        
        // 加载模板
        let template = """
export class {{className}} {
  constructor() {
    // Initialize
  }
  
{{fields}}
}
"""
        engine.loadTemplate(name: "test", template: template)
        
        // 测试变量替换
        let result = engine.renderTemplate(templateName: "test", variables: variables)
        
        assertTrue(result.contains("export class UserModel"), message: "Should substitute class name")
        assertTrue(result.contains("id: Int64"), message: "Should substitute fields")
        assertTrue(result.contains("username: String"), message: "Should substitute fields")
    }
    
    // 测试代码生成结果
    @Test
    public func testCodeGenerationResult() {
        let result = CodeGenerationResult()
        
        // 初始状态应该是有效�?        assertTrue(result.isSuccess, message: "Initial result should be valid")
        assertEqual(expected: 0, actual: result.getErrorCount(), message: "Should have no errors initially")
        
        // 添加错误
        result.addError(error: "Test error 1")
        result.addError(error: "Test error 2")
        
        assertFalse(result.isSuccess, message: "Result with errors should not be valid")
        assertEqual(expected: 2, actual: result.getErrorCount(), message: "Should have two errors")
        
        // 添加生成的文�?        let generatedFile = GeneratedFile(
            path: "./generated/UserModel.cj",
            content: "Generated content",
            fileType: FileType.model,
            language: "cangjie"
        )
        result.addGeneratedFile(file: generatedFile)
        
        assertEqual(expected: 1, actual: result.getGeneratedFiles().length, message: "Should have one generated file")
        
        // 测试摘要
        let summary = result.getSummary()
        assertEqual(expected: false, actual: summary.isValid, message: "Summary should reflect invalid status")
        assertEqual(expected: 2, actual: summary.errorCount, message: "Summary should show error count")
    }
    
    // 测试生成的文�?    @Test
    public func testGeneratedFile() {
        let file = GeneratedFile(
            path: "./generated/UserModel.cj",
            content: "Generated content",
            fileType: FileType.model,
            language: "cangjie"
        )
        
        assertEqual(expected: "./generated/UserModel.cj", actual: file.path, message: "File path should match")
        assertEqual(expected: "Generated content", actual: file.content, message: "File content should match")
        assertEqual(expected: FileType.model, actual: file.fileType, message: "File type should be model")
        assertEqual(expected: "cangjie", actual: file.language, message: "File language should be cangjie")
    }
    
    // 辅助方法
    private func createTestSchema() -> Schema {
        let schema = Schema()
        schema.name = "test_schema"
        schema.version = "1.0.0"
        schema.description = "Test schema for unit testing"
        
        let table = Table()
        table.name = "users"
        table.comment = "User accounts"
        
        // 添加字段
        let idField = Field()
        idField.name = "id"
        idField.type = FieldType.bigInt
        idField.nullable = false
        idField.autoIncrement = true
        table.addField(field: idField)
        
        let usernameField = Field()
        usernameField.name = "username"
        usernameField.type = FieldType.varchar
        usernameField.length = 50
        usernameField.nullable = false
        usernameField.unique = true
        table.addField(field: usernameField)
        
        let emailField = Field()
        emailField.name = "email"
        emailField.type = FieldType.varchar
        emailField.length = 100
        emailField.nullable = false
        emailField.unique = true
        table.addField(field: emailField)
        
        let createdAtField = Field()
        createdAtField.name = "created_at"
        createdAtField.type = FieldType.datetime
        createdAtField.nullable = false
        table.addField(field: createdAtField)
        
        // 添加主键
        table.setPrimaryKey(fields: ["id"])
        
        // 添加索引
        let usernameIndex = Index()
        usernameIndex.name = "idx_users_username"
        usernameIndex.addField(fieldName: "username")
        usernameIndex.unique = true
        table.addIndex(index: usernameIndex)
        
        let emailIndex = Index()
        emailIndex.name = "idx_users_email"
        emailIndex.addField(fieldName: "email")
        emailIndex.unique = true
        table.addIndex(index: emailIndex)
        
        schema.addTable(table: table)
        
        return schema
    }
}

// 测试运行�?public class CodeGenTestRunner {
    // 运行所有代码生成测�?    public static func runAllTests() {
        print("Running Code Generation Tests...")
        
        let codeGenTests = CodeGenTests()
        codeGenTests.testCodeGenerationEngine()
        codeGenTests.testCangjieCodeGenerator()
        codeGenTests.testTypeScriptCodeGenerator()
        codeGenTests.testTemplateEngine()
        codeGenTests.testCodeGenerationResult()
        codeGenTests.testGeneratedFile()
        
        print("All Code Generation Tests Completed! �?)
    }
}
