//
//  DataWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import AVFoundation

/// Protocol for all data writers
protocol DataWriter {
    /// Start writing to the specified session directory
    func startWriting(to sessionURL: URL) throws
    
    /// Write a frame of data
    func writeFrame(_ frameData: FrameData) throws
    
    /// Finish writing and clean up resources
    func finishWriting(completion: @escaping (Result<Void, Error>) -> Void)
    
    /// Cancel writing and clean up
    func cancel()
    
    /// Get the number of skipped frames (for sync tracking)
    var skippedFrameCount: Int { get }
}

// Default implementation
extension DataWriter {
    var skippedFrameCount: Int { 0 }
}

/// Errors that can occur during writing
enum WriterError: LocalizedError {
    case notReady
    case invalidData
    case fileSystemError(String)
    case encodingError(String)
    
    var errorDescription: String? {
        switch self {
        case .notReady:
            return "Writer is not ready"
        case .invalidData:
            return "Invalid data provided"
        case .fileSystemError(let message):
            return "File system error: \(message)"
        case .encodingError(let message):
            return "Encoding error: \(message)"
        }
    }
}
