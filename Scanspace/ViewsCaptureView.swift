//
//  CaptureView.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import SwiftUI

/// Main capture view with AR preview and controls
struct CaptureView: View {
    @StateObject private var captureManager = CaptureManager()
    @State private var showSessionBrowser = false
    @State private var showError = false
    @State private var showPermissionSetup = false
    
    var body: some View {
        ZStack {
            if showPermissionSetup {
                // Show permission setup view
                PermissionSetupView {
                    showPermissionSetup = false
                    captureManager.startARSession()
                }
            } else {
                // Normal capture interface
                captureContent
            }
        }
        .sheet(isPresented: $showSessionBrowser) {
            SessionBrowserView(captureManager: captureManager)
        }
        .alert("Error", isPresented: $showError, presenting: captureManager.errorMessage) { _ in
            Button("OK") {
                captureManager.errorMessage = nil
            }
        } message: { errorMessage in
            Text(errorMessage)
        }
        .onChange(of: captureManager.errorMessage) { _, newValue in
            showError = newValue != nil
            // Check if error is camera permission related
            if let message = newValue, message.contains("Camera access") {
                showPermissionSetup = true
            }
        }
        .onAppear {
            captureManager.startARSession()
        }
        .onDisappear {
            captureManager.pauseARSession()
        }
    }
    
    // MARK: - Views
    
    private var captureContent: some View {
        ZStack {
            // AR Camera view
            ARViewContainer(arSession: captureManager.arSession)
                .ignoresSafeArea()
            
            // UI Overlay
            VStack {
                // Top bar with status and sessions button
                HStack {
                    StatusOverlay(
                        isRecording: captureManager.isRecording,
                        frameCount: captureManager.frameCount,
                        duration: captureManager.duration,
                        trackingState: captureManager.trackingState,
                        diskUsage: captureManager.sessionDiskUsage
                    )
                    
                    Spacer()
                    
                    // Sessions browser button
                    Button {
                        showSessionBrowser = true
                    } label: {
                        Image(systemName: "folder")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                            .background(
                                Circle()
                                    .fill(Color.black.opacity(0.6))
                            )
                    }
                    .disabled(captureManager.isRecording)
                }
                .padding()
                
                Spacer()
                
                // Bottom controls
                VStack(spacing: 20) {
                    // Warning if tracking is not good
                    if !captureManager.trackingState.isGoodForCapture && captureManager.isRecording {
                        Text("⚠️ Tracking quality is poor")
                            .font(.headline)
                            .foregroundColor(.yellow)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.black.opacity(0.6))
                            )
                    }
                    
                    // Record button
                    RecordButton(isRecording: captureManager.isRecording) {
                        toggleRecording()
                    }
                    .disabled(!captureManager.trackingState.isGoodForCapture && !captureManager.isRecording)
                }
                .padding(.bottom, 40)
            }
        }
    }
    
    // MARK: - Actions
    
    private func toggleRecording() {
        Task {
            do {
                if captureManager.isRecording {
                    try await captureManager.stopRecording()
                } else {
                    try await captureManager.startRecording()
                }
            } catch {
                captureManager.errorMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    CaptureView()
}
