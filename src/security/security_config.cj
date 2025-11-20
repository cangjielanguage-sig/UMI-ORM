package umi.orm.security

import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.UMIError
import umi.orm.core.ConfigManager
import umi.orm.utils.ValidationResult
import std.time.DateTime
import std.time.Duration
import std.collections.Array
import std.collections.Dictionary
import std.convert.Int32
import std.convert.Float64
import std.string.String

/// Security Configuration System
/// Centralized security policy and configuration management

// MARK: - Security Configuration

/// Security Configuration Manager
/// Manages all security-related configurations
public class SecurityConfigManager {
    private let config: ConfigManager
    private let logger: Logger
    private var securityConfig: umi.orm.security.SecurityConfig
    private var isLoaded: Bool = false
    
    public init(config: ConfigManager, logger: Logger) {
        self.config = config
        self.logger = logger
        self.securityConfig = loadSecurityConfig(config: config)
        self.isLoaded = true
    }
    
    /// Get current security configuration
    public func getConfig(): umi.orm.security.SecurityConfig {
        if (!isLoaded) {
            reloadConfig()
        }
        return securityConfig
    }
    
    /// Update security configuration
    public func updateConfig(config: umi.orm.security.SecurityConfig): Unit {
        securityConfig = config
        saveConfig()
    }
    
    /// Reload configuration from file
    public func reloadConfig(): Unit {
        try {
            securityConfig = loadSecurityConfig(config: config)
            isLoaded = true
            logger.info("Security configuration reloaded")
        } catch (e: UMIError) {
            logger.error("Failed to reload security configuration: ${e.message}", error: e)
        }
    }
    
    /// Validate security configuration
    public func validateConfig(config: umi.orm.security.SecurityConfig): ValidationResult {
        // Validate JWT settings
        if (config.jwtSecret.length < 32) {
            return ValidationResult(
                isValid: false,
                errorMessage: "JWT secret must be at least 32 characters"
            )
        }
        
        if (config.jwtExpiration.toHours() < 1 || config.jwtExpiration.toHours() > 168) { // Max 7 days
            return ValidationResult(
                isValid: false,
                errorMessage: "JWT expiration must be between 1 hour and 7 days"
            )
        }
        
        // Validate password policy
        let passwordValidation = umi.orm.security.PasswordPolicy.validate(password: "testPassword")
        if (!passwordValidation.isValid) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password policy configuration is invalid"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Get effective password policy
    public func getPasswordPolicy(): umi.orm.security.PasswordPolicy {
        return securityConfig.passwordPolicy
    }
    
    /// Get JWT settings
    public func getJwtSettings(): JwtSettings {
        return JwtSettings(
            secret: securityConfig.jwtSecret,
            expiration: securityConfig.jwtExpiration,
            issuer: securityConfig.jwtIssuer,
            algorithm: securityConfig.jwtAlgorithm
        )
    }
    
    /// Get session settings
    public func getSessionSettings(): SessionSettings {
        return SessionSettings(
            maxConcurrentSessions: securityConfig.maxConcurrentSessions,
            sessionTimeout: securityConfig.sessionTimeout,
            rememberMeTimeout: securityConfig.rememberMeTimeout,
            secureCookies: securityConfig.secureCookies
        )
    }
    
    /// Get rate limiting settings
    public func getRateLimitSettings(): RateLimitSettings {
        return RateLimitSettings(
            maxRequestsPerMinute: securityConfig.maxRequestsPerMinute,
            maxRequestsPerHour: securityConfig.maxRequestsPerHour,
            blockDuration: securityConfig.blockDuration,
            enableBruteForceProtection: securityConfig.enableBruteForceProtection
        )
    }
    
    // Private methods
    
    private func loadSecurityConfig(config: ConfigManager): umi.orm.security.SecurityConfig {
        let jwtSecret = config.getNested(key: "security.jwtSecret", defaultValue: "change-me-in-production")
        let jwtExpiration = Duration.seconds(config.getNested(key: "security.jwtExpiration", defaultValue: 3600))
        let jwtIssuer = config.getNested(key: "security.jwtIssuer", defaultValue: "umi-orm")
        let jwtAlgorithm = config.getNested(key: "security.jwtAlgorithm", defaultValue: "HS256")
        
        let maxConcurrentSessions = config.getNested(key: "security.maxConcurrentSessions", defaultValue: 5)
        let sessionTimeout = Duration.seconds(config.getNested(key: "security.sessionTimeout", defaultValue: 1800))
        let rememberMeTimeout = Duration.days(config.getNested(key: "security.rememberMeTimeout", defaultValue: 30))
        let secureCookies = config.getNested(key: "security.secureCookies", defaultValue: true)
        
        let maxRequestsPerMinute = config.getNested(key: "security.maxRequestsPerMinute", defaultValue: 60)
        let maxRequestsPerHour = config.getNested(key: "security.maxRequestsPerHour", defaultValue: 1000)
        let blockDuration = Duration.minutes(config.getNested(key: "security.blockDuration", defaultValue: 15))
        let enableBruteForceProtection = config.getNested(key: "security.enableBruteForceProtection", defaultValue: true)
        
        let passwordPolicy = umi.orm.security.PasswordPolicy(
            minLength: config.getNested(key: "security.password.minLength", defaultValue: 8),
            maxLength: config.getNested(key: "security.password.maxLength", defaultValue: 128),
            requireUppercase: config.getNested(key: "security.password.requireUppercase", defaultValue: true),
            requireLowercase: config.getNested(key: "security.password.requireLowercase", defaultValue: true),
            requireNumbers: config.getNested(key: "security.password.requireNumbers", defaultValue: true),
            requireSpecialChars: config.getNested(key: "security.password.requireSpecialChars", defaultValue: true),
            specialChars: config.getNested(key: "security.password.specialChars", defaultValue: "!@#$%^&*()_+-=[]{}|;:,.<>?")
        )
        
        return SecurityConfig(
            jwtSecret: jwtSecret,
            jwtExpiration: jwtExpiration,
            jwtIssuer: jwtIssuer,
            jwtAlgorithm: jwtAlgorithm,
            maxConcurrentSessions: maxConcurrentSessions,
            sessionTimeout: sessionTimeout,
            rememberMeTimeout: rememberMeTimeout,
            secureCookies: secureCookies,
            maxRequestsPerMinute: maxRequestsPerMinute,
            maxRequestsPerHour: maxRequestsPerHour,
            blockDuration: blockDuration,
            enableBruteForceProtection: enableBruteForceProtection,
            passwordPolicy: passwordPolicy
        )
    }
    
    private func saveConfig(): Unit {
        try {
            config.setNested(key: "security.jwtSecret", value: securityConfig.jwtSecret)
            config.setNested(key: "security.jwtExpiration", value: securityConfig.jwtExpiration.toSeconds())
            config.setNested(key: "security.jwtIssuer", value: securityConfig.jwtIssuer)
            config.setNested(key: "security.jwtAlgorithm", value: securityConfig.jwtAlgorithm)
            config.setNested(key: "security.maxConcurrentSessions", value: securityConfig.maxConcurrentSessions)
            config.setNested(key: "security.sessionTimeout", value: securityConfig.sessionTimeout.toSeconds())
            config.setNested(key: "security.rememberMeTimeout", value: securityConfig.rememberMeTimeout.toDays())
            config.setNested(key: "security.secureCookies", value: securityConfig.secureCookies)
            config.setNested(key: "security.maxRequestsPerMinute", value: securityConfig.maxRequestsPerMinute)
            config.setNested(key: "security.maxRequestsPerHour", value: securityConfig.maxRequestsPerHour)
            config.setNested(key: "security.blockDuration", value: securityConfig.blockDuration.toMinutes())
            config.setNested(key: "security.enableBruteForceProtection", value: securityConfig.enableBruteForceProtection)
            
            // Save password policy
            config.setNested(key: "security.password.minLength", value: securityConfig.passwordPolicy.minLength)
            config.setNested(key: "security.password.maxLength", value: securityConfig.passwordPolicy.maxLength)
            config.setNested(key: "security.password.requireUppercase", value: securityConfig.passwordPolicy.requireUppercase)
            config.setNested(key: "security.password.requireLowercase", value: securityConfig.passwordPolicy.requireLowercase)
            config.setNested(key: "security.password.requireNumbers", value: securityConfig.passwordPolicy.requireNumbers)
            config.setNested(key: "security.password.requireSpecialChars", value: securityConfig.passwordPolicy.requireSpecialChars)
            config.setNested(key: "security.password.specialChars", value: securityConfig.passwordPolicy.specialChars)
            
            config.save()
            logger.info("Security configuration saved")
            
        } catch (e: UMIError) {
            logger.error("Failed to save security configuration: ${e.message}", error: e)
        }
    }
}

// MARK: - Security Settings

/// JWT Settings
/// JWT-related configuration settings
public class JwtSettings {
    public let secret: String
    public let expiration: Duration
    public let issuer: String
    public let algorithm: String
    
    public init(secret: String, expiration: Duration, issuer: String, algorithm: String) {
        self.secret = secret
        self.expiration = expiration
        self.issuer = issuer
        self.algorithm = algorithm
    }
    
    /// Check if token is expiring soon
    public func isExpiringSoon(threshold: Duration = Duration.hours(1)): Bool {
        let expiryTime = DateTime.now().add(duration: expiration)
        let thresholdTime = DateTime.now().add(duration: threshold)
        return thresholdTime.isAfter(expiryTime)
    }
    
    /// Get remaining time until expiration
    public func getTimeToExpiration(): Duration {
        let expiryTime = DateTime.now().add(duration: expiration)
        return expiryTime.difference(from: DateTime.now())
    }
}

/// Session Settings
/// Session-related configuration settings
public class SessionSettings {
    public let maxConcurrentSessions: Int32
    public let sessionTimeout: Duration
    public let rememberMeTimeout: Duration
    public let secureCookies: Bool
    
    public init(
        maxConcurrentSessions: Int32,
        sessionTimeout: Duration,
        rememberMeTimeout: Duration,
        secureCookies: Bool
    ) {
        self.maxConcurrentSessions = maxConcurrentSessions
        self.sessionTimeout = sessionTimeout
        self.rememberMeTimeout = rememberMeTimeout
        self.secureCookies = secureCookies
    }
    
    /// Check if session is expired
    public func isExpired(lastActivity: DateTime): Bool {
        let now = DateTime.now()
        let elapsed = now.difference(from: lastActivity)
        return elapsed > sessionTimeout
    }
    
    /// Check if remember me session is expired
    public func isRememberMeExpired(lastActivity: DateTime): Bool {
        let now = DateTime.now()
        let elapsed = now.difference(from: lastActivity)
        return elapsed > rememberMeTimeout
    }
}

/// Rate Limit Settings
/// Rate limiting configuration settings
public class RateLimitSettings {
    public let maxRequestsPerMinute: Int32
    public let maxRequestsPerHour: Int32
    public let blockDuration: Duration
    public let enableBruteForceProtection: Bool
    
    public init(
        maxRequestsPerMinute: Int32,
        maxRequestsPerHour: Int32,
        blockDuration: Duration,
        enableBruteForceProtection: Bool
    ) {
        self.maxRequestsPerMinute = maxRequestsPerMinute
        self.maxRequestsPerHour = maxRequestsPerHour
        self.blockDuration = blockDuration
        self.enableBruteForceProtection = enableBruteForceProtection
    }
    
    /// Check if request limit is exceeded
    public func isLimitExceeded(requestCount: Int32, timeWindow: Duration): Bool {
        if (timeWindow.toMinutes() < 1) {
            return requestCount > maxRequestsPerMinute
        } else if (timeWindow.toHours() < 1) {
            return requestCount > maxRequestsPerHour
        } else {
            return requestCount > (maxRequestsPerHour * timeWindow.toHours())
        }
    }
    
    /// Get appropriate block duration
    public func getBlockDuration(violationCount: Int32): Duration {
        if (!enableBruteForceProtection) {
            return Duration.seconds(0)
        }
        
        // Exponential backoff
        let blockMinutes = min(blockDuration.toMinutes() * (2 ^ (violationCount - 1)), blockDuration.toMinutes() * 8)
        return Duration.minutes(blockMinutes)
    }
}

// MARK: - Security Policies

/// Password Expiration Policy
/// Defines when passwords expire
public class PasswordExpirationPolicy {
    public let enabled: Bool
    public let maxAgeDays: Int32
    public let warningDays: Int32
    public let enforceHistory: Int32
    
    public init(
        enabled: Bool = false,
        maxAgeDays: Int32 = 90,
        warningDays: Int32 = 7,
        enforceHistory: Int32 = 5
    ) {
        self.enabled = enabled
        self.maxAgeDays = maxAgeDays
        self.warningDays = warningDays
        self.enforceHistory = enforceHistory
    }
    
    /// Check if password is expired
    public func isExpired(lastChanged: DateTime): Bool {
        if (!enabled) {
            return false
        }
        
        let now = DateTime.now()
        let expiryDate = lastChanged.add(duration: Duration.days(maxAgeDays))
        return now.isAfter(expiryDate)
    }
    
    /// Check if password is nearing expiration
    public func isNearingExpiration(lastChanged: DateTime): Bool {
        if (!enabled) {
            return false
        }
        
        let now = DateTime.now()
        let warningDate = lastChanged.add(duration: Duration.days(maxAgeDays - warningDays))
        return now.isAfter(warningDate)
    }
    
    /// Get days until expiration
    public func getDaysUntilExpiration(lastChanged: DateTime): Int32 {
        let now = DateTime.now()
        let expiryDate = lastChanged.add(duration: Duration.days(maxAgeDays))
        
        if (now.isAfter(expiryDate)) {
            return 0
        }
        
        return now.difference(from: lastChanged).toDays()
    }
}

/// Security Audit Log
/// Tracks security-related events
public class SecurityAuditLog {
    private let logger: Logger
    
    public init(logger: Logger) {
        self.logger = logger
    }
    
    /// Log authentication attempt
    public func logAuthenticationAttempt(
        userId: String,
        username: String,
        success: Bool,
        ipAddress: String? = None,
        userAgent: String? = None,
        errorMessage: String? = None
    ): Unit {
        let eventData = Dictionary<String, String>()
        eventData["event"] = "authentication_attempt"
        eventData["userId"] = userId
        eventData["username"] = username
        eventData["success"] = success.toString()
        eventData["timestamp"] = DateTime.now().toString()
        
        if (ipAddress != None) {
            eventData["ipAddress"] = ipAddress
        }
        
        if (userAgent != None) {
            eventData["userAgent"] = userAgent
        }
        
        if (errorMessage != None) {
            eventData["error"] = errorMessage
        }
        
        if (success) {
            logger.info("Authentication successful", error: AuthenticationError(operation: "login", userId: userId, message: eventData.toString()))
        } else {
            logger.warn("Authentication failed", error: AuthenticationError(operation: "login", userId: userId, message: eventData.toString()))
        }
    }
    
    /// Log authorization check
    public func logAuthorizationCheck(
        userId: String,
        resource: String,
        action: String,
        granted: Bool,
        reason: String? = None
    ): Unit {
        let eventData = Dictionary<String, String>()
        eventData["event"] = "authorization_check"
        eventData["userId"] = userId
        eventData["resource"] = resource
        eventData["action"] = action
        eventData["granted"] = granted.toString()
        eventData["timestamp"] = DateTime.now().toString()
        
        if (reason != None) {
            eventData["reason"] = reason
        }
        
        if (granted) {
            logger.debug("Authorization granted: ${resource}:${action}", error: AuthorizationError(userId: userId, requiredPermission: action, resource: resource, suggestion: ""))
        } else {
            logger.warn("Authorization denied: ${resource}:${action} - ${reason ?? "No reason provided"}", error: AuthorizationError(userId: userId, requiredPermission: action, resource: resource, suggestion: "Check user permissions"))
        }
    }
    
    /// Log password change
    public func logPasswordChange(userId: String, success: Bool, reason: String? = None): Unit {
        let eventData = Dictionary<String, String>()
        eventData["event"] = "password_change"
        eventData["userId"] = userId
        eventData["success"] = success.toString()
        eventData["timestamp"] = DateTime.now().toString()
        
        if (reason != None) {
            eventData["reason"] = reason
        }
        
        if (success) {
            logger.info("Password changed successfully", error: AuthenticationError(operation: "password-change", userId: userId, message: eventData.toString()))
        } else {
            logger.warn("Password change failed", error: AuthenticationError(operation: "password-change", userId: userId, message: eventData.toString()))
        }
    }
    
    /// Log permission change
    public func logPermissionChange(
        userId: String,
        permissionId: String,
        action: String, // grant/revoke
        success: Bool,
        reason: String? = None
    ): Unit {
        let eventData = Dictionary<String, String>()
        eventData["event"] = "permission_change"
        eventData["userId"] = userId
        eventData["permissionId"] = permissionId
        eventData["action"] = action
        eventData["success"] = success.toString()
        eventData["timestamp"] = DateTime.now().toString()
        
        if (reason != None) {
            eventData["reason"] = reason
        }
        
        if (success) {
            logger.info("Permission ${action}ed successfully", error: AuthorizationError(userId: userId, requiredPermission: action, resource: permissionId, message: eventData.toString()))
        } else {
            logger.warn("Permission ${action} failed", error: AuthorizationError(userId: userId, requiredPermission: action, resource: permissionId, message: eventData.toString()))
        }
    }
}
