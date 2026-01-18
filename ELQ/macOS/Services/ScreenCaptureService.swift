import Foundation
import ScreenCaptureKit
import AppKit
import CoreGraphics

/// macOS 화면 캡처 서비스
/// ScreenCaptureKit을 사용하여 화면, 영역, 윈도우 캡처 기능 제공
@available(macOS 12.3, *)
@MainActor
public final class ScreenCaptureService: NSObject {

    // MARK: - Errors

    public enum ScreenCaptureError: LocalizedError {
        case permissionDenied
        case noDisplayFound
        case noWindowFound
        case captureFailedWithNoImage
        case captureError(Error)
        case invalidRect

        public var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "화면 캡처 권한이 거부되었습니다."
            case .noDisplayFound:
                return "캡처할 디스플레이를 찾을 수 없습니다."
            case .noWindowFound:
                return "캡처할 윈도우를 찾을 수 없습니다."
            case .captureFailedWithNoImage:
                return "이미지 캡처에 실패했습니다."
            case .captureError(let error):
                return "캡처 오류: \(error.localizedDescription)"
            case .invalidRect:
                return "유효하지 않은 캡처 영역입니다."
            }
        }
    }

    // MARK: - Singleton

    public static let shared = ScreenCaptureService()

    // MARK: - Properties

    private var isAuthorized: Bool = false

    // MARK: - Initialization

    private override init() {
        super.init()
    }

    // MARK: - Permission

    /// 화면 캡처 권한 확인 및 요청
    public func requestPermission() async throws -> Bool {
        do {
            // SCShareableContent 접근 시도로 권한 확인
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            isAuthorized = true
            return true
        } catch {
            if let scError = error as? SCStreamError {
                switch scError.code {
                case .userDeclined:
                    isAuthorized = false
                    throw ScreenCaptureError.permissionDenied
                default:
                    throw ScreenCaptureError.captureError(error)
                }
            }
            throw ScreenCaptureError.captureError(error)
        }
    }

    /// 현재 권한 상태 확인
    public func checkPermission() async -> Bool {
        do {
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            isAuthorized = true
            return true
        } catch {
            isAuthorized = false
            return false
        }
    }

    // MARK: - Full Screen Capture

    /// 전체 화면 캡처
    /// - Parameter displayID: 캡처할 디스플레이 ID (nil이면 메인 디스플레이)
    /// - Returns: 캡처된 CGImage
    public func captureFullScreen(displayID: CGDirectDisplayID? = nil) async throws -> CGImage {
        let content = try await getShareableContent()

        let targetDisplayID = displayID ?? CGMainDisplayID()

        guard let display = content.displays.first(where: { $0.displayID == targetDisplayID }) else {
            throw ScreenCaptureError.noDisplayFound
        }

        let filter = SCContentFilter(display: display, excludingWindows: [])
        let configuration = createDefaultConfiguration(for: display)

        return try await captureImage(with: filter, configuration: configuration)
    }

    /// 전체 화면 캡처 (NSImage 반환)
    /// - Parameter displayID: 캡처할 디스플레이 ID (nil이면 메인 디스플레이)
    /// - Returns: 캡처된 NSImage
    public func captureFullScreenAsNSImage(displayID: CGDirectDisplayID? = nil) async throws -> NSImage {
        let cgImage = try await captureFullScreen(displayID: displayID)
        return nsImage(from: cgImage)
    }

    // MARK: - Region Capture

    /// 특정 영역 캡처
    /// - Parameters:
    ///   - rect: 캡처할 영역 (스크린 좌표계)
    ///   - displayID: 캡처할 디스플레이 ID (nil이면 메인 디스플레이)
    /// - Returns: 캡처된 CGImage
    public func captureRegion(_ rect: CGRect, displayID: CGDirectDisplayID? = nil) async throws -> CGImage {
        guard rect.width > 0, rect.height > 0 else {
            throw ScreenCaptureError.invalidRect
        }

        let content = try await getShareableContent()
        let targetDisplayID = displayID ?? CGMainDisplayID()

        guard let display = content.displays.first(where: { $0.displayID == targetDisplayID }) else {
            throw ScreenCaptureError.noDisplayFound
        }

        let filter = SCContentFilter(display: display, excludingWindows: [])
        let configuration = createDefaultConfiguration(for: display)

        // 전체 화면 캡처 후 영역 크롭
        let fullImage = try await captureImage(with: filter, configuration: configuration)

        // 스케일 팩터 계산
        let scaleFactor = CGFloat(fullImage.width) / CGFloat(display.width)
        let scaledRect = CGRect(
            x: rect.origin.x * scaleFactor,
            y: rect.origin.y * scaleFactor,
            width: rect.width * scaleFactor,
            height: rect.height * scaleFactor
        )

        guard let croppedImage = fullImage.cropping(to: scaledRect) else {
            throw ScreenCaptureError.captureFailedWithNoImage
        }

        return croppedImage
    }

    /// 특정 영역 캡처 (NSImage 반환)
    /// - Parameters:
    ///   - rect: 캡처할 영역 (스크린 좌표계)
    ///   - displayID: 캡처할 디스플레이 ID (nil이면 메인 디스플레이)
    /// - Returns: 캡처된 NSImage
    public func captureRegionAsNSImage(_ rect: CGRect, displayID: CGDirectDisplayID? = nil) async throws -> NSImage {
        let cgImage = try await captureRegion(rect, displayID: displayID)
        return nsImage(from: cgImage)
    }

    // MARK: - Window Capture

    /// 특정 윈도우 캡처
    /// - Parameter window: 캡처할 SCWindow
    /// - Returns: 캡처된 CGImage
    public func captureWindow(_ window: SCWindow) async throws -> CGImage {
        let filter = SCContentFilter(desktopIndependentWindow: window)

        let configuration = SCStreamConfiguration()
        configuration.width = Int(window.frame.width * 2)  // Retina 대응
        configuration.height = Int(window.frame.height * 2)
        configuration.scalesToFit = false
        configuration.showsCursor = false
        configuration.capturesAudio = false

        return try await captureImage(with: filter, configuration: configuration)
    }

    /// 특정 윈도우 캡처 (NSImage 반환)
    /// - Parameter window: 캡처할 SCWindow
    /// - Returns: 캡처된 NSImage
    public func captureWindowAsNSImage(_ window: SCWindow) async throws -> NSImage {
        let cgImage = try await captureWindow(window)
        return nsImage(from: cgImage)
    }

    /// 윈도우 ID로 캡처
    /// - Parameter windowID: 캡처할 윈도우 ID
    /// - Returns: 캡처된 CGImage
    public func captureWindow(withID windowID: CGWindowID) async throws -> CGImage {
        let content = try await getShareableContent()

        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            throw ScreenCaptureError.noWindowFound
        }

        return try await captureWindow(window)
    }

    /// 앱 이름으로 윈도우 캡처
    /// - Parameter appName: 앱 이름
    /// - Returns: 캡처된 CGImage 배열 (해당 앱의 모든 윈도우)
    public func captureWindows(forApp appName: String) async throws -> [CGImage] {
        let content = try await getShareableContent()

        let appWindows = content.windows.filter {
            $0.owningApplication?.applicationName == appName && $0.isOnScreen
        }

        guard !appWindows.isEmpty else {
            throw ScreenCaptureError.noWindowFound
        }

        var images: [CGImage] = []
        for window in appWindows {
            do {
                let image = try await captureWindow(window)
                images.append(image)
            } catch {
                // 개별 윈도우 캡처 실패는 무시하고 계속 진행
                continue
            }
        }

        return images
    }

    // MARK: - Window List

    /// 캡처 가능한 윈도우 목록 가져오기
    public func getAvailableWindows() async throws -> [SCWindow] {
        let content = try await getShareableContent()
        return content.windows.filter { $0.isOnScreen && $0.frame.width > 0 && $0.frame.height > 0 }
    }

    /// 캡처 가능한 디스플레이 목록 가져오기
    public func getAvailableDisplays() async throws -> [SCDisplay] {
        let content = try await getShareableContent()
        return content.displays
    }

    // MARK: - Private Methods

    private func getShareableContent() async throws -> SCShareableContent {
        do {
            return try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        } catch {
            if let scError = error as? SCStreamError, scError.code == .userDeclined {
                throw ScreenCaptureError.permissionDenied
            }
            throw ScreenCaptureError.captureError(error)
        }
    }

    private func createDefaultConfiguration(for display: SCDisplay) -> SCStreamConfiguration {
        let configuration = SCStreamConfiguration()
        configuration.width = Int(display.width) * 2  // Retina 대응
        configuration.height = Int(display.height) * 2
        configuration.scalesToFit = false
        configuration.showsCursor = false
        configuration.capturesAudio = false
        return configuration
    }

    private func captureImage(with filter: SCContentFilter, configuration: SCStreamConfiguration) async throws -> CGImage {
        do {
            let image = try await SCScreenshotManager.captureImage(
                contentFilter: filter,
                configuration: configuration
            )
            return image
        } catch {
            throw ScreenCaptureError.captureError(error)
        }
    }

    private func nsImage(from cgImage: CGImage) -> NSImage {
        let size = NSSize(width: cgImage.width, height: cgImage.height)
        return NSImage(cgImage: cgImage, size: size)
    }
}

// MARK: - Convenience Extensions

@available(macOS 12.3, *)
public extension ScreenCaptureService {

    /// 메인 화면을 PNG 데이터로 캡처
    func captureFullScreenAsPNG(displayID: CGDirectDisplayID? = nil) async throws -> Data {
        let nsImage = try await captureFullScreenAsNSImage(displayID: displayID)
        guard let tiffData = nsImage.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            throw ScreenCaptureError.captureFailedWithNoImage
        }
        return pngData
    }

    /// 특정 영역을 PNG 데이터로 캡처
    func captureRegionAsPNG(_ rect: CGRect, displayID: CGDirectDisplayID? = nil) async throws -> Data {
        let nsImage = try await captureRegionAsNSImage(rect, displayID: displayID)
        guard let tiffData = nsImage.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            throw ScreenCaptureError.captureFailedWithNoImage
        }
        return pngData
    }

    /// 특정 윈도우를 PNG 데이터로 캡처
    func captureWindowAsPNG(_ window: SCWindow) async throws -> Data {
        let nsImage = try await captureWindowAsNSImage(window)
        guard let tiffData = nsImage.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            throw ScreenCaptureError.captureFailedWithNoImage
        }
        return pngData
    }

    /// 캡처된 이미지를 파일로 저장
    func saveCapture(_ image: CGImage, to url: URL, format: NSBitmapImageRep.FileType = .png) throws {
        let nsImage = nsImage(from: image)
        guard let tiffData = nsImage.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let data = bitmapRep.representation(using: format, properties: [:]) else {
            throw ScreenCaptureError.captureFailedWithNoImage
        }
        try data.write(to: url)
    }
}
