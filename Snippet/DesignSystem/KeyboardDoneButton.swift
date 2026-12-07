import SwiftUI

extension View {
    /// return 키가 없어 스스로 닫히지 않는 키보드(숫자 키패드, 여러 줄 입력기) 위에 '완료' 버튼을 올린다.
    ///
    /// 숫자 키패드는 `.onSubmit`이 불리지 않으므로, 이 버튼이 없으면 입력을 끝낼 방법이 없다.
    /// 입력창을 담은 스크롤 뷰에 건다. 키보드 툴바(`placement: .keyboard`)가 아니라 아래쪽 안전 영역에
    /// 넣는 이유: iOS 26의 키보드 툴바는 내용 위에 떠서, 오른쪽 끝에 있는 입력창을 그대로 가린다.
    /// 안전 영역에 넣으면 스크롤 뷰가 버튼 높이만큼 입력창을 더 올려 준다.
    ///
    /// - Parameters:
    ///   - isActive: 대상 입력창에 포커스가 있을 때만 true.
    ///   - action: 버튼을 눌렀을 때 할 일. 포커스 해제까지 호출부가 맡는다.
    func keyboardDoneButton(isActive: Bool, action: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            if isActive {
                HStack {
                    Spacer()
                    Button("완료", action: action)
                        .fontWeight(.semibold)
                        .buttonStyle(.glass)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
    }
}
