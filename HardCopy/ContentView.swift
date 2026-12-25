// ContentView.swift
import SwiftUI

/// The camera screen, which leads to picking sentences and to the library.
struct ContentView: View {
    @StateObject private var snippetsManager = SnippetsManager()
    @StateObject private var shelf = BookShelf()

    @State private var page: ScannedPage?
    @State private var picked: Set<Int> = []
    @State private var toast: Toast?

    @State private var cameraIssue: CameraIssue? = CameraIssue.current
    @State private var isScanning = false
    @State private var scanAttempt = 0
    @State private var scanMessage: String?
    @State private var isLightOn = false

    @State private var isChoosingBook = false
    @State private var isLibraryOpen = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            camera

            if let page {
                PickView(page: page, book: shelf.current, picked: $picked, onRetake: returnToCamera, onSave: save)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: page == nil)
        .sheet(isPresented: $isChoosingBook) {
            BookPicker(shelf: shelf)
        }
        .fullScreenCover(isPresented: $isLibraryOpen) {
            LibraryView(manager: snippetsManager)
        }
        .onChange(of: scenePhase) { _, phase in
            // Camera access may have changed in Settings
            if phase == .active, cameraIssue == .accessDenied {
                cameraIssue = CameraIssue.current
            }
        }
    }

    // MARK: - Camera screen

    private var camera: some View {
        VStack(spacing: 0) {
            preview
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .top) {
                    bookButton.padding(.top, 8)
                }
                .toast($toast)

            controls
        }
        .background(alignment: .bottom) { Theme.ink.ignoresSafeArea() }
        .accessibilityHidden(page != nil)
    }

    @ViewBuilder
    private var preview: some View {
        if let cameraIssue {
            CameraIssueView(issue: cameraIssue)
                .ignoresSafeArea(edges: .top)
        } else if let sample = TestMode.scanImage {
            Color.clear
                .overlay(Image(uiImage: sample).resizable().scaledToFill())
                .clipped()
                .ignoresSafeArea(edges: .top)
                .accessibilityHidden(true)
        } else {
            CameraView(
                isActive: page == nil && !isLibraryOpen,
                isLightOn: isLightOn,
                scanRequest: scanAttempt,
                onIssue: { cameraIssue = $0 },
                onFrameCaptured: { recognize($0, attempt: scanAttempt) }
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    private var bookButton: some View {
        Button {
            isChoosingBook = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "book.closed.fill")
                    .foregroundStyle(Theme.yellow)
                Text(shelf.current.isEmpty ? "Set book" : shelf.current)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption.bold())
            }
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(minHeight: 48)
            .background(Theme.ink, in: Capsule())
        }
        .padding(.horizontal, 20)
        .disabled(isScanning)
        .accessibilityLabel(shelf.current.isEmpty ? "Set book" : "Book: \(shelf.current)")
        .accessibilityIdentifier("book")
    }

    private var controls: some View {
        VStack(spacing: 14) {
            Text(isScanning ? "Reading the page…" : scanMessage ?? "Point at the page and tap")
                .font(.subheadline)
                .foregroundStyle(scanMessage == nil || isScanning ? Color.white : Theme.yellow)
                .multilineTextAlignment(.center)
                .opacity(cameraIssue == nil ? 1 : 0)

            HStack {
                sideButton("Library", systemImage: "books.vertical", color: .white) {
                    isLibraryOpen = true
                }
                .disabled(isScanning)

                Button(action: startScan) {
                    Circle()
                        .fill(Theme.yellow)
                        .padding(8)
                        .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                        .overlay {
                            if isScanning { ProgressView().tint(Theme.ink) }
                        }
                        .frame(width: 76, height: 76)
                }
                .disabled(isScanning || cameraIssue != nil)
                .opacity(cameraIssue == nil ? 1 : 0.4)
                .accessibilityLabel("Scan page")

                sideButton("Light", systemImage: isLightOn ? "flashlight.on.fill" : "flashlight.off.fill",
                           color: isLightOn ? Theme.yellow : .white) {
                    isLightOn.toggle()
                }
                .disabled(cameraIssue != nil)
                .opacity(cameraIssue == nil ? 1 : 0.4)
                .accessibilityValue(isLightOn ? "On" : "Off")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background(Theme.ink)
    }

    private func sideButton(_ title: String, systemImage: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: systemImage).font(.title3)
                Text(title).font(.subheadline)
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
    }

    // MARK: - Scanning

    private func startScan() {
        isScanning = true
        scanMessage = nil
        toast = nil
        scanAttempt += 1 // also asks the camera for a frame
        let attempt = scanAttempt

        if let sample = TestMode.scanImage?.cgImage {
            recognize(sample, attempt: attempt)
        }

        // The camera may never deliver a frame, for example when another app is using it
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
            if isScanning && scanAttempt == attempt {
                failScan("The scan didn't finish. Try again.")
            }
        }
    }

    private func recognize(_ image: CGImage, attempt: Int) {
        TextRecognizer().recognizeLines(in: image) { lines in
            DispatchQueue.main.async {
                // Ignore a result that arrives after its scan was given up on
                guard isScanning, scanAttempt == attempt else { return }

                let result = ScannedPage(lines: lines)
                if result.isEmpty {
                    failScan("No text found. Move closer or turn on the light.")
                    return
                }

                isScanning = false
                picked = []
                page = result
            }
        }
    }

    private func failScan(_ message: String) {
        isScanning = false
        scanMessage = message
        UIAccessibility.post(notification: .announcement, argument: message)
    }

    private func returnToCamera() {
        page = nil
        picked = []
        scanMessage = nil
    }

    // MARK: - Saving

    private func save() {
        guard let savedPage = page else { return }
        let savedPicks = picked
        let snippet = Snippet(text: savedPage.text(picking: savedPicks), source: shelf.current)

        snippetsManager.addSnippet(snippet)
        UIPasteboard.general.string = snippet.text
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        returnToCamera()
        toast = Toast(
            message: shelf.current.isEmpty ? "Copied and saved" : "Copied and saved to \(shelf.current)",
            undo: {
                snippetsManager.deleteSnippet(snippet)
                page = savedPage
                picked = savedPicks
            }
        )
    }
}
