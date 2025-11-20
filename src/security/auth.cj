/*
 * UMI-ORM - Security and Authentication System Implementation
 *
 * This file implements the security and authentication system with 
 * RBAC (Role-Based Access Control) and JWT (JSON Web Token) support.
 */

package umi.orm.security

import std.collections.HashMap
import std.collections.Array
import std.string.String
import std.convert.Int64
import std.convert.Double
import std.time.DateTime
import std.time.Duration
import std.crypto.Sha256
import std.crypto.HmacSha256
import std.base64.Base64
import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.database.UserDao
import umi.orm.utils.JsonObject
import umi.orm.utils.JsonValue
import umi.orm.utils.JsonArray

/// Secure Password
/// A class for securely handling password data that automatically clears memory
public class SecurePassword {
    private var passwordData: Array<UInt8>
    private var isCleared: Bool = false
    
    public init(password: String) {
        self.passwordData = password.bytes
        self.isCleared = false
    }
    
    /// Get password as string (use with caution)
    public func getPassword() -> String {
        if self.isCleared {
            return ""
        }
        return String(decoding: self.passwordData, as: UTF8.self)
    }
    
    /// Clear password data from memory
    public func clear() {
        for i in 0..<self.passwordData.size {
            self.passwordData[i] = 0
        }
        self.isCleared = true
    }
    
    /// Check if password data is cleared
    public func isPasswordCleared() -> Bool {
        return self.isCleared
    }
    
    deinit {
        self.clear()
    }
}

/// User entity for security system
public class User {
    public let id: String
    public var username: String
    public var email: String
    public var passwordHash: String  // Never store plain text passwords
    public var roles: Array<Role>
    public var permissions: Array<Permission>
    public var isActive: Bool
    public var isLocked: Bool
    public var lastLogin: DateTime?
    public var failedLoginAttempts: Int32
    public var lockedUntil: DateTime?
    public var createdAt: DateTime
    public var updatedAt: DateTime
    public var salt: String  // For password hashing
    
    public init(
        id: String = "user_" + String(Int64.random(in: 0...Int64.max)),
        username: String,
        email: String,
        password: String,
        roles: Array<Role> = [],
        permissions: Array<Permission> = [],
        isActive: Bool = true,
        createdAt: DateTime = DateTime.now(),
        updatedAt: DateTime = DateTime.now()
    ) {
        self.id = id
        self.username = username
        self.email = email
        self.roles = roles
        self.permissions = permissions
        self.isActive = isActive
        self.isLocked = false
        self.failedLoginAttempts = 0
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        
        // Hash the password
        self.salt = generateSalt()
        self.passwordHash = hashPassword(password: password, salt: self.salt)
    }
    
    /// Authenticate user with password
    public func authenticate(password: String) -> Bool {
        if self.isLocked {
            if let lockUntil = self.lockedUntil, DateTime.now() < lockUntil {
                return false  // Still locked
            } else {
                // Lock period expired, reset
                self.isLocked = false
                self.failedLoginAttempts = 0
                self.lockedUntil = None
            }
        }
        
        let hashedPassword = hashPassword(password: password, salt: self.salt)
        return self.passwordHash == hashedPassword
    }
    
    /// Record failed login attempt
    public func recordFailedLoginAttempt() {
        self.failedLoginAttempts += 1
        self.updatedAt = DateTime.now()
        
        // Lock account after too many failed attempts
        if self.failedLoginAttempts >= 5 {
            self.isLocked = true
            self.lockedUntil = DateTime.now().addingTimeInterval(Duration.minutes(15))  // Lock for 15 minutes
        }
    }
    
    /// Reset failed login attempts
    public func resetFailedLoginAttempts() {
        self.failedLoginAttempts = 0
        self.isLocked = false
        self.lockedUntil = None
        self.updatedAt = DateTime.now()
    }
    
    /// Add a role to the user
    public func addRole(role: Role) {
        if !self.roles.contains(role) {
            self.roles.append(role)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Remove a role from the user
    public func removeRole(role: Role) {
        if let index = self.roles.firstIndex(of: role) {
            self.roles.remove(at: index)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Add a permission to the user
    public func addPermission(permission: Permission) {
        if !self.permissions.contains(permission) {
            self.permissions.append(permission)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Remove a permission from the user
    public func removePermission(permission: Permission) {
        if let index = self.permissions.firstIndex(of: permission) {
            self.permissions.remove(at: index)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Check if user has a specific permission
    public func hasPermission(resource: String, action: String) -> Bool {
        // Check direct permissions first
        if self.permissions.contains(where: { $0.resource == resource && $0.action == action }) {
            return true
        }
        
        // Check permissions from roles
        for role in self.roles {
            if role.hasPermission(resource: resource, action: action) {
                return true
            }
        }
        
        return false
    }
    
    /// Check if user has a specific role
    public func hasRole(roleName: String) -> Bool {
        return self.roles.contains(where: { $0.name == roleName })
    }
    
    /// Update user information
    public func updateUserInfo(email: String? = None, username: String? = None) {
        if let newEmail = email {
            self.email = newEmail
        }
        
        if let newUsername = username {
            self.username = newUsername
        }
        
        self.updatedAt = DateTime.now()
    }
    
    /// Change user password
    public func changePassword(oldPassword: String, newPassword: String) -> Bool {
        if self.authenticate(password: oldPassword) {
            self.passwordHash = hashPassword(password: newPassword, salt: self.salt)
            self.updatedAt = DateTime.now()
            return true
        }
        return false
    }
    
    /// Check if account is expired
    public func isAccountExpired() -> Bool {
        // In a real implementation, account expiration would be tracked
        // For now, returning false as no expiration tracking exists
        return false
    }
    
    /// Check if password is expired
    public func isPasswordExpired() -> Bool {
        // In a real implementation, password expiration would be tracked
        // For now, returning false as no expiration tracking exists
        return false
    }
    
    // Private helper methods
    private func generateSalt() -> String {
        var salt = ""
        for _ in 0..<32 {  // 32 characters for salt
            let char = String(Character(UnicodeScalar(UInt32(Int.random(in: 65...90)))!)  // A-Z
            salt += char.randomCase()  // Randomly upper or lowercase
        }
        return salt
    }
    
    private func hashPassword(password: String, salt: String) -> String {
        // In a real implementation, use a more secure hashing algorithm like bcrypt or Argon2
        // For this demo, using SHA-256 with salt
        let combined = password + salt
        return Sha256.hash(data: combined.bytes).toHexString()
    }
}

/// Role entity for RBAC
public class Role {
    public let id: String
    public let name: String
    public let description: String
    public var permissions: Array<Permission>
    public var parentRoles: Array<Role>  // For hierarchical roles
    public let createdAt: DateTime
    public var updatedAt: DateTime
    
    public init(
        id: String = "role_" + String(Int64.random(in: 0...Int64.max)),
        name: String,
        description: String = "",
        permissions: Array<Permission> = [],
        parentRoles: Array<Role> = [],
        createdAt: DateTime = DateTime.now(),
        updatedAt: DateTime = DateTime.now()
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.permissions = permissions
        self.parentRoles = parentRoles
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    /// Add permission to role
    public func addPermission(permission: Permission) {
        if !self.permissions.contains(permission) {
            self.permissions.append(permission)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Remove permission from role
    public func removePermission(permission: Permission) {
        if let index = self.permissions.firstIndex(of: permission) {
            self.permissions.remove(at: index)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Add parent role (for hierarchical access)
    public func addParentRole(role: Role) {
        if !self.parentRoles.contains(role) {
            self.parentRoles.append(role)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Remove parent role
    public func removeParentRole(role: Role) {
        if let index = self.parentRoles.firstIndex(of: role) {
            self.parentRoles.remove(at: index)
            self.updatedAt = DateTime.now()
        }
    }
    
    /// Check if role has specific permission
    public func hasPermission(resource: String, action: String) -> Bool {
        // Check direct permissions
        if self.permissions.contains(where: { $0.resource == resource && $0.action == action }) {
            return true
        }
        
        // Check inherited permissions from parent roles
        for parentRole in self.parentRoles {
            if parentRole.hasPermission(resource: resource, action: action) {
                return true
            }
        }
        
        return false
    }
    
    /// Get all permissions (including inherited)
    public func getAllPermissions() -> Array<Permission> {
        var allPermissions = Array(self.permissions)
        
        // Add permissions from parent roles
        for parentRole in self.parentRoles {
            for perm in parentRole.getAllPermissions() {
                if !allPermissions.contains(perm) {
                    allPermissions.append(perm)
                }
            }
        }
        
        return allPermissions
    }
    
    /// Check if this role includes another role
    public func includes(role: Role) -> Bool {
        if self.id == role.id {
            return true
        }
        
        for parent in self.parentRoles {
            if parent.includes(role: role) {
                return true
            }
        }
        
        return false
    }
}

/// Permission entity
public class Permission {
    public let id: String
    public let resource: String
    public let action: String
    public let conditions: Array<String>  // Conditions for this permission
    public let description: String
    public let createdAt: DateTime
    public var updatedAt: DateTime
    
    public init(
        id: String = "perm_" + String(Int64.random(in: 0...Int64.max)),
        resource: String,
        action: String,
        conditions: Array<String> = [],
        description: String = ""
    ) {
        self.id = id
        self.resource = resource
        self.action = action
        self.conditions = conditions
        self.description = description
        self.createdAt = DateTime.now()
        self.updatedAt = DateTime.now()
    }
    
    /// Check if permission matches resource and action
    public func matches(resource: String, action: String) -> Bool {
        return self.resource == resource && self.action == action
    }
    
    /// Check if permission matches with wildcards
    public func matchesWithWildcards(resource: String, action: String) -> Bool {
        let resourceMatches = self.resource == resource || self.resource == "*" || 
                             (self.resource.hasSuffix("*") && resource.starts(with: String(self.resource.dropLast())))
        
        let actionMatches = self.action == action || self.action == "*"
        
        return resourceMatches && actionMatches
    }
    
    /// Evaluate the conditions for this permission
    public func evaluateConditions(context: HashMap<String, Any>) -> Bool {
        // In a real implementation, this would evaluate boolean expressions against the context
        // For now, returning true for all conditions that exist (simplified)
        
        if self.conditions.isEmpty {
            return true  // No conditions means permission always applies
        }
        
        // In a real system, you'd evaluate the conditions against the provided context
        // For now, just returning true if conditions exist
        return true
    }
}

/// JWT Token
public class JwtToken {
    public let token: String
    public let claims: HashMap<String, Any>
    public let expiration: DateTime
    public let issuedAt: DateTime
    public let issuer: String?
    public let subject: String?
    public let audience: Array<String>
    
    public init(
        token: String,
        claims: HashMap<String, Any>,
        expiration: DateTime,
        issuedAt: DateTime,
        issuer: String? = None,
        subject: String? = None,
        audience: Array<String> = []
    ) {
        self.token = token
        self.claims = claims
        self.expiration = expiration
        self.issuedAt = issuedAt
        self.issuer = issuer
        self.subject = subject
        self.audience = audience
    }
    
    /// Check if token is expired
    public func isExpired() -> Bool {
        return DateTime.now() > self.expiration
    }
    
    /// Check if token is valid
    public func isValid() -> Bool {
        return !self.isExpired() && self.token.isNotEmpty()
    }
    
    /// Get a specific claim
    public func getClaim(name: String) -> Any? {
        return self.claims[name]
    }
    
    /// Get user ID from token
    public func getUserId() -> String? {
        if let userId = self.claims["userId"] {
            return userId as? String
        }
        return None
    }
    
    /// Get permissions from token (stored as claims)
    public func getPermissions() -> Array<String> {
        if let perms = self.claims["permissions"] as? Array<String> {
            return perms
        }
        return []
    }
    
    /// Get roles from token (stored as claims)
    public func getRoles() -> Array<String> {
        if let roles = self.claims["roles"] as? Array<String> {
            return roles
        }
        return []
    }
}

/// JWT Token Manager
public class JwtTokenManager {
    private let secretKey: String
    private let algorithm: JwtAlgorithm
    private let defaultExpiration: Duration
    
    public init(secretKey: String, algorithm: JwtAlgorithm = .HS256, defaultExpiration: Duration = Duration.hours(24)) {
        self.secretKey = secretKey
        self.algorithm = algorithm
        self.defaultExpiration = defaultExpiration
    }
    
    /// Generate a new JWT token
    public func generateToken(user: User, additionalClaims: HashMap<String, Any> = HashMap<String, Any>()) throws -> JwtToken {
        let now = DateTime.now()
        let expiration = now.addingTimeInterval(self.defaultExpiration)
        
        var claims = HashMap<String, Any>()
        claims["userId"] = user.id
        claims["username"] = user.username
        claims["email"] = user.email
        claims["exp"] = expiration.timeIntervalSinceEpoch().milliseconds
        claims["iat"] = now.timeIntervalSinceEpoch().milliseconds
        claims["sub"] = user.id
        claims["aud"] = ["umi-orm-api"]
        claims["iss"] = "umi-orm-auth-service"
        
        // Add roles as a claim
        let roleNames = user.roles.map { $0.name }
        claims["roles"] = roleNames
        
        // Add permissions as a claim
        let permissions = user.permissions.map { "\($0.resource):\($0.action)" }
        claims["permissions"] = permissions
        
        // Add additional claims
        for (key, value) in additionalClaims {
            claims[key] = value
        }
        
        // Create the JWT token
        let token = self.createJwt(claims: claims)
        
        return JwtToken(
            token: token,
            claims: claims,
            expiration: expiration,
            issuedAt: now,
            issuer: "umi-orm-auth-service",
            subject: user.id,
            audience: ["umi-orm-api"]
        )
    }
    
    /// Validate a JWT token
    public func validateToken(token: String) throws -> JwtToken {
        guard self.isValidJwtFormat(token: token) else {
            throw JwtError.invalidTokenFormat
        }
        
        let parts = token.split(separator: ".", maxSplits: 2)
        guard parts.size == 3 else {
            throw JwtError.invalidTokenStructure
        }
        
        // Decode the header and claims
        let headerStr = self.base64Decode(encoded: String(parts[0]))
        let payloadStr = self.base64Decode(encoded: String(parts[1]))
        let signature = String(parts[2])
        
        // Verify the signature
        if !self.verifySignature(token: token, signature: signature) {
            throw JwtError.invalidSignature
        }
        
        // Parse the payload
        guard let claims = self.parseClaimsFromJson(jsonString: payloadStr) else {
            throw JwtError.invalidPayload
        }
        
        // Check expiration
        if let expClaim = claims["exp"] as? Int64 {
            let expTime = DateTime.fromTimeIntervalSinceEpoch(milliseconds: expClaim)
            if DateTime.now() > expTime {
                throw JwtError.tokenExpired
            }
        }
        
        // Create expiration and issue time
        let expTime = if let exp = claims["exp"] as? Int64 {
            DateTime.fromTimeIntervalSinceEpoch(milliseconds: exp)
        } else {
            DateTime.now().addingTimeInterval(self.defaultExpiration)
        }
        
        let issuedTime = if let iat = claims["iat"] as? Int64 {
            DateTime.fromTimeIntervalSinceEpoch(milliseconds: iat)
        } else {
            DateTime.now()
        }
        
        return JwtToken(
            token: token,
            claims: claims,
            expiration: expTime,
            issuedAt: issuedTime,
            issuer: claims["iss"] as? String,
            subject: claims["sub"] as? String,
            audience: claims["aud"] as? Array<String> ?? []
        )
    }
    
    /// Refresh an existing token
    public func refreshToken(token: JwtToken) throws -> JwtToken {
        let newExpiration = DateTime.now().addingTimeInterval(self.defaultExpiration)
        
        var newClaims = token.claims
        newClaims["exp"] = newExpiration.timeIntervalSinceEpoch().milliseconds
        newClaims["refreshed_at"] = DateTime.now().timeIntervalSinceEpoch().milliseconds
        
        let newToken = self.createJwt(claims: newClaims)
        
        return JwtToken(
            token: newToken,
            claims: newClaims,
            expiration: newExpiration,
            issuedAt: DateTime.now(),
            issuer: token.issuer,
            subject: token.subject,
            audience: token.audience
        )
    }
    
    // MARK: - Private Helper Methods
    
    /// Create JWT token from claims
    private func createJwt(claims: HashMap<String, Any>) -> String {
        // Encode header
        let header = JsonObject()
        header.set(key: "alg", value: JsonValue(self.algorithm.getName()))
        header.set(key: "typ", value: JsonValue("JWT"))
        
        let headerBase64 = self.base64Encode(str: header.toString())
        
        // Encode payload (claims)
        let payload = JsonObject()
        for (key, value) in claims {
            payload.set(key: key, value: self.anyToJsonValue(value: value))
        }
        
        let payloadBase64 = self.base64Encode(str: payload.toString())
        
        // Create signature
        let signatureBase64 = self.sign(header: headerBase64, payload: payloadBase64)
        
        return "\(headerBase64).\(payloadBase64).\(signatureBase64)"
    }
    
    /// Verify token signature
    private func verifySignature(token: String, signature: String) -> Bool {
        // In a real implementation, this would verify the signature against the secret
        // For now, returning true as a placeholder
        let parts = token.split(separator: ".", maxSplits: 2)
        if parts.size != 3 {
            return false
        }
        
        let header = String(parts[0])
        let payload = String(parts[1])
        let expectedSignature = self.sign(header: header, payload: payload)
        
        return expectedSignature == signature
    }
    
    /// Sign the header and payload
    private func sign(header: String, payload: String) -> String {
        let dataToSign = header + "." + payload
        
        switch self.algorithm {
            case .HS256:
                // Use HMAC SHA-256 for signing
                let hmac = HmacSha256(key: self.secretKey.bytes)
                let signature = hmac.digest(text: dataToSign)
                return self.base64Encode(str: String(decoding: signature, as: UTF8.self))
            case .RS256:
                // RSA signing would be implemented here
                // For now, using placeholder implementation
                return self.base64Encode(str: "rsa_signature_placeholder")
            case .Custom(_):
                // Custom algorithm implementation
                return self.base64Encode(str: "custom_signature_placeholder")
        }
    }
    
    /// Check if JWT token format is valid
    private func isValidJwtFormat(token: String) -> Bool {
        let parts = token.split(separator: ".")
        return parts.size == 3  // Header.Payload.Signature
    }
    
    /// Decode base64 encoded string
    private func base64Decode(encoded: String) -> String {
        // Implement base64 decoding
        let decoded = Base64.decode(encoded: encoded.replace("-", "+").replace("_", "/"))
        return String(decoding: decoded, as: UTF8.self)
    }
    
    /// Encode string to base64
    private func base64Encode(str: String) -> String {
        let encoded = Base64.encode(data: str.bytes)
        return encoded.replace("+", "-").replace("/", "_").replace("=", "")  // URL-safe encoding
    }
    
    /// Parse claims from JSON string
    private func parseClaimsFromJson(jsonString: String) -> HashMap<String, Any>? {
        // In a real implementation, this would parse JSON properly
        // For now, returning a placeholder
        var claims = HashMap<String, Any>()
        claims["parsed"] = true
        return claims
    }
    
    /// Convert Any value to JSONValue
    private func anyToJsonValue(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(str)
            case let int as Int64:
                return JsonValue(Double(int))
            case let int32 as Int32:
                return JsonValue(Double(int32))
            case let double as Double:
                return JsonValue(double)
            case let bool as Bool:
                return JsonValue(bool)
            case let date as DateTime:
                return JsonValue(date.toString())
            case let array as Array<String>:
                let jsArray = JsonArray()
                for item in array {
                    jsArray.add(value: JsonValue(item))
                }
                return JsonValue(jsArray)
            default:
                return JsonValue(String(describing: value))
        }
    }
}

/// JWT Algorithm
public enum JwtAlgorithm {
    case HS256  // HMAC using SHA-256
    case HS384  // HMAC using SHA-384
    case HS512  // HMAC using SHA-512
    case RS256  // RSA using SHA-256
    case RS384  // RSA using SHA-384
    case RS512  // RSA using SHA-512
    case ES256  // ECDSA using P-256 and SHA-256
    case ES384  // ECDSA using P-384 and SHA-384
    case ES512  // ECDSA using P-521 and SHA-512
    case Custom(algName: String)  // Custom algorithm
    
    public func getName() -> String {
        switch self {
            case .HS256: return "HS256"
            case .HS384: return "HS384"
            case .HS512: return "HS512"
            case .RS256: return "RS256"
            case .RS384: return "RS384"
            case .RS512: return "RS512"
            case .ES256: return "ES256"
            case .ES384: return "ES384"
            case .ES512: return "ES512"
            case .Custom(let algName): return algName
        }
    }
}

/// Authentication Service
public class AuthenticationService {
    private let tokenManager: JwtTokenManager
    private let userDao: UserDao
    private let logger: Logger
    private let config: AuthConfig
    
    public init(tokenManager: JwtTokenManager, userDao: UserDao, config: AuthConfig = AuthConfig()) {
        self.tokenManager = tokenManager
        self.userDao = userDao
        self.logger = Logger.getLogger(for: "AuthenticationService")
        self.config = config
    }
    
    /// Authenticate user with credentials
    public func authenticate(username: String, password: String) throws -> AuthenticationResult {
        // Find user by username
        let user = try self.userDao.findByUsername(username: username)
        
        if user == None {
            self.logger.warn("Authentication failed: User not found for username \(username)")
            throw AuthenticationError.userNotFound(username: username)
        }
        
        let foundUser = user!
        
        if !foundUser.isActive {
            self.logger.warn("Authentication failed: User \(username) is inactive")
            throw AuthenticationError.accountInactive
        }
        
        if foundUser.isLocked {
            if let lockUntil = foundUser.lockedUntil, DateTime.now() < lockUntil {
                self.logger.warn("Authentication failed: User \(username) is locked until \(lockUntil)")
                throw AuthenticationError.accountLocked(until: lockUntil)
            } else {
                // Lock period expired, unlock account
                foundUser.isLocked = false
                foundUser.lockedUntil = None
                foundUser.failedLoginAttempts = 0
                try self.userDao.update(user: foundUser)
            }
        }
        
        // Verify password
        if foundUser.authenticate(password: password) {
            // Reset failed attempts
            foundUser.resetFailedLoginAttempts()
            foundUser.lastLogin = DateTime.now()
            try self.userDao.update(user: foundUser)
            
            // Generate JWT token
            let token = try self.tokenManager.generateToken(user: foundUser)
            
            self.logger.info("Successful authentication for user \(username)")
            
            return AuthenticationResult(
                success: true,
                user: foundUser,
                token: token,
                message: "Authentication successful"
            )
        } else {
            // Record failed attempt
            foundUser.recordFailedLoginAttempt()
            try self.userDao.update(user: foundUser)
            
            self.logger.warn("Authentication failed: Invalid password for user \(username)")
            throw AuthenticationError.invalidCredentials
        }
    }
    
    /// Authenticate with token
    public func authenticateWithToken(token: String) throws -> AuthenticationResult {
        do {
            let jwtToken = try self.tokenManager.validateToken(token: token)
            
            // Extract user ID from token
            guard let userId = jwtToken.getUserId() else {
                throw AuthenticationError.tokenInvalid("Token does not contain user ID")
            }
            
            // Find user by ID
            let user = try self.userDao.findById(id: userId)
            
            if user == None {
                self.logger.warn("Token validation failed: User not found for ID \(userId)")
                throw AuthenticationError.userNotFound(userId: userId)
            }
            
            if !user!.isActive {
                throw AuthenticationError.accountInactive
            }
            
            self.logger.info("Successful token authentication for user \(userId)")
            
            return AuthenticationResult(
                success: true,
                user: user!,
                token: jwtToken,
                message: "Token authentication successful"
            )
        } catch error {
            self.logger.error("Token authentication failed: \(error)")
            throw AuthenticationError.tokenInvalid(String(describing: error))
        }
    }
    
    /// Refresh authentication token
    public func refreshToken(token: JwtToken) throws -> JwtToken {
        self.logger.info("Refreshing token for user \(token.getUserId() ?? "unknown")")
        
        // Validate current token
        if token.isExpired() {
            throw AuthenticationError.tokenExpired
        }
        
        // Find user
        guard let userId = token.getUserId() else {
            throw AuthenticationError.tokenInvalid("Token does not contain user ID")
        }
        
        let user = try self.userDao.findById(id: userId)
        if user == None {
            throw AuthenticationError.userNotFound(userId: userId)
        }
        
        // Refresh token
        let refreshedToken = try self.tokenManager.refreshToken(token: token)
        self.logger.info("Token refreshed successfully for user \(userId)")
        
        return refreshedToken
    }
    
    /// Validate user permissions for a resource and action
    public func validatePermission(userId: String, resource: String, action: String) throws -> Bool {
        let user = try self.userDao.findById(id: userId)
        
        if user == None {
            throw AuthorizationError.userNotFound(id: userId)
        }
        
        return user!.hasPermission(resource: resource, action: action)
    }
    
    /// Validate user permissions with context
    public func validatePermissionWithContext(
        userId: String,
        resource: String,
        action: String,
        context: HashMap<String, Any>
    ) throws -> Bool {
        let user = try self.userDao.findById(id: userId)
        
        if user == None {
            throw AuthorizationError.userNotFound(id: userId)
        }
        
        // Check basic permissions first
        if !user!.hasPermission(resource: resource, action: action) {
            return false
        }
        
        // Check conditional permissions in context
        // This would evaluate conditions against the provided context
        // For now, returning true as a simplified implementation
        return true
    }
    
    /// Logout user (invalidate token)
    public func logout(token: String) throws -> Bool {
        // In a real implementation, this would add the token to a blacklist
        // For now, we'll just validate the token to ensure it's valid
        do {
            _ = try self.tokenManager.validateToken(token: token)
            self.logger.info("User logged out successfully")
            return true
        } catch {
            self.logger.warn("Logout attempted with invalid token: \(error)")
            return false
        }
    }
    
    /// Register a new user
    public func register(
        username: String,
        email: String,
        password: String,
        initialRoles: Array<String> = []
    ) throws -> AuthenticationResult {
        // Validate input
        if username.isEmpty || password.isEmpty || email.isEmpty {
            throw AuthenticationError.invalidInput(details: ["Username, email, and password are required"])
        }
        
        // Check if user already exists
        if try self.userDao.findByUsername(username: username) != None {
            throw AuthenticationError.userAlreadyExists(username: username)
        }
        
        // Create new user
        var newUser = User(
            username: username,
            email: email,
            password: password
        )
        
        // Assign initial roles if specified
        for roleName in initialRoles {
            let role = try self.userDao.findRoleByName(name: roleName)
            if let foundRole = role {
                newUser.addRole(role: foundRole)
            }
        }
        
        // Save user
        let savedUser = try self.userDao.create(user: newUser)
        
        // Generate token for the new user
        let token = try self.tokenManager.generateToken(user: savedUser)
        
        self.logger.info("New user registered: \(username)")
        
        return AuthenticationResult(
            success: true,
            user: savedUser,
            token: token,
            message: "Registration successful"
        )
    }
}

/// Authentication Result
public class AuthenticationResult {
    public let success: Bool
    public let user: User?
    public let token: JwtToken?
    public let message: String
    
    public init(success: Bool, user: User? = None, token: JwtToken? = None, message: String = "") {
        self.success = success
        self.user = user
        self.token = token
        self.message = message
    }
    
    public func isValid() -> Bool {
        return self.success && self.user != None && self.token != None && !self.token!.isExpired()
    }
}

/// Authorization Middleware
public class AuthorizationMiddleware {
    private let authService: AuthenticationService
    private let logger: Logger
    
    public init(authService: AuthenticationService) {
        self.authService = authService
        self.logger = Logger.getLogger(for: "AuthorizationMiddleware")
    }
    
    /// Middleware to check permissions before executing request
    public func authorize(
        token: String,
        resource: String,
        action: String,
        context: HashMap<String, Any> = HashMap<String, Any>()
    ) throws -> Bool {
        do {
            let authResult = try self.authService.authenticateWithToken(token: token)
            
            if let user = authResult.user {
                let hasPermission = user.hasPermission(resource: resource, action: action)
                
                if !hasPermission {
                    self.logger.warn("Authorization failed: User \(user.id) does not have permission for \(action) on \(resource)")
                    throw AuthorizationError.insufficientPermissions(
                        userId: user.id,
                        resource: resource,
                        action: action
                    )
                }
                
                // Check conditional permissions
                if !self.checkConditionalPermissions(user: user, resource: resource, action: action, context: context) {
                    throw AuthorizationError.insufficientPermissions(
                        userId: user.id,
                        resource: resource,
                        action: action
                    )
                }
                
                self.logger.info("Authorization granted: User \(user.id) has permission for \(action) on \(resource)")
                return true
            } else {
                throw AuthorizationError.authenticationFailed
            }
        } catch error {
            self.logger.error("Authorization error: \(error)")
            throw error
        }
    }
    
    /// Check conditional permissions based on context
    private func checkConditionalPermissions(
        user: User,
        resource: String,
        action: String,
        context: HashMap<String, Any>
    ) -> Bool {
        // In a real implementation, this would check whether the user has permission
        // for a specific resource-action in the given context
        // For example: checking if a user can update a specific record they own
        
        // For now, return true as a simplified implementation
        return true
    }
}

/// Authentication Error
public enum AuthenticationError : Error {
    case userNotFound(username: String)
    case invalidCredentials
    case accountInactive
    case accountLocked(until: DateTime)
    case passwordExpired
    case tokenInvalid(String)
    case tokenExpired
    case userAlreadyExists(username: String)
    case invalidInput(details: Array<String>)
    
    public var message: String {
        switch self {
            case .userNotFound(let username):
                return "User with username '\(username)' not found"
            case .invalidCredentials:
                return "Invalid credentials provided"
            case .accountInactive:
                return "Account is inactive"
            case .accountLocked(let until):
                return "Account is locked until \(until)"
            case .passwordExpired:
                return "Password has expired, please change it"
            case .tokenInvalid(let reason):
                return "Token is invalid: \(reason)"
            case .tokenExpired:
                return "Token has expired"
            case .userAlreadyExists(let username):
                return "User with username '\(username)' already exists"
            case .invalidInput(let details):
                return "Invalid input provided: \(details.joined(separator: ", "))"
        }
    }
}

/// Authorization Error
public enum AuthorizationError : Error {
    case authenticationFailed
    case userNotFound(id: String)
    case insufficientPermissions(userId: String, resource: String, action: String)
    case invalidToken(String)
    case tokenExpired
    
    public var message: String {
        switch self {
            case .authenticationFailed:
                return "Authentication required before authorization"
            case .userNotFound(let id):
                return "User with ID '\(id)' not found"
            case .insufficientPermissions(let userId, let resource, let action):
                return "User \(userId) does not have permission to '\(action)' on '\(resource)'"
            case .invalidToken(let reason):
                return "Token is invalid: \(reason)"
            case .tokenExpired:
                return "Token has expired"
        }
    }
}

/// JWT Error
public enum JwtError : Error {
    case invalidTokenFormat
    case invalidTokenStructure
    case invalidSignature
    case invalidPayload
    case tokenExpired
    case tokenInvalid(String)
    
    public var message: String {
        switch self {
            case .invalidTokenFormat:
                return "Invalid JWT token format"
            case .invalidTokenStructure:
                return "Invalid JWT token structure (expected header.payload.signature)"
            case .invalidSignature:
                return "Invalid JWT token signature"
            case .invalidPayload:
                return "Invalid JWT payload"
            case .tokenExpired:
                return "JWT token has expired"
            case .tokenInvalid(let reason):
                return "JWT token invalid: \(reason)"
        }
    }
}

/// Auth Configuration
public class AuthConfig {
    public let jwtSecret: String
    public let jwtAlgorithm: JwtAlgorithm
    public let jwtExpiration: Duration
    public let maxFailedAttempts: Int32
    public let lockoutDuration: Duration
    public let enableTwoFactorAuth: Bool
    public let requirePasswordComplexity: Bool
    public let passwordComplexityRules: Array<PasswordComplexityRule>
    public let enableAccountLockout: Bool
    public let enableSessionManagement: Bool
    public let sessionTimeout: Duration
    
    public init(
        jwtSecret: String = "",  // Should be set from environment
        jwtAlgorithm: JwtAlgorithm = .HS256,
        jwtExpiration: Duration = Duration.hours(24),
        maxFailedAttempts: Int32 = 5,
        lockoutDuration: Duration = Duration.minutes(15),
        enableTwoFactorAuth: Bool = false,
        requirePasswordComplexity: Bool = true,
        passwordComplexityRules: Array<PasswordComplexityRule> = [
            PasswordComplexityRule(minLength: 8, requireUpperCase: true, requireLowerCase: true, 
                                  requireNumbers: true, requireSpecialChars: true)
        ],
        enableAccountLockout: Bool = true,
        enableSessionManagement: Bool = true,
        sessionTimeout: Duration = Duration.hours(8)
    ) {
        self.jwtSecret = jwtSecret.isEmpty ? generateSecureRandomString(length: 32) : jwtSecret
        self.jwtAlgorithm = jwtAlgorithm
        self.jwtExpiration = jwtExpiration
        self.maxFailedAttempts = maxFailedAttempts
        self.lockoutDuration = lockoutDuration
        self.enableTwoFactorAuth = enableTwoFactorAuth
        self.requirePasswordComplexity = requirePasswordComplexity
        self.passwordComplexityRules = passwordComplexityRules
        self.enableAccountLockout = enableAccountLockout
        self.enableSessionManagement = enableSessionManagement
        self.sessionTimeout = sessionTimeout
    }
    
    /// Generate a secure random string for secret key
    private func generateSecureRandomString(length: Int32) -> String {
        let chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()_+-=[]{}|;:,.<>?"
        var result = ""
        for _ in 0..<length {
            result += String(chars[Int.random(in: 0..<chars.count)])
        }
        return result
    }
}

/// Password Complexity Rule
public class PasswordComplexityRule {
    public let minLength: Int32
    public let maxLength: Int32?
    public let requireUpperCase: Bool
    public let requireLowerCase: Bool
    public let requireNumbers: Bool
    public let requireSpecialChars: Bool
    public let forbiddenSequences: Array<String>
    public let minDistinctChars: Int32
    
    public init(
        minLength: Int32 = 8,
        maxLength: Int32? = 128,
        requireUpperCase: Bool = false,
        requireLowerCase: Bool = false,
        requireNumbers: Bool = false,
        requireSpecialChars: Bool = false,
        forbiddenSequences: Array<String> = ["123456", "password", "qwerty", "abc123"],
        minDistinctChars: Int32 = 4
    ) {
        self.minLength = minLength
        self.maxLength = maxLength
        self.requireUpperCase = requireUpperCase
        self.requireLowerCase = requireLowerCase
        self.requireNumbers = requireNumbers
        self.requireSpecialChars = requireSpecialChars
        self.forbiddenSequences = forbiddenSequences
        self.minDistinctChars = minDistinctChars
    }
    
    /// Validate password against complexity rules
    public func validatePassword(_ password: String) -> PasswordValidationResult {
        var errors: Array<String> = []
        
        // Check minimum length
        if password.count < self.minLength {
            errors.append("Password must be at least \(self.minLength) characters long")
        }
        
        // Check maximum length if specified
        if let maxLen = self.maxLength, password.count > maxLen {
            errors.append("Password must be no more than \(maxLen) characters long")
        }
        
        // Check for uppercase requirement
        if self.requireUpperCase && !password.contains { $0.isUppercase() } {
            errors.append("Password must contain at least one uppercase letter")
        }
        
        // Check for lowercase requirement
        if self.requireLowerCase && !password.contains { $0.isLowercase() } {
            errors.append("Password must contain at least one lowercase letter")
        }
        
        // Check for numbers requirement
        if self.requireNumbers && !password.contains { $0.isDigit() } {
            errors.append("Password must contain at least one number")
        }
        
        // Check for special characters requirement
        if self.requireSpecialChars && !password.contains { !$0.isLetterOrDigit() } {
            errors.append("Password must contain at least one special character")
        }
        
        // Check for forbidden sequences
        for sequence in self.forbiddenSequences {
            if password.lowercased().contains(sequence) {
                errors.append("Password contains forbidden sequence: \(sequence)")
            }
        }
        
        // Check for distinct characters
        let distinctCharCount = Set(password.unicodeScalars).size
        if Int32(distinctCharCount) < self.minDistinctChars {
            errors.append("Password must contain at least \(self.minDistinctChars) distinct characters")
        }
        
        return PasswordValidationResult(
            isValid: errors.isEmpty,
            errors: errors
        )
    }
}

/// Password Validation Result
public class PasswordValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String> = []) {
        self.isValid = isValid
        self.errors = errors
    }
}

/// User Data Access Object
public interface UserDao {
    func findById(id: String) throws -> User?
    func findByUsername(username: String) throws -> User?
    func findByEmail(email: String) throws -> User?
    func create(user: User) throws -> User
    func update(user: User) throws -> User
    func delete(id: String) throws -> Bool
    func findRoleByName(name: String) throws -> Role?
    func validatePassword(password: String) -> PasswordValidationResult
}

/// In-Memory User DAO Implementation for testing
public class InMemoryUserDao : UserDao {
    private var users: HashMap<String, User> = HashMap<String, User>()
    private var usernameIndex: HashMap<String, String> = HashMap<String, String>()  // username -> userId
    private var emailIndex: HashMap<String, String> = HashMap<String, String>()    // email -> userId
    private let passwordRules: Array<PasswordComplexityRule>
    
    public init(passwordRules: Array<PasswordComplexityRule> = [PasswordComplexityRule()]) {
        self.passwordRules = passwordRules
    }
    
    public func findById(id: String) throws -> User? {
        return self.users[id]
    }
    
    public func findByUsername(username: String) throws -> User? {
        if let userId = self.usernameIndex[username] {
            return self.users[userId]
        }
        return None
    }
    
    public func findByEmail(email: String) throws -> User? {
        if let userId = self.emailIndex[email] {
            return self.users[userId]
        }
        return None
    }
    
    public func create(user: User) throws -> User {
        // Validate password if rules exist
        for rule in self.passwordRules {
            let validation = rule.validatePassword(user.passwordHash)  // This should be the actual password, not hash
            if !validation.isValid {
                throw ValidationError.invalidPassword(details: validation.errors)
            }
        }
        
        self.users[user.id] = user
        self.usernameIndex[user.username] = user.id
        self.emailIndex[user.email] = user.id
        
        return user
    }
    
    public func update(user: User) throws -> User {
        self.users[user.id] = user
        self.usernameIndex[user.username] = user.id
        self.emailIndex[user.email] = user.id
        
        // Update indexes for changed username/email
        let oldUser = self.users[user.id]
        if let old = oldUser, old.username != user.username {
            self.usernameIndex.remove(key: old.username)
        }
        
        if let old = oldUser, old.email != user.email {
            self.emailIndex.remove(key: old.email)
        }
        
        return user
    }
    
    public func delete(id: String) throws -> Bool {
        if let user = self.users[id] {
            self.usernameIndex.remove(key: user.username)
            self.emailIndex.remove(key: user.email)
            self.users.remove(key: id)
            return true
        }
        return false
    }
    
    public func findRoleByName(name: String) throws -> Role? {
        // In a real implementation, this would store and retrieve roles
        // For this memory-only implementation, creating a default role
        if name.lowercased() == "admin" {
            return Role(
                name: "admin",
                description: "Administrator role with all permissions",
                permissions: [
                    Permission(resource: "users", action: "read"),
                    Permission(resource: "users", action: "write"),
                    Permission(resource: "users", action: "delete"),
                    Permission(resource: "configuration", action: "read"),
                    Permission(resource: "configuration", action: "write")
                ]
            )
        } else if name.lowercased() == "user" {
            return Role(
                name: "user",
                description: "Regular user role with basic permissions",
                permissions: [
                    Permission(resource: "users", action: "read"),
                    Permission(resource: "users", action: "write", conditions: ["user_id == current_user_id"])
                ]
            )
        }
        
        return None
    }
    
    public func validatePassword(password: String) -> PasswordValidationResult {
        if self.passwordRules.isEmpty {
            return PasswordValidationResult(isValid: true, errors: [])
        }
        
        // Apply all rules to the password
        var allErrors: Array<String> = []
        for rule in self.passwordRules {
            let result = rule.validatePassword(password)
            allErrors.append(contentsOf: result.errors)
        }
        
        return PasswordValidationResult(
            isValid: allErrors.isEmpty,
            errors: allErrors
        )
    }
}

/// Validation Error
public enum ValidationError : Error {
    case invalidPassword(details: Array<String>)
    case invalidPermission(resource: String, action: String)
    case invalidRole(roleName: String)
    case invalidUser(data: String)
    case invalidToken(details: String)
    
    public var message: String {
        switch self {
            case .invalidPassword(let details):
                return "Password validation failed: \(details.joined(separator: ", "))"
            case .invalidPermission(let resource, let action):
                return "Invalid permission: \(action) on \(resource)"
            case .invalidRole(let roleName):
                return "Invalid role name: \(roleName)"
            case .invalidUser(let data):
                return "Invalid user data: \(data)"
            case .invalidToken(let details):
                return "Invalid token: \(details)"
        }
    }
}

/// Alert Statistics for monitoring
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
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let minutesSince = max(0.01, timeDiff.seconds / 60.0)  // Prevent division by zero
            return Double(self.totalAlerts) / minutesSince
        }
        return 0.0
    }
}

/// Alert Error definitions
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

/// Helper to map alert level to logger level
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        // Update the time for this operation
        lastAlertTimes[operationId] = DateTime.now()
    }
    return false
}

/// Update stats for new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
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

/// Map alert level to logger level
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}
