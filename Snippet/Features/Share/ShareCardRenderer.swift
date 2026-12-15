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
        let timestamp = Int(Date().timeIntervalSince1970)
        // 같은 초·같은 쪽 번호 안에서만 구분하면 되므로 UUID 앞 8자(32비트)면 충분하다.
        let uniqueSuffix = UUID().uuidString.prefix(8)
        let page = pageNumber.map { String(format: "_%03d", $0) } ?? ""
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("share_\(timestamp)\(page)_\(uniqueSuffix).png")
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}
