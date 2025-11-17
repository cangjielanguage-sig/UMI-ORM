# Schema Definition Format Documentation

## Overview

The UMI-ORM schema definition format provides a standardized way to define database schemas for code generation and data modeling. This format is designed to be both human-readable and machine-readable, enabling AI tools to understand and generate appropriate code with high accuracy.

## Schema Structure

A schema definition consists of the following main components:

```json
{
  "name": "String",
  "version": "String",
  "description": "String",
  "entities": [
    // Array of Entity objects
  ],
  "enums": [
    // Array of Enum objects
  ],
  "relationships": [
    // Array of Relationship objects
  ]
}
```

### Schema Properties

- `name`: Required. Name of the schema (e.g., "UserManagementSchema")
- `version`: Required. Semantic version of the schema (e.g., "1.0.0")
- `description`: Optional. Human-readable description of the schema
- `entities`: Array of entity definitions that make up the schema
- `enums`: Array of enumeration definitions referenced by entities
- `relationships`: Array of relationship definitions between entities

## Entity Definition

An entity represents a table or collection in the database.

```json
{
  "name": "String",
  "description": "String",
  "fields": [
    // Array of Field objects
  ],
  "primaryKey": [
    "String"
  ],
  "indexes": [
    // Array of Index objects
  ],
  "constraints": [
    // Array of Constraint objects
  ],
  "relationships": [
    // Array of Relationship objects
  ]
}
```

### Entity Properties

- `name`: Required. Name of the entity (should be PascalCase)
- `description`: Optional. Detailed description of the entity and its purpose
- `fields`: Required. Array of field definitions for this entity
- `primaryKey`: Array of field names that compose the primary key (defaults to ["id"] if empty)
- `indexes`: Optional. Array of index definitions for performance optimization
- `constraints`: Optional. Array of constraint definitions for data integrity
- `relationships`: Optional. Array of relationship definitions with other entities

## Field Definition

A field represents a column in a table or property in a document.

```json
{
  "name": "String",
  "type": "String",
  "description": "String",
  "isRequired": "Boolean",
  "isNullable": "Boolean",
  "isUnique": "Boolean", 
  "isIndexed": "Boolean",
  "isPrimaryKey": "Boolean",
  "isAutoIncrement": "Boolean",
  "defaultValue": "Any",
  "maxLength": "Integer",
  "minLength": "Integer",
  "pattern": "String",
  "minimum": "Number",
  "maximum": "Number",
  "format": "String",
  "enumValues": [
    "String"
  ]
}
```

### Field Properties

- `name`: Required. Name of the field (should be camelCase)
- `type`: Required. The data type of the field (see Field Types)
- `description`: Optional. Explanation of the field's purpose
- `isRequired`: Optional. Default: false. Whether the field is required during insertion
- `isNullable`: Optional. Default: true if !isRequired, false if isRequired. Whether the field can be null
- `isUnique`: Optional. Default: false. Whether the field value must be unique
- `isIndexed`: Optional. Default: false. Whether an index should be created for this field
- `isPrimaryKey`: Optional. Default: false. Whether this field is part of the primary key
- `isAutoIncrement`: Optional. Default: false. Whether the field value is auto-incremented
- `defaultValue`: Optional. Default value for the field
- `maxLength`: Optional. Maximum length for string fields
- `minLength`: Optional. Minimum length for string fields
- `pattern`: Optional. Regular expression pattern for string validation
- `minimum`: Optional. Minimum value for numeric fields
- `maximum`: Optional. Maximum value for numeric fields
- `format`: Optional. Format specifier for the field (e.g., "email", "uri", "date-time")
- `enumValues`: Optional. Array of valid values for enum-type fields

### Field Types

UMI-ORM supports the following field types:

- `String` - Variable-length character string
- `VarChar` - Variable-length character string (with length specification)
- `Char` - Fixed-length character string
- `Text` - Large text field
- `Integer` - 32-bit integer
- `Long` - 64-bit integer
- `Float` - 32-bit floating point
- `Double` - 64-bit floating point
- `Boolean` - Boolean value
- `DateTime` - Date and time
- `Date` - Date only
- `Time` - Time only
- `UUID` - Universally Unique Identifier
- `Binary` - Binary data
- `Json` - JSON data structure
- `Array<type>` - Array of specified type (e.g., `Array<String>`)
- `Map<keyType,valueType>` - Key-value mapping (e.g., `Map<String,Integer>`)
- `Custom<typeName>` - Custom type with specified name

## Index Definition

An index definition specifies database indexes for performance optimization.

```json
{
  "name": "String",
  "fields": [
    "String"
  ],
  "isUnique": "Boolean",
  "type": "String"
}
```

### Index Properties

- `name`: Required. Name of the index (e.g., "idx_users_email")
- `fields`: Required. Array of field names to include in the index
- `isUnique`: Optional. Default: false. Whether the index enforces uniqueness
- `type`: Optional. Index type (BTree, Hash, FullText, Spatial, etc.)

### Index Types

- `BTree` - Default index type, good for most use cases
- `Hash` - Good for equality comparisons
- `FullText` - For text search operations
- `Spatial` - For geospatial data
- `Custom<typeName>` - Custom index type

## Constraint Definition

A constraint specifies validation rules for data integrity.

```json
{
  "name": "String", 
  "type": "String",
  "fields": [
    "String"
  ],
  "expression": "String",
  "description": "String"
}
```

### Constraint Properties

- `name`: Required. Name of the constraint (e.g., "chk_users_age_range")
- `type`: Required. Type of constraint (see Constraint Types)
- `fields`: Array of field names the constraint applies to
- `expression`: Required. Expression defining the constraint rule
- `description`: Optional. Explanation of the constraint's purpose

### Constraint Types

- `PrimaryKey` - Defines primary key (usually handled by `isPrimaryKey` field property)
- `ForeignKey` - Defines foreign key relationship (usually handled by relationships)
- `Unique` - Enforces uniqueness (equivalent to `isUnique` field property)
- `Check` - Custom validation expression
- `NotNull` - Ensures field value is not null (equivalent to `isRequired` field property)

## Relationship Definition

A relationship specifies associations between entities.

```json
{
  "name": "String",
  "type": "String",
  "sourceEntity": "String",
  "targetEntity": "String", 
  "sourceField": "String",
  "targetField": "String",
  "onDelete": "String",
  "onUpdate": "String",
  "description": "String"
}
```

### Relationship Properties

- `name`: Required. Name of the relationship (e.g., "users_orders")
- `type`: Required. Type of relationship (see Relationship Types)
- `sourceEntity`: Required. Name of the source entity (the "one" side in one-to-many)
- `targetEntity`: Required. Name of the target entity (the "many" side in one-to-many)
- `sourceField`: Required. Field in the source entity that connects to the relationship
- `targetField`: Required. Field in the target entity that connects to the relationship  
- `onDelete`: Optional. Action on delete (see Referential Actions)
- `onUpdate`: Optional. Action on update (see Referential Actions)
- `description`: Optional. Explanation of the relationship's purpose

### Relationship Types

- `OneToOne` - One-to-one relationship
- `OneToMany` - One-to-many relationship
- `ManyToOne` - Many-to-one relationship (inverse of OneToMany)
- `ManyToMany` - Many-to-many relationship

### Referential Actions

- `Cascade` - Automatically delete/update related records
- `Restrict` - Prevent deletion/update if related records exist
- `SetNull` - Set foreign key to null when referenced record is deleted/updated
- `SetDefault` - Set foreign key to default value when referenced record is deleted/updated
- `NoAction` - No action taken (behavior depends on database implementation)

## Enum Definition

An enum defines a set of valid string values.

```json
{
  "name": "String",
  "values": [
    "String"
  ],
  "description": "String"
}
```

### Enum Properties

- `name`: Required. Name of the enum (e.g., "UserStatus")
- `values`: Required. Array of valid string values
- `description`: Optional. Explanation of what the enum represents

## Examples

### Simple User Schema

```json
{
  "name": "UserSchema",
  "version": "1.0.0", 
  "description": "Basic user management schema",
  "entities": [
    {
      "name": "User",
      "description": "User entity for system access",
      "fields": [
        {
          "name": "id",
          "type": "Long",
          "isRequired": true,
          "isPrimaryKey": true,
          "isAutoIncrement": true
        },
        {
          "name": "username", 
          "type": "String",
          "isRequired": true,
          "isUnique": true,
          "maxLength": 50
        },
        {
          "name": "email",
          "type": "String", 
          "isRequired": true,
          "isUnique": true,
          "format": "email",
          "maxLength": 255
        },
        {
          "name": "active",
          "type": "Boolean",
          "isRequired": true, 
          "defaultValue": true
        },
        {
          "name": "createdAt",
          "type": "DateTime",
          "isRequired": true,
          "defaultValue": "NOW()"
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_user_username",
          "fields": ["username"],
          "isUnique": true
        },
        {
          "name": "idx_user_email", 
          "fields": ["email"],
          "isUnique": true
        }
      ],
      "constraints": [
        {
          "name": "chk_user_email_format",
          "type": "Check",
          "fields": ["email"],
          "expression": "email LIKE '%@%'" 
        }
      ]
    }
  ],
  "enums": [],
  "relationships": []
}
```

### Complex E-commerce Schema

```json
{
  "name": "ECommerceSchema",
  "version": "2.0.0",
  "description": "E-commerce schema with products, orders, and customers",
  "entities": [
    {
      "name": "User",
      "description": "Customer/user in the e-commerce system",
      "fields": [
        {
          "name": "id",
          "type": "Long",
          "isRequired": true,
          "isPrimaryKey": true,
          "isAutoIncrement": true
        },
        {
          "name": "email",
          "type": "String",
          "isRequired": true,
          "isUnique": true,
          "format": "email"
        },
        {
          "name": "firstName",
          "type": "String",
          "isRequired": true,
          "maxLength": 100
        },
        {
          "name": "lastName", 
          "type": "String",
          "isRequired": true,
          "maxLength": 100
        },
        {
          "name": "isPremium",
          "type": "Boolean",
          "isRequired": true,
          "defaultValue": false
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_user_email",
          "fields": ["email"],
          "isUnique": true
        }
      ]
    },
    {
      "name": "Product", 
      "description": "Product available for purchase",
      "fields": [
        {
          "name": "id",
          "type": "Long", 
          "isRequired": true,
          "isPrimaryKey": true,
          "isAutoIncrement": true
        },
        {
          "name": "name",
          "type": "String",
          "isRequired": true,
          "maxLength": 200
        },
        {
          "name": "description",
          "type": "Text",
          "isRequired": false
        },
        {
          "name": "price",
          "type": "Double", 
          "isRequired": true,
          "minimum": 0.0
        },
        {
          "name": "stockQuantity",
          "type": "Integer",
          "isRequired": true,
          "defaultValue": 0,
          "minimum": 0
        }
      ],
      "primaryKey": ["id"]
    }
  ],
  "enums": [
    {
      "name": "OrderStatus",
      "values": ["pending", "processing", "shipped", "delivered", "cancelled", "refunded"],
      "description": "Possible states for an order"
    }
  ],
  "relationships": [
    {
      "name": "user_orders",
      "type": "OneToMany",
      "sourceEntity": "User",
      "targetEntity": "Order",
      "sourceField": "id",
      "targetField": "userId",
      "onDelete": "Restrict",
      "onUpdate": "Cascade"
    }
  ]
}
```

## AI Code Generation Guidelines

UMI-ORM schema definitions are designed to maximize AI code generation accuracy. Following these guidelines ensures the 40% improvement in AI code generation accuracy mentioned in requirement SC-002:

### Naming Conventions

- Use **PascalCase** for entity names (e.g., "User", "UserProfile")
- Use **camelCase** for field names (e.g., "userId", "emailAddress")
- Use **snake_case** for index names (e.g., "idx_user_email", "uk_user_username")
- Use descriptive names that clearly communicate purpose

### Type Consistency

- Always specify types explicitly (don't rely on inference)
- Use consistent type mappings across the schema
- Provide validation rules where appropriate
- Use enums for fields with predefined value sets

### Documentation

- Include descriptive `description` fields for entities and fields
- Document constraint purposes explicitly
- Add examples to complex field definitions
- Describe relationships clearly

### Validation Patterns

The schema definition format enables the following validation patterns to be automatically generated:

- **Required field validation**: `isRequired` fields become mandatory in generated models
- **Type validation**: Generated code enforces type constraints  
- **Min/Max validation**: Generated code validates numeric ranges
- **Length validation**: Generated code validates string lengths
- **Pattern validation**: Generated code validates string patterns
- **Format validation**: Generated code validates format requirements (email, date-time, etc.)
- **Uniqueness validation**: Generated code can perform uniqueness checks
- **Relationship validation**: Generated code can validate referential integrity

## Performance Considerations

The schema definition format supports performance optimization through:

- **Index definitions** that become database indexes
- **Field indexing options** that affect query performance
- **Relationship definitions** that guide query optimization
- **Constraint definitions** that help with data integrity

## Database Compatibility

UMI-ORM automatically adapts schemas to different databases by:

- Converting field types to database-appropriate equivalents
- Creating appropriate table structures for the target database
- Implementing database-specific constraints and indexes
- Generating database-appropriate code and queries

## Migration Support

Schemas can evolve over time with versioning and migration support. For each version change:

1. Update the `version` field with appropriate semantic versioning
2. Update the `description` to document changes
3. Use the migration system to handle schema evolution in deployed systems

## Integration with Code Generation

The schema definition format integrates with UMI-ORM's code generation system to produce:

- Type-safe entity/model classes
- Validation methods
- Query builders
- API endpoints
- Documentation
- Unit and integration tests
- Examples and tutorials