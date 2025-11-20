package umi.orm.security

import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.UMIError
import umi.orm.core.AuthorizationError
import umi.orm.utils.WhereClause
import umi.orm.utils.ComparisonOperator
import umi.orm.utils.ValidationResult
import umi.orm.utils.JwtPayload
import umi.orm.utils.TokenValidationResult
import std.time.DateTime
import std.time.Duration
import std.collections.Array
import std.collections.Dictionary
import umi.orm.security.SecurityConfig

/// RBAC Authorization Middleware
/// Provides role-based access control for UMI-ORM operations

// MARK: - Authorization Context

/// Authorization Context
/// Contains context information for authorization decisions
public class AuthorizationContext {
    public let userId: String
    public let token: String
    public let permissions: Array<String>
    public let roles: Array<String>
    public let resource: String
    public let action: String
    public let contextData: Dictionary<String, Any>
    public let timestamp: DateTime
    
    public init(
        userId: String,
        token: String,
        permissions: Array<String>,
        roles: Array<String>,
        resource: String,
        action: String,
        contextData: Dictionary<String, Any> = Dictionary<String, Any>()
    ) {
        self.userId = userId
        self.token = token
        self.permissions = permissions
        self.roles = roles
        self.resource = resource
        self.action = action
        self.contextData = contextData
        self.timestamp = DateTime.now()
    }
    
    /// Check if context has specific permission
    public func hasPermission(resource: String, action: String): Bool {
        let permissionKey = "${resource}:${action}"
        return permissions.contains(permissionKey)
    }
    
    /// Check if context has specific role
    public func hasRole(roleId: String): Bool {
        return roles.contains(roleId)
    }
    
    /// Add context data
    public func addContextData(key: String, value: Any): Unit {
        contextData[key] = value
    }
    
    /// Get context data value
    public func getContextData(key: String): Any? {
        return contextData[key]
    }
}

// MARK: - Authorization Service

/// RBAC Authorization Service
/// Implements role-based access control with caching and audit
public class RbacAuthService : IAuthService {
    private let userRepository: IUserRepository
    private let roleRepository: IRoleRepository
    private let permissionRepository: IPermissionRepository
    private let config: umi.orm.security.SecurityConfig
    private let logger: Logger
    
    // Caching for performance
    private var permissionCache: Dictionary<String, Array<Permission>> = Dictionary<String, Array<Permission>>()
    private var cacheTimeout: Duration = Duration.minutes(15)
    private var cacheTimestamp: DateTime = DateTime.now()
    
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
    }
    
    /// Check if user has specific permission
    public func hasPermission(userId: String, resource: String, action: String): Bool throws UMIError {
        let startTime = DateTime.now()
        
        try {
            // Check cache first
            let cacheKey = "${userId}:${resource}:${action}"
            if (isCacheValid() && permissionCache.hasKey(cacheKey)) {
                let cachedPerms = permissionCache[cacheKey]
                for (perm in cachedPerms) {
                    if (perm.matches(resource: resource, action: action)) {
                        logger.debug("Permission check (cached): ${userId} has permission ${resource}:${action}")
                        return true
                    }
                }
                return false
            }
            
            // Get user with all permissions
            let user = userRepository.findById(id: userId)
            if (user == None) {
                logger.warn("Permission check failed: User not found: ${userId}")
                return false
            }
            
            let allPermissions = user.getAllPermissions()
            
            // Update cache
            permissionCache[cacheKey] = allPermissions
            cacheTimestamp = DateTime.now()
            
            // Check direct permissions
            for (perm in allPermissions) {
                if (perm.matches(resource: resource, action: action)) {
                    logPermissionCheck(
                        userId: userId,
                        resource: resource,
                        action: action,
                        granted: true,
                        duration: DateTime.now().difference(from: startTime)
                    )
                    return true
                }
            }
            
            logPermissionCheck(
                userId: userId,
                resource: resource,
                action: action,
                granted: false,
                duration: DateTime.now().difference(from: startTime)
            )
            
            return false
            
        } catch (e: UMIError) {
            logger.error("Permission check error: ${e.message}", error: e)
            throw e
        }
    }
    
    /// Check if user has any of specified permissions
    public func hasAnyPermission(userId: String, permissionChecks: Array<PermissionCheck>): Bool throws UMIError {
        for (check in permissionChecks) {
            if (hasPermission(userId: userId, resource: check.resource, action: check.action)) {
                return true
            }
        }
        return false
    }
    
    /// Get all permissions for a user
    public func getUserPermissions(userId: String): Array<Permission> throws UMIError {
        try {
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw AuthorizationError(
                    userId: userId,
                    requiredPermission: "read",
                    resource: "user",
                    suggestion: "Check if user exists"
                )
            }
            
            return user.getAllPermissions()
            
        } catch (e: UMIError) {
            logger.error("Failed to get user permissions: ${e.message}", error: e)
            throw e
        }
    }
    
    /// Grant permission to user
    public func grantPermission(userId: String, permission: Permission): Unit throws UMIError {
        try {
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw AuthorizationError(
                    userId: userId,
                    requiredPermission: "grant",
                    resource: "permission",
                    suggestion: "Check if user exists"
                )
            }
            
            // Validate permission exists
            let existingPerm = permissionRepository.findById(id: permission.id)
            if (existingPerm == None) {
                throw AuthorizationError(
                    userId: userId,
                    requiredPermission: "grant",
                    resource: "permission",
                    suggestion: "Check if permission exists"
                )
            }
            
            // Add permission to user
            user.permissions.append(permission)
            userRepository.update(user: user!)
            
            // Clear cache for user
            clearUserCache(userId: userId)
            
            logger.info("Permission granted to user ${userId}: ${permission.getKey()}")
            
        } catch (e: UMIError) {
            logger.error("Failed to grant permission: ${e.message}", error: e)
            throw e
        }
    }
    
    /// Revoke permission from user
    public func revokePermission(userId: String, permission: Permission): Unit throws UMIError {
        try {
            let user = userRepository.findById(id: userId)
            if (user == None) {
                throw AuthorizationError(
                    userId: userId,
                    requiredPermission: "revoke",
                    resource: "permission",
                    suggestion: "Check if user exists"
                )
            }
            
            // Remove permission from user
            user.permissions.removeAll { perm -> perm.id == permission.id }
            userRepository.update(user: user!)
            
            // Clear cache for user
            clearUserCache(userId: userId)
            
            logger.info("Permission revoked from user ${userId}: ${permission.getKey()}")
            
        } catch (e: UMIError) {
            logger.error("Failed to revoke permission: ${e.message}", error: e)
            throw e
        }
    }
    
    /// Create authorization context from token
    public func createContext(token: String, resource: String, action: String): AuthorizationContext throws UMIError {
        // Parse token to get user info
        let authResult = validateTokenForContext(token: token)
        if (!authResult.success || authResult.payload == None) {
            throw AuthorizationError(
                userId: "unknown",
                requiredPermission: action,
                resource: resource,
                suggestion: "Provide valid authentication token"
            )
        }
        
        let payload = authResult.payload!
        
        // Get user permissions
        let allPermissions = try getUserPermissions(userId: payload.sub)
        let permissionStrings = allPermissions.map { perm -> perm.getKey() }
        
        // Get user role names
        let user = userRepository.findById(id: payload.sub)
        let roleNames = user?.roles.map { role -> role.id } ?? Array<String>()
        
        return AuthorizationContext(
            userId: payload.sub,
            token: token,
            permissions: permissionStrings,
            roles: roleNames,
            resource: resource,
            action: action,
            contextData: Dictionary<String, Any>()
        )
    }
    
    /// Check authorization with context
    public func authorize(context: AuthorizationContext): Bool throws UMIError {
        return hasPermission(
            userId: context.userId,
            resource: context.resource,
            action: context.action
        )
    }
    
    /// Check authorization with additional conditions
    public func authorizeWithConditions(context: AuthorizationContext, conditions: Array<ConditionalRule>): Bool throws UMIError {
        if (!authorize(context: context)) {
            return false
        }
        
        // Evaluate additional conditions
        for (rule in conditions) {
            if (!evaluateRule(rule: rule, context: context)) {
                return false
            }
        }
        
        return true
    }
    
    // Private methods
    
    private func isCacheValid(): Bool {
        let now = DateTime.now()
        return now.difference(from: cacheTimestamp) < cacheTimeout
    }
    
    private func clearUserCache(userId: String): Unit {
        let keysToRemove = permissionCache.keys.filter { key -> key.startsWith("${userId}:") }
        for (key in keysToRemove) {
            permissionCache.remove(key)
        }
    }
    
    private func logPermissionCheck(
        userId: String,
        resource: String,
        action: String,
        granted: Bool,
        duration: Duration
    ): Unit {
        let logMessage = "Permission check: ${userId} ${granted ? "GRANTED" : "DENIED"} permission ${resource}:${action} (${duration.toMilliseconds()}ms)"
        if (granted) {
            logger.debug(logMessage)
        } else {
            logger.warn(logMessage)
        }
    }
    
    private func validateTokenForContext(token: String): TokenValidationResult {
        // This would use the JWT auth service
        // For now, create a mock result
        return TokenValidationResult(
            valid: true,
            payload: JwtPayload(
                sub: "user-123",
                username: "testuser",
                roles: ["user"],
                permissions: ["data-read"],
                iat: DateTime.now().toUnixTime(),
                exp: DateTime.now().add(duration: Duration.hours(24)).toUnixTime(),
                iss: "umi-orm"
            ),
            error: None
        )
    }
    
    private func evaluateRule(rule: ConditionalRule, context: AuthorizationContext): Bool {
        match (rule.type) {
            case TimeRestriction => evaluateTimeRule(rule: rule, context: context)
            case IpRestriction => evaluateIpRule(rule: rule, context: context)
            case ResourceOwner => evaluateResourceOwnerRule(rule: rule, context: context)
            case CustomCondition => evaluateCustomRule(rule: rule, context: context)
        }
    }
    
    private func evaluateTimeRule(rule: ConditionalRule, context: AuthorizationContext): Bool {
        // Simplified time-based rule evaluation
        let now = DateTime.now()
        let currentTime = now.hour * 100 + now.minute
        
        return currentTime >= rule.startValue && currentTime <= rule.endValue
    }
    
    private func evaluateIpRule(rule: ConditionalRule, context: AuthorizationContext): Bool {
        // Get client IP from context
        let clientIp = context.getContextData(key: "clientIp") as? String
        if (clientIp == None) {
            return false
        }
        
        // Simple IP range check (would be more sophisticated in production)
        return isInIpRange(ip: clientIp!, allowedIps: rule.allowedValues)
    }
    
    private func evaluateResourceOwnerRule(rule: ConditionalRule, context: AuthorizationContext): Bool {
        // Check if user is the resource owner
        let resourceId = context.getContextData(key: "resourceId") as? String
        if (resourceId == None) {
            return false
        }
        
        return context.userId == resourceId
    }
    
    private func evaluateCustomRule(rule: ConditionalRule, context: AuthorizationContext): Bool {
        // Custom rule evaluation would use a rules engine
        // For now, return true
        return true
    }
    
    private func isInIpRange(ip: String, allowedIps: Array<String>): Bool {
        for (allowedIp in allowedIps) {
            if (ip == allowedIp || isIpInSubnet(ip: ip, subnet: allowedIp)) {
                return true
            }
        }
        return false
    }
    
    private func isIpInSubnet(ip: String, subnet: String): Bool {
        // Simplified subnet check
        // In production, use proper IP parsing
        return ip.startsWith(subnet.substring(endIndex: subnet.lastIndexOf(".")))
    }
}

// MARK: - Authorization Middleware

/// Conditional Rule
/// Defines conditional authorization rules
public class ConditionalRule {
    public let id: String
    public let type: RuleType
    public let name: String
    public let description: String
    public let startValue: Int32
    public let endValue: Int32
    public let allowedValues: Array<String>
    public let active: Bool
    
    public init(
        id: String,
        type: RuleType,
        name: String,
        description: String,
        startValue: Int32 = 0,
        endValue: Int32 = 2359,
        allowedValues: Array<String> = Array<String>(),
        active: Bool = true
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.description = description
        self.startValue = startValue
        self.endValue = endValue
        self.allowedValues = allowedValues
        self.active = active
    }
}

/// Rule Type
/// Types of conditional authorization rules
public enum RuleType {
    case TimeRestriction
    case IpRestriction
    case ResourceOwner
    case CustomCondition
    
    /// Get type name
    public func getName(): String {
        match (self) {
            case TimeRestriction => "time-restriction"
            case IpRestriction => "ip-restriction"
            case ResourceOwner => "resource-owner"
            case CustomCondition => "custom-condition"
        }
    }
}

// MARK: - Authorization Decorator

/// Authorization Decorator
/// Decorates functions with authorization checks
public class AuthorizationDecorator {
    private let authService: IAuthService
    private let logger: Logger
    
    public init(authService: IAuthService, logger: Logger) {
        self.authService = authService
        self.logger = logger
    }
    
    /// Decorate function with authorization check
    public func decorate<T, R>(
        resource: String,
        action: String,
        function: (T) -> R,
        param: T,
        token: String? = None
    ): R {
        try {
            // Get user ID from token if provided
            var userId: String? = None
            if (token != None) {
                let context = authService.createContext(
                    token: token!,
                    resource: resource,
                    action: action
                )
                userId = context.userId
            }
            
            // Perform authorization check
            if (userId != None) {
                if (!authService.hasPermission(userId: userId!, resource: resource, action: action)) {
                    throw AuthorizationError(
                        userId: userId!,
                        requiredPermission: action,
                        resource: resource,
                        suggestion: "Contact administrator for required permission"
                    )
                }
            }
            
            // Execute function
            let result = function(param)
            
            logger.info("Authorized operation executed: ${resource}:${action}")
            return result
            
        } catch (e: UMIError) {
            logger.error("Authorization error: ${e.message}", error: e)
            throw e
        }
    }
    
    /// Decorate async function with authorization check
    public func decorateAsync<T, R>(
        resource: String,
        action: String,
        asyncFunction: (T) -> R,
        param: T,
        token: String? = None
    ): async R {
        try {
            // Similar implementation for async functions
            return decorate(
                resource: resource,
                action: action,
                function: { p -> asyncFunction(p) },
                param: param,
                token: token
            )
        } catch (e: UMIError) {
            logger.error("Authorization error: ${e.message}", error: e)
            throw e
        }
    }
}
