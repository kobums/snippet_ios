import UIKit
#if canImport(FirebaseCore)
import FirebaseCore
#endif

/// UIApplicationDelegate — SwiftUI 앱에서 `@UIApplicationDelegateAdaptor`로 연결.
///
/// 역할: APNs 원격 알림 토큰 수신 콜백을 `PushNotificationManager`로 전달한다.
/// SwiftUI `@main` 진입점은 `SnippetApp.swift`가 담당하므로 이 클래스는 직접
/// `application(_:didFinishLaunchingWithOptions:)`를 오버라이드하지 않아도 된다.
///
/// ## Firebase 자동 활성화
/// Firebase SDK(FirebaseCore)를 SPM으로 추가하면 `#if canImport`로 아래 `FirebaseApp.configure()`가
/// 자동 활성화된다(코드 수정 불필요). GoogleService-Info.plist·Push capability 추가는 `FCM-SETUP.md` 참고.
final class AppDelegate: NSObject, UIApplicationDelegate {

    // MARK: - 앱 시작

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        #if canImport(FirebaseCore)
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
        #endif
        // configure() 직후 Firebase가 캐시된 토큰으로 등록 콜백을 1회 발화하므로,
        // 델리게이트는 반드시 여기서 선점해야 한다. Task로 미루면 그 발화를 놓친다.
        MainActor.assumeIsolated {
            PushNotificationManager.shared.configureDelegates()
            // 이전 실행이 강제 종료돼 잠금화면에 남은 독서 타이머 Live Activity 정리.
            // 단, 복구 가능한 세션이 있으면 그대로 둔다 — 타이머는 wall-clock 기반이라
            // 잠금화면 표시가 계속 유효하고, "이어 읽기" 시 recover()가 활동을 재동기화한다.
            // (Android에서 알림이 프로세스 종료 후에도 유지되는 것과 동일한 동작)
            if ReadingTimer.peekPersistedSession() == nil {
                ReadingActivityController.shared.cleanupOrphans()
            }
            // 지난 실행에서 공유하고 남은 임시 PNG 정리(이때는 공유 시트가 떠 있을 수 없다).
            ShareCardRenderer.removeAllSharedFiles()
        }
        return true
    }

    // MARK: - APNs 토큰 수신

    /// APNs 등록 성공 — 토큰을 `PushNotificationManager`로 전달.
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Task { @MainActor in
            PushNotificationManager.shared.apnsTokenReceived(deviceToken)
        }
    }

    /// APNs 등록 실패 — 오류를 `PushNotificationManager`로 전달.
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        Task { @MainActor in
            PushNotificationManager.shared.apnsRegistrationFailed(error)
        }
    }
}
