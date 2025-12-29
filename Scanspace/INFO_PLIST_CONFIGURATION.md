# Required Info.plist Configuration

Add these keys to your Info.plist file to enable camera and AR functionality:

## Camera Usage Description
```xml
<key>NSCameraUsageDescription</key>
<string>Scanspace needs camera access to capture RGB video and depth data for 3D reconstruction.</string>
```

## Required Device Capabilities
```xml
<key>UIRequiredDeviceCapabilities</key>
<array>
    <string>arkit</string>
    <string>world-facing-camera</string>
</array>
```

## Supported Interface Orientations (Portrait only recommended)
```xml
<key>UISupportedInterfaceOrientations</key>
<array>
    <string>UIInterfaceOrientationPortrait</string>
</array>
```

## Requires Full Screen (prevents slide-over/split-view on iPad)
```xml
<key>UIRequiresFullScreen</key>
<true/>
```

## Status Bar Style
```xml
<key>UIViewControllerBasedStatusBarAppearance</key>
<false/>
<key>UIStatusBarStyle</key>
<string>UIStatusBarStyleLightContent</string>
```

---

## Build Settings to Configure:

### Deployment Target
- iOS Deployment Target: **17.0**

### Device Support
- Supported Devices: **iPhone Only**
- Specifically targets: iPhone 15 Pro, iPhone 15 Pro Max, and other devices with LiDAR

### Swift Version
- Swift Language Version: **5.9** or later

### Capabilities Required
In Xcode, go to your target's **Signing & Capabilities** tab and ensure:
- Automatic code signing is configured
- No additional capabilities needed (camera and AR work out of the box)

---

## Additional Project Configuration:

### Info.plist Quick Add (In Xcode)
1. Open your project in Xcode
2. Select the Scanspace target
3. Go to the **Info** tab
4. Add the keys above using the "+" button

### Testing Requirements
- Physical iPhone 15 Pro or iPhone 15 Pro Max required
- LiDAR sensor is mandatory for depth capture
- Simulator will NOT work for this app

---

## File System Permissions Note
The app writes to the Documents directory, which is accessible via:
- Files app (On My iPhone > Scanspace)
- iTunes File Sharing (when connected to computer)
- Share sheet for exporting

No additional permissions needed for Documents directory access.
