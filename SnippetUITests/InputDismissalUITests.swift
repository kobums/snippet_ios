import XCTest

/// 입력창 회귀 테스트.
///
/// 숫자 키패드에는 return 키가 없어, 닫는 경로를 따로 만들지 않으면 키패드가 화면에 남는다(v1.0.37까지의 버그).
/// 각 화면은 Debug 전용 실행 인자(`-debugScreen`, `-debugFocus` — `Snippet/App/DebugLaunch.swift`)로
/// 로그인 없이 샘플 데이터로 띄운다. 서버 호출이 필요 없는 동작만 검사한다.
final class InputDismissalUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    // MARK: - 책 상세: 읽은 페이지

    func testBookDetail_doneButtonDismissesKeypad() {
        launch(screen: "bookDetail", focus: "bookPage")
        let field = app.textFields["읽은 페이지"]
        assertFocused(field)

        app.buttons["완료"].tap()

        assertNotFocused(field)
    }

    func testBookDetail_saveButtonDismissesKeypad() {
        launch(screen: "bookDetail", focus: "bookPage")
        let field = app.textFields["읽은 페이지"]
        assertFocused(field)

        app.buttons["읽은 페이지 저장"].tap()

        assertNotFocused(field)
    }

    func testBookDetail_scrollDismissesKeypad() {
        launch(screen: "bookDetail", focus: "bookPage")
        let field = app.textFields["읽은 페이지"]
        assertFocused(field)

        app.scrollViews.firstMatch.swipeUp()

        XCTAssertTrue(app.buttons["완료"].waitForNonExistence(timeout: 3), "스크롤해도 키패드가 내려가지 않았다")
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    func testBookDetail_scrollDiscardsUnsavedPage() {
        launch(screen: "bookDetail", focus: "bookPage")
        let field = app.textFields["읽은 페이지"]
        assertFocused(field)

        // 샘플 책은 120페이지까지 읽은 상태 — 9를 붙여 1209로 만든 뒤 저장하지 않고 스크롤한다.
        field.typeText("9")
        app.scrollViews.firstMatch.swipeUp()

        XCTAssertTrue(app.buttons["완료"].waitForNonExistence(timeout: 3))
        XCTAssertEqual(field.value as? String, "120", "저장하지 않은 입력은 저장된 값으로 돌아가야 한다")
    }

    func testBookDetail_outOfRangePageIsRejected() {
        launch(screen: "bookDetail", focus: "bookPage")
        let field = app.textFields["읽은 페이지"]
        assertFocused(field)

        // 샘플 책은 120 / 248 페이지 — 뒤에 9를 붙이면 1209.
        field.typeText("9")
        app.buttons["완료"].tap()

        XCTAssertTrue(app.alerts["저장하지 못했어요"].waitForExistence(timeout: 3))
        app.alerts.buttons["확인"].tap()
        XCTAssertEqual(field.value as? String, "120", "잘못된 입력은 원래 값으로 돌아가야 한다")
    }

    // MARK: - 독서 완료: 종료 페이지

    func testSessionComplete_doneButtonDismissesKeypad() {
        launch(screen: "sessionComplete", focus: "sessionEndPage")
        let field = app.textFields["종료 페이지"]
        assertFocused(field)

        app.buttons["완료"].tap()

        assertNotFocused(field)
        XCTAssertTrue(app.buttons["기록 저장"].isHittable, "키패드가 내려간 뒤 저장 버튼을 누를 수 있어야 한다")
    }

    func testSessionComplete_endPageOverTotalIsRejected() {
        launch(screen: "sessionComplete", focus: "sessionEndPage")
        let field = app.textFields["종료 페이지"]
        assertFocused(field)

        // 샘플 책은 전체 248 페이지.
        field.typeText("999")
        app.buttons["기록 저장"].tap()

        XCTAssertTrue(
            app.staticTexts["종료 페이지는 전체 페이지(248p) 이하여야 합니다."].waitForExistence(timeout: 3)
        )
        XCTAssertTrue(app.buttons["기록 저장"].exists, "저장하지 않고 입력 화면에 남아야 한다")
    }

    func testSessionComplete_endPageBelowStartIsRejected() {
        launch(screen: "sessionComplete", focus: "sessionEndPage")
        let field = app.textFields["종료 페이지"]
        assertFocused(field)

        // 샘플 세션은 120 페이지에서 시작.
        field.typeText("10")
        app.buttons["기록 저장"].tap()

        XCTAssertTrue(
            app.staticTexts["종료 페이지는 시작 페이지(120p) 이상이어야 합니다."].waitForExistence(timeout: 3)
        )
    }

    // MARK: - 기록 작성

    func testAddRecord_pageFieldDoneDismissesKeypad() {
        launch(screen: "addRecord", focus: "recordPage")
        let done = app.buttons["완료"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "페이지 입력창에 포커스가 가면 '완료'가 떠야 한다")

        done.tap()

        XCTAssertTrue(done.waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    func testAddRecord_bodyEditorDoneDismissesKeyboard() {
        launch(screen: "addRecord", focus: "recordBody")
        let done = app.buttons["완료"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "본문 입력기에 포커스가 가면 '완료'가 떠야 한다")

        done.tap()

        XCTAssertTrue(done.waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    func testAddRecord_noDoneButtonWithoutFocus() {
        launch(screen: "addRecord", focus: nil)
        XCTAssertTrue(app.navigationBars.buttons["저장"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["완료"].exists, "포커스가 없으면 '완료' 버튼이 보이면 안 된다")
    }

    // MARK: - 제안 작성

    func testAddSuggestion_doneButtonDismissesKeyboard() {
        launch(screen: "addSuggestion", focus: "suggestionContent")
        let done = app.buttons["완료"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))

        done.tap()

        XCTAssertTrue(done.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["제안 보내기"].isHittable, "키보드가 내려간 뒤 보내기 버튼을 누를 수 있어야 한다")
    }

    // MARK: - 독서 목표

    func testReadingGoal_saveIsDisabledUntilInputIsValid() {
        launch(screen: "readingGoal", focus: nil)
        app.buttons["목표 설정"].tap()

        let alert = app.alerts["독서 목표 설정"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        let save = alert.buttons["저장"]
        let field = alert.textFields.firstMatch

        XCTAssertFalse(save.isEnabled, "빈 값으로는 저장할 수 없어야 한다")

        field.typeText("0")
        XCTAssertFalse(save.isEnabled, "0으로는 저장할 수 없어야 한다")

        field.typeText("5")
        XCTAssertTrue(save.isEnabled, "05 → 5권은 저장할 수 있어야 한다")
    }

    // MARK: - 로그인

    func testLogin_labelsAreKorean() {
        launch(screen: "login", focus: nil)
        XCTAssertTrue(app.textFields["이메일"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.secureTextFields["비밀번호"].exists)
        XCTAssertTrue(app.buttons["로그인"].exists)

        // 빈 값으로 누르면 한국어 안내가 떠야 한다.
        app.buttons["로그인"].tap()
        XCTAssertTrue(app.staticTexts["이메일을 입력해 주세요"].waitForExistence(timeout: 3))
    }

    // MARK: - 도우미

    private func launch(screen: String, focus: String?) {
        var arguments = ["-debugScreen", screen]
        if let focus {
            arguments += ["-debugFocus", focus]
        }
        app.launchArguments = arguments
        app.launch()
    }

    /// 입력창이 포커스를 얻고 '완료' 버튼이 뜰 때까지 기다린다.
    private func assertFocused(_ field: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(field.waitForExistence(timeout: 5), "입력창을 찾지 못했다", file: file, line: line)
        XCTAssertTrue(app.buttons["완료"].waitForExistence(timeout: 5), "'완료' 버튼이 뜨지 않았다", file: file, line: line)
        XCTAssertTrue(hasKeyboardFocus(field), "입력창에 포커스가 없다", file: file, line: line)
    }

    /// '완료' 버튼과 소프트웨어 키보드가 사라지고 입력창이 포커스를 잃었는지 확인한다.
    private func assertNotFocused(_ field: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.buttons["완료"].waitForNonExistence(timeout: 3), "'완료' 버튼이 남아 있다", file: file, line: line)
        XCTAssertFalse(app.keyboards.firstMatch.exists, "키보드가 남아 있다", file: file, line: line)
        XCTAssertFalse(hasKeyboardFocus(field), "입력창에 포커스가 남아 있다", file: file, line: line)
    }

    /// 하드웨어 키보드가 연결된 시뮬레이터에서는 소프트웨어 키보드가 뜨지 않으므로 포커스 자체를 본다.
    private func hasKeyboardFocus(_ element: XCUIElement) -> Bool {
        (element.value(forKey: "hasKeyboardFocus") as? Bool) ?? false
    }
}
