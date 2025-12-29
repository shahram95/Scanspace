//
//  ARViewContainer.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import SwiftUI
import ARKit
import SceneKit

/// SwiftUI wrapper for ARSCNView to display live camera feed
struct ARViewContainer: UIViewRepresentable {
    let arSession: ARSession
    
    func makeUIView(context: Context) -> ARSCNView {
        let arView = ARSCNView()
        arView.session = arSession
        arView.delegate = context.coordinator
        
        // Configure scene
        arView.automaticallyUpdatesLighting = true
        arView.autoenablesDefaultLighting = true
        
        // Show statistics for debugging
        #if DEBUG
        arView.showsStatistics = true
        #endif
        
        return arView
    }
    
    func updateUIView(_ uiView: ARSCNView, context: Context) {
        // Nothing to update
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, ARSCNViewDelegate {
        // Implement delegate methods if needed
    }
}
