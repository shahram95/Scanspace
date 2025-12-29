//
//  ConfidenceWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import CoreVideo

/// Writes confidence maps as raw UInt8 binary files
final class ConfidenceWriter: DataWriter {
    private var confidenceDirectoryURL: URL?
    private var isWriting = false
    private let writeLock = NSLock()
    private(set) var skippedFrameCount: Int = 0
    
    func startWriting(to sessionURL: URL) throws {
        let confidenceURL = sessionURL.appendingPathComponent(Constants.confidenceDirectory)
        
        // Create confidence directory
        try FileManager.default.createDirectory(at: confidenceURL, withIntermediateDirectories: true)
        
        self.confidenceDirectoryURL = confidenceURL
        self.isWriting = true
    }
    
    func writeFrame(_ frameData: FrameData) throws {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        guard isWriting, let confidenceDirectoryURL = confidenceDirectoryURL else {
            throw WriterError.notReady
        }
        
        guard let confidenceMap = frameData.confidenceMap else {
            skippedFrameCount += 1
            return // Skip frames without confidence data
        }
        
        // Generate filename with zero-padded frame index
        let filename = String(format: "%06d.bin", frameData.frameIndex)
        let fileURL = confidenceDirectoryURL.appendingPathComponent(filename)
        
        // Lock the pixel buffer
        CVPixelBufferLockBaseAddress(confidenceMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(confidenceMap, .readOnly) }
        
        guard let baseAddress = CVPixelBufferGetBaseAddress(confidenceMap) else {
            throw WriterError.invalidData
        }
        
        let height = CVPixelBufferGetHeight(confidenceMap)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(confidenceMap)
        
        // Copy confidence data (UInt8 format)
        let dataSize = bytesPerRow * height
        let data = Data(bytes: baseAddress, count: dataSize)
        
        // Write to disk on background queue
        try data.write(to: fileURL, options: .atomic)
    }
    
    func finishWriting(completion: @escaping (Result<Void, Error>) -> Void) {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        isWriting = false
        
        if skippedFrameCount > 0 {
            print("⚠️ ConfidenceWriter: Skipped \(skippedFrameCount) frames")
        }
        
        confidenceDirectoryURL = nil
        completion(.success(()))
    }
    
    func cancel() {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        isWriting = false
        confidenceDirectoryURL = nil
    }
}
