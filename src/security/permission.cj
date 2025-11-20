package umi.orm.security

import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.UMIError
import umi.orm.utils.WhereClause
import umi.orm.utils.ComparisonOperator
import umi.orm.utils.ValidationResult
import std.time.DateTime
import std.time.Duration
import std.collections.Array
import std.collections.Dictionary

/// Permission Entity and Management

// MARK: - Permission Entity

/// Permission Entity
/// Represents a permission in the UMI-ORM system
public class Permission {
    public let id: String
    public let resource: String
    public let action: String
    public let conditions: Array<String>
    public let description: String?
    public let category: String?
    public let priority: Int32
    public let active: Bool
    public let createdAt: DateTime
    public let updatedAt: DateTime
    public let metadata: Dictionary<String, String>
    
    public init(
        id: String,
        resource: String,
        action: String,
        conditions: Array<String> = Array<String>(),
        description: String? = None,
        category: String? = None,
        priority: Int32 = 0,
        active: Bool = true,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.id = id
        self.resource = resource
        self.action = action
        self.conditions = conditions
        self.description = description
        self.category = category
        self.priority = priority
        self.active = active
        self.createdAt = DateTime.now()
        self.updatedAt = DateTime.now()
        self.metadata = metadata
    }
    
    /// Check if permission matches resource and action
    public func matches(resource: String, action: String): Bool {
        if (self.resource != resource) {
            return false
        }
        
        if (self.action != action) {
            return false
        }
        
        return true
    }
    
    /// Check if permission applies under specific conditions
    public func evaluateConditions(context: Dictionary<String, Any>): Bool {
        if (conditions.size == 0) {
            return true // No conditions means always allowed
        }
        
        for (condition in conditions) {
            if (!evaluateCondition(condition: condition, context: context)) {
                return false // All conditions must be satisfied
            }
        }
        
        return true
    }
    
    /// Get permission key in format "resource:action"
    public func getKey(): String {
        return "${resource}:${action}"
    }
    
    /// Validate permission data
    public func validate(): ValidationResult {
        if (id.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Permission ID cannot be empty"
            )
        }
        
        if (resource.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Resource cannot be empty"
            )
        }
        
        if (action.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Action cannot be empty"
            )
        }
        
        // Validate resource format
        let resourceParts = resource.split(":")
        if (resourceParts.size == 0 || resourceParts.size > 3) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Resource format should be 'resource' or 'resource:subresource'"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Convert to dictionary for serialization
    public func toDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["id"] = id
        result["resource"] = resource
        result["action"] = action
        result["conditions"] = conditions
        if (description != None) {
            result["description"] = description
        }
        if (category != None) {
            result["category"] = category
        }
        result["priority"] = priority
        result["active"] = active
        result["createdAt"] = createdAt.toString()
        result["updatedAt"] = updatedAt.toString()
        result["metadata"] = metadata
        
        return result
    }
    
    // Private methods
    
    private func evaluateCondition(condition: String, context: Dictionary<String, Any>): Bool {
        // Simple condition evaluation
        // In production, this would use a more sophisticated expression parser
        
        // Check for context value existence
        let conditionParts = condition.split(" ")
        if (conditionParts.size < 3) {
            return false
        }
        
        let contextKey = conditionParts[0].trim()
        let operator = conditionParts[1].trim()
        let expectedValue = conditionParts[2].trim()
        
        if (!context.hasKey(contextKey)) {
            return false
        }
        
        let actualValue = context[contextKey]
        let actualStr = valueToString(value: actualValue)
        
        // Simple operator matching
        match (operator) {
            case "=" => actualStr == expectedValue
            case "!=" => actualStr != expectedValue
            case ">" => compareValues(actual: actualStr, expected: expectedValue) > 0
            case ">=" => compareValues(actual: actualStr, expected: expectedValue) >= 0
            case "<" => compareValues(actual: actualStr, expected: expectedValue) < 0
            case "<=" => compareValues(actual: actualStr, expected: expectedValue) <= 0
            case "IN" => {
                let values = expectedValue.split(",")
                return values.contains(actualStr)
            }
            case "NOT IN" => {
                let values = expectedValue.split(",")
                return !values.contains(actualStr)
            }
            case _ => false
        }
    }
    
    private func valueToString(value: Any): String {
        match (value) {
            case String(s) => s
            case Int32(i) => i.toString()
            case Int64(i) => i.toString()
            case Float32(f) => f.toString()
            case Float64(f) => f.toString()
            case Bool(b) => b.toString()
            case DateTime(dt) => dt.toString()
            case _ => toString(value)
        }
    }
    
    private func compareValues(actual: String, expected: String): Int32 {
        // Simple numeric comparison if both are numbers
        if (isNumeric(value: actual) && isNumeric(value: expected)) {
            let actualNum = parseFloat64(actual)
            let expectedNum = parseFloat64(expected)
            if (actualNum != None && expectedNum != None) {
                if (actualNum > expectedNum) { return 1 }
                if (actualNum < expectedNum) { return -1 }
            }
        }
        
        // String comparison
        return actual.compareTo(expected)
    }
    
    private func isNumeric(value: String): Bool {
        let trimmed = value.trim()
        return trimmed.size > 0 && 
               trimmed.all { char -> char.isDigit() || char == '.' || char == '-' }
    }
}

/// Permission Category
/// Standard permission categories
public enum PermissionCategory {
    case UserManagement      // user:*, user.role, etc.
    case DataRead           // data:read, table:select, etc.
    case DataWrite          // data:write, table:insert, etc.
    case DataDelete         // data:delete, table:drop, etc.
    case SchemaManagement   // schema:create, schema:modify, etc.
    case SystemAdmin        // system:*, admin:*, etc.
    case SyncManagement      // sync:start, sync:stop, etc.
    case Reporting          // report:view, report:generate, etc.
    
    /// Get category name
    public func getName(): String {
        match (self) {
            case UserManagement => "user-management"
            case DataRead => "data-read"
            case DataWrite => "data-write"
            case DataDelete => "data-delete"
            case SchemaManagement => "schema-management"
            case SystemAdmin => "system-admin"
            case SyncManagement => "sync-management"
            case Reporting => "reporting"
        }
    }
    
    /// Get category description
    public func getDescription(): String {
        match (self) {
            case UserManagement => "User and role management permissions"
            case DataRead => "Data read and query permissions"
            case DataWrite => "Data write and modification permissions"
            case DataDelete => "Data deletion permissions"
            case SchemaManagement => "Database schema management permissions"
            case SystemAdmin => "System administration permissions"
            case SyncManagement => "Data synchronization permissions"
            case Reporting => "Reporting and analytics permissions"
        }
    }
}

/// Standard Permissions
/// Predefined common permissions
public class StandardPermissions {
    // User Management
    public static let USER_CREATE = Permission(
        id: "user-create",
        resource: "user",
        action: "create",
        description: "Create new users",
        category: PermissionCategory.UserManagement.getName(),
        priority: 1
    )
    
    public static let USER_READ = Permission(
        id: "user-read",
        resource: "user",
        action: "read",
        description: "View user information",
        category: PermissionCategory.UserManagement.getName(),
        priority: 1
    )
    
    public static let USER_UPDATE = Permission(
        id: "user-update",
        resource: "user",
        action: "update",
        description: "Update user information",
        category: PermissionCategory.UserManagement.getName(),
        priority: 1
    )
    
    public static let USER_DELETE = Permission(
        id: "user-delete",
        resource: "user",
        action: "delete",
        description: "Delete users",
        category: PermissionCategory.UserManagement.getName(),
        priority: 2
    )
    
    // Role Management
    public static let ROLE_CREATE = Permission(
        id: "role-create",
        resource: "role",
        action: "create",
        description: "Create new roles",
        category: PermissionCategory.UserManagement.getName(),
        priority: 1
    )
    
    public static let ROLE_READ = Permission(
        id: "role-read",
        resource: "role",
        action: "read",
        description: "View role information",
        category: PermissionCategory.UserManagement.getName(),
        priority: 1
    )
    
    public static let ROLE_UPDATE = Permission(
        id: "role-update",
        resource: "role",
        action: "update",
        description: "Update role information",
        category: PermissionCategory.UserManagement.getName(),
        priority: 1
    )
    
    public static let ROLE_DELETE = Permission(
        id: "role-delete",
        resource: "role",
        action: "delete",
        description: "Delete roles",
        category: PermissionCategory.UserManagement.getName(),
        priority: 2
    )
    
    // Data Operations
    public static let DATA_READ = Permission(
        id: "data-read",
        resource: "data",
        action: "read",
        description: "Read data from tables",
        category: PermissionCategory.DataRead.getName(),
        priority: 1
    )
    
    public static let DATA_WRITE = Permission(
        id: "data-write",
        resource: "data",
        action: "write",
        description: "Write data to tables",
        category: PermissionCategory.DataWrite.getName(),
        priority: 1
    )
    
    public static let DATA_DELETE = Permission(
        id: "data-delete",
        resource: "data",
        action: "delete",
        description: "Delete data from tables",
        category: PermissionCategory.DataDelete.getName(),
        priority: 2
    )
    
    // Schema Management
    public static let SCHEMA_CREATE = Permission(
        id: "schema-create",
        resource: "schema",
        action: "create",
        description: "Create new database schemas",
        category: PermissionCategory.SchemaManagement.getName(),
        priority: 1
    )
    
    public static let SCHEMA_READ = Permission(
        id: "schema-read",
        resource: "schema",
        action: "read",
        description: "View schema definitions",
        category: PermissionCategory.SchemaManagement.getName(),
        priority: 1
    )
    
    public static let SCHEMA_UPDATE = Permission(
        id: "schema-update",
        resource: "schema",
        action: "update",
        description: "Update schema definitions",
        category: PermissionCategory.SchemaManagement.getName(),
        priority: 1
    )
    
    public static let SCHEMA_DELETE = Permission(
        id: "schema-delete",
        resource: "schema",
        action: "delete",
        description: "Delete database schemas",
        category: PermissionCategory.SchemaManagement.getName(),
        priority: 2
    )
    
    // Sync Management
    public static let SYNC_START = Permission(
        id: "sync-start",
        resource: "sync",
        action: "start",
        description: "Start data synchronization",
        category: PermissionCategory.SyncManagement.getName(),
        priority: 1
    )
    
    public static let SYNC_STOP = Permission(
        id: "sync-stop",
        resource: "sync",
        action: "stop",
        description: "Stop data synchronization",
        category: PermissionCategory.SyncManagement.getName(),
        priority: 1
    )
    
    public static let SYNC_CONFIGURE = Permission(
        id: "sync-configure",
        resource: "sync",
        action: "configure",
        description: "Configure synchronization settings",
        category: PermissionCategory.SyncManagement.getName(),
        priority: 1
    )
    
    /// Get all standard permissions
    public static func getAll(): Array<Permission> {
        return [
            USER_CREATE, USER_READ, USER_UPDATE, USER_DELETE,
            ROLE_CREATE, ROLE_READ, ROLE_UPDATE, ROLE_DELETE,
            DATA_READ, DATA_WRITE, DATA_DELETE,
            SCHEMA_CREATE, SCHEMA_READ, SCHEMA_UPDATE, SCHEMA_DELETE,
            SYNC_START, SYNC_STOP, SYNC_CONFIGURE
        ]
    }
    
    /// Get permissions by category
    public static func getByCategory(category: PermissionCategory): Array<Permission> {
        return getAll().filter { perm -> perm.category == category.getName() }
    }
}

/// Permission Repository Interface
/// Defines contract for permission data access
public interface IPermissionRepository {
    /// Create a new permission
    func create(permission: Permission): Permission throws UMIError
    
    /// Get permission by ID
    func findById(id: String): Permission? throws UMIError
    
    /// Get permission by key (resource:action)
    func findByKey(resource: String, action: String): Permission? throws UMIError
    
    /// Update permission information
    func update(permission: Permission): Permission throws UMIError
    
    /// Delete permission by ID
    func delete(id: String): Unit throws UMIError
    
    /// List permissions with pagination
    func list(offset: Int32 = 0, limit: Int32 = 50): Array<Permission> throws UMIError
    
    /// Search permissions by criteria
    func search(criteria: PermissionSearchCriteria): Array<Permission> throws UMIError
    
    /// Get permissions by category
    func getByCategory(category: String): Array<Permission> throws UMIError
    
    /// Check if permission key exists
    func keyExists(resource: String, action: String): Bool throws UMIError
}

/// Permission Search Criteria
/// Defines search parameters for permissions
public class PermissionSearchCriteria {
    public let resource: String?
    public let action: String?
    public let category: String?
    public let active: Bool?
    public let priorityMin: Int32?
    public let priorityMax: Int32?
    public let createdAfter: DateTime?
    public let createdBefore: DateTime?
    
    public init(
        resource: String? = None,
        action: String? = None,
        category: String? = None,
        active: Bool? = None,
        priorityMin: Int32? = None,
        priorityMax: Int32? = None,
        createdAfter: DateTime? = None,
        createdBefore: DateTime? = None
    ) {
        self.resource = resource
        self.action = action
        self.category = category
        self.active = active
        self.priorityMin = priorityMin
        self.priorityMax = priorityMax
        self.createdAfter = createdAfter
        self.createdBefore = createdBefore
    }
    
    /// Convert to query conditions
    public func toQueryConditions(): Array<WhereClause> {
        var conditions = Array<WhereClause>()
        
        if (resource != None) {
            conditions.append(WhereClause(
                field: "resource",
                operator: ComparisonOperator.Like,
                value: resource
            ))
        }
        
        if (action != None) {
            conditions.append(WhereClause(
                field: "action",
                operator: ComparisonOperator.Like,
                value: action
            ))
        }
        
        if (category != None) {
            conditions.append(WhereClause(
                field: "category",
                operator: ComparisonOperator.Equals,
                value: category
            ))
        }
        
        if (active != None) {
            conditions.append(WhereClause(
                field: "active",
                operator: ComparisonOperator.Equals,
                value: active
            ))
        }
        
        if (priorityMin != None) {
            conditions.append(WhereClause(
                field: "priority",
                operator: ComparisonOperator.GreaterThanOrEqual,
                value: priorityMin
            ))
        }
        
        if (priorityMax != None) {
            conditions.append(WhereClause(
                field: "priority",
                operator: ComparisonOperator.LessThanOrEqual,
                value: priorityMax
            ))
        }
        
        if (createdAfter != None) {
            conditions.append(WhereClause(
                field: "createdAt",
                operator: ComparisonOperator.GreaterThanOrEqual,
                value: createdAfter
            ))
        }
        
        if (createdBefore != None) {
            conditions.append(WhereClause(
                field: "createdAt",
                operator: ComparisonOperator.LessThanOrEqual,
                value: createdBefore
            ))
        }
        
        return conditions
    }
}
