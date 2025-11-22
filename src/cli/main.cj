/*
 * UMI Main Entry Point
 *
 * This is the main entry point for the UMI CLI application.
 */

package umi.cli

// Import required modules
import umi.cli.help_system.{HelpSystem}

// Main function
public func main(args: Array<String>) async throws {
    let helpSystem = HelpSystem()
    try await helpSystem.execute(args: args)
}