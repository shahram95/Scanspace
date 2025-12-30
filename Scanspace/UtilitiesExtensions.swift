//
//  Extensions.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import ARKit

extension Date {
    /// Format date for session name
    func sessionString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = Constants.sessionDateFormat
        return formatter.string(from: self)
    }
    
    /// ISO 8601 formatted string
    func iso8601String() -> String {
        let formatter = ISO8601DateFormatter()
        return formatter.string(from: self)
    }
}

extension TimeInterval {
    /// Format duration as MM:SS
    func formattedDuration() -> String {
        let minutes = Int(self) / 60
        let seconds = Int(self) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

extension URL {
    /// Get file size in bytes
    var fileSize: Int64? {
        let values = try? resourceValues(forKeys: [.fileSizeKey])
        return values?.fileSize.map { Int64($0) }
    }
    
    /// Get directory size recursively
    var directorySize: Int64? {
        guard let enumerator = FileManager.default.enumerator(
            at: self,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        
        var totalSize: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let size = fileURL.fileSize {
                totalSize += size
            }
        }
        return totalSize
    }
}

extension Int64 {
    /// Format bytes as human-readable string
    func formattedBytes() -> String {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var size = Double(self)
        var unitIndex = 0
        
        while size >= 1024 && unitIndex < units.count - 1 {
            size /= 1024
            unitIndex += 1
        }
        
        if unitIndex == 0 {
            return "\(Int(size)) \(units[unitIndex])"
        } else {
            return String(format: "%.1f %@", size, units[unitIndex])
        }
    }
}

extension CVPixelBuffer {
    /// Copy pixel buffer data to Data
    func toData() -> Data? {
        CVPixelBufferLockBaseAddress(self, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(self, .readOnly) }
        
        guard let baseAddress = CVPixelBufferGetBaseAddress(self) else {
            return nil
        }
        
        let _ = CVPixelBufferGetWidth(self)
        let height = CVPixelBufferGetHeight(self)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(self)
        
        // Calculate total data size
        let dataSize = bytesPerRow * height
        
        return Data(bytes: baseAddress, count: dataSize)
    }
}

extension ARCamera.TrackingState {
    /// Human-readable tracking state
    var displayString: String {
        switch self {
        case .normal:
            return "Normal"
        case .limited(let reason):
            switch reason {
            case .initializing:
                return "Initializing"
            case .relocalizing:
                return "Relocalizing"
            case .excessiveMotion:
                return "Excessive Motion"
            case .insufficientFeatures:
                return "Insufficient Features"
            @unknown default:
                return "Limited"
            }
        case .notAvailable:
            return "Not Available"
        }
    }
    
    /// Whether tracking is good enough for capture
    /// Returns true for normal tracking, and limited states that can still produce usable data
    var isGoodForCapture: Bool {
        switch self {
        case .normal:
            return true
        case .limited(let reason):
            // Allow capture during initialization (tracking will improve)
            // and relocalizing (temporary state)
            switch reason {
            case .initializing, .relocalizing:
                return true
            case .excessiveMotion, .insufficientFeatures:
                return false
            @unknown default:
                return false
            }
        case .notAvailable:
            return false
        }
    }
}

// MARK: - Frame Sync Tracking

/// Tracks frame synchronization metrics across all writers
struct FrameSyncMetrics {
    var totalFrames: Int = 0
    var skippedRGBFrames: Int = 0
    var skippedDepthFrames: Int = 0
    var skippedConfidenceFrames: Int = 0
    var failedWrites: Int = 0
    
    /// Calculate sync health percentage (FIXED: was using totalFrames * 3)
    var syncHealthPercentage: Double {
        guard totalFrames > 0 else { return 100.0 }
        let totalSkipped = skippedRGBFrames + skippedDepthFrames + skippedConfidenceFrames
        // FIXED: Denominator should be totalFrames, not totalFrames * 3
        // 10 skipped out of 100 frames = 90% health, not 96.7%
        return (1.0 - Double(totalSkipped) / Double(totalFrames)) * 100.0
    }
    
    var hasSignificantDrift: Bool {
        syncHealthPercentage < 95.0
    }
}

// MARK: - Background Task Support

extension TimeInterval {
    /// Convert TimeInterval to seconds rounded to 2 decimal places
    var seconds: Double {
        (self * 100).rounded() / 100
    }
}

