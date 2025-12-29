//
//  ImprovedConfidenceWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import CoreVideo

/// Writes confidence maps with optional compression
final class ImprovedConfidenceWriter: DataWriter {
    private var confidenceDirectoryURL: URL?
    private var isWriting = false
    private var useCompression: Bool
    private let writeLock = NSLock()
    private(set) var skippedFrameCount: Int = 0
    private var metadataWritten = false
    
    // Compression stats
    private var totalOriginalSize: Int64 = 0
    private var totalCompressedSize: Int64 = 0
    
    init(useCompression: Bool = true) {
        self.useCompression = useCompression
    }
    
    func startWriting(to sessionURL: URL) throws {
        let confidenceURL = sessionURL.appendingPathComponent(Constants.confidenceDirectory)
        
        // Create confidence directory
        try FileManager.default.createDirectory(at: confidenceURL, withIntermediateDirectories: true)
        
        self.confidenceDirectoryURL = confidenceURL
        self.isWriting = true
        self.metadataWritten = false
        
        // Note: compression metadata will be written on first frame
        // when we have actual buffer dimensions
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
        
        // Write compression metadata on first frame (when we have actual dimensions)
        if useCompression && !metadataWritten {
            let metadataURL = confidenceDirectoryURL.appendingPathComponent("compression_info.json")
            
            // Get ACTUAL buffer dimensions (not hardcoded Constants)
            let width = CVPixelBufferGetWidth(confidenceMap)
            let height = CVPixelBufferGetHeight(confidenceMap)
            
            let metadata: [String: Any] = [
                "algorithm": "lzfse",
                "format": "uint8",
                "width": width,
                "height": height
            ]
            
            let jsonData = try JSONSerialization.data(withJSONObject: metadata)
            try jsonData.write(to: metadataURL)
            metadataWritten = true
            
            print("📝 Confidence metadata: \(width)x\(height) (actual buffer dimensions)")
        }
        
        // Generate filename with zero-padded frame index
        let fileExtension = useCompression ? "bin.lzfse" : "bin"
        let filename = String(format: "%06d.\(fileExtension)", frameData.frameIndex)
        let fileURL = confidenceDirectoryURL.appendingPathComponent(filename)
        
        // Extract confidence data
        let confidenceData = try extractConfidenceData(from: confidenceMap)
        
        // Compress if enabled
        let finalData: Data
        if useCompression, let compressed = confidenceData.compressed(using: .lzfse) {
            finalData = compressed
            totalOriginalSize += Int64(confidenceData.count)
            totalCompressedSize += Int64(compressed.count)
        } else {
            finalData = confidenceData
        }
        
        // Write to disk
        do {
            try finalData.write(to: fileURL, options: .atomic)
        } catch {
            print("❌ ConfidenceWriter: Failed to write frame \(frameData.frameIndex): \(error)")
            throw WriterError.fileSystemError(error.localizedDescription)
        }
    }
    
    func finishWriting(completion: @escaping (Result<Void, Error>) -> Void) {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        isWriting = false
        
        // Log compression statistics
        if useCompression && totalOriginalSize > 0 {
            let ratio = CompressionUtility.compressionRatio(
                original: Int(totalOriginalSize),
                compressed: Int(totalCompressedSize)
            )
            let saved = totalOriginalSize - totalCompressedSize
            
            print("📊 Confidence Compression Stats:")
            print("   Original: \(totalOriginalSize.formattedBytes())")
            print("   Compressed: \(totalCompressedSize.formattedBytes())")
            print("   Saved: \(saved.formattedBytes()) (\(CompressionUtility.formatCompressionRatio(ratio)))")
        }
        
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
    
    // MARK: - Helper Methods
    
    private func extractConfidenceData(from confidenceMap: CVPixelBuffer) throws -> Data {
        CVPixelBufferLockBaseAddress(confidenceMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(confidenceMap, .readOnly) }
        
        guard let baseAddress = CVPixelBufferGetBaseAddress(confidenceMap) else {
            throw WriterError.invalidData
        }
        
        // Validate dimensions are reasonable (ARKit typically uses 256x192)
        let width = CVPixelBufferGetWidth(confidenceMap)
        let height = CVPixelBufferGetHeight(confidenceMap)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(confidenceMap)
        
        // Sanity check: dimensions should be positive and reasonable
        guard width > 0 && height > 0 && width <= 4096 && height <= 4096 else {
            throw WriterError.invalidData
        }
        
        // Validate bytes per row (should be >= width for UInt8 format)
        guard bytesPerRow >= width else {
            throw WriterError.encodingError("Invalid bytesPerRow (\(bytesPerRow)) for width (\(width))")
        }
        
        // Copy confidence data (UInt8 format)
        let dataSize = bytesPerRow * height
        return Data(bytes: baseAddress, count: dataSize)
    }
    
    /// Get current compression ratio
    var compressionRatio: Double? {
        guard totalOriginalSize > 0 else { return nil }
        return CompressionUtility.compressionRatio(
            original: Int(totalOriginalSize),
            compressed: Int(totalCompressedSize)
        )
    }
}
