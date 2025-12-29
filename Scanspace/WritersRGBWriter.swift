//
//  RGBWriter.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import AVFoundation
import CoreVideo

/// Writes RGB video using AVAssetWriter with HEVC compression
final class RGBWriter: DataWriter {
    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var isWriting = false
    private var startTimestamp: CMTime?
    
    // Frame sync tracking
    private(set) var skippedFrameCount: Int = 0
    private var lastWrittenFrameIndex: Int = -1
    private let maxBufferedFrames = 5
    private var frameBuffer: [(frameData: FrameData, timestamp: CMTime)] = []
    private let bufferLock = NSLock()
    
    func startWriting(to sessionURL: URL) throws {
        let videoURL = sessionURL.appendingPathComponent(Constants.rgbVideoFileName)
        
        // Create asset writer
        assetWriter = try AVAssetWriter(outputURL: videoURL, fileType: .mov)
        
        guard let assetWriter = assetWriter else {
            throw WriterError.notReady
        }
        
        // Configure video settings for HEVC 4K60
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoWidthKey: Constants.targetVideoWidth,
            AVVideoHeightKey: Constants.targetVideoHeight,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 50_000_000, // 50 Mbps
                AVVideoExpectedSourceFrameRateKey: Constants.targetFPS,
                AVVideoMaxKeyFrameIntervalKey: Constants.targetFPS * 2 // Keyframe every 2 seconds
            ]
        ]
        
        // Create video input
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput.expectsMediaDataInRealTime = true
        
        // Create pixel buffer adaptor
        let sourcePixelBufferAttributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Constants.targetVideoWidth,
            kCVPixelBufferHeightKey as String: Constants.targetVideoHeight
        ]
        
        let pixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: sourcePixelBufferAttributes
        )
        
        // Add input to writer
        if assetWriter.canAdd(videoInput) {
            assetWriter.add(videoInput)
        } else {
            throw WriterError.encodingError("Cannot add video input to asset writer")
        }
        
        self.videoInput = videoInput
        self.pixelBufferAdaptor = pixelBufferAdaptor
        
        // Start writing session
        if !assetWriter.startWriting() {
            throw WriterError.encodingError(assetWriter.error?.localizedDescription ?? "Unknown error")
        }
        
        isWriting = true
    }
    
    func writeFrame(_ frameData: FrameData) throws {
        bufferLock.lock()
        defer { bufferLock.unlock() }
        
        guard isWriting,
              let assetWriter = assetWriter,
              let videoInput = videoInput,
              let pixelBufferAdaptor = pixelBufferAdaptor else {
            throw WriterError.notReady
        }
        
        // Start session with first frame's timestamp
        let timestamp = CMTime(seconds: frameData.timestamp, preferredTimescale: 600)
        
        if startTimestamp == nil {
            startTimestamp = timestamp
            assetWriter.startSession(atSourceTime: timestamp)
        }
        
        // Try to write buffered frames first
        drainBufferIfReady()
        
        // Check if input is ready
        if videoInput.isReadyForMoreMediaData {
            // Append pixel buffer directly (lock still held - safe!)
            if pixelBufferAdaptor.append(frameData.pixelBuffer, withPresentationTime: timestamp) {
                lastWrittenFrameIndex = frameData.frameIndex
            } else {
                throw WriterError.encodingError("Failed to append pixel buffer")
            }
        } else {
            // Buffer this frame if we have room
            if frameBuffer.count < maxBufferedFrames {
                frameBuffer.append((frameData, timestamp))
            } else {
                // Buffer is full, skip this frame
                skippedFrameCount += 1
                print("⚠️ RGBWriter: Skipped frame \(frameData.frameIndex) - encoder not ready (total skipped: \(skippedFrameCount))")
            }
        }
    }
    
    /// Drain buffered frames when encoder is ready
    private func drainBufferIfReady() {
        guard let videoInput = videoInput,
              let pixelBufferAdaptor = pixelBufferAdaptor,
              !frameBuffer.isEmpty else {
            return
        }
        
        while !frameBuffer.isEmpty && videoInput.isReadyForMoreMediaData {
            let (frameData, timestamp) = frameBuffer.removeFirst()
            if pixelBufferAdaptor.append(frameData.pixelBuffer, withPresentationTime: timestamp) {
                lastWrittenFrameIndex = frameData.frameIndex
            } else {
                print("❌ RGBWriter: Failed to write buffered frame \(frameData.frameIndex)")
                skippedFrameCount += 1
            }
        }
    }
    
    func finishWriting(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let assetWriter = assetWriter else {
            completion(.failure(WriterError.notReady))
            return
        }
        
        isWriting = false
        
        // Try to drain remaining buffered frames
        bufferLock.lock()
        drainBufferIfReady()
        
        if !frameBuffer.isEmpty {
            print("⚠️ RGBWriter: Finishing with \(frameBuffer.count) buffered frames remaining")
            skippedFrameCount += frameBuffer.count
            frameBuffer.removeAll()
        }
        bufferLock.unlock()
        
        if skippedFrameCount > 0 {
            print("⚠️ RGBWriter: Total frames skipped: \(skippedFrameCount)")
        }
        
        videoInput?.markAsFinished()
        
        assetWriter.finishWriting {
            if let error = assetWriter.error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
            
            self.cleanup()
        }
    }
    
    func cancel() {
        assetWriter?.cancelWriting()
        cleanup()
    }
    
    private func cleanup() {
        bufferLock.lock()
        frameBuffer.removeAll()
        bufferLock.unlock()
        
        isWriting = false
        startTimestamp = nil
        videoInput = nil
        pixelBufferAdaptor = nil
        assetWriter = nil
        skippedFrameCount = 0
        lastWrittenFrameIndex = -1
    }
}
