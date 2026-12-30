import AVFoundation
import SwiftUI

/// Live camera preview. Changing `scanRequest` delivers the visible part of the next frame.
struct CameraView: UIViewControllerRepresentable {
    var isActive: Bool
    var isLightOn: Bool
    var scanRequest: Int
    var onIssue: (CameraIssue) -> Void
    var onFrameCaptured: (CGImage) -> Void

    func makeUIViewController(context: Context) -> CameraViewController {
        let controller = CameraViewController()
        controller.scanRequest = scanRequest
        return controller
    }

    func updateUIViewController(_ controller: CameraViewController, context: Context) {
        controller.onIssue = onIssue
        controller.onFrameCaptured = onFrameCaptured
        controller.update(isActive: isActive, isLightOn: isLightOn)
        if controller.scanRequest != scanRequest {
            controller.scanRequest = scanRequest
            controller.captureNextFrame()
        }
    }
}

class CameraViewController: UIViewController {
    var onIssue: ((CameraIssue) -> Void)?
    var onFrameCaptured: ((CGImage) -> Void)?
    var scanRequest = 0

    private let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private lazy var previewLayer = AVCaptureVideoPreviewLayer(session: session)
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var rotationObservation: NSKeyValueObservation?

    // Used only on sessionQueue
    private let sessionQueue = DispatchQueue(label: "camera.session")
    private var camera: AVCaptureDevice?
    private var shouldRun = false
    private var shouldLight = false

    // Used only on videoQueue
    private let videoQueue = DispatchQueue(label: "camera.video")
    private let ciContext = CIContext()
    private var requestedSize: CGSize?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        checkCameraAuthorization()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer.frame = view.bounds
    }

    deinit {
        let session = session
        sessionQueue.async { session.stopRunning() }
    }

    func update(isActive: Bool, isLightOn: Bool) {
        sessionQueue.async { [weak self] in
            guard let self, self.shouldRun != isActive || self.shouldLight != isLightOn else { return }
            self.shouldRun = isActive
            self.shouldLight = isLightOn
            self.applyState()
        }
    }

    func captureNextFrame() {
        let size = view.bounds.size
        videoQueue.async { [weak self] in
            self?.requestedSize = size
        }
    }

    private func checkCameraAuthorization() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setUpCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                granted ? self?.setUpCamera() : self?.report(.accessDenied)
            }
        default:
            report(.accessDenied)
        }
    }

    private func setUpCamera() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard let camera = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: camera),
                  self.session.canAddInput(input),
                  self.session.canAddOutput(self.videoOutput) else {
                self.report(.unavailable)
                return
            }

            self.session.beginConfiguration()
            self.session.addInput(input)
            self.videoOutput.setSampleBufferDelegate(self, queue: self.videoQueue)
            self.session.addOutput(self.videoOutput)
            // Small print on a whole page needs more detail than the default
            if self.session.canSetSessionPreset(.hd4K3840x2160) {
                self.session.sessionPreset = .hd4K3840x2160
            }
            self.session.commitConfiguration()

            self.configure(camera) {
                if camera.isFocusModeSupported(.continuousAutoFocus) {
                    camera.focusMode = .continuousAutoFocus
                }
                if camera.isExposureModeSupported(.continuousAutoExposure) {
                    camera.exposureMode = .continuousAutoExposure
                }
                if camera.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                    camera.whiteBalanceMode = .continuousAutoWhiteBalance
                }
            }

            self.camera = camera
            self.applyState()
            DispatchQueue.main.async { [weak self] in
                self?.followRotation(of: camera)
            }
        }
    }

    /// Keeps the preview and the captured frames upright and matching each other.
    private func followRotation(of camera: AVCaptureDevice) {
        let coordinator = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: previewLayer)
        rotationCoordinator = coordinator
        rotationObservation = coordinator.observe(
            \.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]
        ) { [weak self] coordinator, _ in
            let angle = coordinator.videoRotationAngleForHorizonLevelPreview
            for connection in [self?.previewLayer.connection, self?.videoOutput.connection(with: .video)] {
                if let connection, connection.isVideoRotationAngleSupported(angle) {
                    connection.videoRotationAngle = angle
                }
            }
        }
    }

    private func applyState() {
        guard let camera else { return }
        if shouldRun, !session.isRunning {
            session.startRunning()
        } else if !shouldRun, session.isRunning {
            session.stopRunning()
        }

        let torch: AVCaptureDevice.TorchMode = shouldRun && shouldLight ? .on : .off
        if camera.hasTorch, camera.isTorchModeSupported(torch) {
            configure(camera) { camera.torchMode = torch }
        }
    }

    private func configure(_ camera: AVCaptureDevice, _ changes: () -> Void) {
        do {
            try camera.lockForConfiguration()
            changes()
            camera.unlockForConfiguration()
        } catch {
            print("⚠️ Failed to configure camera settings: \(error)")
        }
    }

    private func report(_ issue: CameraIssue) {
        // Deferred, because this can run while SwiftUI is still building the view
        DispatchQueue.main.async { [weak self] in
            self?.onIssue?(issue)
        }
    }
}

extension CameraViewController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let size = requestedSize else { return }
        requestedSize = nil

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let frame = CIImage(cvPixelBuffer: pixelBuffer)
        guard let image = ciContext.createCGImage(frame, from: visibleRect(of: frame.extent.size, in: size)) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.onFrameCaptured?(image)
        }
    }
}

/// The centered part of an image that shows when it fills a view, so that
/// text outside the preview isn't scanned.
func visibleRect(of image: CGSize, in view: CGSize) -> CGRect {
    guard view.width > 0, view.height > 0 else { return CGRect(origin: .zero, size: image) }
    let scale = min(image.width / view.width, image.height / view.height)
    let size = CGSize(width: view.width * scale, height: view.height * scale)
    return CGRect(
        x: (image.width - size.width) / 2,
        y: (image.height - size.height) / 2,
        width: size.width,
        height: size.height
    )
}
