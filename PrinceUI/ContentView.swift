//
//  ContentView.swift
//  PrinceUI
//
//  Created by Michael Day on 10/11/2025.
//  Copyright (C) 2025 YesLogic Pty. Ltd.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var inputFile: URL?
    @State private var outputFile: URL?
    @State private var isConverting = false
    @State private var conversionProgress: Double = 0.0
    @State private var statusMessage: String?
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var conversionLog: String = ""
    @State private var showLog = false

    // Prince settings (load from preferences)
    @AppStorage("defaultPaperSize") private var defaultPaperSize = "A4"
    @AppStorage("defaultOrientation") private var defaultOrientation = "portrait"
    @AppStorage("defaultOutputLocation") private var defaultOutputLocation = ""
    @AppStorage("princePath") private var princePath = ""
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

    @State private var paperSize = "A4"
    @State private var isPortrait = true

    let paperSizes = ["A4", "Letter", "Legal", "A3", "A5"]

    // Prince service
    private let princeService = PrinceService()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Input Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Input HTML File")
                    .font(.headline)

                FileDropZone(selectedFile: $inputFile)
                    .frame(height: 120)

                if let inputFile = inputFile {
                    HStack {
                        Image(systemName: "doc.fill")
                            .foregroundColor(.blue)
                        Text(inputFile.lastPathComponent)
                            .font(.subheadline)
                        Spacer()
                        Button("Clear") {
                            self.inputFile = nil
                            self.outputFile = nil
                        }
                        .buttonStyle(.link)
                    }
                    .padding(.horizontal, 8)
                }
            }

            Divider()

            // Output Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Output Location")
                    .font(.headline)

                HStack {
                    TextField("Output file path", text: Binding(
                        get: { outputFile?.path ?? "Not selected" },
                        set: { _ in }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .disabled(true)

                    Button("Choose...") {
                        selectOutputFile()
                    }
                    .disabled(inputFile == nil)
                }
            }

            Divider()

            // Quick Settings Panel
            VStack(alignment: .leading, spacing: 8) {
                Text("Quick Settings")
                    .font(.headline)

                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Paper Size:")
                                .frame(width: 100, alignment: .trailing)
                            Picker("", selection: $paperSize) {
                                ForEach(paperSizes, id: \.self) { size in
                                    Text(size).tag(size)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(width: 120)

                            Spacer()
                        }

                        HStack {
                            Text("Orientation:")
                                .frame(width: 100, alignment: .trailing)
                            Picker("", selection: $isPortrait) {
                                Text("Portrait").tag(true)
                                Text("Landscape").tag(false)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 180)

                            Spacer()
                        }
                    }
                    .padding(8)
                }

                SettingsLink {
                    Text("More Settings...")
                }
                .buttonStyle(.link)
            }

            // Convert Button
            Button(action: convertToPDF) {
                HStack {
                    if isConverting {
                        ProgressView()
                            .scaleEffect(0.7)
                            .frame(width: 16, height: 16)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    Text(isConverting ? "Converting..." : "Convert to PDF")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .disabled(inputFile == nil || isConverting)
            .controlSize(.large)

            // Status Area
            if statusMessage != nil || isConverting {
                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        if isConverting {
                            HStack {
                                ProgressView(value: conversionProgress)
                                Text("\(Int(conversionProgress * 100))%")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        if let message = statusMessage {
                            HStack(alignment: .top) {
                                Image(systemName: showError ? "xmark.circle.fill" : "checkmark.circle.fill")
                                    .foregroundColor(showError ? .red : .green)
                                    .imageScale(.large)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(message)
                                        .font(.subheadline)
                                        .textSelection(.enabled)
                                        .fixedSize(horizontal: false, vertical: true)

                                    if !showError && !isConverting {
                                        Button("Show in Finder") {
                                            if let output = outputFile {
                                                NSWorkspace.shared.activateFileViewerSelecting([output])
                                            }
                                        }
                                        .buttonStyle(.link)
                                    }

                                    if showError && !errorMessage.isEmpty {
                                        DisclosureGroup("Show Error Details") {
                                            ScrollView {
                                                Text(errorMessage)
                                                    .font(.system(.caption, design: .monospaced))
                                                    .textSelection(.enabled)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .padding(8)
                                            }
                                            .frame(height: 150)
                                            .background(Color.secondary.opacity(0.1))
                                            .cornerRadius(4)
                                        }
                                        .padding(.top, 4)
                                    }

                                    if !conversionLog.isEmpty {
                                        DisclosureGroup("Show Conversion Log", isExpanded: $showLog) {
                                            ScrollView {
                                                Text(conversionLog)
                                                    .font(.system(.caption, design: .monospaced))
                                                    .textSelection(.enabled)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .padding(8)
                                            }
                                            .frame(height: 200)
                                            .background(Color.secondary.opacity(0.1))
                                            .cornerRadius(4)
                                        }
                                        .padding(.top, 4)
                                    }
                                }

                                Spacer()
                            }
                        }
                    }
                    .padding(8)
                }
            }

            }
            .padding(24)
        }
        .frame(minWidth: 500, idealWidth: 600, maxWidth: 800)
        .onAppear {
            // Initialize from preferences
            paperSize = defaultPaperSize
            isPortrait = (defaultOrientation == "portrait")
        }
        .onDisappear {
            // Cleanup if needed
        }
    }

    // MARK: - Actions

    func selectOutputFile() {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.pdf]
        savePanel.canCreateDirectories = true
        savePanel.isExtensionHidden = false
        savePanel.title = "Save PDF As"
        savePanel.message = "Choose where to save the converted PDF"

        if let inputFile = inputFile {
            savePanel.nameFieldStringValue = inputFile.deletingPathExtension().lastPathComponent + ".pdf"
            savePanel.directoryURL = inputFile.deletingLastPathComponent()
        }

        savePanel.begin { response in
            if response == .OK {
                self.outputFile = savePanel.url
            }
        }
    }

    func convertToPDF() {
        guard let input = inputFile else { return }

        // Auto-select output if not chosen
        if outputFile == nil {
            let outputURL: URL
            if !defaultOutputLocation.isEmpty {
                // Use default output location from preferences
                let filename = input.deletingPathExtension().lastPathComponent + ".pdf"
                outputURL = URL(fileURLWithPath: defaultOutputLocation).appendingPathComponent(filename)
            } else {
                // Save next to input file
                outputURL = input.deletingPathExtension().appendingPathExtension("pdf")
            }
            outputFile = outputURL
        }

        guard let output = outputFile else { return }

        // Create Prince configuration
        let config = PrinceConfig(
            paperSize: paperSize,
            isPortrait: isPortrait,
            princePath: princePath,
            javascriptEnabled: javascriptEnabled,
            embedFonts: embedFonts,
            subsetFonts: subsetFonts,
            pdfProfile: pdfProfile,
            compress: pdfCompression,
            taggedPDF: taggedPDF,
            pdfTitle: pdfTitle,
            pdfSubject: pdfSubject,
            pdfAuthor: pdfAuthor,
            pdfKeywords: pdfKeywords,
            encryptPDF: encryptPDF,
            userPassword: pdfUserPassword,
            ownerPassword: pdfOwnerPassword,
            allowPrint: allowPrint,
            allowCopy: allowCopy,
            allowModify: allowModify,
            allowAnnotate: allowAnnotate
        )

        // Reset state
        isConverting = true
        statusMessage = "Starting conversion..."
        showError = false
        conversionProgress = 0.0
        showLog = false

        // Build log header (command will be added from result)
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .medium)
        var logEntries: [String] = []
        logEntries.append("=== Conversion Started: \(timestamp) ===")
        logEntries.append("Input: \(input.path)")
        logEntries.append("Output: \(output.path)")
        conversionLog = logEntries.joined(separator: "\n")

        // Run conversion
        Task {
            // Start monitoring progress updates from Prince
            let timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                Task { @MainActor in
                    conversionProgress = princeService.progress
                    let message = princeService.statusMessage
                    if !message.isEmpty {
                        statusMessage = message
                    }
                }
            }

            // Perform conversion (runs on background)
            let result = await princeService.convert(input: input, output: output, config: config)

            // Stop monitoring
            timer.invalidate()

            // Handle result
            switch result {
            case .success(let outputURL, let stdout, let stderr, let command):
                isConverting = false
                conversionProgress = 1.0
                statusMessage = "Conversion successful! Saved to \(outputURL.lastPathComponent)"
                showError = false

                // Append command and output to log
                var finalLog = conversionLog
                finalLog += "\nCommand: \(command)\n"
                if !stdout.isEmpty {
                    finalLog += "\n--- Standard Output ---\n\(stdout)"
                }
                if !stderr.isEmpty {
                    finalLog += "\n--- Standard Error ---\n\(stderr)"
                }
                finalLog += "\n\n=== Conversion Completed Successfully ==="
                conversionLog = finalLog

                // Auto-open PDF if preference is enabled
                if autoOpenPDF {
                    NSWorkspace.shared.open(outputURL)
                }

            case .failure(let error):
                isConverting = false
                showError = true

                // Extract short message for display
                let fullError = error.localizedDescription
                let lines = fullError.components(separatedBy: "\n")
                statusMessage = lines.first ?? "Conversion failed"

                // Store full error for details disclosure
                errorMessage = fullError

                // Append to log
                conversionLog += "\n\n=== Conversion Failed ===\n\(fullError)"
            }
        }
    }
}

// MARK: - File Drop Zone

struct FileDropZone: View {
    @Binding var selectedFile: URL?
    @State private var isDragOver = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(isDragOver ? Color.accentColor.opacity(0.1) : Color.secondary.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(
                            isDragOver ? Color.accentColor : Color.secondary.opacity(0.3),
                            style: StrokeStyle(lineWidth: 2, dash: [8])
                        )
                )

            VStack(spacing: 12) {
                Image(systemName: "doc.badge.plus")
                    .font(.system(size: 40))
                    .foregroundColor(isDragOver ? .accentColor : .secondary)

                Text("Drop HTML file here or click to select")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .onTapGesture {
            selectFile()
        }
        .onDrop(of: [.fileURL], isTargeted: $isDragOver) { providers in
            handleDrop(providers: providers)
        }
    }

    func selectFile() {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.html, .xml]
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.canChooseFiles = true
        openPanel.title = "Select HTML File"

        openPanel.begin { response in
            if response == .OK, let url = openPanel.url {
                selectedFile = url
            }
        }
    }

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, error in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil)
            else { return }

            let ext = url.pathExtension.lowercased()
            guard ext == "html" || ext == "htm" || ext == "xml" else { return }

            DispatchQueue.main.async {
                selectedFile = url
            }
        }

        return true
    }
}

#Preview {
    ContentView()
        .frame(width: 600, height: 650)
}
