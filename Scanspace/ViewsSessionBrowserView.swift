//
//  SessionBrowserView.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import SwiftUI

/// View to browse and manage captured sessions
struct SessionBrowserView: View {
    @ObservedObject var captureManager: CaptureManager
    @State private var sessions: [CaptureSession] = []
    @State private var isLoading = true
    @State private var selectedSession: CaptureSession?
    @State private var showShareSheet = false
    @State private var shareURL: URL?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading sessions...")
                } else if sessions.isEmpty {
                    ContentUnavailableView(
                        "No Sessions",
                        systemImage: "folder",
                        description: Text("Captured sessions will appear here")
                    )
                } else {
                    List {
                        // Total disk usage
                        Section {
                            HStack {
                                Image(systemName: "internaldrive")
                                Text("Total Storage Used")
                                Spacer()
                                Text(captureManager.getTotalDiskUsage().formattedBytes())
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        // Sessions list
                        Section("Sessions") {
                            ForEach(sessions) { session in
                                SessionRow(session: session)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedSession = session
                                        shareURL = session.directoryURL
                                        showShareSheet = true
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            deleteSession(session)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Sessions")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let url = shareURL {
                    ShareSheet(items: [url])
                }
            }
            .task {
                await loadSessions()
            }
            .refreshable {
                await loadSessions()
            }
        }
    }
    
    // MARK: - Actions
    
    private func loadSessions() async {
        isLoading = true
        do {
            sessions = try captureManager.listSessions()
        } catch {
            print("Error loading sessions: \(error)")
        }
        isLoading = false
    }
    
    private func deleteSession(_ session: CaptureSession) {
        do {
            try captureManager.deleteSession(session)
            sessions.removeAll { $0.id == session.id }
        } catch {
            print("Error deleting session: \(error)")
        }
    }
}

// MARK: - Session Row

struct SessionRow: View {
    let session: CaptureSession
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Session name
            Text(session.sessionName)
                .font(.headline)
            
            // Date and duration
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(.secondary)
                    .font(.caption)
                Text(session.startDate, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Image(systemName: "clock")
                    .foregroundColor(.secondary)
                    .font(.caption)
                Text(session.duration.formattedDuration())
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Frame count and disk usage
            HStack {
                Image(systemName: "camera.metering.multispot")
                    .foregroundColor(.secondary)
                    .font(.caption)
                Text("\(session.frameCount) frames")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // Use cached disk usage instead of recalculating
                if let cachedSize = session.cachedDiskUsage {
                    Image(systemName: "internaldrive")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(cachedSize.formattedBytes())
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    // Fallback to calculating if not cached (shouldn't happen)
                    if let size = session.directoryURL.directorySize {
                        Image(systemName: "internaldrive")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Text(size.formattedBytes())
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // Nothing to update
    }
}

#Preview {
    SessionBrowserView(captureManager: CaptureManager())
}
