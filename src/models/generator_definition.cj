package umi.models
// PrismaGeneratorDefinition model
// Represents the generator configuration in Prisma schema format

class PrismaGeneratorDefinition {
    var name: String              // Name of the generator (typically "client")
    var provider: String          // Generator provider name
    var output: String?           // Output directory for generated files
    var binaryTargets: [String]?  // Binary targets for different platforms

    new (name: String, provider: String) {
        this.name = name
        this.provider = provider
        
        // Initialize with defaults
        this.output = null
        this.binaryTargets = null
    }

    // Validation method to check if generator definition is valid
    func validate(): Bool {
        // name should be "client" for the main ORM client (but we allow others for flexibility)
        if (this.name.isEmpty()) {
            return false
        }
        
        // provider must be a valid Prisma generator
        // Common providers include: prisma-client-js, photonjs (deprecated), etc.
        if (this.provider.isEmpty()) {
            return false
        }
        
        // If output is specified, it should be a valid path
        if (this.output != null) {
            if (this.output!.isEmpty()) {
                return false
            }
            
            // Basic validation for path format (no leading special characters)
            var firstChar = this.output!.charAt(0)
            if (firstChar == ';' || firstChar == '&' || firstChar == '|' || firstChar == '`' || firstChar == '$') {
                return false  // Potentially dangerous characters
            }
        }
        
        // If binary targets are specified, validate each one
        if (this.binaryTargets != null) {
            for (target in this.binaryTargets!) {
                if (target.isEmpty()) {
                    return false
                }
                
                // Common valid binary targets include:
                // "darwin", "darwin-arm64", "windows", "windows-arm64", "linux", "linux-arm64", "linux-musl", "linux-musl-arm64"
                // We'll accept any non-empty string for flexibility
            }
        }
        
        return true
    }
    
    // Add a binary target
    func addBinaryTarget(target: String) {
        if (this.binaryTargets == null) {
            this.binaryTargets = []
        }
        if (!this.binaryTargets!.contains(target)) {
            this.binaryTargets!.add(target)
        }
    }
    
    // Set multiple binary targets at once
    func setBinaryTargets(targets: [String]) {
        this.binaryTargets = targets
    }
    
    // Set the output path
    func setOutputPath(path: String) {
        this.output = path
    }
    
    // Check if this is the standard client generator
    func isClientGenerator(): Bool {
        return this.name.toLowerCase() == "client" || 
               this.provider.toLowerCase().contains("prisma-client")
    }
    
    // Get a string representation of the generator
    func toString(): String {
        var result = "generator " + this.name + " {\n"
        result += "  provider = \"" + this.provider + "\"\n"
        
        if (this.output != null) {
            result += "  output = \"" + this.output! + "\"\n"
        }
        
        if (this.binaryTargets != null && !this.binaryTargets!.isEmpty()) {
            result += "  binaryTargets = ["
            for (i in 0..this.binaryTargets!.length()) {
                if (i > 0) {
                    result += ", "
                }
                result += "\"" + this.binaryTargets![i] + "\""
            }
            result += "]\n"
        }
        
        result += "}"
        return result
    }
    
    // Check if this generator supports a specific binary target
    func supportsBinaryTarget(target: String): Bool {
        if (this.binaryTargets == null) {
            return false
        }
        return this.binaryTargets!.contains(target)
    }
}