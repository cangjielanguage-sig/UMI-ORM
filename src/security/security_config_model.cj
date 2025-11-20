package umi.orm.security

import std.time.Duration
import std.string.String

/// Security Configuration
/// Holds all security-related configuration settings
public class SecurityConfig {
    // JWT Settings
    public let jwtSecret: String
    public let jwtExpiration: Duration
    public let jwtIssuer: String
    public let jwtAlgorithm: String
    
    // Session Settings
    public let maxConcurrentSessions: Int32
    public let sessionTimeout: Duration
    public let rememberMeTimeout: Duration
    public let secureCookies: Bool
    
    // Rate Limiting Settings
    public let maxRequestsPerMinute: Int32
    public let maxRequestsPerHour: Int32
    public let blockDuration: Duration
    public let enableBruteForceProtection: Bool
    
    // Password Policy
    public let passwordPolicy: PasswordPolicy
    
    public init(
        jwtSecret: String,
        jwtExpiration: Duration,
        jwtIssuer: String,
        jwtAlgorithm: String,
        maxConcurrentSessions: Int32,
        sessionTimeout: Duration,
        rememberMeTimeout: Duration,
        secureCookies: Bool,
        maxRequestsPerMinute: Int32,
        maxRequestsPerHour: Int32,
        blockDuration: Duration,
        enableBruteForceProtection: Bool,
        passwordPolicy: PasswordPolicy
    ) {
        self.jwtSecret = jwtSecret
        self.jwtExpiration = jwtExpiration
        self.jwtIssuer = jwtIssuer
        self.jwtAlgorithm = jwtAlgorithm
        self.maxConcurrentSessions = maxConcurrentSessions
        self.sessionTimeout = sessionTimeout
        self.rememberMeTimeout = rememberMeTimeout
        self.secureCookies = secureCookies
        self.maxRequestsPerMinute = maxRequestsPerMinute
        self.maxRequestsPerHour = maxRequestsPerHour
        self.blockDuration = blockDuration
        self.enableBruteForceProtection = enableBruteForceProtection
        self.passwordPolicy = passwordPolicy
    }
}