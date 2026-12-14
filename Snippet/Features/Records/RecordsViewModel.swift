import SwiftUI

// MARK: - RecordsViewModel

/// 독서 기록 탭 전용 ViewModel.
/// 월별 기록 로드(타입 필터), 기록 추가/수정/삭제,
/// 전체 독서 세션 목록(책 제목별 그룹핑).
@MainActor
@Observable
final class RecordsViewModel {

    // MARK: - 기록 탭 상태

    var selectedYear: Int = Calendar.current.component(.year, from: .now)
    var selectedMonth: Int = Calendar.current.component(.month, from: .now)

    /// 서버에서 받아온 월별 전체 기록
    var monthlyRecords: [RecordDto] = []

    var isLoadingRecords = false
    var recordsError: String? = nil

    // MARK: - 세션 탭 상태

    var allSessions: [ReadingSessionDto] = []
    var isLoadingSessions = false
    var sessionsError: String? = nil

    // MARK: - 서비스

    private let recordService = RecordService()
    private let sessionService = ReadingSessionService()

    // MARK: - 파생 계산 (타입 필터)

    func records(for type: RecordType?) -> [RecordDto] {
        guard let type else { return monthlyRecords }
        return monthlyRecords.filter { $0.type == type }
    }

    /// 책별 그룹핑된 기록. 제목이 같은 다른 책이 합쳐지지 않도록 bookId를 키로 사용한다.
    /// (키 순서는 첫 등장 순서 유지)
    func groupedRecords(for type: RecordType?) -> [(groupId: Int, bookTitle: String, records: [RecordDto])] {
        records(for: type).groupedInOrder(by: \.bookId).map { group in
            (groupId: group.key, bookTitle: group.items.first?.bookTitle ?? "", records: group.items)
        }
    }

    /// 책별 그룹핑된 세션. 항상 존재하는 userBookId를 키로 사용한다
    /// (세션 DTO의 bookId는 누락 시 0이라 그룹이 뭉칠 수 있음).
    var groupedSessions: [(groupId: Int, bookTitle: String, sessions: [ReadingSessionDto])] {
        allSessions.groupedInOrder(by: \.userBookId).map { group in
            (groupId: group.key, bookTitle: group.items.first?.bookTitle ?? "", sessions: group.items)
        }
    }

    // MARK: - 로드 메서드

    /// 월 이동 연타 시 늦게 도착한 이전 달 응답이 현재 달 화면을 덮어쓰지 않도록
    /// 세대 토큰으로 최신 요청만 상태에 반영한다. (@MainActor라 증가/비교는 직렬화됨)
    private var recordsLoadID = 0

    func loadRecords() async {
        recordsLoadID += 1
        let loadID = recordsLoadID
        isLoadingRecords = true
        recordsError = nil
        let result = try? await recordService.fetchMonthly(
            year: selectedYear,
            month: selectedMonth
        )
        // 스테일 응답이면 버린다. isLoading 해제는 최신 요청이 담당한다.
        guard loadID == recordsLoadID else { return }
        isLoadingRecords = false
        monthlyRecords = result ?? []
        if result == nil {
            recordsError = "기록을 불러올 수 없습니다"
        }
    }

    func loadSessions() async {
        isLoadingSessions = true
        sessionsError = nil
        defer { isLoadingSessions = false }
        let result = try? await sessionService.fetchAll()
        allSessions = result ?? []
        if result == nil {
            sessionsError = "독서 세션을 불러올 수 없습니다"
        }
    }

    func changeMonth(year: Int, month: Int) async {
        selectedYear = year
        selectedMonth = month
        await loadRecords()
    }

    // MARK: - 기록 추가

    @discardableResult
    func addRecord(_ request: RecordAddRequest) async -> Bool {
        do {
            _ = try await recordService.add(request)
        } catch {
            return false
        }
        await loadRecords()
        return true
    }

    // MARK: - 기록 수정

    @discardableResult
    func updateRecord(id: Int, _ request: RecordUpdateRequest) async -> Bool {
        let updated = try? await recordService.update(id: id, request)
        if updated != nil {
            await loadRecords()
            return true
        }
        return false
    }

    // MARK: - 기록 삭제

    @discardableResult
    func deleteRecord(id: Int) async -> Bool {
        do {
            try await recordService.delete(id: id)
        } catch {
            // 실패를 호출부에 알려 사용자가 "삭제됐다"고 오인하지 않게 한다.
            return false
        }
        await loadRecords()
        return true
    }
}

private extension Array {
    /// 키별로 묶되, 그룹 순서는 키가 처음 나온 순서를, 그룹 안 순서는 원래 순서를 지킨다.
    func groupedInOrder<Key: Hashable>(by key: (Element) -> Key) -> [(key: Key, items: [Element])] {
        var order: [Key] = []
        var groups: [Key: [Element]] = [:]
        for element in self {
            let groupKey = key(element)
            if groups[groupKey] == nil { order.append(groupKey) }
            groups[groupKey, default: []].append(element)
        }
        return order.map { (key: $0, items: groups[$0] ?? []) }
    }
}
