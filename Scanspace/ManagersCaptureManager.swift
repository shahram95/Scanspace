//
//  CaptureManager.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import ARKit
import AVFoundation
import Combine

/// Manages ARSession and coordinates frame capture and writing
@MainActor
final class CaptureManager: NSObject, ObservableObject {
    
    // MARK: - Published Properties
    
    @Published private(set) var isRecording = false
    @Published private(set) var frameCount = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var trackingState: ARCamera.TrackingState = .notAvailable
    @Published private(set) var sessionDiskUsage: Int64 = 0
    @Published var errorMessage: String?
    
    // MARK: - AR Session
    
    let arSession = ARSession()
    
    // MARK: - Managers and Writers
    
    private let sessionManager = SessionManager()
    private let backgroundTaskManager = BackgroundTaskManager()
    private var rgbWriter: RGBWriter?
    private var depthWriter: (any DataWriter)?
    private var confidenceWriter: (any DataWriter)?
    private var poseWriter: PoseWriter?
    
    // MARK: - State
    
    private var currentSessionURL: URL?
    private var recordingStartTime: Date?
    private var lastFrameTimestamp: TimeInterval?
    private var capturedIntrinsics: CameraIntrinsics?
    
    // MARK: - Timer
    
    private var durationTimer: Timer?
    private var diskUsageTimer: Timer?
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        arSession.delegate = self
    }
    
    // MARK: - AR Session Configuration
    
    /// Checks camera authorization status
    func checkCameraAuthorization() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            print("✓ Camera access authorized")
            return true
            
        case .notDetermined:
            print("⚠️ Camera access not determined, requesting...")
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                print("✓ Camera access granted")
            } else {
                print("❌ Camera access denied by user")
                errorMessage = "Camera access denied. Please enable camera access in Settings > Privacy & Security > Camera > Scanspace"
            }
            return granted
            
        case .denied:
            print("❌ Camera access denied")
            errorMessage = "Camera access denied. Please enable camera access in Settings > Privacy & Security > Camera > Scanspace"
            return false
            
        case .restricted:
            print("❌ Camera access restricted")
            errorMessage = "Camera access restricted. This may be due to parental controls or device management."
            return false
            
        @unknown default:
            print("❌ Unknown camera authorization status")
            errorMessage = "Unable to determine camera access status"
            return false
        }
    }
    
    /// Configures and starts the AR session
    func startARSession() {
        // Check camera authorization first
        Task {
            let authorized = await checkCameraAuthorization()
            guard authorized else {
                print("❌ Cannot start AR session without camera access")
                return
            }
            
            await configureAndRunARSession()
        }
    }
    
    /// Configures and runs the AR session (called after authorization check)
    private func configureAndRunARSession() async {
        let configuration = ARWorldTrackingConfiguration()
        
        // Enable scene depth (LiDAR) if available
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            configuration.frameSemantics = [.sceneDepth]
            print("✓ LiDAR depth capture enabled")
        } else {
            print("⚠️ LiDAR not available - running without depth capture")
            errorMessage = "This device does not support LiDAR depth capture. RGB capture only."
            // Continue anyway to allow RGB-only capture
        }
        
        // Select highest resolution video format for wide camera
        let supportedVideoFormats = ARWorldTrackingConfiguration.supportedVideoFormats
        
        // Find best format: prefer 4K at 60fps
        let desiredFormat = supportedVideoFormats.first { format in
            let resolution = format.imageResolution
            let fps = format.framesPerSecond
            
            // Look for 3840x2160 at 60fps, or closest match
            return resolution.width >= 3840 && resolution.height >= 2160 && fps >= 60
        } ?? supportedVideoFormats.max(by: { format1, format2 in
            // Fallback: choose highest resolution
            let area1 = format1.imageResolution.width * format1.imageResolution.height
            let area2 = format2.imageResolution.width * format2.imageResolution.height
            return area1 < area2
        })
        
        if let format = desiredFormat {
            configuration.videoFormat = format
            print("Selected video format: \(format.imageResolution.width)x\(format.imageResolution.height) @ \(format.framesPerSecond)fps")
        }
        
        // Enable world tracking features
        configuration.planeDetection = [.horizontal, .vertical]
        configuration.environmentTexturing = .automatic
        
        // Run session
        arSession.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }
    
    /// Pauses the AR session
    func pauseARSession() {
        arSession.pause()
    }
    
    // MARK: - Recording Control
    
    /// Starts recording
    func startRecording() async throws {
        guard !isRecording else { return }
        
        // Check available disk space (require at least 1 GB)
        let requiredSpace: Int64 = 1_000_000_000 // 1 GB
        guard hasSufficientDiskSpace(required: requiredSpace) else {
            throw WriterError.fileSystemError("Insufficient disk space. Need at least 1 GB free.")
        }
        
        // Begin background task protection
        backgroundTaskManager.beginBackgroundTask(named: "Scanspace Recording")
        
        // Create new session
        let session = try sessionManager.createSession()
        currentSessionURL = session.directoryURL
        
        // Initialize writers - use ImprovedDepthWriter with compression
        rgbWriter = RGBWriter()
        depthWriter = ImprovedDepthWriter(useCompression: true)
        confidenceWriter = ImprovedConfidenceWriter(useCompression: true)
        poseWriter = PoseWriter()
        
        // Start all writers
        try rgbWriter?.startWriting(to: session.directoryURL)
        try depthWriter?.startWriting(to: session.directoryURL)
        try confidenceWriter?.startWriting(to: session.directoryURL)
        try poseWriter?.startWriting(to: session.directoryURL)
        
        // Reset state
        frameCount = 0
        duration = 0
        recordingStartTime = Date()
        lastFrameTimestamp = nil
        capturedIntrinsics = nil
        
        isRecording = true
        
        // Start duration timer
        let startTime = recordingStartTime
        durationTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let startTime = startTime else { return }
            Task { @MainActor in
                self.duration = Date().timeIntervalSince(startTime)
                
                // Check background time periodically
                if !self.backgroundTaskManager.hasSignificantBackgroundTime {
                    print("⚠️ Background time running low: \(self.backgroundTaskManager.remainingBackgroundTime.formattedDuration())")
                }
            }
        }
        
        // Start disk usage timer
        diskUsageTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                self.updateDiskUsage()
            }
        }
    }
    
    /// Stops recording
    func stopRecording() async throws {
        guard isRecording else { return }
        
        isRecording = false
        
        // Stop timers
        durationTimer?.invalidate()
        durationTimer = nil
        diskUsageTimer?.invalidate()
        diskUsageTimer = nil
        
        guard let sessionURL = currentSessionURL else {
            backgroundTaskManager.endBackgroundTask()
            throw WriterError.notReady
        }
        
        // Finish all writers
        await withCheckedContinuation { continuation in
            var completedWriters = 0
            let totalWriters = 4
            
            let writerCompletion: (Result<Void, Error>) -> Void = { result in
                if case .failure(let error) = result {
                    print("❌ Writer error: \(error)")
                }
                
                completedWriters += 1
                if completedWriters == totalWriters {
                    continuation.resume()
                }
            }
            
            rgbWriter?.finishWriting(completion: writerCompletion)
            depthWriter?.finishWriting(completion: writerCompletion)
            confidenceWriter?.finishWriting(completion: writerCompletion)
            poseWriter?.finishWriting(completion: writerCompletion)
        }
        
        // Report sync health (exclude pose - it never skips)
        let rgbSkipped = rgbWriter?.skippedFrameCount ?? 0
        let depthSkipped = depthWriter?.skippedFrameCount ?? 0
        let confidenceSkipped = confidenceWriter?.skippedFrameCount ?? 0
        
        var metrics = FrameSyncMetrics()
        metrics.totalFrames = frameCount
        metrics.skippedRGBFrames = rgbSkipped
        metrics.skippedDepthFrames = depthSkipped
        metrics.skippedConfidenceFrames = confidenceSkipped
        
        if metrics.hasSignificantDrift {
            print("⚠️ Frame sync health: \(String(format: "%.1f", metrics.syncHealthPercentage))%")
        } else {
            print("✅ Frame sync health: \(String(format: "%.1f", metrics.syncHealthPercentage))%")
        }
        
        // Log individual skip counts if any
        if rgbSkipped > 0 || depthSkipped > 0 || confidenceSkipped > 0 {
            print("📊 Skip Summary: RGB=\(rgbSkipped), Depth=\(depthSkipped), Confidence=\(confidenceSkipped)")
        }
        
        // Write intrinsics if captured
        if let intrinsics = capturedIntrinsics {
            try sessionManager.writeIntrinsics(intrinsics, to: sessionURL)
        }
        
        // Write metadata
        try sessionManager.finalizeSession(
            frameCount: frameCount,
            duration: duration,
            to: sessionURL
        )
        
        // Export world map
        await exportWorldMap(to: sessionURL)
        
        // Cleanup
        rgbWriter = nil
        depthWriter = nil
        confidenceWriter = nil
        poseWriter = nil
        currentSessionURL = nil
        
        // End background task protection
        backgroundTaskManager.endBackgroundTask()
    }
    
    // MARK: - World Map Export
    
    private func exportWorldMap(to sessionURL: URL) async {
        await withCheckedContinuation { continuation in
            sessionManager.exportWorldMap(from: arSession, to: sessionURL) { result in
                if case .failure(let error) = result {
                    print("World map export error: \(error)")
                }
                continuation.resume()
            }
        }
    }
    
    // MARK: - Disk Usage
    
    private func updateDiskUsage() {
        if let sessionURL = currentSessionURL {
            sessionDiskUsage = sessionURL.directorySize ?? 0
        }
    }
    
    /// Check if sufficient disk space is available
    private func hasSufficientDiskSpace(required: Int64) -> Bool {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path else {
            return false
        }
        
        do {
            let attributes = try FileManager.default.attributesOfFileSystem(forPath: documentsPath)
            if let freeSpace = attributes[.systemFreeSize] as? Int64 {
                print("💾 Available disk space: \(freeSpace.formattedBytes())")
                return freeSpace >= required
            }
        } catch {
            print("❌ Failed to check disk space: \(error)")
        }
        
        return false
    }
    
    // MARK: - Session Management
    
    func listSessions() throws -> [CaptureSession] {
        try sessionManager.listSessions()
    }
    
    func deleteSession(_ session: CaptureSession) throws {
        try sessionManager.deleteSession(session)
    }
    
    func getTotalDiskUsage() -> Int64 {
        sessionManager.getTotalDiskUsage()
    }
}

// MARK: - ARSessionDelegate

extension CaptureManager: ARSessionDelegate {
    
    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        // Process frame on background queue
        Constants.frameQueue.async { [weak self] in
            guard let self = self else { return }
            
            Task { @MainActor in
                // Always update tracking state (needed for UI even when not recording)
                self.trackingState = frame.camera.trackingState

                guard self.isRecording else { return }
                
                // Validate depth data exists
                guard frame.sceneDepth != nil else {
                    print("⚠️ Frame \(self.frameCount) missing depth data")
                    return
                }
                
                // Capture intrinsics on first frame
                if self.capturedIntrinsics == nil {
                    let depthSize = CGSize(
                        width: Constants.depthWidth,
                        height: Constants.depthHeight
                    )
                    self.capturedIntrinsics = CameraIntrinsics(
                        from: frame.camera,
                        depthSize: depthSize
                    )
                }
                
                // CRITICAL FIX #1: Capture frame index BEFORE async dispatch
                // This ensures sequential frame numbering even with async writes
                let currentFrameIndex = self.frameCount
                self.frameCount += 1  // Increment immediately to reserve this index
                
                // CRITICAL FIX #2: Capture pixel buffers before async dispatch
                // Swift's ARC automatically retains these when captured in closures
                let capturedPixelBuffer = frame.capturedImage
                let capturedDepthMap = frame.sceneDepth?.depthMap
                let capturedConfidenceMap = frame.sceneDepth?.confidenceMap
                
                // Capture other frame data
                let capturedTransform = frame.camera.transform
                let capturedIntrinsics = frame.camera.intrinsics
                let capturedTrackingState = frame.camera.trackingState
                let capturedImageResolution = frame.camera.imageResolution
                let capturedTimestamp = frame.timestamp
                
                // Create frame data with captured buffers
                let frameData = FrameData(
                    frameIndex: currentFrameIndex,  // Use captured index
                    timestamp: capturedTimestamp,
                    pixelBuffer: capturedPixelBuffer,
                    depthMap: capturedDepthMap,
                    confidenceMap: capturedConfidenceMap,
                    cameraTransform: capturedTransform,
                    intrinsics: capturedIntrinsics,
                    trackingState: capturedTrackingState,
                    imageResolution: capturedImageResolution
                )
                
                // Capture writers inside closure to avoid race condition
                let writers = (
                    rgb: self.rgbWriter,
                    depth: self.depthWriter,
                    confidence: self.confidenceWriter,
                    pose: self.poseWriter
                )
                
                // CRITICAL FIX #3: Write frames on SERIAL I/O queue
                // This guarantees frames are written in order
                Constants.ioQueue.async {
                    var failures: [String] = []
                    
                    do {
                        try writers.rgb?.writeFrame(frameData)
                    } catch {
                        failures.append("RGB: \(error.localizedDescription)")
                    }
                    
                    do {
                        try writers.depth?.writeFrame(frameData)
                    } catch {
                        failures.append("Depth: \(error.localizedDescription)")
                    }
                    
                    do {
                        try writers.confidence?.writeFrame(frameData)
                    } catch {
                        failures.append("Confidence: \(error.localizedDescription)")
                    }
                    
                    do {
                        try writers.pose?.writeFrame(frameData)
                    } catch {
                        failures.append("Pose: \(error.localizedDescription)")
                    }
                    
                    // Pixel buffers are automatically released by ARC when no longer needed
                    
                    if !failures.isEmpty {
                        print("❌ Frame \(frameData.frameIndex) write errors: \(failures.joined(separator: ", "))")
                        Task { @MainActor in
                            self.errorMessage = "Frame \(frameData.frameIndex): " + failures.joined(separator: ", ")
                        }
                    }
                }
            }
        }
    }
    
    nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = error.localizedDescription
        }
    }
    
    nonisolated func sessionWasInterrupted(_ session: ARSession) {
        Task { @MainActor in
            if self.isRecording {
                // Check if we have time to finish gracefully
                if self.backgroundTaskManager.hasSignificantBackgroundTime {
                    print("⚠️ Session interrupted, attempting graceful shutdown...")
                    try? await self.stopRecording()
                } else {
                    // Emergency stop - cancel all writers
                    print("❌ Session interrupted with insufficient background time, emergency stop")
                    self.rgbWriter?.cancel()
                    self.depthWriter?.cancel()
                    self.confidenceWriter?.cancel()
                    self.poseWriter?.cancel()
                    self.backgroundTaskManager.endBackgroundTask()
                }
                self.errorMessage = "Session was interrupted"
            }
        }
    }
    
    nonisolated func sessionInterruptionEnded(_ session: ARSession) {
        // Session can resume
        print("✅ Session interruption ended")
    }
}
