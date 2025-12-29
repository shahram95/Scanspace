//
//  Constants.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation

enum Constants {
    /// Target video resolution
    static let targetVideoWidth: Int = 3840
    static let targetVideoHeight: Int = 2160
    static let targetFPS: Int = 60
    
    /// Depth map dimensions (ARKit's sceneDepth size)
    static let depthWidth: Int = 256
    static let depthHeight: Int = 192
    
    /// File names
    static let rgbVideoFileName = "rgb.mov"
    static let posesFileName = "poses.jsonl"
    static let intrinsicsFileName = "intrinsics.json"
    static let metadataFileName = "metadata.json"
    static let worldMapFileName = "worldmap.arexperience"
    
    /// Directory names
    static let sessionsDirectory = "sessions"
    static let depthDirectory = "depth"
    static let confidenceDirectory = "confidence"
    
    /// Date format for session names
    static let sessionDateFormat = "yyyyMMdd_HHmmss"
    
    /// Background queue for disk I/O
    static let ioQueue = DispatchQueue(label: "com.scanspace.io", qos: .userInitiated)
    
    /// Frame processing queue
    static let frameQueue = DispatchQueue(label: "com.scanspace.frames", qos: .userInitiated)
}
