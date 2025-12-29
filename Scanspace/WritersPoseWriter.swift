//
//  PoseWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation

/// Writes camera poses as JSONL (JSON Lines) format
final class PoseWriter: DataWriter {
    private var fileHandle: FileHandle?
    private var isWriting = false
    private let encoder = JSONEncoder()
    private let writeLock = NSLock()
    
    // Note: Pose data never skips frames (always has camera transform)
    // This property exists for DataWriter protocol conformance
    private(set) var skippedFrameCount: Int = 0
    
    func startWriting(to sessionURL: URL) throws {
        let posesURL = sessionURL.appendingPathComponent(Constants.posesFileName)
        
        // Create empty file
        FileManager.default.createFile(atPath: posesURL.path, contents: nil)
        
        // Open file handle for writing
        guard let fileHandle = try? FileHandle(forWritingTo: posesURL) else {
            throw WriterError.fileSystemError("Failed to open poses file")
        }
        
        self.fileHandle = fileHandle
        self.isWriting = true
    }
    
    func writeFrame(_ frameData: FrameData) throws {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        guard isWriting, let fileHandle = fileHandle else {
            throw WriterError.notReady
        }
        
        // Create pose data
        let poseData = PoseData(
            frameIndex: frameData.frameIndex,
            timestamp: frameData.timestamp,
            transform: frameData.cameraTransform,
            trackingState: frameData.trackingState
        )
        
        // Encode to JSON
        let jsonData = try encoder.encode(poseData)
        
        // Seek to end before writing (critical fix for data integrity)
        if #available(iOS 13.4, *) {
            try fileHandle.seekToEnd()
        } else {
            fileHandle.seekToEndOfFile()
        }
        
        // Write JSON line
        if #available(iOS 13.4, *) {
            try fileHandle.write(contentsOf: jsonData)
            try fileHandle.write(contentsOf: Data([0x0A])) // Newline
            
            // CRITICAL: Sync to disk after each write for durability
            // Pose data is critical - worth the performance cost
            try fileHandle.synchronize()
        } else {
            fileHandle.write(jsonData)
            fileHandle.write(Data([0x0A])) // Newline
            fileHandle.synchronizeFile()
        }
    }
    
    func finishWriting(completion: @escaping (Result<Void, Error>) -> Void) {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        if skippedFrameCount > 0 {
            print("⚠️ PoseWriter: Skipped \(skippedFrameCount) frames")
        }
        
        do {
            if #available(iOS 13.4, *) {
                try fileHandle?.synchronize()
                try fileHandle?.close()
            } else {
                fileHandle?.synchronizeFile()
                fileHandle?.closeFile()
            }
            fileHandle = nil
            isWriting = false
            completion(.success(()))
        } catch {
            completion(.failure(error))
        }
    }
    
    func cancel() {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        if #available(iOS 13.4, *) {
            try? fileHandle?.close()
        } else {
            fileHandle?.closeFile()
        }
        fileHandle = nil
        isWriting = false
    }
}
