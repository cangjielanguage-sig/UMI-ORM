/*
 * UMI-ORM - Example Schema Files
 *
 * This file contains various example schemas demonstrating different features
 * and capabilities of the UMI-ORM schema definition system.
 */

package umi.orm.examples.schemas

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import umi.orm.core.*
import umi.orm.core.schema.*
import umi.orm.core.database.*

/// Example Schema Manager
public class ExampleSchemaManager {
    public init() {}
    
    /// Create a simple user schema example
    public func createSimpleUserSchema() -> Schema {
        return Schema(
            name: "SimpleUserSchema",
            version: "1.0.0",
            description: "Simple user schema with basic fields",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "Basic user entity",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "Unique identifier for the user",
                            isRequired: true,
                            isPrimaryKey: true,
                            isAutoIncrement: true
                        ),
                        FieldSchema(
                            name: "username",
                            type: .String,
                            description: "Unique username for login",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 50
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            description: "User's email address",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255
                        ),
                        FieldSchema(
                            name: "isActive",
                            type: .Boolean,
                            description: "Whether the user account is active",
                            isRequired: true,
                            defaultValue: true
                        ),
                        FieldSchema(
                            name: "createdAt",
                            type: .DateTime,
                            description: "When the user was created",
                            isRequired: true,
                            defaultValue: "NOW()"
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(
                            name: "idx_user_username",
                            fields: ["username"],
                            isUnique: true
                        ),
                        IndexSchema(
                            name: "idx_user_email",
                            fields: ["email"],
                            isUnique: true
                        )
                    ],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
    }
    
    /// Create a complex e-commerce schema example
    public func createECommerceSchema() -> Schema {
        return Schema(
            name: "ECommerceSchema",
            version: "1.2.0",
            description: "Comprehensive e-commerce schema with products, users, orders, and reviews",
            entities: [
                EntitySchema(
                    name: "User",
                    description: "E-commerce user entity with personal information and preferences",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, isUnique: true, maxLength: 50),
                        FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                        FieldSchema(name: "firstName", type: .String, isRequired: false, maxLength: 100),
                        FieldSchema(name: "lastName", type: .String, isRequired: false, maxLength: 100),
                        FieldSchema(name: "isPremium", type: .Boolean, isRequired: true, defaultValue: false),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()"),
                        FieldSchema(name: "updatedAt", type: .DateTime, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_user_username", fields: ["username"], isUnique: true),
                        IndexSchema(name: "idx_user_email", fields: ["email"], isUnique: true)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_user_name_required_if_premium", 
                            type: .Check, 
                            fields: ["firstName", "lastName"], 
                            expression: "NOT (isPremium = TRUE AND (firstName IS NULL OR lastName IS NULL))",
                            description: "Premium users must have names defined"
                        )
                    ],
                    relationships: []
                ),
                EntitySchema(
                    name: "Product",
                    description: "Product entity with pricing, inventory, and categorization",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 200),
                        FieldSchema(name: "description", type: .Text, isRequired: false),
                        FieldSchema(name: "sku", type: .String, isRequired: true, isUnique: true, maxLength: 100),
                        FieldSchema(name: "price", type: .Decimal(precision: 10, scale: 2), isRequired: true, minimum: 0.0),
                        FieldSchema(name: "stockQuantity", type: .Integer, isRequired: true, minimum: 0),
                        FieldSchema(name: "category", type: .String, isRequired: true, maxLength: 100),
                        FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_product_sku", fields: ["sku"], isUnique: true),
                        IndexSchema(name: "idx_product_category", fields: ["category"], isUnique: false),
                        IndexSchema(name: "idx_product_active", fields: ["isActive"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_product_price_positive",
                            type: .Check,
                            fields: ["price"],
                            expression: "price >= 0",
                            description: "Product price must be positive"
                        ),
                        ConstraintSchema(
                            name: "chk_stock_non_negative",
                            type: .Check,
                            fields: ["stockQuantity"],
                            expression: "stockQuantity >= 0",
                            description: "Stock quantity must be non-negative"
                        )
                    ],
                    relationships: []
                ),
                EntitySchema(
                    name: "Order",
                    description: "Order entity linking users to their purchases",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "userId", type: .Long, isRequired: true),  // Foreign key to User
                        FieldSchema(name: "totalAmount", type: .Decimal(precision: 12, scale: 2), isRequired: true, minimum: 0.0),
                        FieldSchema(name: "status", type: .String, isRequired: true, defaultValue: "pending"),
                        FieldSchema(name: "placedAt", type: .DateTime, isRequired: true, defaultValue: "NOW()"),
                        FieldSchema(name: "shippedAt", type: .DateTime, isRequired: false),
                        FieldSchema(name: "deliveredAt", type: .DateTime, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_order_userId", fields: ["userId"], isUnique: false),
                        IndexSchema(name: "idx_order_status", fields: ["status"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_order_status_valid",
                            type: .Check,
                            fields: ["status"],
                            expression: "status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled', 'refunded')",
                            description: "Order status must be one of the valid values"
                        )
                    ],
                    relationships: []
                ),
                EntitySchema(
                    name: "OrderItem",
                    description: "Individual items in an order",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "orderId", type: .Long, isRequired: true),  // Foreign key to Order
                        FieldSchema(name: "productId", type: .Long, isRequired: true), // Foreign key to Product
                        FieldSchema(name: "quantity", type: .Integer, isRequired: true, minimum: 1),
                        FieldSchema(name: "unitPrice", type: .Decimal(precision: 10, scale: 2), isRequired: true, minimum: 0.0),
                        FieldSchema(name: "subtotal", type: .Decimal(precision: 12, scale: 2), isRequired: true, minimum: 0.0)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_order_item_orderId", fields: ["orderId"], isUnique: false),
                        IndexSchema(name: "idx_order_item_productId", fields: ["productId"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_quantity_positive",
                            type: .Check,
                            fields: ["quantity"],
                            expression: "quantity > 0",
                            description: "Order item quantity must be positive"
                        )
                    ],
                    relationships: []
                ),
                EntitySchema(
                    name: "Review",
                    description: "User reviews for products",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "userId", type: .Long, isRequired: true),    // Foreign key to User
                        FieldSchema(name: "productId", type: .Long, isRequired: true), // Foreign key to Product
                        FieldSchema(name: "rating", type: .Integer, isRequired: true, minimum: 1, maximum: 5),
                        FieldSchema(name: "title", type: .String, isRequired: false, maxLength: 200),
                        FieldSchema(name: "content", type: .Text, isRequired: false),
                        FieldSchema(name: "isVerifiedPurchase", type: .Boolean, isRequired: true, defaultValue: false),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_review_userId", fields: ["userId"], isUnique: false),
                        IndexSchema(name: "idx_review_productId", fields: ["productId"], isUnique: false),
                        IndexSchema(name: "idx_review_rating", fields: ["rating"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_rating_range",
                            type: .Check,
                            fields: ["rating"],
                            expression: "rating >= 1 AND rating <= 5",
                            description: "Review rating must be between 1 and 5"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "OrderStatus",
                    values: ["pending", "processing", "shipped", "delivered", "cancelled", "refunded"],
                    description: "Possible order statuses"
                ),
                SchemaEnum(
                    name: "UserRole",
                    values: ["customer", "premium_customer", "admin", "merchant"],
                    description: "Possible roles for users"
                )
            ],
            relationships: [
                // Define relationships between entities
                RelationshipSchema(
                    name: "user_orders",
                    type: .OneToMany,
                    sourceEntity: "User",
                    targetEntity: "Order",
                    sourceField: "id",
                    targetField: "userId",
                    onDelete: .Restrict,
                    onUpdate: .Cascade,
                    description: "Users have many orders"
                ),
                RelationshipSchema(
                    name: "order_items",
                    type: .OneToMany,
                    sourceEntity: "Order",
                    targetEntity: "OrderItem",
                    sourceField: "id",
                    targetField: "orderId",
                    onDelete: .Cascade,
                    onUpdate: .Restrict,
                    description: "Orders have many order items"
                ),
                RelationshipSchema(
                    name: "product_order_items",
                    type: .OneToMany,
                    sourceEntity: "Product",
                    targetEntity: "OrderItem",
                    sourceField: "id",
                    targetField: "productId",
                    onDelete: .Restrict,
                    onUpdate: .Cascade,
                    description: "Products appear in many order items"
                ),
                RelationshipSchema(
                    name: "user_reviews",
                    type: .OneToMany,
                    sourceEntity: "User",
                    targetEntity: "Review",
                    sourceField: "id",
                    targetField: "userId",
                    onDelete: .Restrict,
                    onUpdate: .Cascade,
                    description: "Users have many reviews"
                )
            ]
        )
    }
    
    /// Create a blog schema example
    public func createBlogSchema() -> Schema {
        return Schema(
            name: "BlogSchema",
            version: "1.0.0",
            description: "Schema for a blog system with posts, authors, categories, comments, and tags",
            entities: [
                EntitySchema(
                    name: "Author",
                    description: "Blog author entity",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "username", type: .String, isRequired: true, isUnique: true, maxLength: 50),
                        FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                        FieldSchema(name: "displayName", type: .String, isRequired: true, maxLength: 100),
                        FieldSchema(name: "biography", type: .Text, isRequired: false),
                        FieldSchema(name: "profilePictureUrl", type: .String, isRequired: false, maxLength: 500),
                        FieldSchema(name: "isVerified", type: .Boolean, isRequired: true, defaultValue: false),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_author_username", fields: ["username"], isUnique: true),
                        IndexSchema(name: "idx_author_email", fields: ["email"], isUnique: true)
                    ],
                    constraints: [],
                    relationships: []
                ),
                EntitySchema(
                    name: "Post",
                    description: "Blog post entity",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "authorId", type: .Long, isRequired: true),  // Foreign key to Author
                        FieldSchema(name: "title", type: .String, isRequired: true, maxLength: 200),
                        FieldSchema(name: "slug", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                        FieldSchema(name: "content", type: .Text, isRequired: true),
                        FieldSchema(name: "excerpt", type: .Text, isRequired: false),
                        FieldSchema(name: "status", type: .String, isRequired: true, defaultValue: "draft"),
                        FieldSchema(name: "publishedAt", type: .DateTime, isRequired: false),
                        FieldSchema(name: "viewCount", type: .Long, isRequired: true, defaultValue: 0),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()"),
                        FieldSchema(name: "updatedAt", type: .DateTime, isRequired: false)
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_post_authorId", fields: ["authorId"], isUnique: false),
                        IndexSchema(name: "idx_post_slug", fields: ["slug"], isUnique: true),
                        IndexSchema(name: "idx_post_status", fields: ["status"], isUnique: false),
                        IndexSchema(name: "idx_post_publishedAt", fields: ["publishedAt"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_post_published_date_if_published",
                            type: .Check,
                            fields: ["status", "publishedAt"],
                            expression: "NOT (status = 'published' AND publishedAt IS NULL)",
                            description: "Published posts must have a publication date"
                        )
                    ],
                    relationships: []
                ),
                EntitySchema(
                    name: "Comment",
                    description: "Comments on blog posts",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "postId", type: .Long, isRequired: true),  // Foreign key to Post
                        FieldSchema(name: "authorId", type: .Long, isRequired: false), // Optional - can be by guest
                        FieldSchema(name: "authorName", type: .String, isRequired: false, maxLength: 100), // For guest comments
                        FieldSchema(name: "authorEmail", type: .String, isRequired: false, maxLength: 255), // For guest comments
                        FieldSchema(name: "content", type: .Text, isRequired: true),
                        FieldSchema(name: "parentId", type: .Long, isRequired: false), // For nested comments
                        FieldSchema(name: "isApproved", type: .Boolean, isRequired: true, defaultValue: false),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_comment_postId", fields: ["postId"], isUnique: false),
                        IndexSchema(name: "idx_comment_parentId", fields: ["parentId"], isUnique: false)
                    ],
                    constraints: [],
                    relationships: []
                ),
                EntitySchema(
                    name: "Tag",
                    description: "Tags for blog posts",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, isUnique: true, maxLength: 100),
                        FieldSchema(name: "description", type: .Text, isRequired: false),
                        FieldSchema(name: "slug", type: .String, isRequired: true, isUnique: true, maxLength: 100),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_tag_name", fields: ["name"], isUnique: true),
                        IndexSchema(name: "idx_tag_slug", fields: ["slug"], isUnique: true)
                    ],
                    constraints: [],
                    relationships: []
                ),
                EntitySchema(
                    name: "PostTag",
                    description: "Many-to-many relationship between Posts and Tags",
                    fields: [
                        FieldSchema(name: "postId", type: .Long, isRequired: true),  // Composite primary key
                        FieldSchema(name: "tagId", type: .Long, isRequired: true)    // Composite primary key
                    ],
                    primaryKey: ["postId", "tagId"],
                    indexes: [],
                    constraints: [],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "PostStatus",
                    values: ["draft", "published", "archived", "review_pending"],
                    description: "Possible statuses for blog posts"
                )
            ],
            relationships: [
                RelationshipSchema(
                    name: "author_posts",
                    type: .OneToMany,
                    sourceEntity: "Author",
                    targetEntity: "Post", 
                    sourceField: "id",
                    targetField: "authorId",
                    onDelete: .Restrict,
                    onUpdate: .Cascade,
                    description: "Authors have many posts"
                ),
                RelationshipSchema(
                    name: "post_comments",
                    type: .OneToMany,
                    sourceEntity: "Post",
                    targetEntity: "Comment",
                    sourceField: "id", 
                    targetField: "postId",
                    onDelete: .Cascade,
                    onUpdate: .Restrict,
                    description: "Posts have many comments"
                ),
                RelationshipSchema(
                    name: "post_tags",
                    type: .ManyToMany,
                    sourceEntity: "Post",
                    targetEntity: "Tag",
                    sourceField: "id",
                    targetField: "id",
                    junctionTable: "PostTag",
                    onDelete: .Cascade,
                    onUpdate: .Restrict,
                    description: "Posts and tags have many-to-many relationship"
                )
            ]
        )
    }
    
    /// Create a simple inventory schema example
    public func createInventorySchema() -> Schema {
        return Schema(
            name: "InventorySchema",
            version: "1.1.0",
            description: "Simple inventory management schema with warehouses, products, and stock",
            entities: [
                EntitySchema(
                    name: "Warehouse",
                    description: "Warehouse entity for inventory locations",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                        FieldSchema(name: "address", type: .String, isRequired: true, maxLength: 500),
                        FieldSchema(name: "city", type: .String, isRequired: true, maxLength: 100),
                        FieldSchema(name: "country", type: .String, isRequired: true, maxLength: 50),
                        FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_warehouse_name", fields: ["name"], isUnique: true)
                    ],
                    constraints: [],
                    relationships: []
                ),
                EntitySchema(
                    name: "Product",
                    description: "Product entity for inventory items",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 200),
                        FieldSchema(name: "description", type: .Text, isRequired: false),
                        FieldSchema(name: "sku", type: .String, isRequired: true, isUnique: true, maxLength: 100),
                        FieldSchema(name: "category", type: .String, isRequired: false, maxLength: 100),
                        FieldSchema(name: "unitWeight", type: .Decimal(precision: 8, scale: 3), isRequired: false),  // kg
                        FieldSchema(name: "unitVolume", type: .Decimal(precision: 8, scale: 4), isRequired: false),  // L
                        FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                        FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_product_sku", fields: ["sku"], isUnique: true)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_unit_weight_positive",
                            type: .Check,
                            fields: ["unitWeight"],
                            expression: "unitWeight > 0",
                            description: "Unit weight must be positive"
                        )
                    ],
                    relationships: []
                ),
                EntitySchema(
                    name: "Stock",
                    description: "Stock levels in different warehouses",
                    fields: [
                        FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                        FieldSchema(name: "warehouseId", type: .Long, isRequired: true),  // Foreign key to Warehouse
                        FieldSchema(name: "productId", type: .Long, isRequired: true),     // Foreign key to Product
                        FieldSchema(name: "quantity", type: .Integer, isRequired: true, minimum: 0),
                        FieldSchema(name: "reservedQuantity", type: .Integer, isRequired: true, defaultValue: 0, minimum: 0),
                        FieldSchema(name: "availableQuantity", type: .Integer, isRequired: true, minimum: 0),
                        FieldSchema(name: "lastUpdated", type: .DateTime, isRequired: true, defaultValue: "NOW()")
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_stock_warehouse_product", fields: ["warehouseId", "productId"], isUnique: true),
                        IndexSchema(name: "idx_stock_productId", fields: ["productId"], isUnique: false)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_available_non_negative",
                            type: .Check,
                            fields: ["availableQuantity"],
                            expression: "availableQuantity >= 0",
                            description: "Available quantity must be non-negative"
                        ),
                        ConstraintSchema(
                            name: "chk_quantity_greater_than_reserved",
                            type: .Check,
                            fields: ["quantity", "reservedQuantity"],
                            expression: "quantity >= reservedQuantity",
                            description: "Total quantity must be greater than or equal to reserved quantity"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "ProductCategory",
                    values: ["electronics", "clothing", "food", "books", "toys", "furniture", "sports", "beauty"],
                    description: "Categories for inventory products"
                )
            ],
            relationships: [
                RelationshipSchema(
                    name: "warehouse_stocks",
                    type: .OneToMany,
                    sourceEntity: "Warehouse",
                    targetEntity: "Stock",
                    sourceField: "id",
                    targetField: "warehouseId",
                    onDelete: .Restrict,
                    onUpdate: .Cascade,
                    description: "Warehouses have many stock records"
                ),
                RelationshipSchema(
                    name: "product_stocks",
                    type: .OneToMany,
                    sourceEntity: "Product",
                    targetEntity: "Stock",
                    sourceField: "id",
                    targetField: "productId",
                    onDelete: .Restrict,
                    onUpdate: .Cascade,
                    description: "Products appear in many stock records"
                )
            ]
        )
    }
    
    /// Create a schema with complex validation rules
    public func createSchemaWithComplexValidation() -> Schema {
        return Schema(
            name: "ComplexValidationSchema",
            version: "1.0.0",
            description: "Schema with complex validation rules and constraints",
            entities: [
                EntitySchema(
                    name: "ComplexEntity",
                    description: "Entity with complex validation constraints",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "Primary identifier",
                            isRequired: true,
                            isPrimaryKey: true,
                            isAutoIncrement: true
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            description: "Email with format validation",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255,
                            pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
                        ),
                        FieldSchema(
                            name: "age",
                            type: .Integer,
                            description: "Age with range validation",
                            isRequired: true,
                            minimum: 0,
                            maximum: 150
                        ),
                        FieldSchema(
                            name: "salary",
                            type: .Decimal(precision: 12, scale: 2),
                            description: "Salary with range validation",
                            isRequired: true,
                            minimum: 0.0,
                            maximum: 10000000.0
                        ),
                        FieldSchema(
                            name: "registrationDate",
                            type: .DateTime,
                            description: "Date when entity was registered",
                            isRequired: true,
                            defaultValue: "NOW()"
                        ),
                        FieldSchema(
                            name: "lastLoginDate",
                            type: .DateTime,
                            description: "Date of last login (cannot be before registration)",
                            isRequired: false
                        ),
                        FieldSchema(
                            name: "status",
                            type: .String,
                            description: "Entity status",
                            isRequired: true,
                            defaultValue: "active"
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(name: "idx_complex_email", fields: ["email"], isUnique: true)
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_age_valid_range",
                            type: .Check,
                            fields: ["age"],
                            expression: "age >= 0 AND age <= 150",
                            description: "Age must be between 0 and 150"
                        ),
                        ConstraintSchema(
                            name: "chk_salary_positive",
                            type: .Check,
                            fields: ["salary"],
                            expression: "salary >= 0",
                            description: "Salary must be positive"
                        ),
                        ConstraintSchema(
                            name: "chk_last_login_after_registration",
                            type: .Check,
                            fields: ["lastLoginDate", "registrationDate"],
                            expression: "lastLoginDate IS NULL OR lastLoginDate >= registrationDate",
                            description: "Last login date cannot be before registration date"
                        ),
                        ConstraintSchema(
                            name: "chk_status_valid_values",
                            type: .Check,
                            fields: ["status"],
                            expression: "status IN ('active', 'inactive', 'suspended', 'pending')",
                            description: "Status must be one of the valid values"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [
                SchemaEnum(
                    name: "EntityStatus",
                    values: ["active", "inactive", "suspended", "pending"],
                    description: "Valid statuses for entities"
                )
            ],
            relationships: []
        )
    }
    
    /// Get all example schemas
    public func getAllExampleSchemas() -> Array<Schema> {
        return [
            self.createSimpleUserSchema(),
            self.createECommerceSchema(),
            self.createBlogSchema(),
            self.createInventorySchema(),
            self.createSchemaWithComplexValidation()
        ]
    }
}

/// Example Schema Writer to generate files
public class ExampleSchemaWriter {
    private var schemaManager: ExampleSchemaManager
    private var outputDir: String
    
    public init(outputDir: String = "./examples/schemas/") {
        self.schemaManager = ExampleSchemaManager()
        self.outputDir = outputDir
    }
    
    /// Write all example schemas to files
    public func writeAllExampleSchemas() throws {
        try fs.createDirectory(path: self.outputDir, recursive: true)
        
        let schemas = self.schemaManager.getAllExampleSchemas()
        
        for schema in schemas {
            let fileName = self.outputDir + schema.name.snakeCase() + "_schema.json"
            let json = self.convertSchemaToJSON(schema: schema)
            try fs.writeFile(path: fileName, content: json)
            
            print("Written schema: \(fileName)")
        }
    }
    
    /// Write a specific schema to file
    public func writeSchema(schema: Schema, fileName: String? = None) throws {
        let actualFileName = fileName ?? self.outputDir + schema.name.snakeCase() + "_schema.json"
        let json = self.convertSchemaToJSON(schema: schema)
        try fs.createDirectory(path: self.outputDir, recursive: true)
        try fs.writeFile(path: actualFileName, content: json)
        print("Written schema: \(actualFileName)")
    }
    
    /// Convert schema to JSON for file output
    private func convertSchemaToJSON(schema: Schema) -> String {
        var json = "{\n"
        json += "  \"name\": \"\(schema.name)\",\n"
        json += "  \"version\": \"\(schema.version)\",\n"
        json += "  \"description\": \"\(schema.description)\",\n"
        
        // Add entities
        json += "  \"entities\": [\n"
        for (i, entity) in schema.entities.enumerate() {
            if i > 0 {
                json += ",\n"
            }
            json += "    {\n"
            json += "      \"name\": \"\(entity.name)\",\n"
            json += "      \"description\": \"\(entity.description)\",\n"
            
            // Add fields
            json += "      \"fields\": [\n"
            for (j, field) in entity.fields.enumerate() {
                if j > 0 {
                    json += ",\n"
                }
                json += "        {\n"
                json += "          \"name\": \"\(field.name)\",\n"
                json += "          \"type\": \"\(self.mapFieldTypeToSchemaString(fieldType: field.type))\",\n"
                json += "          \"description\": \"\(field.description)\",\n"
                json += "          \"isRequired\": \(field.isRequired),\n"
                json += "          \"isPrimaryKey\": \(field.isPrimaryKey),\n"
                json += "          \"isAutoIncrement\": \(field.isAutoIncrement),\n"
                json += "          \"isUnique\": \(field.isUnique),\n"
                json += "          \"isIndexed\": \(field.isIndexed),\n"
                
                if let maxLength = field.maxLength {
                    json += "          \"maxLength\": \(maxLength),\n"
                }
                
                if let pattern = field.pattern {
                    json += "          \"pattern\": \"\(pattern)\",\n"
                }
                
                if let minVal = field.minimum {
                    json += "          \"minimum\": \(minVal),\n"
                }
                
                if let maxVal = field.maximum {
                    json += "          \"maximum\": \(maxVal),\n"
                }
                
                if let defaultValue = field.defaultValue {
                    json += "          \"defaultValue\": \"\(String(describing: defaultValue))\",\n"
                }
                
                json += "        }"
            }
            json += "\n      ],\n"
            
            // Add primary key
            json += "      \"primaryKey\": [\(entity.primaryKey.map { "\"\($0)\"" }.joined(separator: ", "))],\n"
            
            // Add indexes
            json += "      \"indexes\": [\n"
            for (j, index) in entity.indexes.enumerate() {
                if j > 0 {
                    json += ",\n"
                }
                json += "        {\n"
                json += "          \"name\": \"\(index.name)\",\n"
                json += "          \"fields\": [\(index.fields.map { "\"\($0)\"" }.joined(separator: ", "))],\n"
                json += "          \"isUnique\": \(index.isUnique),\n"
                json += "          \"type\": \"\(index.type.toString())\"\n"
                json += "        }"
            }
            json += "\n      ],\n"
            
            // Add constraints
            json += "      \"constraints\": [\n"
            for (j, constraint) in entity.constraints.enumerate() {
                if j > 0 {
                    json += ",\n"
                }
                json += "        {\n"
                json += "          \"name\": \"\(constraint.name)\",\n"
                json += "          \"type\": \"\(constraint.type.toString())\",\n"
                json += "          \"fields\": [\(constraint.fields.map { "\"\($0)\"" }.joined(separator: ", "))],\n"
                json += "          \"expression\": \"\(constraint.expression)\",\n"
                json += "          \"description\": \"\(constraint.description)\"\n"
                json += "        }"
            }
            json += "\n      ]\n"
            
            json += "    }"
        }
        json += "\n  ],\n"
        
        // Add enums
        json += "  \"enums\": [\n"
        for (i, enumDef) in schema.enums.enumerate() {
            if i > 0 {
                json += ",\n"
            }
            json += "    {\n"
            json += "      \"name\": \"\(enumDef.name)\",\n"
            json += "      \"values\": [\(enumDef.values.map { "\"\($0)\"" }.joined(separator: ", "))],\n"
            json += "      \"description\": \"\(enumDef.description)\"\n"
            json += "    }"
        }
        json += "\n  ],\n"
        
        // Add relationships
        json += "  \"relationships\": [\n"
        for (i, relationship) in schema.relationships.enumerate() {
            if i > 0 {
                json += ",\n"
            }
            json += "    {\n"
            json += "      \"name\": \"\(relationship.name)\",\n"
            json += "      \"type\": \"\(relationship.type.toString())\",\n"
            json += "      \"sourceEntity\": \"\(relationship.sourceEntity)\",\n"
            json += "      \"targetEntity\": \"\(relationship.targetEntity)\",\n"
            json += "      \"sourceField\": \"\(relationship.sourceField)\",\n"
            json += "      \"targetField\": \"\(relationship.targetField)\",\n"
            json += "      \"onDelete\": \"\(relationship.onDelete.toString())\",\n"
            json += "      \"onUpdate\": \"\(relationship.onUpdate.toString())\",\n"
            json += "      \"description\": \"\(relationship.description)\"\n"
            json += "    }"
        }
        json += "\n  ]\n"
        
        json += "}"
        return json
    }
    
    /// Map field type to schema string representation
    private func mapFieldTypeToSchemaString(fieldType: FieldType) -> String {
        switch fieldType {
            case .String: return "String"
            case .Integer: return "Integer"
            case .Long: return "Long"
            case .Float: return "Float"
            case .Double: return "Double"
            case .Boolean: return "Boolean"
            case .DateTime: return "DateTime"
            case .Date: return "Date"
            case .Time: return "Time"
            case .UUID: return "UUID"
            case .Binary: return "Binary"
            case .Text: return "Text"
            case .Json: return "JSON"
            case .Array(let elementType): return "Array<\(self.mapFieldTypeToSchemaString(fieldType: elementType))>"
            case .Map(let keyType, let valueType): return "Map<\(self.mapFieldTypeToSchemaString(fieldType: keyType)),\(self.mapFieldTypeToSchemaString(fieldType: valueType))>"
            case .Custom(let typeName): return typeName
            case .VarChar(let maxLength): return "VarChar(\(maxLength))"
            case .Decimal(let precision, let scale): return "Decimal(\(precision),\(scale))"
        }
    }
}

/// Documentation utilities for examples
public class DocumentationUtils {
    /// Convert Any value to JSONValue
    public static func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(string: str)
            case let int as Int64:
                return JsonValue(number: Double(int))
            case let int32 as Int32:
                return JsonValue(number: Double(int32))
            case let double as Double:
                return JsonValue(number: double)
            case let bool as Bool:
                return JsonValue(bool: bool)
            case let date as DateTime:
                return JsonValue(string: date.toString())
            case let jsonObj as JsonObject:
                return JsonValue(object: jsonObj)
            default:
                return JsonValue(string: String(describing: value))
        }
    }
    
    /// Map alert level to logger level
    public static func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
        switch level {
            case .Info: return .INFO
            case .Warning: return .WARN
            case .Alert: return .ERROR
            case .Critical: return .ERROR
            case .Emergency: return .FATAL
        }
    }
    
    /// Check if alert should be subject to cooldown
    public static func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
        if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
            if let lastAlertTime = lastAlertTimes[operationId] {
                let timeSinceLast = DateTime.now().timeIntervalSince(lastAlertTime)
                return timeSinceLast < cooldownPeriod
            }
            
            // Update the time for this operation
            lastAlertTimes[operationId] = DateTime.now()
        }
        
        return false
    }
    
    /// Update alert statistics for new alert
    public static func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
        stats.totalAlerts += 1
        stats.activeAlerts += 1
        stats.lastAlertTime = DateTime.now()
        
        switch alert.level {
            case .Info: stats.infoAlerts += 1
            case .Warning: stats.warningAlerts += 1
            case .Alert: stats.alertAlerts += 1
            case .Critical: stats.criticalAlerts += 1
            case .Emergency: stats.emergencyAlerts += 1
        }
        
        switch alert.alertType {
            case .LatencyExceeded: stats.latencyAlerts += 1
            case .SyncFailed, .ConnectionLost: stats.syncFailureAlerts += 1
            case .HighErrorRate: stats.errorRateAlerts += 1
            case .LowThroughput: stats.throughputAlerts += 1
            case .ConnectionIssue: stats.connectionAlerts += 1
            default: break
        }
    }
}

/// Alert Error for the monitoring system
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
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    public var alertRatePerMinute: Double = 0.0
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeSince = DateTime.now().timeIntervalSince(lastTime)
            return Double(self.totalAlerts) / (timeSince.seconds / 60.0)
        }
        return 0.0
    }
}
