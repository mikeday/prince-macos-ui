//
//  PreferencesView.swift
//  PrinceUI
//
//  Created by Michael Day on 10/11/2025.
//  Copyright (C) 2025 YesLogic Pty. Ltd.
//

import SwiftUI
import UniformTypeIdentifiers

struct PreferencesView: View {
    @AppStorage("princePath") private var princePath = ""
    @AppStorage("defaultPaperSize") private var defaultPaperSize = "A4"
    @AppStorage("defaultOrientation") private var defaultOrientation = "portrait"
    @AppStorage("defaultOutputLocation") private var defaultOutputLocation = ""
    @AppStorage("autoOpenPDF") private var autoOpenPDF = false

    // JavaScript
    @AppStorage("javascriptEnabled") private var javascriptEnabled = true

    // PDF Settings
    @AppStorage("embedFonts") private var embedFonts = true
    @AppStorage("subsetFonts") private var subsetFonts = true
    @AppStorage("pdfProfile") private var pdfProfile = "Default"
    @AppStorage("pdfCompression") private var pdfCompression = true
    @AppStorage("taggedPDF") private var taggedPDF = false

    // PDF Metadata
    @AppStorage("pdfTitle") private var pdfTitle = ""
    @AppStorage("pdfSubject") private var pdfSubject = ""
    @AppStorage("pdfAuthor") private var pdfAuthor = ""
    @AppStorage("pdfKeywords") private var pdfKeywords = ""

    // Encryption
    @AppStorage("encryptPDF") private var encryptPDF = false
    @AppStorage("pdfUserPassword") private var pdfUserPassword = ""
    @AppStorage("pdfOwnerPassword") private var pdfOwnerPassword = ""

    // PDF Permissions
    @AppStorage("allowPrint") private var allowPrint = true
    @AppStorage("allowCopy") private var allowCopy = true
    @AppStorage("allowModify") private var allowModify = true
    @AppStorage("allowAnnotate") private var allowAnnotate = true

    @State private var showingPathPicker = false
    @State private var princeVersion: String = "Checking..."

    let paperSizes = ["A4", "Letter", "Legal", "A3", "A5", "Tabloid"]
    let pdfProfiles = [
        "Default",
        "PDF/A-1a",
        "PDF/A-1b",
        "PDF/A-2a",
        "PDF/A-2b",
        "PDF/A-3a",
        "PDF/A-3b",
        "PDF/UA-1",
        "PDF/X-1a:2001",
        "PDF/X-1a:2003",
        "PDF/X-3:2002",
        "PDF/X-3:2003",
        "PDF/X-4",
        "PDF/A-1a+PDF/UA-1",
        "PDF/A-2a+PDF/UA-1",
        "PDF/A-3a+PDF/UA-1"
    ]

    var body: some View {
        TabView {
            // General Tab
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                // Prince Installation
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Prince Installation")
                            .font(.headline)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Prince executable path:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            HStack {
                                TextField("", text: $princePath)
                                    .textFieldStyle(.roundedBorder)

                                Button("Auto-detect") {
                                    autoDetectPrince()
                                }

                                Button("Browse...") {
                                    selectPrinceExecutable()
                                }
                            }

                            HStack {
                                Text("Version:")
                                    .foregroundColor(.secondary)
                                Text(princeVersion)
                                    .font(.system(.body, design: .monospaced))

                                Spacer()

                                Button("Verify") {
                                    checkPrinceVersion()
                                }
                                .buttonStyle(.link)
                            }
                        }
                    }
                    .padding()
                }

                // Default Settings
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Default Settings")
                            .font(.headline)

                        HStack {
                            Text("Paper Size:")
                                .frame(width: 120, alignment: .trailing)
                            Picker("", selection: $defaultPaperSize) {
                                ForEach(paperSizes, id: \.self) { size in
                                    Text(size).tag(size)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 120)

                            Spacer()
                        }

                        HStack {
                            Text("Orientation:")
                                .frame(width: 120, alignment: .trailing)
                            Picker("", selection: $defaultOrientation) {
                                Text("Portrait").tag("portrait")
                                Text("Landscape").tag("landscape")
                            }
                            .labelsHidden()
                            .frame(width: 120)

                            Spacer()
                        }
                    }
                    .padding()
                }

                // Output
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Output")
                            .font(.headline)

                        Toggle("Automatically open PDF after conversion", isOn: $autoOpenPDF)

                        Divider()

                        Text("Default Output Location:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        HStack {
                            TextField("Same as input file", text: $defaultOutputLocation)
                                .textFieldStyle(.roundedBorder)
                                .disabled(defaultOutputLocation.isEmpty)

                            Button(defaultOutputLocation.isEmpty ? "Choose..." : "Change...") {
                                selectDefaultOutputLocation()
                            }

                            if !defaultOutputLocation.isEmpty {
                                Button("Clear") {
                                    defaultOutputLocation = ""
                                }
                            }
                        }

                        if !defaultOutputLocation.isEmpty {
                            Text(defaultOutputLocation)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            Text("PDFs will be saved next to the input HTML file")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                }
                }
                .padding()
            }
            .tabItem {
                Label("General", systemImage: "gearshape")
            }

            // PDF Options Tab
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // JavaScript
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("JavaScript")
                                .font(.headline)

                            Toggle("Enable JavaScript in HTML documents", isOn: $javascriptEnabled)

                            Text("Execute JavaScript before converting to PDF.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }

                // PDF Profile & Fonts
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("PDF Generation")
                            .font(.headline)

                        HStack {
                            Text("PDF Profile:")
                                .frame(width: 140, alignment: .trailing)
                            Picker("", selection: $pdfProfile) {
                                ForEach(pdfProfiles, id: \.self) { profile in
                                    Text(profile).tag(profile)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 150)

                            Spacer()
                        }

                        Text("Use PDF/A or PDF/X for archival or printing standards.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Toggle("Embed all fonts in PDF", isOn: $embedFonts)

                        Toggle("Subset fonts (reduce file size)", isOn: $subsetFonts)
                            .disabled(!embedFonts)

                        Toggle("Tagged PDF (accessibility)", isOn: $taggedPDF)

                        Toggle("Enable PDF compression", isOn: $pdfCompression)
                    }
                    .padding()
                }

                // PDF Metadata
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("PDF Metadata")
                            .font(.headline)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Title:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            TextField("Document title", text: $pdfTitle)
                                .textFieldStyle(.roundedBorder)

                            Text("Author:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            TextField("Document author", text: $pdfAuthor)
                                .textFieldStyle(.roundedBorder)

                            Text("Subject:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            TextField("Document subject", text: $pdfSubject)
                                .textFieldStyle(.roundedBorder)

                            Text("Keywords:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            TextField("Comma-separated keywords", text: $pdfKeywords)
                                .textFieldStyle(.roundedBorder)
                        }

                        Text("Optional metadata for the PDF document.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }

                // PDF Encryption
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("PDF Encryption")
                            .font(.headline)

                        Toggle("Encrypt PDF", isOn: $encryptPDF)

                        Text("Passwords are optional. Without passwords, the PDF is encrypted but can be opened by anyone.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if encryptPDF {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("User Password (for opening):")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                SecureField("Optional", text: $pdfUserPassword)
                                    .textFieldStyle(.roundedBorder)

                                Text("Owner Password (for permissions):")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                SecureField("Optional", text: $pdfOwnerPassword)
                                    .textFieldStyle(.roundedBorder)

                                Text("User password restricts opening; owner password controls permissions.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Divider()
                                    .padding(.vertical, 8)

                                Text("PDF Permissions:")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)

                                VStack(alignment: .leading, spacing: 6) {
                                    Toggle("Allow printing", isOn: $allowPrint)
                                    Toggle("Allow copying text and images", isOn: $allowCopy)
                                    Toggle("Allow modifying document", isOn: $allowModify)
                                    Toggle("Allow annotations and form filling", isOn: $allowAnnotate)
                                }

                                Text("Permissions only apply when encryption is enabled.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.leading, 16)
                        }
                    }
                    .padding()
                }
                }
                .padding()
            }
            .tabItem {
                Label("PDF Options", systemImage: "doc.fill")
            }

            // About Tab
            Form {
                Section {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.badge.gearshape")
                            .font(.system(size: 60))
                            .foregroundColor(.accentColor)

                        Text("PrinceUI")
                            .font(.title)
                            .fontWeight(.bold)

                        Text("Version 1.0")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Divider()
                            .padding(.vertical, 8)

                        VStack(spacing: 8) {
                            Text("A native macOS interface for")
                            Text("Prince HTML to PDF Converter")
                                .fontWeight(.semibold)
                        }
                        .font(.subheadline)

                        Link("https://www.princexml.com", destination: URL(string: "https://www.princexml.com")!)
                            .buttonStyle(.link)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                }
            }
            .formStyle(.grouped)
            .tabItem {
                Label("About", systemImage: "info.circle")
            }
        }
        .frame(width: 580, height: 680)
        .padding(20)
        .onAppear {
            // Auto-detect Prince if not set, otherwise verify existing path
            if princePath.isEmpty {
                autoDetectPrince()
            } else {
                checkPrinceVersion()
            }
        }
    }

    // MARK: - Helper Functions

    func autoDetectPrince() {
        let possiblePaths = [
            "/opt/homebrew/bin/prince",
            "/usr/local/bin/prince",
            "/usr/bin/prince"
        ]

        for path in possiblePaths {
            if FileManager.default.isExecutableFile(atPath: path) {
                princePath = path
                checkPrinceVersion()
                return
            }
        }

        // If not found, show alert
        princeVersion = "Not found"
    }

    func selectPrinceExecutable() {
        let openPanel = NSOpenPanel()
        openPanel.title = "Select Prince Executable"
        openPanel.canChooseDirectories = false
        openPanel.canChooseFiles = true
        openPanel.allowsMultipleSelection = false

        openPanel.begin { response in
            if response == .OK, let url = openPanel.url {
                princePath = url.path.trimmingCharacters(in: .whitespaces)
                checkPrinceVersion()
            }
        }
    }

    func selectDefaultOutputLocation() {
        let openPanel = NSOpenPanel()
        openPanel.title = "Select Default Output Location"
        openPanel.canChooseDirectories = true
        openPanel.canChooseFiles = false
        openPanel.allowsMultipleSelection = false

        openPanel.begin { response in
            if response == .OK, let url = openPanel.url {
                defaultOutputLocation = url.path
            }
        }
    }

    func checkPrinceVersion() {
        princeVersion = "Checking..."

        Task {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: princePath)
            process.arguments = ["--version"]

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()

                // Wait for process with timeout (2 seconds should be plenty for --version)
                let startTime = Date()
                let timeout: TimeInterval = 2.0

                while process.isRunning {
                    if Date().timeIntervalSince(startTime) > timeout {
                        // Timeout - kill the process
                        process.terminate()

                        await MainActor.run {
                            princeVersion = "Timeout (not a valid Prince executable)"
                        }
                        return
                    }
                    try await Task.sleep(nanoseconds: 50_000_000) // 50ms
                }

                // Read output after process completes (version output is small)
                let outputData = try pipe.fileHandleForReading.readToEnd() ?? Data()
                let output = String(data: outputData, encoding: .utf8) ?? ""

                await MainActor.run {
                    if process.terminationStatus == 0 {
                        // Extract version from output like "Prince 16"
                        let lines = output.components(separatedBy: .newlines)
                        princeVersion = lines.first?.trimmingCharacters(in: .whitespaces) ?? "Unknown"
                    } else {
                        princeVersion = "Not found or invalid"
                    }
                }
            } catch {
                await MainActor.run {
                    princeVersion = "Error: \(error.localizedDescription)"
                }
            }
        }
    }
}

#Preview {
    PreferencesView()
}
