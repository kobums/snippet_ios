import SwiftUI
import UIKit

// MARK: - ActivityShareSheet

/// UIActivityViewController를 SwiftUI에서 사용하기 위한 래퍼.
///
/// SwiftUI `.sheet` 안에 넣어 시트로 표시하므로 popover anchor는 필요 없다.
struct ActivityShareSheet: UIViewControllerRepresentable {

    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
