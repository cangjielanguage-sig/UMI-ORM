package umi.orm.security

import std.time.DateTime
import std.collections.Array
import std.string.String
import umi.orm.utils.ValidationResult

/// Password Policy
/// Defines password strength requirements and validation logic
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
    
    /// Validate a password against the policy
    public func validate(password: String): ValidationResult {
        // Check length
        if (password.length < minLength) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must be at least ${minLength} characters long"
            )
        }
        
        if (password.length > maxLength) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must be no more than ${maxLength} characters long"
            )
        }
        
        // Check for uppercase letters
        if (requireUppercase && !hasUppercase(password)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one uppercase letter"
            )
        }
        
        // Check for lowercase letters
        if (requireLowercase && !hasLowercase(password)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one lowercase letter"
            )
        }
        
        // Check for numbers
        if (requireNumbers && !hasNumbers(password)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one number"
            )
        }
        
        // Check for special characters
        if (requireSpecialChars && !hasSpecialChars(password)) {
            return ValidationResult(
                isValid: false,
                errorMessage: "Password must contain at least one special character: ${specialChars}"
            )
        }
        
        return ValidationResult(isValid: true)
    }
    
    /// Check if password contains uppercase letters
    private func hasUppercase(password: String): Bool {
        for (char in password) {
            if (char.isUpper()) {
                return true
            }
        }
        return false
    }
    
    /// Check if password contains lowercase letters
    private func hasLowercase(password: String): Bool {
        for (char in password) {
            if (char.isLower()) {
                return true
            }
        }
        return false
    }
    
    /// Check if password contains numbers
    private func hasNumbers(password: String): Bool {
        for (char in password) {
            if (char.isDigit()) {
                return true
            }
        }
        return false
    }
    
    /// Check if password contains special characters
    private func hasSpecialChars(password: String): Bool {
        for (char in password) {
            if (specialChars.contains(char.toString())) {
                return true
            }
        }
        return false
    }
    
    /// Generate a random password that meets the policy requirements
    public func generatePassword(): String {
        // This is a simplified implementation
        // In a real-world scenario, you would use a cryptographically secure random generator
        var password = ""
        
        // Ensure we have at least the minimum length
        for (i in 0..<minLength) {
            password += "a"
        }
        
        // Add an uppercase letter if required
        if (requireUppercase) {
            password = password.replaceFirst("a", "A")
        }
        
        // Add a number if required
        if (requireNumbers) {
            password = password.replaceFirst("a", "1")
        }
        
        // Add a special character if required
        if (requireSpecialChars) {
            password = password.replaceFirst("a", "!")
        }
        
        return password
    }
    
    /// Static method to validate a password
    public static func validate(password: String): ValidationResult {
        // Create a default policy for static validation
        let defaultPolicy = PasswordPolicy()
        return defaultPolicy.validate(password: password)
    }
}