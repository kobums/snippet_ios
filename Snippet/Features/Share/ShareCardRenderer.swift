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
        return saveTempPNG(image)
    }

    /// 고정 크기(360×450pt) 공유용 뷰를 3x로 렌더링한다 → 1080×1350 px.
    /// 캘린더·메모 카드처럼 `ShareCardView`가 아닌 공유 이미지도 같은 배율을 쓴다.
    static func renderImage<Content: View>(_ content: Content) -> UIImage? {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3.0   // 3x → 1080×1350 px
        return renderer.uiImage
    }

    /// 렌더링된 UIImage를 temp 디렉토리에 PNG 파일로 저장한 뒤 URL을 반환한다.
    /// 메모 내보내기처럼 같은 초에 여러 장을 저장해도 서로 덮어쓰지 않게 파일 이름에 UUID 앞부분을 붙인다.
    /// - Parameters:
    ///   - image: 저장할 UIImage.
    ///   - pageNumber: 여러 장을 저장할 때의 1부터 세는 쪽 번호. 이름순으로 보여 주는 곳
    ///     (파일 앱, AirDrop, 메일 첨부)에서도 순서가 지켜지도록 시각 바로 뒤에 3자리로 넣는다.
    /// - Returns: 저장 파일 URL. 실패 시 nil.
    static func saveTempPNG(_ image: UIImage, pageNumber: Int? = nil) -> URL? {
        guard let data = image.pngData() else { return nil }
        // 공유를 새로 시작할 때(한 장 공유, 여러 장의 첫 장) 지난 공유에서 남은 파일을 지운다.
        // 공유 버튼은 누를 때마다 새로 렌더링하고, 새 저장은 이전 공유 시트가 닫힌 뒤에만 일어나므로
        // 쓰는 중인 파일은 지우지 않는다. 둘째 장부터는 같은 묶음이라 다시 훑지 않는다.
        if pageNumber == nil || pageNumber == 1 {
            removeSharedFiles(olderThan: staleShareFileAge)
        }
        let fileManager = FileManager.default
        do {
            try fileManager.createDirectory(at: shareDirectory, withIntermediateDirectories: true)
        } catch {
            return nil
        }
        let timestamp = Int(Date().timeIntervalSince1970)
        // 같은 초·같은 쪽 번호 안에서만 구분하면 되므로 UUID 앞 8자(32비트)면 충분하다.
        let uniqueSuffix = UUID().uuidString.prefix(8)
        let page = pageNumber.map { String(format: "_%03d", $0) } ?? ""
        let url = shareDirectory
            .appendingPathComponent("share_\(timestamp)\(page)_\(uniqueSuffix).png")
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }

    // MARK: - 임시 파일 정리

    /// 공유용 임시 PNG를 모아 두는 폴더(tmp/Share). iOS는 tmp를 언제 비울지 보장하지 않아서
    /// 1080×1350 PNG가 공유할 때마다 쌓이므로 직접 정리한다.
    private static var shareDirectory: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("Share", isDirectory: true)
    }

    /// 새 공유를 시작할 때 이보다 오래된 공유 파일은 지난 공유에서 남은 것으로 보고 지운다.
    /// 시트가 닫힌 뒤에도 받는 쪽(공유 확장 등)이 파일을 마저 읽을 여유를 두려고 바로 지우지 않는다.
    /// 그보다 최근 파일은 다음 공유나 다음 앱 시작 때 지워진다.
    private static let staleShareFileAge: TimeInterval = 10 * 60

    /// 공유 폴더에서 수정 시각이 `age`초보다 오래된 파일을 지운다. `0`이면 모두 지운다.
    static func removeSharedFiles(olderThan age: TimeInterval) {
        let fileManager = FileManager.default
        guard let urls = try? fileManager.contentsOfDirectory(
            at: shareDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey]
        ) else { return }
        let cutoff = Date().addingTimeInterval(-age)
        for url in urls {
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?
                .contentModificationDate ?? .distantPast
            if modified <= cutoff {
                try? fileManager.removeItem(at: url)
            }
        }
    }

    /// 앱을 시작할 때 부른다. 이때는 공유 시트가 떠 있을 수 없으므로 공유 파일을 모두 지운다.
    /// 예전 버전이 tmp 바로 아래에 남긴 `share_*.png`도 함께 지운다.
    static func removeAllSharedFiles() {
        removeSharedFiles(olderThan: 0)
        let fileManager = FileManager.default
        let tmp = fileManager.temporaryDirectory
        guard let names = try? fileManager.contentsOfDirectory(atPath: tmp.path) else { return }
        for name in names where name.hasPrefix("share_") && name.hasSuffix(".png") {
            try? fileManager.removeItem(at: tmp.appendingPathComponent(name))
        }
    }
}
