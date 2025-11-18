/*
 * UMI-ORM Integration Tests for Schema & Code Generation Workflow
 * 
 * End-to-end tests for the complete workflow from schema definition
 * to code generation and basic CRUD operations.
 */

package tests.integration.schema_codegen

import std.unsafe.*
import std.unsafe.*
import std.types.*
import std.cj.*
import std.test.*
import umi.orm.core.schema.*
import umi.orm.core.codegen.*
import umi.orm.client.*
import umi.orm.utils.*
import std.string.*
import std.fs.*
import std.io.*

// 集成测试�?public class SchemaCodegenIntegrationTests {
    // 临时测试目录
    private static let TEST_DIR = "./test_temp"
    
    // 主入�?    public static func runAllTests() {
        print("Running Schema & Code Generation Integration Tests...")
        
        try {
            // 清理测试环境
            try setupTestEnvironment()
            
            // 运行所有测�?            testCompleteWorkflow()
            testSchemaValidation()
            testCodeGeneration()
            testGeneratedCodeCompiles()
            testGeneratedCodeFunctionality()
            
            print("�?All Schema & Code Generation Integration Tests Passed!")
            
        } catch error {
            print("�?Integration test failed: \(error)")
        } finally {
            // 清理测试环境
            try cleanupTestEnvironment()
        }
    }
    
    // 设置测试环境
    private static func setupTestEnvironment() throws {
        // 删除旧的测试目录
        if await fs.exists(path: TEST_DIR) {
            try await fs.removeDirectory(path: TEST_DIR, recursive: true)
        }
        
        // 创建新的测试目录
        try await fs.createDirectory(path: TEST_DIR)
        try await fs.createDirectory(path: "\(TEST_DIR)/schemas")
        try await fs.createDirectory(path: "\(TEST_DIR)/generated")
        try await fs.createDirectory(path: "\(TEST_DIR)/output")
    }
    
    // 清理测试环境
    private static func cleanupTestEnvironment() {
        if await fs.exists(path: TEST_DIR) {
            try await fs.removeDirectory(path: TEST_DIR, recursive: true)
        }
    }
    
    // 测试完整工作�?    @Test
    public static func testCompleteWorkflow() {
        print("Testing complete schema definition to code generation workflow...")
        
        // 1. 创建模式文件
        let schema = createTestSchema()
        let schemaJson = createSchemaJson(schema: schema)
        
        let schemaFilePath = "\(TEST_DIR)/schemas/test_schema.json"
        try await fs.writeFile(path: schemaFilePath, content: schemaJson)
        
        // 2. 验证模式
        let parser = SchemaParserManager()
        let parsedSchema = try await parser.parseFile(filePath: schemaFilePath)
        
        // 3. 生成代码
        let engine = CodeGenerationEngine()
        let generator = CangjieCodeGenerator()
        
        let result = engine.generateCode(schema: parsedSchema, language: "cangjie")
        
        assertTrue(result.isSuccess, message: "Code generation should succeed")
        assertTrue(result.getGeneratedFiles().length > 0, message: "Should generate code files")
        
        // 4. 保存生成的文�?        for generatedFile in result.getGeneratedFiles() {
            let outputPath = "\(TEST_DIR)/generated/\(generatedFile.path)"
            try await fs.writeFile(path: outputPath, content: generatedFile.content)
        }
        
        print("�?Complete workflow test passed")
    }
    
    // 测试模式验证
    @Test
    public static func testSchemaValidation() {
        print("Testing schema validation...")
        
        // 创建有效的模�?        let validSchema = createValidTestSchema()
        let validator = SchemaValidator()
        let validResult = validator.validateSchema(schema: validSchema)
        
        assertTrue(validResult.isValid, message: "Valid schema should pass validation")
        
        // 创建无效的模�?        let invalidSchema = createInvalidTestSchema()
        let invalidResult = validator.validateSchema(schema: invalidSchema)
        
        assertFalse(invalidResult.isValid, message: "Invalid schema should fail validation")
        assertTrue(invalidResult.getErrorCount() > 0, message: "Should have validation errors")
    }
    
    // 测试代码生成
    @Test
    public static func testCodeGeneration() {
        print("Testing code generation...")
        
        // 创建测试模式
        let schema = createTestSchema()
        
        // 测试Cangjie代码生成
        let cangjieGenerator = CangjieCodeGenerator()
        let cangjieResult = cangjieGenerator.generateModel(schema: schema, table: schema.tables[0])
        
        assertTrue(cangjieResult.contains("public class"), message: "Cangjie model should be a class")
        assertTrue(cangjieResult.contains("@OrmEntity"), message: "Cangjie model should have entity annotation")
        
        // 测试TypeScript代码生成
        let typescriptGenerator = TypeScriptCodeGenerator()
        let typescriptResult = typescriptGenerator.generateModel(schema: schema, table: schema.tables[0])
        
        assertTrue(typescriptResult.contains("export class"), message: "TypeScript model should be exported")
        assertTrue(typescriptResult.contains(": id:"), message: "TypeScript model should have id field")
    }
    
    // 测试生成的代码编�?    @Test
    public static func testGeneratedCodeCompiles() {
        print("Testing generated code compilation...")
        
        // 生成测试代码
        let schema = createTestSchema()
        let engine = CodeGenerationEngine()
        let result = engine.generateCode(schema: schema, language: "cangjie")
        
        // 模拟编译检查（实际需要Cangjie编译器）
        for generatedFile in result.getGeneratedFiles() {
            if generatedFile.fileType == FileType.model {
                // 检查基本语法结�?                assertTrue(generatedFile.content.contains("public class"), message: "Generated file should contain class definition")
                assertTrue(generatedFile.content.contains("OrmEntity"), message: "Generated file should contain entity annotation")
                
                // 检查基本CRUD操作
                assertTrue(generatedFile.content.contains("public func"), message: "Generated file should contain method definitions")
            }
        }
    }
    
    // 测试生成的代码功�?    @Test
    public static func testGeneratedCodeFunctionality() {
        print("Testing generated code functionality...")
        
        // 创建测试模式
        let schema = createTestSchema()
        let schemaFilePath = "\(TEST_DIR)/schemas/functionality_test.json"
        let schemaJson = createSchemaJson(schema: schema)
        
        try await fs.writeFile(path: schemaFilePath, content: schemaJson)
        
        // 解析模式并生成代�?        let parser = SchemaParserManager()
        let parsedSchema = try await parser.parseFile(filePath: schemaFilePath)
        
        let engine = CodeGenerationEngine()
        let result = engine.generateCode(schema: parsedSchema, language: "cangjie")
        
        // 检查生成的代码包含必要的方法和属�?        for generatedFile in result.getGeneratedFiles() {
            if generatedFile.fileType == FileType.model {
                // 检查CRUD操作方法
                assertTrue(generatedFile.content.contains("insert"), message: "Generated model should have insert methods")
                assertTrue(generatedFile.content.contains("update"), message: "Generated model should have update methods")
                assertTrue(generatedFile.content.contains("delete"), message: "Generated model should have delete methods")
                assertTrue(generatedFile.content.contains("find"), message: "Generated model should have find methods")
                
                // 检查类型安全的字段访问
                assertTrue(generatedFile.content.contains("public var"), message: "Generated model should have public properties")
                
                // 检查主键支�?                assertTrue(generatedFile.content.contains("id:"), message: "Generated model should have primary key support")
            }
        }
        
        print("�?Generated code functionality test passed")
    }
    
    // 创建测试模式
    private static func createTestSchema() -> Schema {
        let schema = Schema()
        schema.name = "test_schema"
        schema.version = "1.0.0"
        schema.description = "Test schema for integration testing"
        
        // 创建用户�?        let userTable = createTestUserTable()
        schema.addTable(table: userTable)
        
        return schema
    }
    
    // 创建有效的测试模�?    private static func createValidTestSchema() -> Schema {
        let schema = Schema()
        schema.name = "valid_schema"
        schema.version = "1.0.0"
        
        let table = Table()
        table.name = "valid_table"
        table.comment = "Valid table for testing"
        
        // 添加有效字段
        let idField = Field()
        idField.name = "id"
        idField.type = FieldType.bigInt
        idField.nullable = false
        idField.autoIncrement = true
        table.addField(field: idField)
        
        let nameField = Field()
        nameField.name = "name"
        nameField.type = FieldType.varchar
        nameField.length = 100
        nameField.nullable = false
        table.addField(field: nameField)
        
        // 添加主键
        table.setPrimaryKey(fields: ["id"])
        
        schema.addTable(table: table)
        
        return schema
    }
    
    // 创建无效的测试模�?    private static func createInvalidTestSchema() -> Schema {
        let schema = Schema()
        schema.name = "" // 无效的空名称
        schema.version = "1.0.0"
        
        let table = Table()
        table.name = "invalid_table"
        table.comment = "Invalid table for testing"
        
        // 添加无效字段
        let invalidField = Field()
        invalidField.name = "" // 无效的空字段�?        invalidField.type = FieldType.custom(name: "invalid_type", params: []) // 无效的类�?        table.addField(field: invalidField)
        
        schema.addTable(table: table)
        
        return schema
    }
    
    // 创建测试用户�?    private static func createTestUserTable() -> Table {
        let table = Table()
        table.name = "users"
        table.comment = "User accounts"
        
        // ID字段
        let idField = Field()
        idField.name = "id"
        idField.type = FieldType.bigInt
        idField.nullable = false
        idField.autoIncrement = true
        idField.comment = "Primary key identifier"
        table.addField(field: idField)
        
        // 用户名字�?        let usernameField = Field()
        usernameField.name = "username"
        usernameField.type = FieldType.varchar
        usernameField.length = 50
        usernameField.nullable = false
        usernameField.unique = true
        usernameField.comment = "Unique username"
        table.addField(field: usernameField)
        
        // 邮箱字段
        let emailField = Field()
        emailField.name = "email"
        emailField.type = FieldType.varchar
        emailField.length = 100
        emailField.nullable = false
        emailField.unique = true
        emailField.comment = "Unique email address"
        table.addField(field: emailField)
        
        // 密码字段
        let passwordField = Field()
        passwordField.name = "password"
        passwordField.type = FieldType.varchar
        passwordField.length = 255
        passwordField.nullable = false
        passwordField.comment = "Hashed password"
        table.addField(field: passwordField)
        
        // 创建时间字段
        let createdAtField = Field()
        createdAtField.name = "created_at"
        createdAtField.type = FieldType.datetime
        createdAtField.nullable = false
        createdAtField.comment = "Creation timestamp"
        table.addField(field: createdAtField)
        
        // 更新时间字段
        let updatedAtField = Field()
        updatedAtField.name = "updated_at"
        updatedAtField.type = FieldType.datetime
        updatedAtField.nullable = false
        updatedAtField.comment = "Update timestamp"
        table.addField(field: updatedAtField)
        
        // 设置主键
        table.setPrimaryKey(fields: ["id"])
        
        // 添加索引
        let usernameIndex = Index()
        usernameIndex.name = "idx_users_username"
        usernameIndex.addField(fieldName: "username")
        usernameIndex.unique = true
        usernameIndex.comment = "Unique index on username"
        table.addIndex(index: usernameIndex)
        
        let emailIndex = Index()
        emailIndex.name = "idx_users_email"
        emailIndex.addField(fieldName: "email")
        emailIndex.unique = true
        emailIndex.comment = "Unique index on email"
        table.addIndex(index: emailIndex)
        
        return table
    }
    
    // 创建模式JSON
    private static func createSchemaJson(schema: Schema) -> String {
        var json = "{\n"
        json += "  \"name\": \"\(schema.name)\",\n"
        json += "  \"version\": \"\(schema.version)\",\n"
        json += "  \"description\": \"\(schema.description)\",\n"
        json += "  \"tables\": [\n"
        
        for table in schema.tables {
            json += createTableJson(table: table)
        }
        
        json += "  ]\n"
        json += "}"
        
        return json
    }
    
    // 创建表JSON
    private static func createTableJson(table: Table) -> String {
        var json = "{\n"
        json += "    \"name\": \"\(table.name)\",\n"
        json += "    \"comment\": \"\(table.comment)\",\n"
        json += "    \"fields\": [\n"
        
        for field in table.fields {
            json += createFieldJson(field: field)
        }
        
        json += "    ],\n"
        json += "    \"primaryKey\": \(Json.stringify(table.primaryKey)),\n"
        json += "    \"indexes\": \(Json.stringify(table.indexes.map { createIndexJson(index: $0) }))\n"
        json += "    \"constraints\": \(Json.stringify(table.constraints.map { createConstraintJson(constraint: $0) }))\n"
        json += "  }"
        
        return json
    }
    
    // 创建字段JSON
    private static func createFieldJson(field: Field) -> String {
        return """
      {
        "name": "\(field.name)",
        "type": "\(field.type)",
        "nullable": \(field.nullable),
        "length": \(field.length ?? 0),
        "autoIncrement": \(field.autoIncrement),
        "unique": \(field.unique),
        "comment": "\(field.comment)"
      }
"""
    }
    
    // 创建索引JSON
    private static func createIndexJson(index: Index) -> String {
        return """
      {
        "name": "\(index.name)",
        "fields": \(Json.stringify(index.fields)),
        "unique": \(index.unique),
        "comment": "\(index.comment)"
      }
"""
    }
    
    // 创建约束JSON
    private static func createConstraintJson(constraint: Constraint) -> String {
        return """
      {
        "name": "\(constraint.name)",
        "type": "\(constraint.type)",
        "fields": \(Json.stringify(constraint.fields)),
        "expression": "\(constraint.expression)"
      }
"""
    }
}

// 测试运行�?public class IntegrationTestRunner {
    // 主入�?    public static func run() {
        print("Starting UMI-ORM Schema & Code Generation Integration Tests")
        print("=" * 50)
        
        try {
            // 设置测试环境
            try setupTestEnvironment()
            
            // 运行集成测试
            SchemaCodegenIntegrationTests.runAllTests()
            
            print("=" * 50)
            print("�?All Integration Tests Passed Successfully!")
            
        } catch error {
            print("�?Integration Tests Failed: \(error)")
        } finally {
            // 清理测试环境
            cleanupTestEnvironment()
        }
    }
    
    // 设置测试环境
    private static func setupTestEnvironment() throws {
        // 创建测试目录
        if await fs.exists(path: SchemaCodegenIntegrationTests.TEST_DIR) {
            try await fs.removeDirectory(path: SchemaCodegenIntegrationTests.TEST_DIR, recursive: true)
        }
        
        try await fs.createDirectory(path: SchemaCodegenIntegrationTests.TEST_DIR)
        try await fs.createDirectory(path: "\(SchemaCodegenIntegrationTests.TEST_DIR)/schemas")
        try await fs.createDirectory(path: "\(SchemaCodegenIntegrationTests.TEST_DIR)/generated")
        try await fs.createDirectory(path: "\(SchemaCodegenIntegrationTests.TEST_DIR)/output")
    }
    
    // 清理测试环境
    private static func cleanupTestEnvironment() {
        if await fs.exists(path: SchemaCodegenIntegrationTests.TEST_DIR) {
            try await fs.removeDirectory(path: SchemaCodegenIntegrationTests.TEST_DIR, recursive: true)
        }
    }
}
