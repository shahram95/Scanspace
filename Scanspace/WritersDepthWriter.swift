//
//  DepthWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import CoreVideo

/// Writes depth maps as raw Float32 binary files
final class DepthWriter: DataWriter {
    private var depthDirectoryURL: URL?
    private var isWriting = false
    private let writeLock = NSLock()
    private(set) var skippedFrameCount: Int = 0
    
    func startWriting(to sessionURL: URL) throws {
        let depthURL = sessionURL.appendingPathComponent(Constants.depthDirectory)
        
        // Create depth directory
        try FileManager.default.createDirectory(at: depthURL, withIntermediateDirectories: true)
        
        self.depthDirectoryURL = depthURL
        self.isWriting = true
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
        
        // Generate filename with zero-padded frame index
        let filename = String(format: "%06d.bin", frameData.frameIndex)
        let fileURL = depthDirectoryURL.appendingPathComponent(filename)
        
        // Lock the pixel buffer
        CVPixelBufferLockBaseAddress(depthMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
        
        guard let baseAddress = CVPixelBufferGetBaseAddress(depthMap) else {
            throw WriterError.invalidData
        }
        
        let width = CVPixelBufferGetWidth(depthMap)
        let height = CVPixelBufferGetHeight(depthMap)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
        
        // Convert to Float32 if needed
        let pixelFormat = CVPixelBufferGetPixelFormatType(depthMap)
        
        var data: Data
        
        if pixelFormat == kCVPixelFormatType_DepthFloat32 {
            // Already Float32, copy directly
            let dataSize = bytesPerRow * height
            data = Data(bytes: baseAddress, count: dataSize)
        } else if pixelFormat == kCVPixelFormatType_DepthFloat16 {
            // Convert Float16 to Float32
            data = try convertFloat16ToFloat32(
                baseAddress: baseAddress,
                width: width,
                height: height,
                bytesPerRow: bytesPerRow
            )
        } else {
            throw WriterError.invalidData
        }
        
        // Write to disk on background queue
        try data.write(to: fileURL, options: .atomic)
    }
    
    func finishWriting(completion: @escaping (Result<Void, Error>) -> Void) {
        writeLock.lock()
        defer { writeLock.unlock() }
        
        isWriting = false
        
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
                    // Convert Float16 bits to Float32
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
}
