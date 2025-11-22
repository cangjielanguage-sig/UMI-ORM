package umi.models
// SecurePassword model
// Securely stores password data that can be cleared immediately after use

class SecurePassword {
    private var passwordData: [Byte]?  // Store password as bytes for better security
    private var isCleared: Bool
    
    new () {
        this.passwordData = null
        this.isCleared = true
    }
    
    new (password: String) {
        this.setPassword(password)
    }
    
    // Set password from string
    func setPassword(password: String) {
        if (password.isEmpty()) {
            this.passwordData = null
            this.isCleared = true
        } else {
            // Convert string to bytes for storage
            this.passwordData = password.toBytes()
            this.isCleared = false
        }
    }
    
    // Get password as string (should be used sparingly and cleared immediately)
    func getPassword(): String? {
        if (this.isCleared || this.passwordData == null) {
            return null
        }
        
        // Convert bytes back to string
        return String.fromBytes(this.passwordData!)
    }
    
    // Clear password data immediately after use
    func clear() {
        if (this.passwordData != null) {
            // Clear the byte array
            for (i in 0..this.passwordData!.length()) {
                this.passwordData![i] = 0
            }
            this.passwordData = null
        }
        this.isCleared = true
    }
    
    // Check if password is cleared
    func isPasswordCleared(): Bool {
        return this.isCleared
    }
    
    // Get password length without exposing the password itself
    func getPasswordLength(): Int {
        if (this.isCleared || this.passwordData == null) {
            return 0
        }
        return this.passwordData!.length()
    }
}