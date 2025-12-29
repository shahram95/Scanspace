# 🏛️ Scanspace Architecture Diagram

## System Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                          SwiftUI Layer                               │
│                                                                       │
│  ┌──────────────┐  ┌──────────────┐  ┌─────────────────────────┐  │
│  │ CaptureView  │  │SessionBrowser│  │    UI Components        │  │
│  │              │  │     View     │  │  • RecordButton         │  │
│  │ • AR Preview │  │              │  │  • StatusOverlay        │  │
│  │ • Controls   │  │ • List       │  │                         │  │
│  │ • Status     │  │ • Share      │  │                         │  │
│  └──────┬───────┘  └──────┬───────┘  └─────────────────────────┘  │
│         │                  │                                         │
│         └──────────────────┴───────────────────────────────────────┐│
│                                                                      ││
└──────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ @Published properties
                                    │ async/await methods
                                    ▼
┌──────────────────────────────────────────────────────────────────────┐
│                     CaptureManager (ViewModel)                        │
│                        @MainActor ObservableObject                    │
│                                                                       │
│  Published State:                    Methods:                        │
│  • isRecording: Bool                 • startARSession()              │
│  • frameCount: Int                   • startRecording() async        │
│  • duration: TimeInterval            • stopRecording() async         │
│  • trackingState                     • listSessions()                │
│  • diskUsage: Int64                  • deleteSession()               │
│  • errorMessage: String?                                             │
│                                                                       │
│  Internal:                           Delegates:                      │
│  • arSession: ARSession              • ARSessionDelegate             │
│  • rgbWriter: RGBWriter?             • session(_:didUpdate:)         │
│  • depthWriter: DepthWriter?         • session(_:didFailWithError:)  │
│  • confidenceWriter: ConfidenceWriter?                               │
│  • poseWriter: PoseWriter?                                           │
└───────────┬──────────────────┬───────────────────┬───────────────────┘
            │                  │                   │
            │                  │                   │
            ▼                  ▼                   ▼
┌───────────────────┐  ┌──────────────────┐  ┌──────────────────────┐
│ SessionManager    │  │ ARSession        │  │ DataWriters          │
│                   │  │                  │  │   (Protocol)         │
│ • createSession() │  │ • ARWorldTracking│  │                      │
│ • writeIntrinsics │  │ • sceneDepth     │  │ ┌─────────────────┐ │
│ • finalizeSession │  │ • 4K60 video fmt │  │ │  RGBWriter      │ │
│ • exportWorldMap  │  │ • delegate calls │  │ │  AVAssetWriter  │ │
│ • listSessions()  │  │                  │  │ │  • HEVC codec   │ │
│ • deleteSession() │  │                  │  │ │  • 4K60 30Mbps  │ │
│                   │  │                  │  │ └─────────────────┘ │
└───────────────────┘  └──────────────────┘  │ ┌─────────────────┐ │
                                              │ │  DepthWriter    │ │
                                              │ │  Binary I/O     │ │
                                              │ │  • Float32      │ │
                                              │ │  • 256×192      │ │
                                              │ └─────────────────┘ │
                                              │ ┌─────────────────┐ │
                                              │ │ ConfidenceWriter│ │
                                              │ │  Binary I/O     │ │
                                              │ │  • UInt8        │ │
                                              │ │  • 256×192      │ │
                                              │ └─────────────────┘ │
                                              │ ┌─────────────────┐ │
                                              │ │  PoseWriter     │ │
                                              │ │  Text I/O       │ │
                                              │ │  • JSONL format │ │
                                              │ │  • 4×4 matrices │ │
                                              │ └─────────────────┘ │
                                              └──────────────────────┘
```

## Data Flow

```
┌────────────┐
│  ARFrame   │  Every frame from ARSession (60 fps)
└─────┬──────┘
      │
      ▼
┌──────────────────────────────────────────────────────────┐
│ session(_:didUpdate:frame)                               │
│ • Extract pixel buffer (RGB)                             │
│ • Extract depth map (Float32)                            │
│ • Extract confidence map (UInt8)                         │
│ • Extract camera transform (4×4)                         │
│ • Extract intrinsics (3×3)                               │
│ • Extract timestamp                                      │
└───────────────────────┬──────────────────────────────────┘
                        │
                        ▼
              ┌─────────────────┐
              │   FrameData     │  Created on frameQueue
              │                 │
              │ • frameIndex    │
              │ • timestamp     │
              │ • pixelBuffer   │
              │ • depthMap      │
              │ • confidenceMap │
              │ • cameraTransform│
              │ • intrinsics    │
              │ • trackingState │
              └────────┬────────┘
                       │
                       ▼
        ┌──────────────┴──────────────┐
        │   Written on ioQueue        │
        │   (background thread)       │
        └──────────────┬──────────────┘
                       │
        ┌──────────────┼──────────────┬──────────────┐
        │              │              │              │
        ▼              ▼              ▼              ▼
┌──────────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐
│ rgb.mov      │ │depth/*.bin│ │conf/*.bin│ │poses.jsonl│
│              │ │           │ │          │ │          │
│ Frame N      │ │ 000N.bin  │ │ 000N.bin │ │ Line N   │
│ @ timestamp  │ │ @ frame N │ │ @ frame N│ │ @ frame N│
└──────────────┘ └──────────┘ └──────────┘ └──────────┘
```

## Thread Model

```
┌─────────────────────────────────────────────────────────────┐
│                       Main Thread                            │
│  • UI updates                                                │
│  • SwiftUI view updates                                      │
│  • @Published property changes                               │
│  • Button actions                                            │
└───────────────┬──────────────────────────────────────────────┘
                │
                │ Dispatch to background
                ▼
┌─────────────────────────────────────────────────────────────┐
│               Constants.frameQueue                           │
│  • Process ARFrame                                           │
│  • Create FrameData struct                                   │
│  • Lightweight processing                                    │
└───────────────┬──────────────────────────────────────────────┘
                │
                │ Dispatch to I/O queue
                ▼
┌─────────────────────────────────────────────────────────────┐
│               Constants.ioQueue                              │
│  • Write video frames                                        │
│  • Write depth/confidence files                              │
│  • Write pose lines                                          │
│  • Disk I/O operations                                       │
└─────────────────────────────────────────────────────────────┘
```

## File System Structure

```
Documents/
└── sessions/
    └── session_20251229_143022/
        ├── rgb.mov                    ◄── RGBWriter
        │
        ├── depth/                     ◄── DepthWriter
        │   ├── 000000.bin (Float32, 256×192)
        │   ├── 000001.bin
        │   └── ...
        │
        ├── confidence/                ◄── ConfidenceWriter
        │   ├── 000000.bin (UInt8, 256×192)
        │   ├── 000001.bin
        │   └── ...
        │
        ├── poses.jsonl               ◄── PoseWriter
        │   (one JSON object per line)
        │
        ├── intrinsics.json           ◄── SessionManager
        │   (camera calibration)
        │
        ├── metadata.json             ◄── SessionManager
        │   (session info)
        │
        └── worldmap.arexperience     ◄── SessionManager
            (ARWorldMap archive)
```

## Component Dependencies

```
┌─────────────────┐
│ ScanspaceApp    │  App entry point
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  ContentView    │  Root view
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  CaptureView    │  Main UI
└────────┬────────┘
         │
         ├───► ARViewContainer (UIViewRepresentable)
         │
         ├───► RecordButton
         │
         ├───► StatusOverlay
         │
         └───► SessionBrowserView
                  │
                  └───► SessionRow
                  │
                  └───► ShareSheet

All Views Depend On:
         │
         ▼
┌─────────────────┐
│ CaptureManager  │  @StateObject
└────────┬────────┘
         │
         ├───► SessionManager
         │
         ├───► RGBWriter
         │
         ├───► DepthWriter
         │
         ├───► ConfidenceWriter
         │
         └───► PoseWriter

All Components Use:
         │
         ▼
┌─────────────────┐
│    Models       │  Data structures
│  • FrameData    │
│  • CaptureSession│
│  • PoseData     │
│  • CameraIntrinsics│
└─────────────────┘
         │
         ▼
┌─────────────────┐
│   Utilities     │  Shared code
│  • Constants    │
│  • Extensions   │
└─────────────────┘
```

## State Flow

```
App Launch
    │
    ▼
┌──────────────────────┐
│ CaptureView appears  │
│ • Create CaptureManager
│ • Call startARSession()
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│ AR Session Running   │
│ • Tracking state updates
│ • UI shows status
│ • Record button enabled
└──────────┬───────────┘
           │
           ▼ User taps record
┌──────────────────────┐
│ startRecording()     │
│ • Create session dir
│ • Initialize writers
│ • Start accepting frames
└──────────┬───────────┘
           │
           ▼ ARSession fires delegate
┌──────────────────────┐
│ Frame capture loop   │
│ • 60 times per second
│ • Write all formats
│ • Increment counter
└──────────┬───────────┘
           │
           ▼ User taps stop
┌──────────────────────┐
│ stopRecording()      │
│ • Finish all writers
│ • Write metadata
│ • Export world map
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│ Session complete     │
│ • Available in browser
│ • Can export/delete
└──────────────────────┘
```

## Error Handling Flow

```
┌─────────────────────┐
│  Error Occurs       │
│  • Writer fails     │
│  • AR interruption  │
│  • File system error│
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ Propagate Error     │
│ • throw or Result   │
│ • Log to console    │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ Update UI State     │
│ • Set errorMessage  │
│ • Trigger @Published│
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ Show Alert          │
│ • .alert modifier   │
│ • User dismisses    │
└─────────────────────┘
```

## Performance Characteristics

```
Component           Thread          Frequency    Impact
─────────────────────────────────────────────────────────
UI Updates          Main            60 fps       Low
ARFrame Capture     Delegate        60 fps       Medium
Frame Processing    frameQueue      60 fps       Medium
Video Writing       ioQueue         60 fps       High
Depth Writing       ioQueue         60 fps       Medium
Confidence Writing  ioQueue         60 fps       Low
Pose Writing        ioQueue         60 fps       Low
Disk Usage Update   Main            1 Hz         Low
Duration Update     Main            10 Hz        Low
```

## Memory Usage

```
Component               Memory Usage
─────────────────────────────────────
RGB Frame Buffer       ~32 MB (4K BGRA)
Depth Buffer          ~200 KB (256×192 Float32)
Confidence Buffer     ~50 KB (256×192 UInt8)
AR Session Overhead   ~50 MB
Video Encoder Buffer  ~100 MB
Writer Buffers        ~10 MB
UI Assets             ~5 MB
─────────────────────────────────────
Total Peak Usage      ~400 MB
```

---

**Architecture Type**: MVVM (Model-View-ViewModel)  
**Concurrency Model**: Swift Concurrency (async/await) + GCD  
**UI Framework**: SwiftUI  
**AR Framework**: ARKit  
**Video Encoding**: AVFoundation  
**File I/O**: Foundation  
**Threading**: Dispatch Queues  
**State Management**: Combine (@Published)
