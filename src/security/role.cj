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

/// Role Entity and Management

// MARK: - Role Entity

/// Role Entity
/// Represents a role in the UMI-ORM system
public class Role {
    public let id: String
    public let name: String
    public let description: String?
    public let permissions: Array<Permission>
    public let hierarchical: Bool
    public let parentId: String?
    public let level: Int32
    public let active: Bool
    public let createdAt: DateTime
    public let updatedAt: DateTime
    public let metadata: Dictionary<String, String>
    
    public init(
        id: String,
        name: String,
        description: String? = None,
        permissions: Array<Permission> = Array<Permission>(),
        hierarchical: Bool = false,
        parentId: String? = None,
        level: Int32 = 0,
        active: Bool = true,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.permissions = permissions
        self.hierarchical = hierarchical
        self.parentId = parentId
        self.level = level
        self.active = active
        self.createdAt = DateTime.now()
        self.updatedAt = DateTime.now()
        self.metadata = metadata
    }
    
    /// Check if role has specific permission
    public func hasPermission(resource: String, action: String): Bool {
        for (permission in permissions) {
            if (permission.resource == resource && permission.action == action) {
                return true
            }
        }
        return false
    }
    
    /// Check if role has any of specified permissions
    public func hasAnyPermission(permissionChecks: Array<PermissionCheck>): Bool {
        for (check in permissionChecks) {
            if (hasPermission(resource: check.resource, action: check.action)) {
                return true
            }
        }
        return false
    }
    
    /// Get all permissions (including inherited if hierarchical)
    public func getAllPermissions(): Array<Permission> {
        var allPerms = Array<Permission>(permissions)
        
        if (hierarchical) {
            // Would need to fetch parent role permissions
            // For now, return direct permissions only
        }
        
        return allPerms
    }
    
    /// Check if role is child of another role
    public func isChildOf(parentRoleId: String): Bool {
        if (!hierarchical || parentId == None) {
            return false
        }
        return parentId == parentRoleId
    }
    
    /// Check if role is parent of another role
    public func isParentOf(childRoleId: String): Bool {
        if (!hierarchical) {
            return false
        }
        // This would require repository access to check child relationships
        return false
    }
    
    /// Validate role data
    public func validate(): ValidationResult {
        if (id.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role ID cannot be empty"
            )
        }
        
        if (name.isEmpty || name.size < 2) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role name must be at least 2 characters"
            )
        }
        
        if (level < 0) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role level cannot be negative"
            )
        }
        
        if (hierarchical && parentId != None && parentId == id) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role cannot be its own parent in hierarchy"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Convert to dictionary for serialization
    public func toDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["id"] = id
        result["name"] = name
        if (description != None) {
            result["description"] = description
        }
        result["permissions"] = permissions.map { p -> p.toDictionary() }
        result["hierarchical"] = hierarchical
        if (parentId != None) {
            result["parentId"] = parentId
        }
        result["level"] = level
        result["active"] = active
        result["createdAt"] = createdAt.toString()
        result["updatedAt"] = updatedAt.toString()
        result["metadata"] = metadata
        
        return result
    }
}

/// Role Hierarchy Helper
/// Manages hierarchical role relationships
public class RoleHierarchy {
    private let roles: Array<Role>
    
    public init(roles: Array<Role>) {
        self.roles = roles
    }
    
    /// Get all child roles of a parent role
    public func getChildRoles(parentId: String): Array<Role> {
        return roles.filter { role -> role.parentId == parentId }
    }
    
    /// Get all parent roles in hierarchy chain
    public func getParentChain(roleId: String): Array<Role> {
        var chain = Array<Role>()
        var currentRole = findRole(id: roleId)
        
        while (currentRole != None && currentRole.parentId != None) {
            chain.append(currentRole)
            currentRole = findRole(id: currentRole.parentId)
        }
        
        return chain
    }
    
    /// Check if role has permission (including inherited)
    public func hasPermission(roleId: String, resource: String, action: String): Bool {
        let role = findRole(id: roleId)
        if (role == None) {
            return false
        }
        
        // Check direct permissions
        if (role.hasPermission(resource: resource, action: action)) {
            return true
        }
        
        // Check inherited permissions if hierarchical
        if (role.hierarchical) {
            let parentChain = getParentChain(roleId: roleId)
            for (parentRole in parentChain) {
                if (parentRole.hasPermission(resource: resource, action: action)) {
                    return true
                }
            }
        }
        
        return false
    }
    
    /// Get role by ID
    private func findRole(id: String): Role? {
        for (role in roles) {
            if (role.id == id) {
                return role
            }
        }
        return None
    }
}

/// Role Repository Interface
/// Defines contract for role data access
public interface IRoleRepository {
    /// Create a new role
    func create(role: Role): Role throws UMIError
    
    /// Get role by ID
    func findById(id: String): Role? throws UMIError
    
    /// Get role by name
    func findByName(name: String): Role? throws UMIError
    
    /// Update role information
    func update(role: Role): Role throws UMIError
    
    /// Delete role by ID
    func delete(id: String): Unit throws UMIError
    
    /// List roles with pagination
    func list(offset: Int32 = 0, limit: Int32 = 50): Array<Role> throws UMIError
    
    /// Search roles by criteria
    func search(criteria: RoleSearchCriteria): Array<Role> throws UMIError
    
    /// Get all permissions for a role (including inherited)
    func getRolePermissions(roleId: String): Array<Permission> throws UMIError
    
    /// Add permission to role
    func addPermission(roleId: String, permission: Permission): Unit throws UMIError
    
    /// Remove permission from role
    func removePermission(roleId: String, permission: Permission): Unit throws UMIError
    
    /// Check if role name exists
    func nameExists(name: String): Bool throws UMIError
}

/// Role Search Criteria
/// Defines search parameters for roles
public class RoleSearchCriteria {
    public let name: String?
    public let description: String?
    public let active: Bool?
    public let permissionId: String?
    public let hierarchical: Bool?
    public let levelMin: Int32?
    public let levelMax: Int32?
    public let parentId: String?
    public let createdAfter: DateTime?
    public let createdBefore: DateTime?
    
    public init(
        name: String? = None,
        description: String? = None,
        active: Bool? = None,
        permissionId: String? = None,
        hierarchical: Bool? = None,
        levelMin: Int32? = None,
        levelMax: Int32? = None,
        parentId: String? = None,
        createdAfter: DateTime? = None,
        createdBefore: DateTime? = None
    ) {
        self.name = name
        self.description = description
        self.active = active
        self.permissionId = permissionId
        self.hierarchical = hierarchical
        self.levelMin = levelMin
        self.levelMax = levelMax
        self.parentId = parentId
        self.createdAfter = createdAfter
        self.createdBefore = createdBefore
    }
    
    /// Convert to query conditions
    public func toQueryConditions(): Array<WhereClause> {
        var conditions = Array<WhereClause>()
        
        if (name != None) {
            conditions.append(WhereClause(
                field: "name",
                operator: ComparisonOperator.Like,
                value: name
            ))
        }
        
        if (description != None) {
            conditions.append(WhereClause(
                field: "description",
                operator: ComparisonOperator.Like,
                value: description
            ))
        }
        
        if (active != None) {
            conditions.append(WhereClause(
                field: "active",
                operator: ComparisonOperator.Equals,
                value: active
            ))
        }
        
        if (permissionId != None) {
            conditions.append(WhereClause(
                field: "permissionId",
                operator: ComparisonOperator.Equals,
                value: permissionId
            ))
        }
        
        if (hierarchical != None) {
            conditions.append(WhereClause(
                field: "hierarchical",
                operator: ComparisonOperator.Equals,
                value: hierarchical
            ))
        }
        
        if (levelMin != None) {
            conditions.append(WhereClause(
                field: "level",
                operator: ComparisonOperator.GreaterThanOrEqual,
                value: levelMin
            ))
        }
        
        if (levelMax != None) {
            conditions.append(WhereClause(
                field: "level",
                operator: ComparisonOperator.LessThanOrEqual,
                value: levelMax
            ))
        }
        
        if (parentId != None) {
            conditions.append(WhereClause(
                field: "parentId",
                operator: ComparisonOperator.Equals,
                value: parentId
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

/// Role Validation Rules
/// Defines validation constraints for role operations
public class RoleValidationRules {
    public static let NAME_MIN_LENGTH: Int32 = 2
    public static let NAME_MAX_LENGTH: Int32 = 100
    public static let DESCRIPTION_MAX_LENGTH: Int32 = 500
    public static let MAX_HIERARCHY_LEVEL: Int32 = 10
    
    /// Validate role name
    public static func validateName(name: String): ValidationResult {
        if (name.size < NAME_MIN_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role name must be at least ${NAME_MIN_LENGTH} characters"
            )
        }
        
        if (name.size > NAME_MAX_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role name cannot exceed ${NAME_MAX_LENGTH} characters"
            )
        }
        
        // Check for valid characters (alphanumeric, space, underscore, hyphen)
        let validPattern = /^[a-zA-Z0-9 _-]+$/
        if (!validPattern.matches(name)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role name can only contain letters, numbers, spaces, underscores, and hyphens"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Validate role description
    public static func validateDescription(description: String?): ValidationResult {
        if (description != None && description.size > DESCRIPTION_MAX_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role description cannot exceed ${DESCRIPTION_MAX_LENGTH} characters"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Validate hierarchy level
    public static func validateLevel(level: Int32, hierarchical: Bool): ValidationResult {
        if (level < 0) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role level cannot be negative"
            )
        }
        
        if (hierarchical && level > MAX_HIERARCHY_LEVEL) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Role hierarchy level cannot exceed ${MAX_HIERARCHY_LEVEL}"
            )
        }
        
        return ValidationResult(isValid: true)
    }
}
