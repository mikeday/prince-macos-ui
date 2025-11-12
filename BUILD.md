# Building and Distributing PrinceUI

This document explains how to build, sign, notarize, and distribute PrinceUI for macOS.

## Prerequisites

### Required

1. **Xcode** (15.0 or later)
   - Install from Mac App Store or developer.apple.com
   - Install Command Line Tools: `xcode-select --install`

2. **Apple Developer Account**
   - Enrolled in Apple Developer Program ($99/year)
   - Member of YesLogic Pty. Ltd. team

3. **Developer ID Certificate**
   - "Developer ID Application: YesLogic Pty. Ltd."
   - Already installed in your keychain
   - Verify: `security find-identity -v -p codesigning`

### Optional (for prettier output)

- **xcpretty**: `gem install xcpretty`

## One-Time Setup: Notarization Credentials

Before you can notarize, you need to configure your Apple ID credentials:

### Step 1: Create App-Specific Password

1. Go to https://appleid.apple.com
2. Sign in with your Apple ID
3. Navigate to "Sign-In and Security" → "App-Specific Passwords"
4. Click "+" to generate a new password
5. Label it "PrinceUI Notarization"
6. Copy the generated password (you'll need it in the next step)

### Step 2: Store Credentials in Keychain

```bash
xcrun notarytool store-credentials "PrinceUI-Notary" \
  --apple-id "your-apple-id@example.com" \
  --team-id "4E5NT753KC" \
  --password "xxxx-xxxx-xxxx-xxxx"  # Your app-specific password
```

Replace `your-apple-id@example.com` with your actual Apple ID email.

This stores your credentials securely in your macOS keychain. You only need to do this once per machine.

## Building for Distribution

### Automated Build (Recommended)

Use the included build script:

```bash
./build-and-notarize.sh
```

This script will:
1. ✅ Clean build directory
2. ✅ Archive the application
3. ✅ Export with Developer ID signing
4. ✅ Verify code signature
5. ✅ Create ZIP for notarization
6. ✅ Submit to Apple for notarization
7. ✅ Wait for approval (typically 1-5 minutes)
8. ✅ Staple notarization ticket to app
9. ✅ Create DMG
10. ✅ Notarize and staple DMG
11. ✅ Print summary

**Output:**
- `build/export/PrinceUI.app` - Notarized application
- `build/PrinceUI.dmg` - Notarized DMG installer

### Manual Build

If you prefer to build manually or need to customize the process:

#### 1. Archive

```bash
xcodebuild archive \
  -project PrinceUI.xcodeproj \
  -scheme PrinceUI \
  -configuration Release \
  -archivePath build/PrinceUI.xcarchive \
  CODE_SIGN_IDENTITY="Developer ID Application: YesLogic Pty. Ltd. (4E5NT753KC)"
```

#### 2. Export

Create `build/ExportOptions.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>signingStyle</key>
    <string>manual</string>
    <key>teamID</key>
    <string>4E5NT753KC</string>
    <key>signingCertificate</key>
    <string>Developer ID Application</string>
</dict>
</plist>
```

Then export:

```bash
xcodebuild -exportArchive \
  -archivePath build/PrinceUI.xcarchive \
  -exportPath build/export \
  -exportOptionsPlist build/ExportOptions.plist
```

#### 3. Verify Signing

```bash
codesign -dv --verbose=4 build/export/PrinceUI.app
codesign -d --entitlements - build/export/PrinceUI.app
spctl -a -vv build/export/PrinceUI.app
```

#### 4. Create ZIP

```bash
cd build/export
ditto -c -k --keepParent PrinceUI.app PrinceUI.zip
```

#### 5. Notarize

```bash
xcrun notarytool submit build/export/PrinceUI.zip \
  --keychain-profile "PrinceUI-Notary" \
  --wait
```

#### 6. Staple

```bash
xcrun stapler staple build/export/PrinceUI.app
xcrun stapler validate build/export/PrinceUI.app
```

#### 7. Create DMG (Optional)

```bash
hdiutil create -volname "PrinceUI" \
  -srcfolder build/export/PrinceUI.app \
  -ov -format UDZO \
  build/PrinceUI.dmg

# Notarize DMG
xcrun notarytool submit build/PrinceUI.dmg \
  --keychain-profile "PrinceUI-Notary" \
  --wait

# Staple DMG
xcrun stapler staple build/PrinceUI.dmg
```

## Distribution

Once built and notarized, you can distribute:

### Option 1: DMG File (Recommended)

Distribute `build/PrinceUI.dmg`:
- Professional installer experience
- Users drag to Applications folder
- Notarization ticket embedded
- Double-click to mount, drag to install

### Option 2: ZIP File

Distribute `build/export/PrinceUI.app` in a ZIP:
- Simpler but less polished
- Users unzip and move to Applications
- Make sure to ZIP the notarized app (with stapled ticket)

### Option 3: Direct Download

Host the DMG or ZIP on your website:
- Users download and install
- macOS will verify notarization automatically
- No "app damaged" or "unidentified developer" warnings

## Troubleshooting

### "xcrun: error: unable to find utility 'notarytool'"

**Solution:** Update to Xcode 13 or later. `notarytool` replaced the old `altool`.

### "Error: Failed to get signing identity"

**Solutions:**
1. Verify certificate: `security find-identity -v -p codesigning`
2. Ensure Developer ID Application certificate is valid
3. Try signing in to Xcode with your Apple ID

### "Status: Invalid" after notarization

**Solutions:**
1. Check notarization log:
   ```bash
   xcrun notarytool log <submission-id> --keychain-profile "PrinceUI-Notary"
   ```
2. Common issues:
   - Missing or incorrect entitlements
   - Unsigned embedded frameworks
   - Invalid code signature

### "The app is damaged and can't be opened"

This typically means:
1. App not properly notarized, or
2. Notarization ticket not stapled

**Solution:**
```bash
# Check stapling
xcrun stapler validate build/export/PrinceUI.app

# If missing, staple it
xcrun stapler staple build/export/PrinceUI.app
```

### Notarization takes too long

**Normal:** Apple typically takes 1-5 minutes
**If stuck:** Check status manually:

```bash
xcrun notarytool history --keychain-profile "PrinceUI-Notary"
```

### "Could not store credentials"

**Solution:** Ensure you're using an app-specific password, not your regular Apple ID password.

## Verification

After building, verify everything is correct:

```bash
# Check code signature
codesign -dv --verbose=4 build/export/PrinceUI.app

# Check entitlements (should show disabled sandbox)
codesign -d --entitlements - build/export/PrinceUI.app | grep -A 5 sandbox

# Check notarization staple
xcrun stapler validate build/export/PrinceUI.app

# Test with Gatekeeper
spctl -a -vv build/export/PrinceUI.app
```

All should pass without errors.

## CI/CD Integration

The build script can be integrated into CI/CD:

```bash
# Example GitHub Actions
- name: Build and Notarize
  env:
    APPLE_ID: ${{ secrets.APPLE_ID }}
    APPLE_ID_PASSWORD: ${{ secrets.APPLE_ID_PASSWORD }}
    TEAM_ID: "4E5NT753KC"
  run: |
    # Store credentials
    xcrun notarytool store-credentials "PrinceUI-Notary" \
      --apple-id "$APPLE_ID" \
      --team-id "$TEAM_ID" \
      --password "$APPLE_ID_PASSWORD"

    # Run build script
    ./build-and-notarize.sh
```

## Clean Build

To start fresh:

```bash
# Remove build directory
rm -rf build/

# Clean Xcode derived data
rm -rf ~/Library/Developer/Xcode/DerivedData/PrinceUI-*

# Run build script
./build-and-notarize.sh
```

## Development vs. Distribution

**Development builds:**
- Signed with "Apple Development" certificate
- Can only run on registered devices
- Fast to build, no notarization needed

**Distribution builds:**
- Signed with "Developer ID Application" certificate
- Can run on any Mac
- Must be notarized for Gatekeeper
- Takes longer (notarization wait)

Use development builds for testing, distribution builds for releases.

## Additional Resources

- [Apple Notarization Guide](https://developer.apple.com/documentation/security/notarizing_macos_software_before_distribution)
- [Code Signing Guide](https://developer.apple.com/library/archive/documentation/Security/Conceptual/CodeSigningGuide/)
- [notarytool Documentation](https://developer.apple.com/documentation/security/notarizing_macos_software_before_distribution/customizing_the_notarization_workflow)

## Support

For build issues:
- Check Xcode logs in `~/Library/Logs/DiagnosticReports/`
- Review notarization logs with `xcrun notarytool log`
- Contact YesLogic support

---

**Last Updated:** November 11, 2025
