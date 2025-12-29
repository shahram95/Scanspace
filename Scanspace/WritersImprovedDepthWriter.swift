//
//  ImprovedDepthWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import CoreVideo

/// Writes depth maps with optional compression
final class ImprovedDepthWriter: DataWriter {
    private var depthDirectoryURL: URL?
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
        let depthURL = sessionURL.appendingPathComponent(Constants.depthDirectory)
        
        // Create depth directory
        try FileManager.default.createDirectory(at: depthURL, withIntermediateDirectories: true)
        
        self.depthDirectoryURL = depthURL
        self.isWriting = true
        self.metadataWritten = false
        
        // Note: compression metadata will be written on first frame
        // when we have actual buffer dimensions
    }
    
    func writeFrame(_ frameData: FrameData) throws {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        guard isWriting, let depthDirectoryURL = depthDirectoryURL else {
            throw WriterError.notReady
        }
        
        guard let depthMap = frameData.depthMap else {
            skippedFrameCount += 1
            return // Skip frames without depth data
        }
        
        // Write compression metadata on first frame (when we have actual dimensions)
        if useCompression && !metadataWritten {
            let metadataURL = depthDirectoryURL.appendingPathComponent("compression_info.json")
            
            // Get ACTUAL buffer dimensions (not hardcoded Constants)
            let width = CVPixelBufferGetWidth(depthMap)
            let height = CVPixelBufferGetHeight(depthMap)
            
            let metadata: [String: Any] = [
                "algorithm": "lzfse",
                "format": "float32",
                "width": width,
                "height": height
            ]
            
            let jsonData = try JSONSerialization.data(withJSONObject: metadata)
            try jsonData.write(to: metadataURL)
            metadataWritten = true
            
            print("📝 Depth metadata: \(width)x\(height) (actual buffer dimensions)")
        }
        
        // Generate filename with zero-padded frame index
        let fileExtension = useCompression ? "bin.lzfse" : "bin"
        let filename = String(format: "%06d.\(fileExtension)", frameData.frameIndex)
        let fileURL = depthDirectoryURL.appendingPathComponent(filename)
        
        // Convert depth map to data
        let depthData = try extractDepthData(from: depthMap)
        
        // Compress if enabled
        let finalData: Data
        if useCompression, let compressed = depthData.compressed(using: .lzfse) {
            finalData = compressed
            totalOriginalSize += Int64(depthData.count)
            totalCompressedSize += Int64(compressed.count)
        } else {
            finalData = depthData
        }
        
        // Write to disk
        do {
            try finalData.write(to: fileURL, options: .atomic)
        } catch {
            print("❌ DepthWriter: Failed to write frame \(frameData.frameIndex): \(error)")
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
            
            print("📊 Depth Compression Stats:")
            print("   Original: \(totalOriginalSize.formattedBytes())")
            print("   Compressed: \(totalCompressedSize.formattedBytes())")
            print("   Saved: \(saved.formattedBytes()) (\(CompressionUtility.formatCompressionRatio(ratio)))")
        }
        
        if skippedFrameCount > 0 {
            print("⚠️ DepthWriter: Skipped \(skippedFrameCount) frames")
        }
        
        depthDirectoryURL = nil
        completion(.success(()))
    }
    
    func cancel() {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        isWriting = false
        depthDirectoryURL = nil
    }
    
    // MARK: - Helper Methods
    
    private func extractDepthData(from depthMap: CVPixelBuffer) throws -> Data {
        CVPixelBufferLockBaseAddress(depthMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
        
        guard let baseAddress = CVPixelBufferGetBaseAddress(depthMap) else {
            throw WriterError.invalidData
        }
        
        let width = CVPixelBufferGetWidth(depthMap)
        let height = CVPixelBufferGetHeight(depthMap)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
        let pixelFormat = CVPixelBufferGetPixelFormatType(depthMap)
        
        if pixelFormat == kCVPixelFormatType_DepthFloat32 {
            // Already Float32, copy directly
            let dataSize = bytesPerRow * height
            return Data(bytes: baseAddress, count: dataSize)
        } else if pixelFormat == kCVPixelFormatType_DepthFloat16 {
            // Convert Float16 to Float32
            return try convertFloat16ToFloat32(
                baseAddress: baseAddress,
                width: width,
                height: height,
                bytesPerRow: bytesPerRow
            )
        } else {
            throw WriterError.invalidData
        }
    }
    
    private func convertFloat16ToFloat32(
        baseAddress: UnsafeMutableRawPointer,
        width: Int,
        height: Int,
        bytesPerRow: Int
    ) throws -> Data {
        var float32Data = Data(count: width * height * MemoryLayout<Float>.size)
        var conversionError: Error?
        
        float32Data.withUnsafeMutableBytes { destPtr in
            guard let destAddress = destPtr.baseAddress?.assumingMemoryBound(to: Float.self) else {
                conversionError = WriterError.encodingError("Failed to get destination address for Float16→Float32 conversion")
                return
            }
            
            for y in 0..<height {
                let rowStart = baseAddress.advanced(by: y * bytesPerRow)
                let sourceRow = rowStart.assumingMemoryBound(to: UInt16.self)
                
                for x in 0..<width {
                    let float16Bits = sourceRow[x]
                    let float32Value = Float16(bitPattern: float16Bits)
                    destAddress[y * width + x] = Float(float32Value)
                }
            }
        }
        
        // Check if conversion failed
        if let error = conversionError {
            throw error
        }
        
        return float32Data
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
