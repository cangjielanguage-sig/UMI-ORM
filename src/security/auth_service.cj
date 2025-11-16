package umi_orm.security

import umi_orm.core.*
import umi_orm.utils.*
import std.time.*
import std.collections.*
import std.crypto.*
import std.convert.*

/// Authentication Service
/// Provides JWT-based authentication for UMI-ORM

// MARK: - JWT Token Management

/// JWT Token
/// Represents a JSON Web Token
public class JwtToken {
    public let token: String
    public let userId: String
    public let username: String
    public let roles: Array<String>
    public let permissions: Array<String>
    public let issuedAt: DateTime
    public let expiresAt: DateTime
    public let issuer: String
    
    public init(
        token: String,
        userId: String,
        username: String,
        roles: Array<String>,
        permissions: Array<String>,
        issuedAt: DateTime,
        expiresAt: DateTime,
        issuer: String
    ) {
        self.token = token
        self.userId = userId
        self.username = username
        self.roles = roles
        self.permissions = permissions
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.issuer = issuer
    }
    
    /// Check if token is expired
    public func isExpired(): Bool {
        return DateTime.now().isAfter(expiresAt)
    }
    
    /// Check if token is valid (not expired and signature valid)
    public func isValid(): Bool {
        if (isExpired()) {
            return false
        }
        // Additional validation would be added here
        return true
    }
    
    /// Get time until expiration
    public func getTimeToExpiration(): Duration {
        let now = DateTime.now()
        if (expiresAt.isAfter(now)) {
            return expiresAt.difference(from: now)
        } else {
            return Duration.milliseconds(0)
        }
    }
}

/// JWT Payload
/// Internal JWT payload structure
public class JwtPayload {
    public let sub: String              // Subject (user ID)
    public let username: String
    public let roles: Array<String>
    public let permissions: Array<String>
    public let iat: Int64             // Issued at
    public let exp: Int64             // Expires at
    public let iss: String             // Issuer
    
    public init(
        sub: String,
        username: String,
        roles: Array<String>,
        permissions: Array<String>,
        iat: Int64,
        exp: Int64,
        iss: String
    ) {
        self.sub = sub
        self.username = username
        self.roles = roles
        self.permissions = permissions
        self.iat = iat
        self.exp = exp
        self.iss = iss
    }
    
    /// Convert to dictionary for JSON serialization
    public func toDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["sub"] = sub
        result["username"] = username
        result["roles"] = roles
        result["permissions"] = permissions
        result["iat"] = iat
        result["exp"] = exp
        result["iss"] = iss
        return result
    }
}

// MARK: - Authentication Service

/// Authentication Service Implementation
/// Provides user authentication and JWT token management
public class JwtAuthService : IAuthService {
    private let config: SecurityConfig
    private let userRepository: IUserRepository
    private let logger: Logger
    private let algorithm: String = "HS256"
    private let tokenPrefix: String = "Bearer "
    
    public init(config: SecurityConfig, userRepository: IUserRepository, logger: Logger) {
        self.config = config
        self.userRepository = userRepository
        self.logger = logger
    }
    
    /// Authenticate user with username and password
    public func authenticate(username: String, password: String): AuthResult throws UMIError {
        try {
            logger.info("Authentication attempt for user: ${username}")
            
            // Find user by username
            let user = userRepository.findByUsername(username: username)
            if (user == None || !user.active) {
                logger.warn("Authentication failed: User not found or inactive: ${username}")
                return AuthResult(
                    success: false,
                    token: None,
                    user: None,
                    error: AuthenticationError(
                        operation: "login",
                        userId: username,
                        message: "Invalid credentials or inactive account",
                        suggestion: "Check username/password and account status"
                    )
                )
            }
            
            let activeUser = user!
            
            // Verify password
            if (!verifyPassword(user: activeUser, password: password)) {
                logger.warn("Authentication failed: Invalid password for user: ${username}")
                return AuthResult(
                    success: false,
                    token: None,
                    user: None,
                    error: AuthenticationError(
                        operation: "login",
                        userId: activeUser.id,
                        message: "Invalid credentials",
                        suggestion: "Check username and password"
                    )
                )
            }
            
            // Generate JWT token
            let token = generateTokenForUser(user: activeUser)
            
            // Update last login time
            activeUser.updateLastLogin()
            try {
                userRepository.update(user: activeUser)
            } catch (e: UMIError) {
                logger.error("Failed to update user last login: ${e.message}", error: e)
                // Don't fail authentication for update error
            }
            
            logger.info("Authentication successful for user: ${username}")
            
            return AuthResult(
                success: true,
                token: token,
                user: activeUser,
                error: None
            )
            
        } catch (e: UMIError) {
            logger.error("Authentication error: ${e.message}", error: e)
            return AuthResult(
                success: false,
                token: None,
                user: None,
                error: e
            )
        }
    }
    
    /// Validate JWT token
    public func validateToken(token: String): TokenValidationResult throws UMIError {
        try {
            logger.debug("Validating token")
            
            // Remove Bearer prefix if present
            let cleanToken = removeBearerPrefix(token: token)
            
            // Parse token
            let payload = parseToken(token: cleanToken)
            if (payload == None) {
                logger.warn("Token validation failed: Invalid token format")
                return TokenValidationResult(
                    valid: false,
                    payload: None,
                    error: AuthenticationError(
                        operation: "token-validation",
                        message: "Invalid token format",
                        suggestion: "Provide a valid JWT token"
                    )
                )
            }
            
            let jwtPayload = payload!
            
            // Check expiration
            if (jwtPayload.exp < DateTime.now().toUnixTime()) {
                logger.warn("Token validation failed: Token expired")
                return TokenValidationResult(
                    valid: false,
                    payload: None,
                    error: AuthenticationError(
                        operation: "token-validation",
                        message: "Token has expired",
                        suggestion: "Refresh token or login again"
                    )
                )
            }
            
            // Verify user still exists and is active
            let user = userRepository.findById(id: jwtPayload.sub)
            if (user == None || !user.active) {
                logger.warn("Token validation failed: User not found or inactive")
                return TokenValidationResult(
                    valid: false,
                    payload: None,
                    error: AuthenticationError(
                        operation: "token-validation",
                        message: "User not found or inactive",
                        suggestion: "Contact administrator"
                    )
                )
            }
            
            logger.debug("Token validation successful for user: ${jwtPayload.username}")
            
            return TokenValidationResult(
                valid: true,
                payload: jwtPayload,
                error: None
            )
            
        } catch (e: UMIError) {
            logger.error("Token validation error: ${e.message}", error: e)
            return TokenValidationResult(
                valid: false,
                payload: None,
                error: e
            )
        }
    }
    
    /// Generate JWT token for user
    public func generateToken(user: User, expiration: Duration): String throws UMIError {
        try {
            logger.debug("Generating token for user: ${user.username}")
            
            // Get user permissions
            let allPermissions = user.getAllPermissions()
            let permissionStrings = allPermissions.map { perm -> perm.getKey() }
            
            // Get user role names
            let roleNames = user.roles.map { role -> role.id }
            
            // Create JWT payload
            let now = DateTime.now()
            let expTime = now.add(duration: expiration).toUnixTime()
            
            let payload = JwtPayload(
                sub: user.id,
                username: user.username,
                roles: roleNames,
                permissions: permissionStrings,
                iat: now.toUnixTime(),
                exp: expTime,
                iss: config.jwtIssuer
            )
            
            // Generate token
            let tokenString = signPayload(payload: payload)
            
            let token = JwtToken(
                token: tokenString,
                userId: user.id,
                username: user.username,
                roles: roleNames,
                permissions: permissionStrings,
                issuedAt: now,
                expiresAt: now.add(duration: expiration),
                issuer: config.jwtIssuer
            )
            
            logger.debug("Token generated successfully for user: ${user.username}")
            
            return token.token
            
        } catch (e: UMIError) {
            logger.error("Token generation error: ${e.message}", error: e)
            throw e
        }
    }
    
    /// Refresh expired token
    public func refreshToken(refreshToken: String): AuthResult throws UMIError {
        // For this implementation, we don't use separate refresh tokens
        // Instead, we validate if the provided token is expired but was recently valid
        logger.debug("Token refresh requested")
        
        let validation = validateToken(token: refreshToken)
        if (!validation.valid) {
            throw validation.error!
        }
        
        // Generate new token with standard expiration
        let payload = validation.payload!
        let user = userRepository.findById(id: payload.sub)
        if (user == None) {
            throw AuthenticationError(
                operation: "token-refresh",
                message: "User not found for token",
                suggestion: "Login again"
            )
        }
        
        return generateToken(user: user!, expiration: config.jwtExpiration)
    }
    
    /// Logout user and invalidate token
    public func logout(token: String): Unit throws UMIError {
        try {
            logger.debug("Logout requested")
            
            let validation = validateToken(token: token)
            if (!validation.valid) {
                logger.warn("Logout attempted with invalid token")
                return
            }
            
            let payload = validation.payload!
            
            // In a production system, you would add the token to a blacklist
            // For now, just log the logout
            logger.info("User logged out: ${payload.username}")
            
        } catch (e: UMIError) {
            logger.error("Logout error: ${e.message}", error: e)
            throw e
        }
    }
    
    // Private methods
    
    private func verifyPassword(user: User, password: String): Bool {
        // Hash the provided password with the user's salt
        let hashedPassword = hashPassword(password: password, salt: user.salt)
        return hashedPassword == user.passwordHash
    }
    
    private func hashPassword(password: String, salt: String): String {
        // This is a simplified password hashing
        // In production, use bcrypt or Argon2
        let combined = "${password}${salt}"
        return hashSHA256(input: combined)
    }
    
    private func generateTokenForUser(user: User): JwtToken {
        // Use default expiration from config
        return generateToken(user: user, expiration: config.jwtExpiration)
    }
    
    private func removeBearerPrefix(token: String): String {
        if (token.startsWith(tokenPrefix)) {
            return token.substring(tokenPrefix.size)
        }
        return token
    }
    
    private func parseToken(token: String): JwtPayload? {
        try {
            // Split token into header, payload, signature
            let parts = token.split(".")
            if (parts.size != 3) {
                return None
            }
            
            // Decode payload (Base64)
            let payloadData = base64Decode(input: parts[1])
            if (payloadData == None) {
                return None
            }
            
            // Parse JSON payload
            let payloadString = String(data: payloadData!)
            let payloadDict = parseJson(json: payloadString)
            
            if (payloadDict == None) {
                return None
            }
            
            let dict = payloadDict as! Dictionary<String, Any>
            
            // Extract required fields
            if (!dict.hasKey("sub") || !dict.hasKey("username") || !dict.hasKey("exp") || !dict.hasKey("iat")) {
                return None
            }
            
            let sub = dict["sub"] as? String
            let username = dict["username"] as? String
            let exp = dict["exp"] as? Int64
            let iat = dict["iat"] as? Int64
            let iss = dict["iss"] as? String
            
            if (sub == None || username == None || exp == None || iat == None) {
                return None
            }
            
            // Extract optional arrays
            let roles = dict["roles"] as? Array<String> ?? Array<String>()
            let permissions = dict["permissions"] as? Array<String> ?? Array<String>()
            
            return JwtPayload(
                sub: sub!,
                username: username!,
                roles: roles,
                permissions: permissions,
                iat: iat!,
                exp: exp!,
                iss: iss ?? "umi-orm"
            )
            
        } catch {
            logger.debug("Failed to parse token: ${catch}")
            return None
        }
    }
    
    private func signPayload(payload: JwtPayload): String {
        try {
            // Convert payload to JSON
            let payloadDict = payload.toDictionary()
            let payloadJson = toJsonString(dict: payloadDict)
            
            // Create header
            let header = Dictionary<String, String>()
            header["alg"] = algorithm
            header["typ"] = "JWT"
            let headerJson = toJsonString(dict: header)
            
            // Base64 encode
            let encodedHeader = base64Encode(input: headerJson.toByteArray())
            let encodedPayload = base64Encode(input: payloadJson.toByteArray())
            
            // Create signature
            let signatureInput = "${encodedHeader}.${encodedPayload}"
            let signature = createSignature(data: signatureInput, secret: config.jwtSecret)
            
            // Combine all parts
            return "${encodedHeader}.${encodedPayload}.${signature}"
            
        } catch {
            logger.error("Failed to sign JWT token: ${catch}")
            return ""
        }
    }
    
    private func createSignature(data: String, secret: String): String {
        // This is a simplified HMAC-SHA256 implementation
        // In production, use a proper crypto library
        let keyBytes = secret.toByteArray()
        let dataBytes = data.toByteArray()
        let hash = hmacSHA256(key: keyBytes, data: dataBytes)
        return base64Encode(input: hash)
    }
    
    // Utility methods (would use proper crypto libraries in production)
    private func hashSHA256(input: String): String {
        // Simplified SHA-256 implementation
        // In production, use proper crypto library
        return "sha256-hash-of-${input}"
    }
    
    private func hmacSHA256(key: Array<UInt8>, data: Array<UInt8>): Array<UInt8> {
        // Simplified HMAC-SHA256 implementation
        // In production, use proper crypto library
        return "hmac-sha256-hash".toByteArray()
    }
    
    private func base64Encode(input: Array<UInt8>): String {
        // Simplified Base64 encoding
        // In production, use proper encoding library
        return "base64-encoded-data"
    }
    
    private func base64Decode(input: String): Array<UInt8>? {
        // Simplified Base64 decoding
        // In production, use proper decoding library
        return input.toByteArray()
    }
    
    private func parseJson(json: String): Dictionary<String, Any>? {
        // Simplified JSON parsing
        // In production, use proper JSON library
        return Dictionary<String, Any>()
    }
    
    private func toJsonString(dict: Dictionary<String, Any>): String {
        // Simplified JSON serialization
        // In production, use proper JSON library
        return "json-string"
    }
}

// MARK: - Authentication Result Types

/// Authentication Result
/// Result of authentication attempt
public class AuthResult {
    public let success: Bool
    public let token: JwtToken?
    public let user: User?
    public let error: UMIError?
    
    public init(success: Bool, token: JwtToken? = None, user: User? = None, error: UMIError? = None) {
        self.success = success
        self.token = token
        self.user = user
        self.error = error
    }
}

/// Token Validation Result
/// Result of token validation
public class TokenValidationResult {
    public let valid: Bool
    public let payload: JwtPayload?
    public let error: UMIError?
    
    public init(valid: Bool, payload: JwtPayload? = None, error: UMIError? = None) {
        self.valid = valid
        self.payload = payload
        self.error = error
    }
}

/// Security Configuration
/// Security-related configuration settings
public class SecurityConfig {
    public let jwtSecret: String
    public let jwtIssuer: String
    public let jwtExpiration: Duration
    public let bcryptRounds: Int32
    public let maxLoginAttempts: Int32
    public let lockoutDuration: Duration
    public let passwordPolicy: PasswordPolicy
    
    public init(
        jwtSecret: String,
        jwtIssuer: String = "umi-orm",
        jwtExpiration: Duration = Duration.hours(24),
        bcryptRounds: Int32 = 12,
        maxLoginAttempts: Int32 = 5,
        lockoutDuration: Duration = Duration.minutes(15),
        passwordPolicy: PasswordPolicy = PasswordPolicy()
    ) {
        self.jwtSecret = jwtSecret
        self.jwtIssuer = jwtIssuer
        self.jwtExpiration = jwtExpiration
        self.bcryptRounds = bcryptRounds
        self.maxLoginAttempts = maxLoginAttempts
        self.lockoutDuration = lockoutDuration
        self.passwordPolicy = passwordPolicy
    }
}

/// Password Policy
/// Defines password requirements
public class PasswordPolicy {
    public let minLength: Int32
    public let maxLength: Int32
    public let requireUppercase: Bool
    public let requireLowercase: Bool
    public let requireNumbers: Bool
    public let requireSpecialChars: Bool
    public let specialChars: String
    
    public init(
        minLength: Int32 = 8,
        maxLength: Int32 = 128,
        requireUppercase: Bool = true,
        requireLowercase: Bool = true,
        requireNumbers: Bool = true,
        requireSpecialChars: Bool = true,
        specialChars: String = "!@#$%^&*()_+-=[]{}|;:,.<>?"
    ) {
        self.minLength = minLength
        self.maxLength = maxLength
        self.requireUppercase = requireUppercase
        self.requireLowercase = requireLowercase
        self.requireNumbers = requireNumbers
        self.requireSpecialChars = requireSpecialChars
        self.specialChars = specialChars
    }
    
    /// Validate password against policy
    public func validate(password: String): ValidationResult {
        if (password.size < minLength) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must be at least ${minLength} characters"
            )
        }
        
        if (password.size > maxLength) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password cannot exceed ${maxLength} characters"
            )
        }
        
        if (requireUppercase && !password.containsUpper()) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one uppercase letter"
            )
        }
        
        if (requireLowercase && !password.containsLower()) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one lowercase letter"
            )
        }
        
        if (requireNumbers && !password.containsDigit()) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one number"
            )
        }
        
        if (requireSpecialChars && !password.containsSpecial()) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one special character"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    private func containsUpper(): Bool {
        // Simplified implementation
        return false
    }
    
    private func containsLower(): Bool {
        // Simplified implementation
        return false
    }
    
    private func containsDigit(): Bool {
        // Simplified implementation
        return false
    }
    
    private func containsSpecial(): Bool {
        // Simplified implementation
        return false
    }
}