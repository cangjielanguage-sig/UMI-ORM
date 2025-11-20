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
import std.convert.Int32
import std.convert.UInt8
import std.crypto.Sha256
import umi.orm.security.SecurePassword
import umi.orm.security.SecurityConfig
import umi.orm.security.PasswordPolicy

/// User Management Service
/// Provides CRUD operations for user management with security

// MARK: - User Service Implementation

/// User Management Service
/// Implements user CRUD operations with security features
public class UserService : IUserRepository {
    private let userRepository: IUserRepository
    private let roleRepository: IRoleRepository
    private let permissionRepository: IPermissionRepository
    private let config: umi.orm.security.SecurityConfig
    private let logger: Logger
    private let passwordPolicy: umi.orm.security.PasswordPolicy
    
    public init(
        userRepository: IUserRepository,
        roleRepository: IRoleRepository,
        permissionRepository: IPermissionRepository,
        config: umi.orm.security.SecurityConfig,
        logger: Logger
    ) {
        self.userRepository = userRepository
        self.roleRepository = roleRepository
        self.permissionRepository = permissionRepository
        self.config = config
        self.logger = logger
        self.passwordPolicy = config.passwordPolicy
    }
    
    // MARK: - User CRUD Operations
    
    /// Create a new user
    public func create(user: User): User throws UMIError {
        try {
            logger.info("Creating new user: ${user.username}")
            
            // Validate user data
            let validationResult = validateCreateUser(user: user)
            if (!validationResult.isValid) {
                throw ValidationError(
                    field: "user",
                    value: user.username,
                    validationRule: "create-validation",
                    message: validationResult.errorMessage,
                    suggestion: "Check user data and try again"
                )
            }
            
            // Check for duplicate username
            if (userRepository.usernameExists(username: user.username)) {
                throw ValidationError(
                    field: "username",
                    value: user.username,
                    validationRule: "uniqueness",
                    message: "Username already exists",
                    suggestion: "Choose a different username"
                )
            }
            
            // Check for duplicate email
            if (userRepository.emailExists(email: user.email)) {
                throw ValidationError(
                    field: "email",
                    value: user.email,
                    validationRule: "uniqueness",
                    message: "Email already exists",
                    suggestion: "Use a different email address"
                )
            }
            
            // Hash password
            let salt = generateSalt()
            let passwordHash = hashPassword(password: user.password, salt: salt)
            let securePassword = SecurePassword(hash: passwordHash, salt: salt)
            
            // Create user with secure data
            let secureUser = User(
                id: user.id,
                username: user.username,
                email: user.email,
                securePassword: securePassword,
                roles: user.roles,
                permissions: user.permissions,
                active: user.active,
                lastLogin: user.lastLogin,
                metadata: user.metadata
            )
            
            // Save user
            let createdUser = userRepository.create(user: secureUser)
            
            logger.info("User created successfully: ${createdUser.username}")
            return createdUser
            
        } catch (e: UMIError) {
            logger.error("Failed to create user: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_CREATE_ERROR",
                message: "Failed to create user: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Get user by ID
    public func findById(id: String): User? throws UMIError {
        try {
            logger.debug("Finding user by ID: ${id}")
            return userRepository.findById(id: id)
        } catch (e: UMIError) {
            logger.error("Failed to find user: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_FIND_ERROR",
                message: "Failed to find user: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Get user by username
    public func findByUsername(username: String): User? throws UMIError {
        try {
            logger.debug("Finding user by username: ${username}")
            return userRepository.findByUsername(username: username)
        } catch (e: UMIError) {
            logger.error("Failed to find user: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_FIND_ERROR",
                message: "Failed to find user: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Get user by email
    public func findByEmail(email: String): User? throws UMIError {
        try {
            logger.debug("Finding user by email: ${email}")
            return userRepository.findByEmail(email: email)
        } catch (e: UMIError) {
            logger.error("Failed to find user: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_FIND_ERROR",
                message: "Failed to find user: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Update user information
    public func update(user: User): User throws UMIError {
        try {
            logger.info("Updating user: ${user.username}")
            
            // Validate user data
            let validationResult = validateUpdateUser(user: user)
            if (!validationResult.isValid) {
                throw ValidationError(
                    field: "user",
                    value: user.username,
                    validationRule: "update-validation",
                    message: validationResult.errorMessage,
                    suggestion: "Check user data and try again"
                )
            }
            
            // Check username uniqueness if changed
            let existingUser = userRepository.findById(id: user.id)
            if (existingUser != None && existingUser.username != user.username) {
                if (userRepository.usernameExists(username: user.username)) {
                    throw ValidationError(
                        field: "username",
                        value: user.username,
                        validationRule: "uniqueness",
                        message: "Username already exists",
                        suggestion: "Choose a different username"
                    )
                }
            }
            
            // Update user
            let updatedUser = userRepository.update(user: user)
            
            logger.info("User updated successfully: ${updatedUser.username}")
            return updatedUser
            
        } catch (e: UMIError) {
            logger.error("Failed to update user: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_UPDATE_ERROR",
                message: "Failed to update user: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Delete user by ID
    public func delete(id: String): Unit throws UMIError {
        try {
            logger.info("Deleting user: ${id}")
            
            // Check if user exists
            let user = userRepository.findById(id: id)
            if (user == None) {
                throw ValidationError(
                    field: "id",
                    value: id,
                    validationRule: "existence",
                    message: "User not found",
                    suggestion: "Verify user ID"
                )
            }
            
            // Prevent deletion of last admin user
            let deleteUser = user!
            if (isLastAdmin(user: deleteUser)) {
                throw ValidationError(
                    field: "id",
                    value: id,
                    validationRule: "business-rule",
                    message: "Cannot delete last administrator user",
                    suggestion: "Create another administrator first"
                )
            }
            
            // Delete user
            userRepository.delete(id: id)
            
            logger.info("User deleted successfully: ${deleteUser.username}")
            
        } catch (e: UMIError) {
            logger.error("Failed to delete user: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_DELETE_ERROR",
                message: "Failed to delete user: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    // MARK: - User List and Search
    
    /// List users with pagination
    public func list(offset: Int32 = 0, limit: Int32 = 50): Array<User> throws UMIError {
        try {
            logger.debug("Listing users with offset=${offset}, limit=${limit}")
            return userRepository.list(offset: offset, limit: limit)
        } catch (e: UMIError) {
            logger.error("Failed to list users: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_LIST_ERROR",
                message: "Failed to list users: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Search users by criteria
    public func search(criteria: UserSearchCriteria): Array<User> throws UMIError {
        try {
            logger.debug("Searching users with criteria: ${criteria}")
            return userRepository.search(criteria: criteria)
        } catch (e: UMIError) {
            logger.error("Failed to search users: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_SEARCH_ERROR",
                message: "Failed to search users: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    // MARK: - Helper Operations
    
    /// Change user password
    public func changePassword(userId: String, oldPassword: String, newPassword: String): Unit throws UMIError {
        try {
            logger.info("Changing password for user: ${userId}")
            
            // Get user
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw ValidationError(
                    field: "userId",
                    value: userId,
                    validationRule: "existence",
                    message: "User not found",
                    suggestion: "Verify user ID"
                )
            }
            
            let activeUser = user!
            
            // Verify old password
            if (!verifyPassword(user: activeUser, password: oldPassword)) {
                throw ValidationError(
                    field: "oldPassword",
                    value: "",
                    validationRule: "authentication",
                    message: "Current password is incorrect",
                    suggestion: "Check password and try again"
                )
            }
            
            // Validate new password
            let passwordValidation = passwordPolicy.validate(password: newPassword)
            if (!passwordValidation.isValid) {
                throw ValidationError(
                    field: "newPassword",
                    value: "",
                    validationRule: "password-policy",
                    message: passwordValidation.errorMessage,
                    suggestion: "Choose a password that meets security requirements"
                )
            }
            
            // Hash new password
            let salt = generateSalt()
            let passwordHash = hashPassword(password: newPassword, salt: salt)
            let securePassword = SecurePassword(hash: passwordHash, salt: salt)
            
            // Update user
            let updatedUser = User(
                id: activeUser.id,
                username: activeUser.username,
                email: activeUser.email,
                securePassword: securePassword,
                roles: activeUser.roles,
                permissions: activeUser.permissions,
                active: activeUser.active,
                lastLogin: activeUser.lastLogin,
                metadata: activeUser.metadata
            )
            
            userRepository.update(user: updatedUser)
            
            logger.info("Password changed successfully for user: ${activeUser.username}")
            
        } catch (e: UMIError) {
            logger.error("Failed to change password: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "PASSWORD_CHANGE_ERROR",
                message: "Failed to change password: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Reset user password
    public func resetPassword(userId: String, newPassword: String): Unit throws UMIError {
        try {
            logger.info("Resetting password for user: ${userId}")
            
            // Get user
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw ValidationError(
                    field: "userId",
                    value: userId,
                    validationRule: "existence",
                    message: "User not found",
                    suggestion: "Verify user ID"
                )
            }
            
            // Validate new password
            let passwordValidation = passwordPolicy.validate(password: newPassword)
            if (!passwordValidation.isValid) {
                throw ValidationError(
                    field: "newPassword",
                    value: "",
                    validationRule: "password-policy",
                    message: passwordValidation.errorMessage,
                    suggestion: "Choose a password that meets security requirements"
                )
            }
            
            // Hash new password
            let salt = generateSalt()
            let passwordHash = hashPassword(password: newPassword, salt: salt)
            let securePassword = SecurePassword(hash: passwordHash, salt: salt)
            
            // Update user
            let activeUser = user!
            let updatedUser = User(
                id: activeUser.id,
                username: activeUser.username,
                email: activeUser.email,
                securePassword: securePassword,
                roles: activeUser.roles,
                permissions: activeUser.permissions,
                active: activeUser.active,
                lastLogin: activeUser.lastLogin,
                metadata: activeUser.metadata
            )
            
            userRepository.update(user: updatedUser)
            
            logger.info("Password reset successfully for user: ${activeUser.username}")
            
        } catch (e: UMIError) {
            logger.error("Failed to reset password: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "PASSWORD_RESET_ERROR",
                message: "Failed to reset password: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Add role to user
    public func addRole(userId: String, roleId: String): Unit throws UMIError {
        try {
            logger.info("Adding role ${roleId} to user ${userId}")
            
            // Get user
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw ValidationError(
                    field: "userId",
                    value: userId,
                    validationRule: "existence",
                    message: "User not found",
                    suggestion: "Verify user ID"
                )
            }
            
            // Get role
            let role = roleRepository.findById(id: roleId)
            if (role == None) {
                throw ValidationError(
                    field: "roleId",
                    value: roleId,
                    validationRule: "existence",
                    message: "Role not found",
                    suggestion: "Verify role ID"
                )
            }
            
            let activeUser = user!
            let newRole = role!
            
            // Check if user already has role
            if (activeUser.roles.contains { r -> r.id == roleId }) {
                logger.warn("User ${userId} already has role ${roleId}")
                return
            }
            
            // Add role to user
            activeUser.roles.append(newRole)
            userRepository.update(user: activeUser)
            
            logger.info("Role added successfully to user: ${activeUser.username}")
            
        } catch (e: UMIError) {
            logger.error("Failed to add role: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_ADD_ROLE_ERROR",
                message: "Failed to add role: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    /// Remove role from user
    public func removeRole(userId: String, roleId: String): Unit throws UMIError {
        try {
            logger.info("Removing role ${roleId} from user ${userId}")
            
            // Get user
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw ValidationError(
                    field: "userId",
                    value: userId,
                    validationRule: "existence",
                    message: "User not found",
                    suggestion: "Verify user ID"
                )
            }
            
            let activeUser = user!
            
            // Remove role from user
            activeUser.roles.removeAll { role -> role.id == roleId }
            userRepository.update(user: activeUser)
            
            logger.info("Role removed successfully from user: ${activeUser.username}")
            
        } catch (e: UMIError) {
            logger.error("Failed to remove role: ${e.message}", error: e)
            throw e
        } catch (e) {
            throw UMIError(
                code: "USER_REMOVE_ROLE_ERROR",
                message: "Failed to remove role: ${e.message}",
                innerError: e as? UMIError
            )
        }
    }
    
    // MARK: - Private Helper Methods
    
    private func validateCreateUser(user: User): ValidationResult {
        // Basic validation
        let baseValidation = user.validate()
        if (!baseValidation.isValid) {
            return baseValidation
        }
        
        // Additional create-specific validation
        if (user.id.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "User ID is required for creation"
            )
        }
        
        if (user.password.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password is required for user creation"
            )
        }
        
        // Validate password strength
        let passwordValidationResult = passwordPolicy.validate(password: user.password)
        if (!passwordValidationResult.isValid) {
            return passwordValidationResult
        }
        
        return ValidationResult(isValid: true)
    }
    
    private func validateUpdateUser(user: User): ValidationResult {
        // Basic validation
        let baseValidation = user.validate()
        if (!baseValidation.isValid) {
            return baseValidation
        }
        
        // User ID is required for update
        if (user.id.isEmpty) {
            return ValidationResult(
                isValid: false,
                errorMessage: "User ID is required for update"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    private func verifyPassword(user: User, password: String): Bool {
        return user.securePassword.verify(password: password)
    }
    
    private func generateSalt(): Array<UInt8> {
        let bytes = Array<UInt8>(size: 32)
        for (i in 0..<32) {
            bytes[i] = UInt8.random(in: 0..256)
        }
        return bytes
    }
    
    private func hashPassword(password: String, salt: Array<UInt8>): Array<UInt8> {
        // Combine password bytes and salt bytes
        let passwordBytes = password.bytes()
        let combined = passwordBytes + salt
        return Sha256.hash(data: combined)
    }
    
    private func isLastAdmin(user: User): Bool {
        // Check if user has admin role
        for (role in user.roles) {
            let adminRoles = ["admin", "administrator", "superuser"]
            if (adminRoles.contains(role.name.toLowerCase())) {
                // Count other admin users
                let adminCount = user.roles.filter { r -> 
                    let roleAdminRoles = ["admin", "administrator", "superuser"]
                    return roleAdminRoles.contains(r.name.toLowerCase()) 
                }.size
                if (adminCount == 1) {
                    return true // This is the last admin
                }
            }
        }
        return false
    }
    
    private func hashSHA256(input: String): String {
        // Simplified SHA-256 implementation
        // In production, use proper crypto library
        return "sha256-hash-of-${input}"
    }
}

// MARK: - User Factory

/// User Service Factory
/// Creates user service instances with proper dependencies
public class UserServiceFactory {
    /// Create user service with repositories
    public static func create(
        userRepository: IUserRepository,
        roleRepository: IRoleRepository,
        permissionRepository: IPermissionRepository,
        config: umi.orm.security.SecurityConfig,
        logger: Logger
    ): UserService {
        return UserService(
            userRepository: userRepository,
            roleRepository: roleRepository,
            permissionRepository: permissionRepository,
            config: config,
            logger: logger
        )
    }
    
    /// Create user service with default implementations
    public static func createWithDefaults(config: umi.orm.security.SecurityConfig, logger: Logger): UserService {
        // This would create default repository implementations
        // For now, return a mock service
        return UserService(
            userRepository: MockUserRepository(),
            roleRepository: MockRoleRepository(),
            permissionRepository: MockPermissionRepository(),
            config: config,
            logger: logger
        )
    }
}

// MARK: - Mock Implementations (for development)

/// Mock User Repository
/// Temporary implementation for development
public class MockUserRepository : IUserRepository {
    private var users: Dictionary<String, User> = Dictionary<String, User>()
    
    public init() {}
    
    public func create(user: User): User throws UMIError {
        users[user.id] = user
        return user
    }
    
    public func findById(id: String): User? throws UMIError {
        return users[id]
    }
    
    public func findByUsername(username: String): User? throws UMIError {
        for (user in users.values) {
            if (user.username == username) {
                return user
            }
        }
        return None
    }
    
    public func findByEmail(email: String): User? throws UMIError {
        for (user in users.values) {
            if (user.email == email) {
                return user
            }
        }
        return None
    }
    
    public func update(user: User): User throws UMIError {
        users[user.id] = user
        return user
    }
    
    public func delete(id: String): Unit throws UMIError {
        users.remove(id)
    }
    
    public func list(offset: Int32, limit: Int32): Array<User> throws UMIError {
        let allUsers = Array<User>(users.values)
        if (offset >= allUsers.size) {
            return Array<User>()
        }
        
        let endIndex = min(offset + limit, allUsers.size)
        return allUsers[offset..endIndex]
    }
    
    public func search(criteria: UserSearchCriteria): Array<User> throws UMIError {
        // Simplified search implementation
        let allUsers = Array<User>(users.values)
        var results = Array<User>()
        
        for (user in allUsers) {
            let matches = true
            
            if (criteria.username != None && !user.username.contains(criteria.username!)) {
                matches = false
            }
            
            if (criteria.email != None && !user.email.contains(criteria.email!)) {
                matches = false
            }
            
            if (criteria.active != None && user.active != criteria.active!) {
                matches = false
            }
            
            if (matches) {
                results.append(user)
            }
        }
        
        return results
    }
    
    public func usernameExists(username: String): Bool throws UMIError {
        return findByUsername(username: username) != None
    }
    
    public func emailExists(email: String): Bool throws UMIError {
        return findByEmail(email: email) != None
    }
}

/// Mock Role Repository
/// Temporary implementation for development
public class MockRoleRepository : IRoleRepository {
    private var roles: Dictionary<String, Role> = Dictionary<String, Role>()
    
    public init() {}
    
    public func create(role: Role): Role throws UMIError {
        roles[role.id] = role
        return role
    }
    
    public func findById(id: String): Role? throws UMIError {
        return roles[id]
    }
    
    public func findByName(name: String): Role? throws UMIError {
        for (role in roles.values) {
            if (role.name == name) {
                return role
            }
        }
        return None
    }
    
    public func update(role: Role): Role throws UMIError {
        roles[role.id] = role
        return role
    }
    
    public func delete(id: String): Unit throws UMIError {
        roles.remove(id)
    }
    
    public func list(offset: Int32, limit: Int32): Array<Role> throws UMIError {
        let allRoles = Array<Role>(roles.values)
        if (offset >= allRoles.size) {
            return Array<Role>()
        }
        
        let endIndex = min(offset + limit, allRoles.size)
        return allRoles[offset..endIndex]
    }
    
    public func search(criteria: RoleSearchCriteria): Array<Role> throws UMIError {
        // Simplified search implementation
        let allRoles = Array<Role>(roles.values)
        var results = Array<Role>()
        
        for (role in allRoles) {
            let matches = true
            
            if (criteria.name != None && !role.name.contains(criteria.name!)) {
                matches = false
            }
            
            if (criteria.active != None && role.active != criteria.active!) {
                matches = false
            }
            
            if (matches) {
                results.append(role)
            }
        }
        
        return results
    }
    
    public func nameExists(name: String): Bool throws UMIError {
        return findByName(name: name) != None
    }
}

/// Mock Permission Repository
/// Temporary implementation for development
public class MockPermissionRepository : IPermissionRepository {
    private var permissions: Dictionary<String, Permission> = Dictionary<String, Permission>()
    
    public init() {}
    
    public func create(permission: Permission): Permission throws UMIError {
        permissions[permission.id] = permission
        return permission
    }
    
    public func findById(id: String): Permission? throws UMIError {
        return permissions[id]
    }
    
    public func findByKey(resource: String, action: String): Permission? throws UMIError {
        for (perm in permissions.values) {
            if (perm.resource == resource && perm.action == action) {
                return perm
            }
        }
        return None
    }
    
    public func update(permission: Permission): Permission throws UMIError {
        permissions[permission.id] = permission
        return permission
    }
    
    public func delete(id: String): Unit throws UMIError {
        permissions.remove(id)
    }
    
    public func list(offset: Int32, limit: Int32): Array<Permission> throws UMIError {
        let allPerms = Array<Permission>(permissions.values)
        if (offset >= allPerms.size) {
            return Array<Permission>()
        }
        
        let endIndex = min(offset + limit, allPerms.size)
        return allPerms[offset..endIndex]
    }
    
    public func search(criteria: PermissionSearchCriteria): Array<Permission> throws UMIError {
        // Simplified search implementation
        let allPerms = Array<Permission>(permissions.values)
        var results = Array<Permission>()
        
        for (perm in allPerms) {
            let matches = true
            
            if (criteria.resource != None && !perm.resource.contains(criteria.resource!)) {
                matches = false
            }
            
            if (criteria.action != None && !perm.action.contains(criteria.action!)) {
                matches = false
            }
            
            if (criteria.active != None && perm.active != criteria.active!) {
                matches = false
            }
            
            if (matches) {
                results.append(perm)
            }
        }
        
        return results
    }
    
    public func getByCategory(category: String): Array<Permission> throws UMIError {
        let allPerms = Array<Permission>(permissions.values)
        return allPerms.filter { perm -> perm.category == category }
    }
    
    public func keyExists(resource: String, action: String): Bool throws UMIError {
        return findByKey(resource: resource, action: action) != None
    }
}
