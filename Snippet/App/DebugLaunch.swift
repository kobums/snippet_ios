import SwiftUI

// MARK: - Debug 실행 인자
//
// 시뮬레이터에서 탭으로 만들 수 없는 상태(특정 화면 + 키보드가 올라온 상태)를 스크린샷으로 확인하기 위한
// Debug 빌드 전용 진입점. Release 빌드에는 아무것도 들어가지 않는다.
//
//   xcrun simctl launch <UDID> com.gowoobro.snippet -debugScreen bookDetail -debugFocus bookPage
//
// -debugScreen : bookDetail | sessionComplete | addRecord | addSuggestion | readingGoal | login | register
// -debugFocus  : bookPage | sessionEndPage | recordBody | recordPage | suggestionContent

extension View {
    /// Debug 빌드에서 `-debugFocus <name>`이 이 이름과 같으면 화면이 뜬 뒤 포커스를 준다. Release에서는 아무 일도 하지 않는다.
    func debugAutoFocus<Value: Hashable>(_ name: String, _ focus: FocusState<Value>.Binding, value: Value) -> some View {
        #if DEBUG
        task {
            guard DebugLaunch.focus == name else { return }
            // 화면 전환이 끝나기 전에 포커스를 주면 무시된다.
            try? await Task.sleep(for: .milliseconds(700))
            focus.wrappedValue = value
        }
        #else
        self
        #endif
    }
}

#if DEBUG

enum DebugLaunch {
    /// `-debugScreen <name>` — 로그인·탭 구조를 건너뛰고 해당 화면만 띄운다.
    static let screen = UserDefaults.standard.string(forKey: "debugScreen")
    /// `-debugFocus <name>` — 화면이 뜬 뒤 해당 입력창에 포커스를 준다.
    static let focus = UserDefaults.standard.string(forKey: "debugFocus")

    /// id는 서버에 있을 수 없는 값으로 둔다. 실기기 Debug 빌드는 운영 서버를 쓰므로,
    /// 실제 id를 쓰면 이 화면에서 누른 저장이 로그인한 계정의 책에 그대로 반영된다.
    static let sampleBook = UserBookDto(
        id: -1, bookId: -1, title: "데미안", author: "헤르만 헤세",
        coverUrl: "", type: .have, status: .reading,
        readPage: 120, totalPage: 248,
        createDate: "2024-01-01", startDate: "2024-01-01",
        endDate: nil, rating: nil, returnDate: nil
    )
}

/// `-debugScreen`으로 지정한 화면을 샘플 데이터로 띄운다. 서버 호출은 실패해도 화면은 그대로 보인다.
struct DebugScreenHost: View {

    let screen: String

    @State private var themeManager = ThemeManager()
    @State private var libraryViewModel = LibraryViewModel()
    @State private var timer = ReadingTimer()
    @State private var dashboardViewModel = DashboardViewModel()

    var body: some View {
        content
            .environment(themeManager)
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case "bookDetail":
            NavigationStack {
                BookDetailView(userBook: DebugLaunch.sampleBook, viewModel: libraryViewModel)
            }
        case "sessionComplete":
            SessionCompleteView(
                timer: timer,
                bookTitle: DebugLaunch.sampleBook.title,
                startPage: DebugLaunch.sampleBook.readPage,
                onFinish: {},
                onCancel: {}
            )
            .onAppear {
                guard timer.status == .idle else { return }
                timer.start(
                    userBookId: DebugLaunch.sampleBook.id,
                    startPage: DebugLaunch.sampleBook.readPage,
                    bookTitle: DebugLaunch.sampleBook.title,
                    totalPage: DebugLaunch.sampleBook.totalPage
                )
                timer.prepareFinish()
                // 다음 일반 실행에서 "이어 읽기" 제안이 뜨지 않게 영속 스냅샷을 지운다.
                ReadingTimer.clearPersistedSession()
            }
        case "addRecord":
            AddRecordView(initialType: .snippet, lockedBook: DebugLaunch.sampleBook)
        case "addSuggestion":
            NavigationStack {
                AddSuggestionView()
            }
        case "readingGoal":
            ReadingGoalCard(vm: dashboardViewModel)
                .padding()
        case "login":
            LoginView()
        case "register":
            NavigationStack {
                RegisterView()
            }
        default:
            Text("알 수 없는 -debugScreen: \(screen)")
        }
    }
}

#endif
