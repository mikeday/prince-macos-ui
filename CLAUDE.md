# PrinceUI - Technical Documentation

This document contains technical information about the PrinceUI macOS application for future development and AI assistant sessions.

## Project Overview

**PrinceUI** is a native macOS application that provides a graphical user interface for the Prince HTML to PDF converter. It wraps the Prince command-line tool in a SwiftUI interface.

**Technologies:**
- Swift 5.x
- SwiftUI for UI
- macOS 13+ (Ventura and later)
- Xcode 16+

## Architecture

### File Structure

```
PrinceUI/
├── PrinceUI.xcodeproj/          # Xcode project file
├── PrinceUI/
│   ├── PrinceUIApp.swift        # App entry point, window management
│   ├── ContentView.swift        # Main conversion UI
│   ├── PreferencesView.swift    # Settings/preferences window
│   ├── PrinceService.swift      # Prince CLI wrapper and configuration
│   ├── PrinceUI.entitlements    # App entitlements (sandbox disabled)
│   └── Assets.xcassets/         # App icons and images
├── CLAUDE.md                     # This file - technical docs
└── README.md                     # User-facing documentation
```

### Key Components

#### 1. **PrinceUIApp.swift**
- Main app entry point (`@main`)
- Defines app scenes: `WindowGroup` for main window, `Settings` for preferences
- Handles menu bar integration

#### 2. **ContentView.swift**
- Main conversion interface
- Features:
  - File input (drag & drop + file picker)
  - Output file selection
  - Quick settings (paper size, orientation)
  - Convert button with progress tracking
  - Status display with error details
  - Conversion logging
- Uses `@AppStorage` to load preferences
- Integrates with `PrinceService` for conversion

#### 3. **PreferencesView.swift**
- Multi-tab preferences window:
  - **General**: Prince installation, default settings, output location
  - **PDF Options**: JavaScript, PDF profiles, fonts, encryption
  - **About**: App information
- Auto-detects Prince installation on first launch
- All settings persist via `@AppStorage`

#### 4. **PrinceService.swift**
- Encapsulates all Prince CLI interaction
- **PrinceConfig**: Configuration struct for conversion settings
- **ConversionResult**: Success/failure enum with output
- **PrinceError**: Custom error types with detailed messages
- Methods:
  - `checkPrinceInstallation()`: Auto-detect Prince in common paths
  - `convert()`: Execute Prince conversion asynchronously
  - `generateArguments()`: Build command-line arguments from config

## Prince Integration

### Execution Model

PrinceUI runs Prince as an **external process** using Swift's `Process` API:

```swift
let process = Process()
process.executableURL = URL(fileURLWithPath: princePath)
process.arguments = generateArguments(...)
try process.run()
process.waitUntilExit()
```

### Command Line Arguments

Arguments are built dynamically based on user settings:

- `--page-size`: Paper size (a4, letter, etc.)
- `--page-orientation`: Portrait or landscape
- `--no-javascript`: Disable JS execution
- `--no-embed-fonts`: Disable font embedding
- `--pdf-profile`: PDF/A or PDF/X standards (not version numbers)
- `--no-compress`: Disable compression
- `--tagged-pdf`: Enable accessibility tags
- `--encrypt`, `--user-password`, `--owner-password`: Encryption

**Important**: Prince doesn't accept version numbers (PDF 1.4-1.7) as profiles. Only standards like PDF/A-1b work.

### Prince Installation Paths

Auto-detection checks these paths in order:
1. `/opt/homebrew/bin/prince` (Homebrew on Apple Silicon)
2. `/usr/local/bin/prince` (Homebrew on Intel)
3. `/usr/bin/prince` (System installation)
4. Custom path from preferences

## App Sandbox & Entitlements

### Sandbox Status: **DISABLED**

The app **cannot** use App Sandbox because:
- It needs to execute Prince as an external process
- `Process()` execution is blocked by App Sandbox
- Prince needs to load its own libraries and dependencies

### Entitlements (`PrinceUI.entitlements`)

```xml
<!-- Required to run Prince as external process -->
<key>com.apple.security.app-sandbox</key>
<false/>

<!-- Allow file picker access -->
<key>com.apple.security.files.user-selected.read-write</key>
<true/>
```

**Previously removed entitlements:**
- `com.apple.security.cs.allow-unsigned-executable-memory` - Not needed (Prince doesn't use JIT)
- `com.apple.security.cs.disable-library-validation` - Not needed if PrinceUI is signed by YesLogic (same Team ID as Prince)

## Data Persistence

Settings are stored using `@AppStorage` which uses `UserDefaults`:

**Storage keys:**
- `princePath`: Prince executable location
- `defaultPaperSize`: Default paper size
- `defaultOrientation`: Portrait/landscape
- `defaultOutputLocation`: Default save location
- `autoOpenPDF`: Auto-open after conversion
- `javascriptEnabled`: Enable JavaScript
- `embedFonts`: Embed fonts toggle
- `pdfProfile`: PDF profile/standard
- `pdfCompression`: Compression toggle
- `taggedPDF`: Tagged PDF toggle
- `encryptPDF`: Encryption toggle
- `pdfUserPassword`: User password (for opening)
- `pdfOwnerPassword`: Owner password (for permissions)

**Location**: `~/Library/Preferences/com.princexml.PrinceUI.plist`

## UI Patterns

### SwiftUI Patterns Used

1. **@State**: Local component state
2. **@AppStorage**: Persistent preferences
3. **@StateObject**: Removed (not needed for current architecture)
4. **Binding ($)**: Two-way data flow
5. **Task**: Async operations
6. **Combine**: Timer for progress updates

### File Selection

Uses native macOS panels:
- `NSOpenPanel`: For input file selection
- `NSSavePanel`: For output location
- Drag & drop: `onDrop(of: [.fileURL])`

### Progress Tracking

Progress is updated via a timer that polls `PrinceService.progress`:

```swift
Timer.publish(every: 0.1, on: .main, in: .common)
    .autoconnect()
    .sink { _ in
        conversionProgress = princeService.progress
    }
```

## Logging System

Conversion logs capture:
- Timestamp
- Input/output paths
- Full command executed
- Prince stdout output
- Prince stderr output (warnings, errors)
- Completion status

Logs are displayed in a scrollable `DisclosureGroup` in the status area.

## Error Handling

### Error Display Hierarchy

1. **Short message**: First line shown in status area
2. **Error Details**: Full error in "Show Error Details" disclosure
3. **Conversion Log**: Complete command and output in "Show Conversion Log"

### Custom Error Types

**PrinceError enum:**
- `princeNotFound(searchedPaths:)`: Prince executable not found
- `conversionFailed(exitCode:stdout:stderr:command:)`: Conversion failed with details
- `processLaunchFailed(Error, command:)`: Failed to start process
- `invalidInput(path:)`: Input file doesn't exist
- `invalidOutput(path:)`: Output path invalid

Each error provides detailed, actionable information.

## Distribution

### Current State
- Development build with automatic signing
- Runs locally without notarization

### For Production Distribution

**Requirements:**
1. Apple Developer account ($99/year)
2. Developer ID Application certificate
3. Sign with YesLogic Team ID
4. Enable Hardened Runtime
5. Notarize with Apple
6. Distribute as DMG or via website

**Cannot use:**
- Mac App Store (due to disabled sandbox)

## Recent Updates (November 11, 2025)

### Comprehensive Feature Expansion

**PDF Profile Support Extended:**
- Expanded from 6 to 16 PDF profiles
- Added PDF/A-1a, PDF/A-2a, PDF/A-2b, PDF/A-3a
- Added PDF/UA-1 for accessibility
- Added full PDF/X variants with year specifications (2001, 2002, 2003)
- Added combined accessibility profiles (PDF/A + PDF/UA)
- Simplified profile handling - now passes all profiles directly to Prince

**Tier 1 Features Implemented:**
1. **Font Subsetting** (`--no-subset-fonts`):
   - Toggle control in PDF Generation section
   - Automatically disabled when font embedding is off
   - Reduces file size and ensures font licensing compliance

2. **PDF Metadata** (all optional):
   - Title (`--pdf-title`)
   - Author (`--pdf-author`)
   - Subject (`--pdf-subject`)
   - Keywords (`--pdf-keywords`)
   - Dedicated section in PDF Options tab

3. **PDF Permissions** (when encryption enabled):
   - Allow/disallow printing (`--disallow-print`)
   - Allow/disallow copying text/images (`--disallow-copy`)
   - Allow/disallow modifying document (`--disallow-modify`)
   - Allow/disallow annotations (`--disallow-annotate`)
   - Integrated into Encryption section

**Critical Bug Fixes:**
- Corrected encryption behavior: passwords are now optional
- Fixed UI text explaining encryption works without passwords
- Updated help text for permissions and passwords
- Fixed Settings window sizing (580×680 fixed size)
- Removed misleading compression time warning

**Code Quality:**
- Comprehensive code review completed (CODE_REVIEW.md)
- All 15 original issues resolved
- Zero compiler warnings
- Swift 6 fully compliant
- Production-ready code quality

## Future Enhancements (Not Yet Implemented)

### Tier 2 Features (Moderately Useful)
1. **Custom CSS**: Attach external stylesheets (`--style`)
2. **Custom JavaScript**: Execute JavaScript files (`--script`)
3. **Base URL**: Set base URL for resources (`--baseurl`)
4. **Network Controls**: Disable HTTP access (`--no-network`)
5. **iframe Support**: Enable iframe processing (`--iframes`)
6. **Advanced Margins**: Custom page margins (`--page-margin`)

### Other Planned Features
1. **Batch Conversion**: Convert multiple files
2. **Conversion Presets**: Save/load setting configurations
3. **Recent Files**: Quick access to recently converted files

### Technical Improvements
1. **DMG Creation**: Automated DMG packaging
2. **Auto-updates**: Sparkle framework integration
3. **Crash Reporting**: Optional crash analytics

## Development Notes

### Building
```bash
# Open in Xcode
open PrinceUI.xcodeproj

# Build and run: ⌘R
# Clean build folder: ⌘⇧K
```

### Testing Prince Integration
```bash
# Verify Prince installation
/opt/homebrew/bin/prince --version

# Test manual conversion
/opt/homebrew/bin/prince input.html -o output.pdf --page-size a4
```

### Debugging
- Use Xcode console to see Process() output
- Check conversion log in UI for full command
- Verify entitlements: `codesign -d --entitlements - /path/to/PrinceUI.app`

## Common Issues & Solutions

### "Prince executable not found"
- Click "Auto-detect" in Preferences
- Or manually browse to Prince location
- Verify Prince is installed: `which prince`

### "Conversion failed with exit code 1"
- Check conversion log for Prince error messages
- Verify input file exists and is valid HTML
- Check that output directory is writable

### UI Not Scrolling
- All major views (ContentView, PreferencesView tabs) use ScrollView
- Ensure frame constraints allow scrolling

### Settings Not Persisting
- Settings save automatically via @AppStorage
- Check: `defaults read com.princexml.PrinceUI`
- Clear if needed: `defaults delete com.princexml.PrinceUI`

## Architecture Decisions

### Why Not Use XPC Services?
- XPC services still can't execute external binaries if sandboxed
- If not sandboxed, no benefit over direct Process() execution
- Simpler architecture is more maintainable

### Why Not Use Tauri/Electron?
- SwiftUI provides better macOS integration
- Smaller bundle size
- Native performance
- Direct access to macOS APIs

### Why Disable Sandbox?
- Only way to execute Prince as external process
- Standard approach for CLI wrapper apps
- Common for developer tools (Git clients, Docker, etc.)

## Code Style

- Swift naming conventions
- Clear comments for complex logic
- Grouped related code with `// MARK:`
- Prefer clarity over cleverness
- Use guard for early returns
- Comprehensive error messages

## Contact

Developed by YesLogic for the Prince HTML to PDF converter.
- Prince Website: https://www.princexml.com
- PrinceUI: Native macOS interface for Prince
