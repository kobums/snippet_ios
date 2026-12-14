import Foundation

// MARK: - CalendarMonth

/// 일요일 시작 월간 달력 그리드 계산 — 대시보드 미니 달력·전체 달력·공유 카드가 함께 쓴다.
struct CalendarMonth {

    /// 요일 헤더 (일요일 시작).
    static let weekdaySymbols = ["일", "월", "화", "수", "목", "금", "토"]

    let year: Int
    let month: Int
    var calendar: Calendar = .current

    /// 해당 월의 일 수 (계산 실패 시 30).
    var daysInMonth: Int {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        guard let date = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: date) else { return 30 }
        return range.count
    }

    /// 1일 앞에 비워 둘 칸 수 (일요일 = 0).
    var firstWeekday: Int {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 1
        guard let date = calendar.date(from: comps) else { return 0 }
        return (calendar.component(.weekday, from: date) - 1 + 7) % 7
    }

    /// 날짜가 들어가는 주(행) 수.
    var weekCount: Int {
        Int(ceil(Double(firstWeekday + daysInMonth) / 7.0))
    }

    /// 그리드 `row`행 `column`열 칸의 날짜 — 이 달 밖의 빈칸이면 nil.
    func day(row: Int, column: Int) -> Int? {
        let day = row * 7 + column - firstWeekday + 1
        return day >= 1 && day <= daysInMonth ? day : nil
    }

    /// 오늘이 이 달이면 오늘 날짜(일), 아니면 nil.
    var today: Int? {
        let c = calendar.dateComponents([.year, .month, .day], from: .now)
        guard c.year == year, c.month == month else { return nil }
        return c.day
    }
}

// MARK: - 완독일

extension UserBookDto {

    /// 완독한 책이고 완독일(endDate)이 해당 연·월이면 그 날짜(일), 아니면 nil.
    func completedDay(year: Int, month: Int, calendar: Calendar = .current) -> Int? {
        guard status == .completed,
              let end = endDate,
              let date = APIDate.parseDay(end) ?? APIDate.parseDateTime(end) else { return nil }
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        guard comps.year == year, comps.month == month else { return nil }
        return comps.day
    }
}

extension Sequence where Element == UserBookDto {

    /// 해당 연·월에 완독한 책을 완독일(일)별로 묶는다. 날짜 안의 순서는 원래 순서를 지킨다.
    func completedByDay(year: Int, month: Int) -> [Int: [UserBookDto]] {
        var result: [Int: [UserBookDto]] = [:]
        for book in self {
            if let day = book.completedDay(year: year, month: month) {
                result[day, default: []].append(book)
            }
        }
        return result
    }
}
