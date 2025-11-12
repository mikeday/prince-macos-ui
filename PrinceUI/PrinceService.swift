//
//  PrinceService.swift
//  PrinceUI
//
//  Created by Michael Day on 10/11/2025.
//  Copyright (C) 2025 YesLogic Pty. Ltd.
//

import Foundation
import Combine

/// Configuration for Prince PDF conversion
struct PrinceConfig: Sendable {
    var paperSize: String = "A4"
    var isPortrait: Bool = true
    var princePath: String = ""

    // JavaScript
    var javascriptEnabled: Bool = true

    // PDF Settings
    var embedFonts: Bool = true
    var subsetFonts: Bool = true
    var pdfProfile: String = "Default"
    var compress: Bool = true
    var taggedPDF: Bool = false

    // PDF Metadata
    var pdfTitle: String = ""
    var pdfSubject: String = ""
    var pdfAuthor: String = ""
    var pdfKeywords: String = ""

    // Encryption
    var encryptPDF: Bool = false
    var userPassword: String = ""
    var ownerPassword: String = ""

    // PDF Permissions (only apply when encryption is enabled)
    var allowPrint: Bool = true
    var allowCopy: Bool = true
    var allowModify: Bool = true
    var allowAnnotate: Bool = true

    /// Generate command line arguments from config
    nonisolated func generateArguments(input: URL, output: URL) -> [String] {
        var args: [String] = []

        // Enable structured progress logging
        args.append("--structured-log=progress")

        // Input file
        args.append(input.path)

        // Output file
        args.append("-o")
        args.append(output.path)

        // Paper size
        args.append("--page-size")
        args.append(paperSize.lowercased())

        // Orientation
        if !isPortrait {
            args.append("--page-orientation")
            args.append("landscape")
        }

        // JavaScript
        if !javascriptEnabled {
            args.append("--no-javascript")
        }

        // Font embedding
        if !embedFonts {
            args.append("--no-embed-fonts")
        }

        // Font subsetting
        if !subsetFonts {
            args.append("--no-subset-fonts")
        }

        // PDF Profile (only for PDF/A, PDF/X, and PDF/UA standards, not version numbers)
        if pdfProfile != "Default" {
            args.append("--pdf-profile")
            args.append(pdfProfile)
        }

        // Compression
        if !compress {
            args.append("--no-compress")
        }

        // Tagged PDF
        if taggedPDF {
            args.append("--tagged-pdf")
        }

        // PDF Metadata
        if !pdfTitle.isEmpty {
            args.append("--pdf-title")
            args.append(pdfTitle)
        }

        if !pdfSubject.isEmpty {
            args.append("--pdf-subject")
            args.append(pdfSubject)
        }

        if !pdfAuthor.isEmpty {
            args.append("--pdf-author")
            args.append(pdfAuthor)
        }

        if !pdfKeywords.isEmpty {
            args.append("--pdf-keywords")
            args.append(pdfKeywords)
        }

        // Encryption
        if encryptPDF {
            args.append("--encrypt")

            if !userPassword.isEmpty {
                args.append("--user-password")
                args.append(userPassword)
            }

            if !ownerPassword.isEmpty {
                args.append("--owner-password")
                args.append(ownerPassword)
            }

            // PDF Permissions (only when encryption is enabled)
            if !allowPrint {
                args.append("--disallow-print")
            }

            if !allowCopy {
                args.append("--disallow-copy")
            }

            if !allowModify {
                args.append("--disallow-modify")
            }

            if !allowAnnotate {
                args.append("--disallow-annotate")
            }
        }

        return args
    }
}

/// Result of a Prince conversion
enum ConversionResult {
    case success(URL, stdout: String, stderr: String, command: String)
    case failure(Error)
}

/// Errors that can occur during conversion
enum PrinceError: LocalizedError {
    case princeNotFound(searchedPaths: [String])
    case conversionFailed(exitCode: Int32, stdout: String, stderr: String, command: String)
    case processLaunchFailed(Error, command: String)
    case invalidInput(path: String)
    case invalidOutput(path: String)

    var errorDescription: String? {
        switch self {
        case .princeNotFound(let paths):
            let pathList = paths.map { "  • \($0)" }.joined(separator: "\n")
            return """
            Prince executable not found.

            Searched locations:
            \(pathList)

            Please ensure Prince is installed. Visit:
            https://www.princexml.com/download/
            """

        case .conversionFailed(let exitCode, let stdout, let stderr, let command):
            var message = "Conversion failed with exit code \(exitCode)\n\n"
            message += "Command:\n  \(command)\n\n"

            if !stderr.isEmpty {
                message += "Error output:\n\(stderr)\n"
            }
            if !stdout.isEmpty {
                message += "\nStandard output:\n\(stdout)"
            }

            return message

        case .processLaunchFailed(let error, let command):
            return """
            Failed to launch Prince process.

            Command: \(command)
            Error: \(error.localizedDescription)

            This might be a permissions issue or the executable may be damaged.
            """

        case .invalidInput(let path):
            return "Input file not found: \(path)"

        case .invalidOutput(let path):
            return "Cannot write to output path: \(path)"
        }
    }
}

/// Thread-safe data accumulator for process output
actor OutputAccumulator {
    private var data = Data()

    func append(_ newData: Data) {
        data.append(newData)
    }

    func getData() -> Data {
        return data
    }
}

/// Service for managing Prince HTML to PDF conversions
@MainActor
class PrinceService {
    var isConverting = false
    var progress: Double = 0.0
    var statusMessage: String = ""

    private var config: PrinceConfig

    init(config: PrinceConfig) {
        self.config = config
    }

    convenience init() {
        self.init(config: PrinceConfig())
    }

    /// Update the configuration
    func updateConfig(_ config: PrinceConfig) {
        self.config = config
    }

    /// Parse Prince structured log output for real-time progress
    private func parseStructuredLog(_ text: String) {
        for line in text.components(separatedBy: .newlines) {
            let parts = line.split(separator: "|", maxSplits: 1)
            guard parts.count == 2 else { continue }

            let type = String(parts[0])
            let value = String(parts[1])

            switch type {
            case "sta":
                // Status message (e.g., "Loading document...", "Converting document...")
                statusMessage = value

            case "prg":
                // Progress percentage (0-100)
                if let percentage = Int(value) {
                    progress = Double(percentage) / 100.0
                }

            case "fin":
                // Final result (success or failure)
                if value == "success" {
                    progress = 1.0
                    statusMessage = "Conversion complete!"
                }

            default:
                break
            }
        }
    }

    /// Find Prince executable in common installation paths
    /// Returns the path if found, nil otherwise
    nonisolated func findPrinceExecutable(additionalPath: String = "") -> (path: String?, searchedPaths: [String]) {
        let fileManager = FileManager.default

        // Check common installation paths
        var possiblePaths = [
            "/opt/homebrew/bin/prince",
            "/usr/local/bin/prince",
            "/usr/bin/prince"
        ]

        // Add custom path if provided
        if !additionalPath.isEmpty {
            possiblePaths.append(additionalPath)
        }

        for path in possiblePaths {
            if !path.isEmpty && fileManager.isExecutableFile(atPath: path) {
                return (path, possiblePaths)
            }
        }

        return (nil, possiblePaths)
    }

    /// Convert HTML to PDF using Prince
    func convert(input: URL, output: URL, config: PrinceConfig? = nil) async -> ConversionResult {
        // Use provided config or default
        let conversionConfig = config ?? self.config

        // Validate Prince installation - check if path is set and executable
        if conversionConfig.princePath.isEmpty || !FileManager.default.isExecutableFile(atPath: conversionConfig.princePath) {
            // Try to find Prince if path not set or invalid
            let findResult = findPrinceExecutable(additionalPath: conversionConfig.princePath)
            guard let foundPath = findResult.path else {
                return .failure(PrinceError.princeNotFound(searchedPaths: findResult.searchedPaths))
            }
            // Use the found path for this conversion
            var updatedConfig = conversionConfig
            updatedConfig.princePath = foundPath
            return await performConversion(input: input, output: output, config: updatedConfig)
        }

        // Path is valid, proceed with conversion
        return await performConversion(input: input, output: output, config: conversionConfig)
    }

    /// Performs the actual conversion with a valid config
    nonisolated private func performConversion(input: URL, output: URL, config: PrinceConfig) async -> ConversionResult {
        // Validate input
        guard FileManager.default.fileExists(atPath: input.path) else {
            return .failure(PrinceError.invalidInput(path: input.path))
        }

        await MainActor.run {
            isConverting = true
            progress = 0.0
            statusMessage = "Starting conversion..."
        }

        // Create process
        let process = Process()
        process.executableURL = URL(fileURLWithPath: config.princePath)
        let arguments = config.generateArguments(input: input, output: output)
        process.arguments = arguments

        // Build command string for error reporting
        let commandString = "\(config.princePath) \(arguments.joined(separator: " "))"

        // Capture output
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        // Accumulate output data asynchronously to avoid deadlock
        let stdoutAccumulator = OutputAccumulator()
        let stderrAccumulator = OutputAccumulator()

        // Read stdout as it becomes available
        outputPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty {
                Task {
                    await stdoutAccumulator.append(data)
                }
            }
        }

        // Read stderr as it becomes available and parse progress
        errorPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if !data.isEmpty {
                Task { @MainActor [weak self] in
                    await stderrAccumulator.append(data)

                    // Parse structured log for real-time progress
                    if let text = String(data: data, encoding: .utf8) {
                        self?.parseStructuredLog(text)
                    }
                }
            }
        }

        do {
            // Start the process
            try process.run()

            // Wait for completion without blocking (check every 100ms)
            while process.isRunning {
                try await Task.sleep(nanoseconds: 100_000_000)
            }

            // Clear the handlers (process has exited)
            outputPipe.fileHandleForReading.readabilityHandler = nil
            errorPipe.fileHandleForReading.readabilityHandler = nil

            // Read any remaining data
            let remainingStdout = try? outputPipe.fileHandleForReading.readToEnd()
            let remainingStderr = try? errorPipe.fileHandleForReading.readToEnd()

            if let remaining = remainingStdout, !remaining.isEmpty {
                await stdoutAccumulator.append(remaining)
            }
            if let remaining = remainingStderr, !remaining.isEmpty {
                await stderrAccumulator.append(remaining)
            }

            let stdoutString = String(data: await stdoutAccumulator.getData(), encoding: .utf8) ?? ""
            let stderrString = String(data: await stderrAccumulator.getData(), encoding: .utf8) ?? ""

            // Check exit status
            if process.terminationStatus == 0 {
                await MainActor.run {
                    progress = 1.0
                    statusMessage = "Conversion complete!"
                    isConverting = false
                }
                return .success(output, stdout: stdoutString, stderr: stderrString, command: commandString)
            } else {
                await MainActor.run {
                    isConverting = false
                }
                return .failure(PrinceError.conversionFailed(
                    exitCode: process.terminationStatus,
                    stdout: stdoutString,
                    stderr: stderrString,
                    command: commandString
                ))
            }
        } catch {
            await MainActor.run {
                isConverting = false
            }
            return .failure(PrinceError.processLaunchFailed(error, command: commandString))
        }
    }

}
