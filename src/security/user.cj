package umi.orm.security

import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.UMIError
import umi.orm.core.ValidationError
import umi.orm.utils.WhereClause
import umi.orm.utils.ComparisonOperator
import umi.orm.utils.ValidationResult
import std.time.DateTime
import std.time.Duration
import std.collections.Array
import std.collections.Dictionary
import std.convert.UInt8
import umi.orm.security.SecurePassword

/// Security Foundation - User, Role, and Permission Management

// MARK: - User Entity

/// User Entity
/// Represents a user in the UMI-ORM system
public class User {
    public let id: String
    public let username: String
    public let email: String
    public let securePassword: SecurePassword
    public let roles: Array<Role>
    public let permissions: Array<Permission>
    public let active: Bool
    public let lastLogin: DateTime?
    public let createdAt: DateTime
    public let updatedAt: DateTime
    public let metadata: Dictionary<String, String>
    
    public init(
        id: String,
        username: String,
        email: String,
        securePassword: SecurePassword,
        roles: Array<Role> = Array<Role>(),
        permissions: Array<Permission> = Array<Permission>(),
        active: Bool = true,
        lastLogin: DateTime? = None,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.id = id
        self.username = username
        self.email = email
        self.securePassword = securePassword
        self.roles = roles
        self.permissions = permissions
        self.active = active
        self.lastLogin = lastLogin
        self.createdAt = DateTime.now()
        self.updatedAt = DateTime.now()
        self.metadata = metadata
    }
    
    /// Update last login time
    public func updateLastLogin(): Unit {
        // This would be implemented with proper mutable fields
        // For now, this is a conceptual method
    }
    
    /// Check if user has specific permission
    public func hasPermission(resource: String, action: String): Bool {
        // Check direct permissions
        for (permission in permissions) {
            if (permission.resource == resource && permission.action == action) {
                return true
            }
        }
        
        // Check permissions through roles
        for (role in roles) {
            if (role.hasPermission(resource: resource, action: action)) {
                return true
            }
        }
        
        return false
    }
    
    /// Check if user has any of specified permissions
    public func hasAnyPermission(permissionChecks: Array<PermissionCheck>): Bool {
        for (check in permissionChecks) {
            if (hasPermission(resource: check.resource, action: check.action)) {
                return true
            }
        }
        return false
    }
    
    /// Get all permissions (direct + through roles)
    public func getAllPermissions(): Array<Permission> {
        var allPerms = Array<Permission>(permissions)
        
        for (role in roles) {
            allPerms.appendArray(contentsOf: role.permissions)
        }
        
        return allPerms
    }
    
    /// Validate user data
    public func validate(): ValidationResult {
        if (id.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "User ID cannot be empty"
            )
        }
        
        if (username.isEmpty || username.size < 3) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Username must be at least 3 characters"
            )
        }
        
        if (!email.contains("@") || !email.contains(".")) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Invalid email format"
            )
        }
        
        if (securePassword == None) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Secure password cannot be empty"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Convert to dictionary for serialization
    public func toDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["id"] = id
        result["username"] = username
        result["email"] = email
        // Never include password hash or salt in serialization
        result["active"] = active
        result["lastLogin"] = lastLogin?.toString()
        result["createdAt"] = createdAt.toString()
        result["updatedAt"] = updatedAt.toString()
        result["roles"] = roles.map { r -> r.toDictionary() }
        result["permissions"] = permissions.map { p -> p.toDictionary() }
        result["metadata"] = metadata
        
        return result
    }
}

/// Permission Check
/// Helper struct for checking multiple permissions
public class PermissionCheck {
    public let resource: String
    public let action: String
    
    public init(resource: String, action: String) {
        self.resource = resource
        self.action = action
    }
}

/// User Repository Interface
/// Defines contract for user data access
public interface IUserRepository {
    /// Create a new user
    func create(user: User): User throws UMIError
    
    /// Get user by ID
    func findById(id: String): User? throws UMIError
    
    /// Get user by username
    func findByUsername(username: String): User? throws UMIError
    
    /// Get user by email
    func findByEmail(email: String): User? throws UMIError
    
    /// Update user information
    func update(user: User): User throws UMIError
    
    /// Delete user by ID
    func delete(id: String): Unit throws UMIError
    
    /// List users with pagination
    func list(offset: Int32 = 0, limit: Int32 = 50): Array<User> throws UMIError
    
    /// Search users by criteria
    func search(criteria: UserSearchCriteria): Array<User> throws UMIError
    
    /// Check if username exists
    func usernameExists(username: String): Bool throws UMIError
    
    /// Check if email exists
    func emailExists(email: String): Bool throws UMIError
}

/// User Search Criteria
/// Defines search parameters for users
public class UserSearchCriteria {
    public let username: String?
    public let email: String?
    public let active: Bool?
    public let roleIds: Array<String>?
    public let createdAfter: DateTime?
    public let createdBefore: DateTime?
    public let lastLoginAfter: DateTime?
    public let lastLoginBefore: DateTime?
    
    public init(
        username: String? = None,
        email: String? = None,
        active: Bool? = None,
        roleIds: Array<String>? = None,
        createdAfter: DateTime? = None,
        createdBefore: DateTime? = None,
        lastLoginAfter: DateTime? = None,
        lastLoginBefore: DateTime? = None
    ) {
        self.username = username
        self.email = email
        self.active = active
        self.roleIds = roleIds
        self.createdAfter = createdAfter
        self.createdBefore = createdBefore
        self.lastLoginAfter = lastLoginAfter
        self.lastLoginBefore = lastLoginBefore
    }
    
    /// Convert to query conditions
    public func toQueryConditions(): Array<WhereClause> {
        var conditions = Array<WhereClause>()
        
        if (username != None) {
            conditions.append(WhereClause(
                field: "username",
                operator: ComparisonOperator.Like,
                value: username
            ))
        }
        
        if (email != None) {
            conditions.append(WhereClause(
                field: "email",
                operator: ComparisonOperator.Like,
                value: email
            ))
        }
        
        if (active != None) {
            conditions.append(WhereClause(
                field: "active",
                operator: ComparisonOperator.Equals,
                value: active
            ))
        }
        
        if (roleIds != None && roleIds.size > 0) {
            conditions.append(WhereClause(
                field: "roleId",
                operator: ComparisonOperator.In,
                value: roleIds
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
        
        if (lastLoginAfter != None) {
            conditions.append(WhereClause(
                field: "lastLogin",
                operator: ComparisonOperator.GreaterThanOrEqual,
                value: lastLoginAfter
            ))
        }
        
        if (lastLoginBefore != None) {
            conditions.append(WhereClause(
                field: "lastLogin",
                operator: ComparisonOperator.LessThanOrEqual,
                value: lastLoginBefore
            ))
        }
        
        return conditions
    }
}

/// User Validation Rules
/// Defines validation constraints for user operations
public class UserValidationRules {
    public static let USERNAME_MIN_LENGTH: Int32 = 3
    public static let USERNAME_MAX_LENGTH: Int32 = 50
    public static let EMAIL_MAX_LENGTH: Int32 = 255
    public static let PASSWORD_MIN_LENGTH: Int32 = 8
    public static let PASSWORD_MAX_LENGTH: Int32 = 128
    
    /// Validate username format
    public static func validateUsername(username: String): ValidationResult {
        if (username.size < USERNAME_MIN_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Username must be at least ${USERNAME_MIN_LENGTH} characters"
            )
        }
        
        if (username.size > USERNAME_MAX_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Username cannot exceed ${USERNAME_MAX_LENGTH} characters"
            )
        }
        
        // Check for valid characters (alphanumeric, underscore, hyphen)
        if (!(/^[a-zA-Z0-9_-]+$/).matches(username)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Username can only contain letters, numbers, underscores, and hyphens"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Validate email format
    public static func validateEmail(email: String): ValidationResult {
        if (email.size > EMAIL_MAX_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Email cannot exceed ${EMAIL_MAX_LENGTH} characters"
            )
        }
        
        // Basic email validation
        if (!(/^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/).matches(email)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Invalid email format"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Validate password strength
    public static func validatePassword(password: String): ValidationResult {
        if (password.size < PASSWORD_MIN_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must be at least ${PASSWORD_MIN_LENGTH} characters"
            )
        }
        
        if (password.size > PASSWORD_MAX_LENGTH) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password cannot exceed ${PASSWORD_MAX_LENGTH} characters"
            )
        }
        
        for (char in password) {
            var hasUpper = false
            var hasLower = false
            var hasDigit = false
            var hasSpecial = false
            
            if (char.isUpper()) {
                hasUpper = true
            } else if (char.isLower()) {
                hasLower = true
            } else if (char.isDigit()) {
                hasDigit = true
            } else if (!char.isLetterOrDigit()) {
                hasSpecial = true
            }
            
            // Break early if all conditions are met
            if (hasUpper && hasLower && hasDigit) {
                break
            }
        }
        
        if (!hasUpper || !hasLower || !hasDigit) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one uppercase letter, one lowercase letter, and one digit"
            )
        }
        
        return ValidationResult(isValid: true)
    }
}
