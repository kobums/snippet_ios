import SwiftUI

// MARK: - 카드 배경
//
// 화면마다 같은 배경·반경·테두리 조합을 복사해 쓰던 것을 이름 있는 modifier로 모은다.
// 값은 기존 화면 그대로다 (반경 12 = AppRadius.cardLarge, 16 = AppRadius.sheet).

extension View {

    /// 채운 카드 — `secondarySystemBackground` 바탕 (기본 반경 12).
    func filledCardBackground(cornerRadius: CGFloat = AppRadius.cardLarge) -> some View {
        background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: cornerRadius))
    }

    /// 테두리 카드 — `systemBackground` 바탕 + 0.5pt 구분선 테두리 (기본 반경 12).
    func outlinedCardBackground(cornerRadius: CGFloat = AppRadius.cardLarge) -> some View {
        background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color(.separator), lineWidth: 0.5)
            )
    }

    /// 대시보드·통계 섹션 패널 — `regularMaterial` 바탕 (반경 16).
    func materialPanelBackground() -> some View {
        background(.regularMaterial, in: RoundedRectangle(cornerRadius: AppRadius.sheet))
    }
}
