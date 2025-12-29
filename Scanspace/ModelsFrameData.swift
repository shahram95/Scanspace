//
//  FrameData.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import ARKit
import Foundation

/// Captured data from a single ARFrame
struct FrameData {
    let frameIndex: Int
    let timestamp: TimeInterval
    let pixelBuffer: CVPixelBuffer
    let depthMap: CVPixelBuffer?
    let confidenceMap: CVPixelBuffer?
    let cameraTransform: simd_float4x4
    let intrinsics: simd_float3x3
    let trackingState: ARCamera.TrackingState
    let imageResolution: CGSize
}

/// Camera intrinsics for reconstruction
struct CameraIntrinsics: Codable {
    let fx: Float
    let fy: Float
    let cx: Float
    let cy: Float
    let rgbWidth: Int
    let rgbHeight: Int
    let depthWidth: Int
    let depthHeight: Int
    
    init(from camera: ARCamera, depthSize: CGSize) {
        let intrinsics = camera.intrinsics
        self.fx = intrinsics[0, 0]
        self.fy = intrinsics[1, 1]
        self.cx = intrinsics[2, 0]
        self.cy = intrinsics[2, 1]
        self.rgbWidth = Int(camera.imageResolution.width)
        self.rgbHeight = Int(camera.imageResolution.height)
        self.depthWidth = Int(depthSize.width)
        self.depthHeight = Int(depthSize.height)
    }
}

/// Pose data for a single frame
struct PoseData: Codable {
    let frame: Int
    let timestamp: Double
    let transform: [Float] // 16 elements, row-major 4x4 matrix
    let trackingState: String
    
    init(frameIndex: Int, timestamp: TimeInterval, transform: simd_float4x4, trackingState: ARCamera.TrackingState) {
        self.frame = frameIndex
        self.timestamp = timestamp
        
        // Convert 4x4 matrix to flat array (row-major)
        self.transform = [
            transform[0, 0], transform[0, 1], transform[0, 2], transform[0, 3],
            transform[1, 0], transform[1, 1], transform[1, 2], transform[1, 3],
            transform[2, 0], transform[2, 1], transform[2, 2], transform[2, 3],
            transform[3, 0], transform[3, 1], transform[3, 2], transform[3, 3]
        ]
        
        switch trackingState {
        case .normal:
            self.trackingState = "normal"
        case .limited(let reason):
            switch reason {
            case .initializing:
                self.trackingState = "limited_initializing"
            case .relocalizing:
                self.trackingState = "limited_relocalizing"
            case .excessiveMotion:
                self.trackingState = "limited_excessive_motion"
            case .insufficientFeatures:
                self.trackingState = "limited_insufficient_features"
            @unknown default:
                self.trackingState = "limited_unknown"
            }
        case .notAvailable:
            self.trackingState = "not_available"
        }
    }
}
