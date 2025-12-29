//
//  CaptureSession.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation

/// Metadata for a capture session
struct CaptureSession: Identifiable, Codable {
    let id: UUID
    let sessionName: String
    let startDate: Date
    var endDate: Date?
    var frameCount: Int
    var duration: TimeInterval
    let deviceModel: String
    let osVersion: String
    
    // Cached disk usage (not persisted)
    var cachedDiskUsage: Int64?
    
    var directoryURL: URL {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL.appendingPathComponent("sessions").appendingPathComponent(sessionName)
    }
    
    init(sessionName: String) {
        self.id = UUID()
        self.sessionName = sessionName
        self.startDate = Date()
        self.endDate = nil
        self.frameCount = 0
        self.duration = 0
        self.cachedDiskUsage = nil
        
        // Get device information
        var systemInfo = utsname()
        uname(&systemInfo)
        let modelCode = withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                ptr in String(validatingUTF8: ptr)
            }
        }
        self.deviceModel = modelCode ?? "Unknown"
        self.osVersion = "\(ProcessInfo.processInfo.operatingSystemVersion.majorVersion).\(ProcessInfo.processInfo.operatingSystemVersion.minorVersion).\(ProcessInfo.processInfo.operatingSystemVersion.patchVersion)"
    }
    
    // Custom coding keys to exclude cachedDiskUsage from serialization
    enum CodingKeys: String, CodingKey {
        case id, sessionName, startDate, endDate, frameCount, duration, deviceModel, osVersion
    }
}

/// Session metadata written at end of capture
struct SessionMetadata: Codable {
    let sessionId: String
    let device: String
    let osVersion: String
    let startDate: String
    let endDate: String
    let duration: Double
    let frameCount: Int
    let settings: CaptureSettings
}

/// Capture settings
struct CaptureSettings: Codable {
    var videoCodec: String = "HEVC"
    var videoResolution: String = "4K"
    var videoFPS: Int = 60
    var depthResolution: String = "256x192"
    var depthFormat: String = "Float32"
    var confidenceFormat: String = "UInt8"
    var worldTrackingEnabled: Bool = true
    var sceneDepthEnabled: Bool = true
}
