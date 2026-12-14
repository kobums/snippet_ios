import Foundation

/// API 엔드포인트 기술자. path는 `/api` 이후의 상대 경로 (예: "/auth/login").
struct Endpoint: Sendable {
    enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case patch = "PATCH"
        case delete = "DELETE"
    }

    let method: Method
    let path: String
    var queryItems: [URLQueryItem] = []
    var body: Data?
    var contentType: String?

    init(
        _ method: Method,
        _ path: String,
        queryItems: [URLQueryItem] = [],
        body: Data? = nil,
        contentType: String? = nil
    ) {
        self.method = method
        self.path = path
        self.queryItems = queryItems
        self.body = body
        self.contentType = (body != nil && contentType == nil) ? "application/json" : contentType
    }

    /// JSON 바디를 가진 엔드포인트 생성.
    init(
        _ method: Method,
        _ path: String,
        queryItems: [URLQueryItem] = [],
        json: any Encodable
    ) throws {
        let data: Data
        do {
            data = try JSONCoding.encoder.encode(json)
        } catch {
            throw APIError.unknown("요청 데이터 인코딩에 실패했습니다")
        }
        self.init(method, path, queryItems: queryItems, body: data, contentType: "application/json")
    }
}

// MARK: - 쿼리 파라미터 헬퍼

extension URLQueryItem {
    /// 정수 값 쿼리 파라미터.
    init(name: String, value: Int) {
        self.init(name: name, value: String(value))
    }
}

extension Array where Element == URLQueryItem {
    /// 선택 기간 파라미터 `year`·`month` — 값이 있는 것만 이 순서로 담는다 (nil이면 키 생략 → 서버 기본값).
    static func period(year: Int?, month: Int? = nil) -> [URLQueryItem] {
        var items: [URLQueryItem] = []
        items.append("year", ifPresent: year)
        items.append("month", ifPresent: month)
        return items
    }

    /// 값이 있을 때만 정수 파라미터를 붙인다.
    mutating func append(_ name: String, ifPresent value: Int?) {
        if let value { append(URLQueryItem(name: name, value: value)) }
    }

    /// 값이 있을 때만 문자열 파라미터를 붙인다.
    mutating func append(_ name: String, ifPresent value: String?) {
        if let value { append(URLQueryItem(name: name, value: value)) }
    }
}
