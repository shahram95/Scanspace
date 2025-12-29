# 📊 Scanspace Data Format Reference

Complete reference for all output files from Scanspace captures.

## 📁 Directory Structure

```
sessions/
└── session_20251229_143022/
    ├── rgb.mov                 # Video file (HEVC)
    ├── depth/                  # Depth maps directory
    │   ├── 000000.bin
    │   ├── 000001.bin
    │   └── ...
    ├── confidence/             # Confidence maps directory
    │   ├── 000000.bin
    │   ├── 000001.bin
    │   └── ...
    ├── poses.jsonl             # Camera poses (text)
    ├── intrinsics.json         # Camera calibration (text)
    ├── metadata.json           # Session info (text)
    └── worldmap.arexperience   # ARWorldMap (binary)
```

---

## 1️⃣ RGB Video (`rgb.mov`)

**Format**: QuickTime Movie (MOV container)  
**Codec**: HEVC (H.265)  
**Resolution**: 3840×2160 (4K)  
**Frame Rate**: 60 fps  
**Color Space**: sRGB  
**Bitrate**: ~50 Mbps

### Reading with Python (opencv-python)
```python
import cv2

cap = cv2.VideoCapture('rgb.mov')
while cap.isOpened():
    ret, frame = cap.read()
    if not ret:
        break
    # frame is numpy array (2160, 3840, 3) BGR
    print(frame.shape)
cap.release()
```

### Reading with Python (imageio)
```python
import imageio.v3 as iio

for frame_idx, frame in enumerate(iio.imiter('rgb.mov')):
    # frame is numpy array (2160, 3840, 3) RGB
    print(f"Frame {frame_idx}: {frame.shape}")
```

---

## 2️⃣ Depth Maps (`depth/*.bin`)

**Format**: Raw binary  
**Data Type**: Float32 (4 bytes per pixel)  
**Dimensions**: 256 × 192 pixels  
**Byte Order**: Little-endian  
**Units**: Meters  
**File Size**: 196,608 bytes per frame

### Structure
```
[row 0: pixel_0, pixel_1, ..., pixel_255]
[row 1: pixel_0, pixel_1, ..., pixel_255]
...
[row 191: pixel_0, pixel_1, ..., pixel_255]
```

### Reading with Python
```python
import numpy as np

# Read single depth frame
depth = np.fromfile('depth/000000.bin', dtype=np.float32)
depth = depth.reshape((192, 256))

print(f"Depth shape: {depth.shape}")
print(f"Min depth: {depth.min():.3f}m")
print(f"Max depth: {depth.max():.3f}m")
print(f"Mean depth: {depth.mean():.3f}m")
```

### Reading all frames
```python
import numpy as np
from pathlib import Path

depth_dir = Path('depth')
depth_frames = []

for bin_file in sorted(depth_dir.glob('*.bin')):
    depth = np.fromfile(bin_file, dtype=np.float32)
    depth = depth.reshape((192, 256))
    depth_frames.append(depth)

depth_array = np.stack(depth_frames, axis=0)
print(f"Total depth frames: {depth_array.shape}")  # (N, 192, 256)
```

### Visualization
```python
import matplotlib.pyplot as plt

depth = np.fromfile('depth/000000.bin', dtype=np.float32).reshape((192, 256))

plt.figure(figsize=(12, 8))
plt.imshow(depth, cmap='turbo', vmin=0, vmax=5)
plt.colorbar(label='Depth (meters)')
plt.title('LiDAR Depth Map')
plt.show()
```

---

## 3️⃣ Confidence Maps (`confidence/*.bin`)

**Format**: Raw binary  
**Data Type**: UInt8 (1 byte per pixel)  
**Dimensions**: 256 × 192 pixels  
**Values**: 0 (low), 1 (medium), 2 (high)  
**File Size**: 49,152 bytes per frame

### Confidence Values
- **0**: Low confidence - unreliable depth
- **1**: Medium confidence - moderate reliability
- **2**: High confidence - reliable depth

### Reading with Python
```python
import numpy as np

# Read confidence map
confidence = np.fromfile('confidence/000000.bin', dtype=np.uint8)
confidence = confidence.reshape((192, 256))

print(f"Confidence shape: {confidence.shape}")
print(f"High confidence pixels: {(confidence == 2).sum()}")
print(f"Medium confidence pixels: {(confidence == 1).sum()}")
print(f"Low confidence pixels: {(confidence == 0).sum()}")
```

### Filtering Depth by Confidence
```python
import numpy as np

depth = np.fromfile('depth/000000.bin', dtype=np.float32).reshape((192, 256))
confidence = np.fromfile('confidence/000000.bin', dtype=np.uint8).reshape((192, 256))

# Keep only high-confidence depth values
high_conf_mask = confidence == 2
filtered_depth = np.where(high_conf_mask, depth, np.nan)

print(f"High confidence pixels: {high_conf_mask.sum()} / {depth.size}")
print(f"Valid depth values: {(~np.isnan(filtered_depth)).sum()}")
```

---

## 4️⃣ Camera Poses (`poses.jsonl`)

**Format**: JSON Lines (one JSON object per line)  
**Encoding**: UTF-8 text  
**Frame Sync**: Line number = frame index

### JSON Schema
```json
{
  "frame": 0,
  "timestamp": 1234567890.123456,
  "transform": [
    1.0, 0.0, 0.0, 0.0,
    0.0, 1.0, 0.0, 0.0,
    0.0, 0.0, 1.0, 0.0,
    0.0, 0.0, 0.0, 1.0
  ],
  "tracking_state": "normal"
}
```

### Fields
- **frame**: Frame index (integer, 0-based)
- **timestamp**: ARFrame timestamp (seconds since device boot)
- **transform**: 4×4 transformation matrix (row-major, 16 floats)
  - Camera-to-world transform in ARKit coordinate system
  - Right-handed coordinate system: +X right, +Y up, +Z backward
- **tracking_state**: Tracking quality
  - `"normal"`: Good tracking
  - `"limited_*"`: Poor tracking (see variations below)
  - `"not_available"`: No tracking

### Tracking State Values
- `"normal"`: Normal tracking
- `"limited_initializing"`: ARKit is initializing
- `"limited_relocalizing"`: Recovering from tracking loss
- `"limited_excessive_motion"`: Moving too fast
- `"limited_insufficient_features"`: Scene lacks features
- `"not_available"`: Tracking unavailable

### Reading with Python
```python
import json
import numpy as np

poses = []
timestamps = []
tracking_states = []

with open('poses.jsonl', 'r') as f:
    for line in f:
        pose_data = json.loads(line)
        
        # Extract frame info
        frame_idx = pose_data['frame']
        timestamp = pose_data['timestamp']
        tracking_state = pose_data['tracking_state']
        
        # Reshape transform to 4x4 matrix
        transform = np.array(pose_data['transform'], dtype=np.float32)
        transform = transform.reshape((4, 4))
        
        poses.append(transform)
        timestamps.append(timestamp)
        tracking_states.append(tracking_state)

poses = np.stack(poses, axis=0)  # Shape: (N, 4, 4)
timestamps = np.array(timestamps)

print(f"Total poses: {len(poses)}")
print(f"First transform:\n{poses[0]}")
```

### Extracting Camera Position
```python
import numpy as np

# Camera position is last column of transform matrix
def get_camera_position(transform):
    return transform[:3, 3]

# Read all poses and extract positions
positions = []
with open('poses.jsonl', 'r') as f:
    for line in f:
        pose_data = json.loads(line)
        transform = np.array(pose_data['transform']).reshape(4, 4)
        position = get_camera_position(transform)
        positions.append(position)

positions = np.array(positions)
print(f"Camera trajectory shape: {positions.shape}")  # (N, 3)
```

### Converting to OpenCV/OpenGL Conventions
```python
# ARKit uses right-handed: +X right, +Y up, +Z backward
# OpenCV uses right-handed: +X right, +Y down, +Z forward

def arkit_to_opencv(transform):
    """Convert ARKit transform to OpenCV convention"""
    # Flip Y and Z axes
    conversion = np.array([
        [1, 0, 0, 0],
        [0, -1, 0, 0],
        [0, 0, -1, 0],
        [0, 0, 0, 1]
    ])
    return transform @ conversion

# Example
arkit_transform = np.array(pose_data['transform']).reshape(4, 4)
opencv_transform = arkit_to_opencv(arkit_transform)
```

---

## 5️⃣ Camera Intrinsics (`intrinsics.json`)

**Format**: JSON  
**Purpose**: Camera calibration for 3D reconstruction

### JSON Schema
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

### Fields
- **fx, fy**: Focal lengths (pixels)
- **cx, cy**: Principal point (pixels)
- **rgbWidth, rgbHeight**: RGB resolution
- **depthWidth, depthHeight**: Depth resolution

### Camera Matrix (K)
```python
import json
import numpy as np

with open('intrinsics.json', 'r') as f:
    intrinsics = json.load(f)

# Build camera intrinsic matrix (3x3)
K = np.array([
    [intrinsics['fx'], 0, intrinsics['cx']],
    [0, intrinsics['fy'], intrinsics['cy']],
    [0, 0, 1]
])

print(f"Camera matrix K:\n{K}")
```

### Projecting 3D Points
```python
def project_point(point_3d, K, transform):
    """
    Project 3D world point to 2D image coordinates
    
    Args:
        point_3d: (3,) world point [x, y, z]
        K: (3, 3) camera intrinsic matrix
        transform: (4, 4) camera-to-world transform
    
    Returns:
        (2,) image coordinates [u, v]
    """
    # Convert world point to homogeneous
    point_h = np.append(point_3d, 1)
    
    # Transform to camera space (world-to-camera)
    transform_inv = np.linalg.inv(transform)
    point_cam = transform_inv @ point_h
    
    # Project to image plane
    point_2d_h = K @ point_cam[:3]
    point_2d = point_2d_h[:2] / point_2d_h[2]
    
    return point_2d
```

---

## 6️⃣ Session Metadata (`metadata.json`)

**Format**: JSON  
**Purpose**: Session information and settings

### JSON Schema
```json
{
  "device": "iPhone15,3",
  "duration": 10.5,
  "endDate": "2025-12-29T14:30:35Z",
  "frameCount": 630,
  "osVersion": "17.0.0",
  "sessionId": "550e8400-e29b-41d4-a716-446655440000",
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

### Reading with Python
```python
import json
from datetime import datetime

with open('metadata.json', 'r') as f:
    metadata = json.load(f)

print(f"Session ID: {metadata['sessionId']}")
print(f"Device: {metadata['device']}")
print(f"Duration: {metadata['duration']:.2f}s")
print(f"Frame count: {metadata['frameCount']}")
print(f"FPS: {metadata['frameCount'] / metadata['duration']:.2f}")

# Parse dates
start = datetime.fromisoformat(metadata['startDate'].replace('Z', '+00:00'))
end = datetime.fromisoformat(metadata['endDate'].replace('Z', '+00:00'))
print(f"Captured: {start} to {end}")
```

---

## 7️⃣ ARWorldMap (`worldmap.arexperience`)

**Format**: NSKeyedArchiver binary (Apple proprietary)  
**Purpose**: ARKit world reconstruction for relocalization  
**Platform**: iOS/macOS only

### Reading (Swift/Objective-C Only)
```swift
import ARKit

let url = URL(fileURLWithPath: "worldmap.arexperience")
let data = try Data(contentsOf: url)
let worldMap = try NSKeyedUnarchiver.unarchivedObject(
    ofClass: ARWorldMap.self,
    from: data
)
print("World map anchors: \(worldMap?.anchors.count ?? 0)")
```

**Note**: ARWorldMap is not accessible from Python/C++. It's only for relocalization within ARKit.

---

## 🔄 Complete Processing Pipeline Example

### Python Script to Load Everything
```python
import json
import numpy as np
import cv2
from pathlib import Path

class ScanspaceSession:
    def __init__(self, session_path):
        self.path = Path(session_path)
        
        # Load metadata
        with open(self.path / 'metadata.json') as f:
            self.metadata = json.load(f)
        
        # Load intrinsics
        with open(self.path / 'intrinsics.json') as f:
            intrinsics_data = json.load(f)
            self.K = np.array([
                [intrinsics_data['fx'], 0, intrinsics_data['cx']],
                [0, intrinsics_data['fy'], intrinsics_data['cy']],
                [0, 0, 1]
            ])
        
        # Load poses
        self.poses = []
        self.timestamps = []
        with open(self.path / 'poses.jsonl') as f:
            for line in f:
                pose_data = json.loads(line)
                transform = np.array(pose_data['transform']).reshape(4, 4)
                self.poses.append(transform)
                self.timestamps.append(pose_data['timestamp'])
        
        self.poses = np.stack(self.poses)
        self.timestamps = np.array(self.timestamps)
        
        # Video
        self.video_path = str(self.path / 'rgb.mov')
        self.video = cv2.VideoCapture(self.video_path)
        
        # Depth/confidence paths
        self.depth_dir = self.path / 'depth'
        self.confidence_dir = self.path / 'confidence'
    
    def get_frame(self, frame_idx):
        """Get RGB, depth, confidence, and pose for a frame"""
        # RGB
        self.video.set(cv2.CAP_PROP_POS_FRAMES, frame_idx)
        ret, rgb = self.video.read()
        
        # Depth
        depth_file = self.depth_dir / f"{frame_idx:06d}.bin"
        depth = np.fromfile(depth_file, dtype=np.float32).reshape(192, 256)
        
        # Confidence
        conf_file = self.confidence_dir / f"{frame_idx:06d}.bin"
        confidence = np.fromfile(conf_file, dtype=np.uint8).reshape(192, 256)
        
        # Pose
        pose = self.poses[frame_idx]
        timestamp = self.timestamps[frame_idx]
        
        return {
            'rgb': rgb,
            'depth': depth,
            'confidence': confidence,
            'pose': pose,
            'timestamp': timestamp
        }
    
    def __len__(self):
        return len(self.poses)
    
    def __del__(self):
        if hasattr(self, 'video'):
            self.video.release()

# Usage
session = ScanspaceSession('sessions/session_20251229_143022')
print(f"Session has {len(session)} frames")

# Get first frame
frame_data = session.get_frame(0)
print(f"RGB shape: {frame_data['rgb'].shape}")
print(f"Depth shape: {frame_data['depth'].shape}")
print(f"Pose:\n{frame_data['pose']}")
```

---

## 📐 Coordinate Systems

### ARKit Coordinate System
- **Origin**: Device position at session start
- **X-axis**: Right (red)
- **Y-axis**: Up (green)
- **Z-axis**: Backward toward user (blue)
- **Units**: Meters
- **Handedness**: Right-handed

### Depth Map Coordinates
- **Origin**: Top-left corner
- **U-axis**: Right (column index)
- **V-axis**: Down (row index)
- **Values**: Distance from camera in meters

---

## 💾 Storage Estimates

| Component | Size per Frame | Size per Minute |
|-----------|---------------|-----------------|
| RGB (4K60) | ~170 KB | ~612 MB |
| Depth | 192 KB | ~691 MB |
| Confidence | 48 KB | ~173 MB |
| Pose | ~200 bytes | ~720 KB |
| **Total** | **~410 KB** | **~1.5 GB** |

**Note**: Actual sizes vary with scene complexity and compression.

---

## 🔗 Related Documentation

- [README.md](README.md) - Project overview
- [BUILD_CHECKLIST.md](BUILD_CHECKLIST.md) - Build instructions
- [INFO_PLIST_CONFIGURATION.md](INFO_PLIST_CONFIGURATION.md) - App configuration

---

**Version**: 1.0  
**Last Updated**: December 29, 2025
