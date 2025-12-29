# Scanspace - 3D Gaussian Splatting Data Capture

A professional iOS app for iPhone 15 Pro that captures synchronized RGB video, LiDAR depth maps, camera poses, and intrinsics for 3D Gaussian Splatting reconstruction.

## 🎯 Features

- **High-Quality RGB Capture**: HEVC-encoded 4K video at 60fps
- **LiDAR Depth**: Frame-synchronized depth maps (256×192, Float32)
- **Confidence Maps**: Depth confidence data (256×192, UInt8)
- **Camera Tracking**: 6-DOF camera poses with ARKit world tracking
- **Intrinsics Export**: Full camera calibration data
- **World Map Export**: ARWorldMap for spatial understanding
- **Session Management**: Browse, export, and delete capture sessions
- **Real-time Monitoring**: Live tracking state, frame count, duration, and disk usage

## 📋 Requirements

- **Device**: iPhone 15 Pro or iPhone 15 Pro Max (LiDAR required)
- **iOS Version**: 17.0 or later
- **Xcode**: 15.0 or later
- **Swift**: 5.9 or later

## 🏗️ Architecture

### MVVM Pattern with Protocol-Based Writers

```
┌─────────────────────────────────────────────────┐
│                 SwiftUI Views                    │
│  (CaptureView, SessionBrowserView, Components)  │
└────────────────┬────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────┐
│           CaptureManager (ViewModel)            │
│  • ObservableObject                             │
│  • Manages ARSession                            │
│  • Coordinates data writing                     │
│  • Publishes UI state                           │
└────────────┬────────────────────────────────────┘
             │
             ├──► SessionManager (File System)
             │    • Creates session directories
             │    • Writes metadata/intrinsics
             │    • Exports ARWorldMap
             │
             └──► DataWriters (Protocol-Based)
                  ├─ RGBWriter (AVAssetWriter)
                  ├─ DepthWriter (Binary)
                  ├─ ConfidenceWriter (Binary)
                  └─ PoseWriter (JSONL)
```

## 📁 Project Structure

```
Scanspace/
├── ScanspaceApp.swift          # App entry point
├── ContentView.swift            # Root view
│
├── Models/
│   ├── CaptureSession.swift    # Session metadata model
│   └── FrameData.swift          # Frame data structures
│
├── Managers/
│   ├── CaptureManager.swift    # Core capture coordination
│   └── SessionManager.swift    # File system management
│
├── Writers/
│   ├── DataWriter.swift        # Writer protocol
│   ├── RGBWriter.swift          # Video encoding
│   ├── DepthWriter.swift        # Depth binary export
│   ├── ConfidenceWriter.swift   # Confidence binary export
│   └── PoseWriter.swift         # JSONL pose export
│
├── Views/
│   ├── CaptureView.swift        # Main capture UI
│   ├── ARViewContainer.swift    # ARSCNView wrapper
│   ├── SessionBrowserView.swift # Session management
│   └── Components/
│       ├── StatusOverlay.swift
│       └── RecordButton.swift
│
└── Utilities/
    ├── Constants.swift          # App configuration
    └── Extensions.swift         # Helper extensions
```

## 💾 Data Output Format

Each capture session creates a timestamped directory:

```
sessions/session_20251229_143022/
├── rgb.mov                      # HEVC 4K60 video
├── depth/
│   ├── 000000.bin              # Float32 depth (256×192)
│   ├── 000001.bin
│   └── ...
├── confidence/
│   ├── 000000.bin              # UInt8 confidence (256×192)
│   ├── 000001.bin
│   └── ...
├── poses.jsonl                  # Camera poses (one JSON per line)
├── intrinsics.json             # Camera calibration
├── metadata.json               # Session information
└── worldmap.arexperience       # ARWorldMap archive
```

### File Format Details

#### `poses.jsonl`
Each line is a JSON object:
```json
{
  "frame": 0,
  "timestamp": 1234567.890,
  "transform": [
    1.0, 0.0, 0.0, 0.0,
    0.0, 1.0, 0.0, 0.0,
    0.0, 0.0, 1.0, 0.0,
    0.0, 0.0, 0.0, 1.0
  ],
  "tracking_state": "normal"
}
```

#### `intrinsics.json`
```json
{
  "cx": 1920.5,
  "cy": 1080.5,
  "depthHeight": 192,
  "depthWidth": 256,
  "fx": 2886.5,
  "fy": 2886.5,
  "rgbHeight": 2160,
  "rgbWidth": 3840
}
```

#### `metadata.json`
```json
{
  "device": "iPhone15,3",
  "duration": 10.5,
  "endDate": "2025-12-29T14:30:35Z",
  "frameCount": 630,
  "osVersion": "17.0.0",
  "sessionId": "UUID-HERE",
  "settings": {
    "confidenceFormat": "UInt8",
    "depthFormat": "Float32",
    "depthResolution": "256x192",
    "sceneDepthEnabled": true,
    "videoCodec": "HEVC",
    "videoFPS": 60,
    "videoResolution": "4K",
    "worldTrackingEnabled": true
  },
  "startDate": "2025-12-29T14:30:22Z"
}
```

#### Binary Depth/Confidence Format
- **Depth**: Raw Float32 little-endian, row-major order (256×192 = 196,608 bytes per file)
- **Confidence**: Raw UInt8 (0=low, 1=medium, 2=high), row-major (256×192 = 49,152 bytes per file)

## 🔧 Configuration

### AR Session Configuration
- **World Tracking**: Enabled with plane detection
- **Scene Depth**: Enabled (requires LiDAR)
- **Video Format**: Highest available resolution (targets 4K60)
- **Environment Texturing**: Automatic

### Video Encoding Settings
- **Codec**: HEVC (H.265)
- **Resolution**: 3840×2160 (4K)
- **Frame Rate**: 60 fps
- **Bitrate**: 50 Mbps
- **Profile**: HEVC Main Auto Level
- **Keyframe Interval**: 120 frames (2 seconds)

### Performance Optimizations
- **Background Queues**: All disk I/O on dedicated dispatch queues
- **Frame Processing**: Dedicated queue for ARFrame handling
- **Pixel Buffer Adaptor**: Direct pixel buffer writing (no copy)
- **Atomic Writes**: Ensures data integrity

## 🚀 Getting Started

### 1. Open Project in Xcode
```bash
open Scanspace.xcodeproj
```

### 2. Configure Info.plist
See `INFO_PLIST_CONFIGURATION.md` for required keys.

Required keys:
- `NSCameraUsageDescription`
- `UIRequiredDeviceCapabilities` (arkit, world-facing-camera)

### 3. Configure Signing
1. Select the Scanspace target
2. Go to Signing & Capabilities
3. Select your Team
4. Xcode will automatically create provisioning profile

### 4. Deploy to Device
1. Connect iPhone 15 Pro via USB
2. Select device in Xcode
3. Build and Run (⌘R)

**Note**: This app requires a physical device with LiDAR. Simulator will not work.

## 📱 Usage

### Recording a Session
1. Launch app on iPhone 15 Pro
2. Wait for tracking state to show "Normal" (green)
3. Tap the red record button
4. Move device smoothly to capture environment
5. Tap the square button to stop recording

### Managing Sessions
1. Tap the folder icon in top-right
2. View all captured sessions
3. Tap a session to share/export
4. Swipe left to delete

### Exporting Data
1. Open session browser
2. Tap a session
3. Use Share Sheet to:
   - Save to Files app
   - Export to cloud storage
   - Transfer via AirDrop

## ⚠️ Important Notes

### Tracking Quality
- **Green (Normal)**: Good tracking, safe to record
- **Yellow (Limited)**: Poor tracking, recording quality may be degraded
- **Red (Not Available)**: No tracking, recording disabled

### Storage Requirements
- Approximate storage per minute: **~2-3 GB**
- 4K60 video: ~1.5 GB/min
- Depth maps: ~600 MB/min
- Confidence maps: ~150 MB/min
- Poses: ~10 KB/min

### Best Practices
1. **Lighting**: Well-lit environments work best
2. **Motion**: Move slowly and steadily
3. **Features**: Capture environments with good visual features
4. **Distance**: Stay 0.5-5 meters from objects
5. **Storage**: Monitor disk usage, keep at least 10GB free

## 🧪 Testing

The app includes `#Preview` macros for SwiftUI views. To test:

### Unit Testing Checklist
- [ ] CaptureManager starts/stops recording
- [ ] All writers create proper file formats
- [ ] SessionManager creates directory structure
- [ ] Frame synchronization is accurate
- [ ] Disk usage calculations are correct

### Integration Testing Checklist
- [ ] Complete capture session end-to-end
- [ ] Session export via Share Sheet
- [ ] Session deletion
- [ ] AR session interruption handling
- [ ] Background mode handling

### Device Testing Requirements
- iPhone 15 Pro or 15 Pro Max
- iOS 17.0 or later
- At least 20GB free storage
- Well-lit environment

## 🐛 Troubleshooting

### "This device does not support LiDAR depth capture"
- Device must have LiDAR sensor (iPhone 12/13/14/15 Pro models)
- Check device model in Settings > General > About

### "Writer is not ready" error
- Ensure sufficient storage space
- Check file system permissions
- Restart app if persistent

### Low frame rate during recording
- Close background apps
- Ensure device is not overheating
- Check available storage

### Tracking state stuck in "Limited"
- Improve lighting
- Add more visual features to scene
- Reset tracking (stop/start AR session)

## 🔬 Data Processing

The output format is optimized for 3D reconstruction pipelines:

### Python Example (Reading Depth)
```python
import numpy as np

# Read depth frame
depth = np.fromfile('depth/000000.bin', dtype=np.float32)
depth = depth.reshape((192, 256))

# Read confidence
confidence = np.fromfile('confidence/000000.bin', dtype=np.uint8)
confidence = confidence.reshape((192, 256))

# Filter by confidence
high_confidence_depth = depth[confidence == 2]
```

### Reading Poses (Python)
```python
import json

poses = []
with open('poses.jsonl', 'r') as f:
    for line in f:
        pose = json.loads(line)
        # Reshape transform to 4x4 matrix
        transform = np.array(pose['transform']).reshape(4, 4)
        poses.append(transform)
```

## 📄 License

This is a custom application built for 3D reconstruction research and development.

## 🙏 Acknowledgments

Built with:
- ARKit (Apple)
- AVFoundation (Apple)
- SwiftUI (Apple)
- SceneKit (Apple)

---

**Made for iPhone 15 Pro | Requires iOS 17.0+ | LiDAR Required**
