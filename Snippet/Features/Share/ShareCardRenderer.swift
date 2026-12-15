import SwiftUI

// MARK: - ShareCardRenderer

/// `ShareCardView`를 UIImage로 렌더링하는 헬퍼.
///
/// iOS 16+ `ImageRenderer`를 사용하며 scale 3.0으로 렌더링해
/// 1080×1350 픽셀(Instagram 4:5 피드 사이즈)을 생성한다.
@MainActor
enum ShareCardRenderer {

    /// 공유 카드를 UIImage로 렌더링한다.
    /// - Parameters:
    ///   - mode: 카드 콘텐츠 모드 (session / snippet).
    ///   - background: 배경 타입 (gradient / coverImage / photo).
    /// - Returns: 렌더링된 UIImage. 실패 시 nil.
    static func render(
        mode: ShareCardMode,
        background: ShareCardBackground
    ) -> UIImage? {
        renderImage(ShareCardView(mode: mode, background: background))
    }

    /// 공유 카드를 렌더링해 임시 PNG로 저장하고 파일 URL을 반환한다. 실패 시 nil.
    static func renderPNG(
        mode: ShareCardMode,
        background: ShareCardBackground
    ) -> URL? {
        guard let image = render(mode: mode, background: background) else { return nil }
        removeStaleShareTempFiles()
        return saveTempPNG(image)
    }

    /// 고정 크기(360×450pt) 공유용 뷰를 3x로 렌더링한다 → 1080×1350 px.
    /// 캘린더·메모 카드처럼 `ShareCardView`가 아닌 공유 이미지도 같은 배율을 쓴다.
    static func renderImage<Content: View>(_ content: Content) -> UIImage? {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3.0   // 3x → 1080×1350 px
        return renderer.uiImage
    }

    /// 렌더링된 UIImage를 공유용 임시 폴더(tmp/Share)에 PNG 파일로 저장한 뒤 URL을 반환한다.
    /// 저장만 한다. 지난 공유에서 남은 파일은 공유를 시작할 때 호출부가
    /// `removeStaleShareTempFiles()`로 한 번 정리한다.
    /// 메모 내보내기처럼 같은 초에 여러 장을 저장해도 서로 덮어쓰지 않게 파일 이름에 UUID 앞부분을 붙인다.
    /// - Parameters:
    ///   - image: 저장할 UIImage.
    ///   - pageNumber: 여러 장을 저장할 때의 1부터 세는 쪽 번호. 이름순으로 보여 주는 곳
    ///     (파일 앱, AirDrop, 메일 첨부)에서도 순서가 지켜지도록 시각 바로 뒤에 3자리로 넣는다.
    /// - Returns: 저장 파일 URL. 실패 시 nil.
    static func saveTempPNG(_ image: UIImage, pageNumber: Int? = nil) -> URL? {
        guard let data = image.pngData() else {
            #if DEBUG
            print("[Share] 공유 이미지를 PNG로 바꾸지 못함")
            #endif
            return nil
        }
        let directory = shareTempDirectory
        let timestamp = Int(Date().timeIntervalSince1970)
        // 같은 초·같은 쪽 번호 안에서만 구분하면 되므로 UUID 앞 8자(32비트)면 충분하다.
        let uniqueSuffix = UUID().uuidString.prefix(8)
        let page = pageNumber.map { String(format: "_%03d", $0) } ?? ""
        let url = directory.appendingPathComponent(
            "\(shareTempFilePrefix)\(timestamp)\(page)_\(uniqueSuffix).\(shareTempFileExtension)"
        )
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: url)
            return url
        } catch {
            #if DEBUG
            print("[Share] 공유 이미지를 저장하지 못함 – \(error)")
            #endif
            return nil
        }
    }

    // MARK: - 임시 파일 정리
    //
    // iOS는 tmp를 언제 비울지 보장하지 않아서 1080×1350 PNG가 공유할 때마다 쌓이므로 직접 정리한다.
    // 지우는 기준은 언제나 "만든 지 shareTempFileGracePeriod가 지난 파일"이다.
    // - 공유 시트에 넘긴 파일은 방금 만든 것이라 기준에 걸리지 않는다.
    //   이 앱은 창이 하나뿐(UIApplicationSceneManifest 없음)이라 시트가 떠 있는 동안 다른 공유를 시작할 수 없고,
    //   캘린더처럼 표지를 받은 뒤 저장하는 경우에도 떠 있는 시트의 파일은 기준 시간 안에 있다.
    //   여러 창 지원(UIApplicationSupportsMultipleScenes)을 켜면 다른 창에 오래 떠 있는 시트를 다시 따져야 한다.
    // - 시트가 닫힌 뒤에도 받는 쪽(공유 확장, AirDrop 수락 대기 등)이 파일을 마저 읽을 여유를 둔다.

    private static let shareTempDirectoryName = "Share"
    private static let shareTempFilePrefix = "share_"
    private static let shareTempFileExtension = "png"
    private static let shareTempFileGracePeriod: TimeInterval = 10 * 60
    /// 예전 버전이 tmp 바로 아래에 남긴 공유 파일을 지웠는지. 한 번만 훑으려고 기록한다.
    private static let legacyCleanupDoneKey = "share_temp_legacy_cleanup_done"

    /// 공유용 임시 PNG를 모아 두는 폴더(tmp/Share).
    private static var shareTempDirectory: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(shareTempDirectoryName, isDirectory: true)
    }

    /// 공유를 시작할 때 한 번 부른다. 지난 공유에서 남은 파일 중 유예 시간이 지난 것을 지운다.
    static func removeStaleShareTempFiles() {
        let fileManager = FileManager.default
        guard let urls = try? fileManager.contentsOfDirectory(
            at: shareTempDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey]
        ) else { return }
        let cutoff = Date().addingTimeInterval(-shareTempFileGracePeriod)
        for url in urls {
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?
                .contentModificationDate ?? .distantPast
            if modified <= cutoff {
                try? fileManager.removeItem(at: url)
            }
        }
    }

    /// 앱을 시작할 때 부른다. 공유 직후 앱이 꺼졌다 다시 켜진 경우에도 받는 쪽의 여유를 지키려고
    /// 공유 때와 같은 기준으로 지운다. 예전 위치(tmp 바로 아래)의 `share_*.png`는 처음 한 번만 모두 지운다.
    static func cleanUpShareTempFilesAtLaunch() {
        removeStaleShareTempFiles()
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: legacyCleanupDoneKey) else { return }
        let fileManager = FileManager.default
        let temporaryDirectory = fileManager.temporaryDirectory
        guard let names = try? fileManager.contentsOfDirectory(atPath: temporaryDirectory.path) else { return }
        var removedAll = true
        for name in names
        where name.hasPrefix(shareTempFilePrefix) && name.hasSuffix(".\(shareTempFileExtension)") {
            do {
                try fileManager.removeItem(at: temporaryDirectory.appendingPathComponent(name))
            } catch {
                removedAll = false
            }
        }
        // 다 지웠을 때만 기록한다. 남은 파일이 있으면 다음 시작 때 다시 훑는다.
        if removedAll {
            defaults.set(true, forKey: legacyCleanupDoneKey)
        }
    }
}
