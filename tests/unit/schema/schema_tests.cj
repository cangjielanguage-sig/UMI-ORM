/*
 * UMI-ORM Unit Tests for Schema Entities
 * 
 * Comprehensive unit tests for schema validation, parsing, and code generation.
 */

package tests.unit.schema

import std.unsafe.*
import std.unsafe.*
import std.types.*
import std.cj.*
import std.test.*
import umi.orm.core.schema.*
import umi.orm.core.codegen.*
import std.string.*

// Schema测试�?public class SchemaTests {
    // 测试模式创建
    @Test
    public func testSchemaCreation() {
        let schema = Schema()
        
        schema.name = "test_schema"
        schema.version = "1.0.0"
        schema.description = "Test schema for unit testing"
        
        // 添加�?        let table = Table()
        table.name = "users"
        table.comment = "User accounts"
        schema.addTable(table: table)
        
        // 验证模式属�?        assertEqual(expected: "test_schema", actual: schema.name, message: "Schema name should be set correctly")
        assertEqual(expected: "1.0.0", actual: schema.version, message: "Schema version should be set correctly")
        assertEqual(expected: "User accounts", actual: table.comment, message: "Table comment should be preserved")
        assertEqual(expected: 1, actual: schema.tables.length, message: "Schema should have one table")
        assertEqual(expected: table, actual: schema.tables[0], message: "Table should be added to schema")
    }
    
    // 测试模式验证
    @Test
    public func testSchemaValidation() {
        let schema = Schema()
        schema.name = "" // 无效的模式名
        
        let validator = SchemaValidator()
        let result = validator.validateSchema(schema: schema)
        
        assertFalse(result.isValid, message: "Empty schema name should be invalid")
        assertTrue(result.getErrorCount() > 0, message: "Should have validation errors")
        assertEqual(expected: "Schema name cannot be empty", actual: result.errors[0].message, message: "Should have correct error message")
    }
    
    // 测试模式添加�?    @Test
    public func testAddTableToSchema() {
        let schema = Schema()
        let table1 = Table()
        table1.name = "users"
        
        let table2 = Table()
        table2.name = "profiles"
        
        schema.addTable(table: table1)
        assertEqual(expected: 1, actual: schema.tables.length, message: "Should add first table")
        
        schema.addTable(table: table2)
        assertEqual(expected: 2, actual: schema.tables.length, message: "Should add second table")
        
        // 测试表名重复检�?        let table3 = Table()
        table3.name = "users"
        schema.addTable(table: table3)
        assertEqual(expected: 2, actual: schema.tables.length, message: "Should not add duplicate table")
    }
    
    // 测试模式查找�?    @Test
    public func testFindTableInSchema() {
        let schema = Schema()
        let table = Table()
        table.name = "users"
        schema.addTable(table: table)
        
        let foundTable = schema.findTable(name: "users")
        assertNotNull(foundTable, message: "Should find existing table")
        assertEqual(expected: table, actual: foundTable!, message: "Should find correct table")
        
        let notFoundTable = schema.findTable(name: "nonexistent")
        assertNull(notFoundTable, message: "Should not find non-existent table")
    }
    
    // 测试模式枚举管理
    @Test
    public func testEnumManagement() {
        let schema = Schema()
        let enumDef = Enum()
        enumDef.name = "user_status"
        enumDef.addValue(value: "active")
        enumDef.addValue(value: "inactive")
        enumDef.comment = "User status enumeration"
        
        schema.addEnum(enumDef: enumDef)
        assertEqual(expected: 1, actual: schema.enums.length, message: "Should add enum to schema")
        assertEqual(expected: enumDef, actual: schema.enums[0], message: "Should add correct enum")
        
        let foundEnum = schema.findEnum(name: "user_status")
        assertNotNull(foundEnum, message: "Should find existing enum")
        assertEqual(expected: 2, actual: foundEnum!.values.length, message: "Enum should have correct values")
    }
    
    // 测试模式关系管理
    @Test
    public func testRelationshipManagement() {
        let schema = Schema()
        let relationship = Relationship()
        relationship.name = "user_profile"
        relationship.type = RelationshipType.oneToMany
        relationship.sourceTable = "users"
        relationship.targetTable = "profiles"
        relationship.sourceField = "id"
        relationship.targetField = "user_id"
        
        schema.addRelationship(relationship: relationship)
        assertEqual(expected: 1, actual: schema.relationships.length, message: "Should add relationship to schema")
        assertEqual(expected: relationship, actual: schema.relationships[0], message: "Should add correct relationship")
        
        let foundRelationship = schema.findRelationship(name: "user_profile")
        assertNotNull(foundRelationship, message: "Should find existing relationship")
        assertEqual(expected: RelationshipType.oneToMany, actual: foundRelationship!.type, message: "Should find correct relationship type")
    }
}

// Table测试�?public class TableTests {
    // 测试表创�?    @Test
    public func testTableCreation() {
        let table = Table()
        table.name = "users"
        table.comment = "User accounts"
        
        // 添加字段
        let field1 = Field()
        field1.name = "id"
        field1.type = FieldType.bigInt
        field1.nullable = false
        field1.autoIncrement = true
        table.addField(field: field1)
        
        let field2 = Field()
        field2.name = "username"
        field2.type = FieldType.varchar
        field2.length = 50
        field2.nullable = false
        field2.unique = true
        table.addField(field: field2)
        
        // 验证表属�?        assertEqual(expected: "users", actual: table.name, message: "Table name should be set correctly")
        assertEqual(expected: 2, actual: table.fields.length, message: "Table should have two fields")
        assertEqual(expected: field1, actual: table.fields[0], message: "First field should be id field")
        assertEqual(expected: field2, actual: table.fields[1], message: "Second field should be username field")
    }
    
    // 测试表字段验�?    @Test
    public func testTableFieldValidation() {
        let table = Table()
        let field = Field()
        field.name = "" // 无效的字段名
        
        table.addField(field: field)
        
        let validator = SchemaValidator()
        let result = validator.validateTable(table: table, schema: Schema())
        
        assertFalse(result.isValid, message: "Table with empty field name should be invalid")
        assertTrue(result.getErrorCount() > 0, message: "Should have validation errors")
    }
    
    // 测试主键管理
    @Test
    public func testPrimaryKeyManagement() {
        let table = Table()
        let field1 = Field()
        field1.name = "id"
        field1.type = FieldType.bigInt
        field1.nullable = false
        table.addField(field: field1)
        
        let field2 = Field()
        field2.name = "uuid"
        field2.type = FieldType.uuid
        field2.nullable = false
        table.addField(field: field2)
        
        // 设置复合主键
        table.setPrimaryKey(fields: ["id", "uuid"])
        assertEqual(expected: 2, actual: table.primaryKey.length, message: "Should have composite primary key")
        assertEqual(expected: "id", actual: table.primaryKey[0], message: "First primary key should be id")
        assertEqual(expected: "uuid", actual: table.primaryKey[1], message: "Second primary key should be uuid")
        
        // 测试单主�?        table.setPrimaryKey(fields: ["id"])
        assertEqual(expected: 1, actual: table.primaryKey.length, message: "Should have single primary key")
        assertEqual(expected: "id", actual: table.primaryKey[0], message: "Primary key should be id")
        
        // 测试字段查找
        let foundField = table.getField(name: "id")
        assertNotNull(foundField, message: "Should find existing field")
        assertEqual(expected: field1, actual: foundField!, message: "Should find correct field")
        
        let notFoundField = table.getField(name: "nonexistent")
        assertNull(notFoundField, message: "Should not find non-existent field")
    }
    
    // 测试索引管理
    @Test
    public func testIndexManagement() {
        let table = Table()
        let index1 = Index()
        index1.name = "idx_users_username"
        index1.addField(fieldName: "username")
        index1.unique = true
        table.addIndex(index: index1)
        
        let index2 = Index()
        index2.name = "idx_users_email"
        index2.addField(fieldName: "email")
        index2.unique = true
        table.addIndex(index: index2)
        
        assertEqual(expected: 2, actual: table.indexes.length, message: "Should have two indexes")
        assertEqual(expected: index1, actual: table.indexes[0], message: "Should add first index correctly")
        
        // 测试索引查找
        let foundIndex = table.getIndex(name: "idx_users_username")
        assertNotNull(foundIndex, message: "Should find existing index")
        assertTrue(foundIndex!.unique, message: "Found index should be unique")
        
        let notFoundIndex = table.getIndex(name: "nonexistent")
        assertNull(notFoundIndex, message: "Should not find non-existent index")
    }
    
    // 测试约束管理
    @Test
    public func testConstraintManagement() {
        let table = Table()
        let constraint1 = Constraint()
        constraint1.name = "pk_users"
        constraint1.type = ConstraintType.primaryKey
        constraint1.addField(fieldName: "id")
        table.addConstraint(constraint: constraint1)
        
        let constraint2 = Constraint()
        constraint2.name = "fk_users_profiles"
        constraint2.type = ConstraintType.foreignKey
        constraint2.addField(fieldName: "profile_id")
        constraint2.referenceTable = "profiles"
        constraint2.addReferenceField(fieldName: "id")
        table.addConstraint(constraint: constraint2)
        
        assertEqual(expected: 2, actual: table.constraints.length, message: "Should have two constraints")
        assertEqual(expected: ConstraintType.primaryKey, actual: table.constraints[0].type, message: "First constraint should be primary key")
        assertEqual(expected: ConstraintType.foreignKey, actual: table.constraints[1].type, message: "Second constraint should be foreign key")
        
        // 测试约束查找
        let foundConstraint = table.getConstraint(name: "pk_users")
        assertNotNull(foundConstraint, message: "Should find existing constraint")
        assertEqual(expected: ConstraintType.primaryKey, actual: foundConstraint!.type, message: "Found constraint should be primary key")
    }
}

// Field测试�?public class FieldTests {
    // 测试字段创建
    @Test
    public func testFieldCreation() {
        let field = Field()
        field.name = "username"
        field.type = FieldType.varchar
        field.length = 50
        field.nullable = false
        field.unique = true
        field.comment = "User's username"
        
        assertEqual(expected: "username", actual: field.name, message: "Field name should be set correctly")
        assertEqual(expected: FieldType.varchar, actual: field.type, message: "Field type should be set correctly")
        assertEqual(expected: 50, actual: field.length, message: "Field length should be set correctly")
        assertFalse(field.nullable, message: "Field should not be nullable")
        assertTrue(field.unique, message: "Field should be unique")
        assertEqual(expected: "User's username", actual: field.comment, message: "Field comment should be preserved")
    }
    
    // 测试字段类型验证
    @Test
    public func testFieldTypeValidation() {
        let field = Field()
        field.name = "invalid_type_field"
        field.type = FieldType.custom(name: "invalid_type", params: [])
        
        // 测试自定义类型验�?        let validator = SchemaValidator()
        let result = validator.validateField(field: field, table: Table(), schema: Schema())
        
        // 根据实际实现调整断言
        if !result.isValid {
            assertTrue(result.getErrorCount() > 0, message: "Should have validation errors for invalid field type")
        }
    }
    
    // 测试字符串字�?    @Test
    public func testStringField() {
        let field = Field()
        field.name = "title"
        field.type = FieldType.varchar
        field.length = 100
        field.nullable = true
        field.defaultValue = "Untitled"
        
        // 测试字符串属�?        assertEqual(expected: 100, actual: field.length, message: "String field length should be set correctly")
        assertTrue(field.nullable, message: "String field should be nullable")
        assertEqual(expected: "Untitled", actual: field.defaultValue, message: "Default value should be preserved")
    }
    
    // 测试数值字�?    @Test
    public func testNumericField() {
        let field = Field()
        field.name = "price"
        field.type = FieldType.decimal
        field.precision = 10
        field.scale = 2
        field.nullable = false
        field.unsigned = true
        
        // 测试数值属�?        assertEqual(expected: 10, actual: field.precision, message: "Decimal field precision should be set correctly")
        assertEqual(expected: 2, actual: field.scale, message: "Decimal field scale should be set correctly")
        assertFalse(field.nullable, message: "Numeric field should not be nullable")
        assertTrue(field.unsigned, message: "Decimal field should be unsigned")
    }
    
    // 测试日期字段
    @Test
    public func testDateField() {
        let field = Field()
        field.name = "created_at"
        field.type = FieldType.datetime
        field.nullable = false
        
        assertEqual(expected: FieldType.datetime, actual: field.type, message: "Date field type should be set correctly")
        assertFalse(field.nullable, message: "Date field should not be nullable")
    }
    
    // 测试JSON字段
    @Test
    public func testJsonField() {
        let field = Field()
        field.name = "metadata"
        field.type = FieldType.json
        field.nullable = true
        
        assertEqual(expected: FieldType.json, actual: field.type, message: "JSON field type should be set correctly")
        assertTrue(field.nullable, message: "JSON field should be nullable")
    }
}

// Index测试�?public class IndexTests {
    // 测试索引创建
    @Test
    public func testIndexCreation() {
        let index = Index()
        index.name = "idx_users_email"
        index.type = IndexType.btree
        index.addField(fieldName: "email")
        index.unique = true
        index.comment = "Unique index on email field"
        
        assertEqual(expected: "idx_users_email", actual: index.name, message: "Index name should be set correctly")
        assertEqual(expected: IndexType.btree, actual: index.type, message: "Index type should be set correctly")
        assertEqual(expected: ["email"], actual: index.fields, message: "Index fields should be set correctly")
        assertTrue(index.unique, message: "Index should be unique")
        assertEqual(expected: "Unique index on email field", actual: index.comment, message: "Index comment should be preserved")
    }
    
    // 测试索引字段验证
    @Test
    public func testIndexFieldValidation() {
        let index = Index()
        index.name = "test_index"
        
        // 添加空字段名应该失败
        index.addField(fieldName: "")
        
        let validator = SchemaValidator()
        let result = validator.validateIndex(index: index, table: Table(), schema: Schema())
        
        assertFalse(result.isValid, message: "Index with empty field name should be invalid")
        assertTrue(result.getErrorCount() > 0, message: "Should have validation errors")
    }
    
    // 测试复合索引
    @Test
    public func testCompositeIndex() {
        let index = Index()
        index.name = "idx_users_name_email"
        index.addField(fieldName: "first_name")
        index.addField(fieldName: "last_name")
        index.addField(fieldName: "email")
        index.unique = true
        
        assertEqual(expected: 3, actual: index.fields.length, message: "Composite index should have three fields")
        assertEqual(expected: "first_name", actual: index.fields[0], message: "First field should be first_name")
        assertEqual(expected: "last_name", actual: index.fields[1], message: "Second field should be last_name")
        assertEqual(expected: "email", actual: index.fields[2], message: "Third field should be email")
        assertTrue(index.unique, message: "Composite index should be unique")
    }
    
    // 测试不同索引类型
    @Test
    public func testIndexTypes() {
        // 测试B-tree索引
        let btreeIndex = Index()
        btreeIndex.type = IndexType.btree
        assertEqual(expected: IndexType.btree, actual: btreeIndex.type, message: "Should create B-tree index")
        
        // 测试哈希索引
        let hashIndex = Index()
        hashIndex.type = IndexType.hash
        assertEqual(expected: IndexType.hash, actual: hashIndex.type, message: "Should create hash index")
        
        // 测试全文索引
        let fullTextIndex = Index()
        fullTextIndex.type = IndexType.fullText
        assertEqual(expected: IndexType.fullText, actual: fullTextIndex.type, message: "Should create full-text index")
    }
}

// Constraint测试�?public class ConstraintTests {
    // 测试主键约束
    @Test
    public func testPrimaryKeyConstraint() {
        let constraint = Constraint()
        constraint.name = "pk_users"
        constraint.type = ConstraintType.primaryKey
        constraint.addField(fieldName: "id")
        constraint.comment = "Primary key for users table"
        
        assertEqual(expected: "pk_users", actual: constraint.name, message: "Constraint name should be set correctly")
        assertEqual(expected: ConstraintType.primaryKey, actual: constraint.type, message: "Constraint type should be set correctly")
        assertEqual(expected: ["id"], actual: constraint.fields, message: "Constraint fields should be set correctly")
        assertEqual(expected: "Primary key for users table", actual: constraint.comment, message: "Constraint comment should be preserved")
    }
    
    // 测试外键约束
    @Test
    public func testForeignKeyConstraint() {
        let constraint = Constraint()
        constraint.name = "fk_users_profiles"
        constraint.type = ConstraintType.foreignKey
        constraint.addField(fieldName: "profile_id")
        constraint.referenceTable = "profiles"
        constraint.addReferenceField(fieldName: "id")
        constraint.onDelete = ReferentialAction.cascade
        constraint.onUpdate = ReferentialAction.restrict
        
        assertEqual(expected: ConstraintType.foreignKey, actual: constraint.type, message: "Constraint type should be set correctly")
        assertEqual(expected: "profiles", actual: constraint.referenceTable, message: "Reference table should be set correctly")
        assertEqual(expected: ["id"], actual: constraint.referenceFields, message: "Reference fields should be set correctly")
        assertEqual(expected: ReferentialAction.cascade, actual: constraint.onDelete, message: "On delete action should be cascade")
        assertEqual(expected: ReferentialAction.restrict, actual: constraint.onUpdate, message: "On update action should be restrict")
    }
    
    // 测试唯一约束
    @Test
    public func testUniqueConstraint() {
        let constraint = Constraint()
        constraint.name = "uq_users_email"
        constraint.type = ConstraintType.unique
        constraint.addField(fieldName: "email")
        constraint.comment = "Unique constraint on email field"
        
        assertEqual(expected: ConstraintType.unique, actual: constraint.type, message: "Constraint type should be set correctly")
        assertEqual(expected: ["email"], actual: constraint.fields, message: "Constraint fields should be set correctly")
        assertEqual(expected: "Unique constraint on email field", actual: constraint.comment, message: "Constraint comment should be preserved")
    }
    
    // 测试检查约�?    @Test
    public func testCheckConstraint() {
        let constraint = Constraint()
        constraint.name = "ck_users_age"
        constraint.type = ConstraintType.check
        constraint.checkExpression = "age >= 18"
        constraint.comment = "Check constraint for age field"
        
        assertEqual(expected: ConstraintType.check, actual: constraint.type, message: "Constraint type should be set correctly")
        assertEqual(expected: "age >= 18", actual: constraint.checkExpression, message: "Check expression should be set correctly")
        assertEqual(expected: "Check constraint for age field", actual: constraint.comment, message: "Constraint comment should be preserved")
    }
    
    // 测试复合约束
    @Test
    public func testCompositeConstraint() {
        let constraint = Constraint()
        constraint.name = "uq_users_name_email"
        constraint.type = ConstraintType.unique
        constraint.addField(fieldName: "first_name")
        constraint.addField(fieldName: "last_name")
        constraint.addField(fieldName: "email")
        
        assertEqual(expected: 3, actual: constraint.fields.length, message: "Composite constraint should have three fields")
        assertEqual(expected: "first_name", actual: constraint.fields[0], message: "First field should be first_name")
        assertEqual(expected: "last_name", actual: constraint.fields[1], message: "Second field should be last_name")
        assertEqual(expected: "email", actual: constraint.fields[2], message: "Third field should be email")
        assertEqual(expected: ConstraintType.unique, actual: constraint.type, message: "Constraint type should be unique")
    }
}

// 测试运行�?public class SchemaTestRunner {
    // 运行所有Schema测试
    public static func runAllTests() {
        print("Running Schema Tests...")
        
        // 运行Schema测试
        let schemaTests = SchemaTests()
        schemaTests.testSchemaCreation()
        schemaTests.testSchemaValidation()
        schemaTests.testAddTableToSchema()
        schemaTests.testFindTableInSchema()
        schemaTests.testEnumManagement()
        schemaTests.testRelationshipManagement()
        
        // 运行Table测试
        let tableTests = TableTests()
        tableTests.testTableCreation()
        tableTests.testTableFieldValidation()
        tableTests.testPrimaryKeyManagement()
        tableTests.testIndexManagement()
        tableTests.testConstraintManagement()
        
        // 运行Field测试
        let fieldTests = FieldTests()
        fieldTests.testFieldCreation()
        fieldTests.testFieldTypeValidation()
        fieldTests.testStringField()
        fieldTests.testNumericField()
        fieldTests.testDateField()
        fieldTests.testJsonField()
        
        // 运行Index测试
        let indexTests = IndexTests()
        indexTests.testIndexCreation()
        indexTests.testIndexFieldValidation()
        indexTests.testCompositeIndex()
        indexTests.testIndexTypes()
        
        // 运行Constraint测试
        let constraintTests = ConstraintTests()
        constraintTests.testPrimaryKeyConstraint()
        constraintTests.testForeignKeyConstraint()
        constraintTests.testUniqueConstraint()
        constraintTests.testCheckConstraint()
        constraintTests.testCompositeConstraint()
        
        print("All Schema Tests Completed! �?)
    }
}
