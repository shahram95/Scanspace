# Code Signing Setup Guide for Scanspace

## Quick Fix in Xcode (Recommended)

### Step 1: Open Project Settings
1. Open `Scanspace.xcodeproj` in Xcode
2. Select the **Scanspace** project in the navigator (blue icon at the top)
3. Select the **Scanspace** target in the targets list

### Step 2: Configure Signing & Capabilities
1. Click the **Signing & Capabilities** tab
2. Check **"Automatically manage signing"**
3. In the **Team** dropdown, select **"Personal Team"** or your Apple ID
4. Change the **Bundle Identifier** to: `com.[yourname].Scanspace`
   - For example: `com.shahram.Scanspace` or `com.john.Scanspace`

### Step 3: Verify Both Configurations
Make sure to configure **both** Debug and Release:
1. Above the signing section, you'll see a dropdown showing "Debug" or "Release"
2. Switch between them and verify both have:
   - ✅ Automatically manage signing enabled
   - ✅ Personal Team selected
   - ✅ Same bundle identifier

### Step 4: Clean and Rebuild
1. Go to **Product** → **Clean Build Folder** (Shift + Command + K)
2. Go to **Product** → **Build** (Command + B)

---

## What Changed
- **Development Team**: Set to "Personal Team" (automatic signing with your Apple ID)
- **Bundle Identifier**: Changed to unique identifier `com.[yourname].Scanspace`
- **Code Signing**: Automatic for both Debug and Release configurations
- **Provisioning Profile**: Xcode will automatically create one

---

## Troubleshooting

### If "Personal Team" is not available:
1. Go to **Xcode** → **Settings** (Command + ,)
2. Click **Accounts** tab
3. Click the **+** button to add your Apple ID
4. Sign in with your Apple ID credentials
5. Return to project settings and select your newly added account

### If bundle identifier is already taken:
Change it to something more unique:
- `com.yourfullname.Scanspace`
- `com.yourname.ScanspaceApp`
- `com.dev.yourname.Scanspace`

### If signing still fails:
1. Select the target
2. Go to **Build Settings** tab
3. Search for "Code Signing"
4. Make sure these are set:
   - **Code Signing Identity (Debug)**: "Apple Development"
   - **Code Signing Identity (Release)**: "Apple Development"
   - **Code Signing Style**: "Automatic"

---

## Testing on Device

After fixing code signing:
1. Connect your iPhone 15 Pro to your Mac
2. Select your device in the Xcode device dropdown
3. Click **Run** (Command + R)
4. On first run, you may need to:
   - Go to **Settings** → **General** → **VPN & Device Management** on your iPhone
   - Trust your developer certificate

---

## Alternative: Manual Configuration via pbxproj

If you need to edit the project file directly, look for these keys in `project.pbxproj`:

```
CODE_SIGN_IDENTITY = "Apple Development";
CODE_SIGN_STYLE = Automatic;
DEVELOPMENT_TEAM = "";  // Xcode will fill this automatically
PRODUCT_BUNDLE_IDENTIFIER = "com.yourname.Scanspace";
```

Make sure these settings exist for both:
- Debug configuration
- Release configuration
