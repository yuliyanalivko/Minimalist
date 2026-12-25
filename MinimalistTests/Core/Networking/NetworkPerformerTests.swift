import Testing
import Foundation
@testable import Minimalist

/// Serialized because the 401 test posts on the global `NotificationCenter` while the
/// 403 test observes the same name; in parallel they would interfere with each other.
@Suite(.serialized)
struct NetworkPerformerTests {
    
    private func makeMockSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        
        return URLSession(configuration: configuration)
    }

    @Test("Should successfully return data when HTTP status code is 2xx")
    func execute_withValidStatusCode_returnsData() async throws {
        let session = makeMockSession()
        let url = URL(string: "https://example.com/categories")!
        var request = URLRequest(url: url)
        
        let testToken = UUID().uuidString
        request.setValue(testToken, forHTTPHeaderField: MockURLProtocol.tokenHeader)
        
        let expectedData = mockCategories.data(using: .utf8)!
        
        MockURLProtocol.register(token: testToken) { _ in
            return (
                HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                expectedData
            )
        }
        
        defer { MockURLProtocol.unregister(token: testToken) }
        
        let receivedData = try await session.execute(request: request)
        
        #expect(receivedData == expectedData)
    }

    @Test(
        "Should throw a NetworkHTTPError carrying the status code when HTTP status is not 2xx",
        arguments: [301, 400, 401, 404, 500]
    )
    func execute_withInvalidStatusCode_throwsNetworkHTTPError(statusCode: Int) async throws {
        let session = makeMockSession()
        let url = URL(string: "https://api.example.com/categories")!
        var request = URLRequest(url: url)
        
        let testToken = "\(UUID().uuidString)-\(statusCode)"
        request.setValue(testToken, forHTTPHeaderField: MockURLProtocol.tokenHeader)
        
        MockURLProtocol.register(token: testToken) { _ in
            return (
                HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)!,
                Data()
            )
        }
        
        defer { MockURLProtocol.unregister(token: testToken) }
        
        await #expect(throws: NetworkHTTPError.self) {
            _ = try await session.execute(request: request)
        }
    }

    @Test("Should flag a 401 response as unauthorized and post the unauthorized notification")
    func execute_withUnauthorizedStatus_flagsAndPostsNotification() async throws {
        let session = makeMockSession()
        let url = URL(string: "https://api.example.com/categories")!
        var request = URLRequest(url: url)
        
        let testToken = "\(UUID().uuidString)-401"
        request.setValue(testToken, forHTTPHeaderField: MockURLProtocol.tokenHeader)
        
        MockURLProtocol.register(token: testToken) { _ in
            return (
                HTTPURLResponse(url: url, statusCode: 401, httpVersion: nil, headerFields: nil)!,
                Data()
            )
        }
        
        defer { MockURLProtocol.unregister(token: testToken) }
        
        // `queue: nil` delivers the notification synchronously on the posting thread, so the
        // box is populated by the time `execute` throws.
        final class Capture: @unchecked Sendable { var received: NetworkHTTPError? }
        let capture = Capture()
        let observer = NotificationCenter.default.addObserver(
            forName: .minimalistDidReceiveUnauthorized,
            object: nil,
            queue: nil
        ) { notification in
            capture.received = notification.object as? NetworkHTTPError
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        
        await #expect(throws: NetworkHTTPError.self) {
            _ = try await session.execute(request: request)
        }
        
        #expect(capture.received?.statusCode == 401)
        #expect(capture.received?.isUnauthorized == true)
    }

    @Test("Should not post the unauthorized notification for a non-401 error status")
    func execute_withForbiddenStatus_doesNotPostUnauthorizedNotification() async throws {
        let session = makeMockSession()
        let url = URL(string: "https://api.example.com/categories")!
        var request = URLRequest(url: url)
        
        let testToken = "\(UUID().uuidString)-403"
        request.setValue(testToken, forHTTPHeaderField: MockURLProtocol.tokenHeader)
        
        MockURLProtocol.register(token: testToken) { _ in
            return (
                HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!,
                Data()
            )
        }
        
        defer { MockURLProtocol.unregister(token: testToken) }
        
        final class Capture: @unchecked Sendable { var received = false }
        let capture = Capture()
        let observer = NotificationCenter.default.addObserver(
            forName: .minimalistDidReceiveUnauthorized,
            object: nil,
            queue: nil
        ) { _ in
            capture.received = true
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        
        await #expect(throws: NetworkHTTPError.self) {
            _ = try await session.execute(request: request)
        }
        
        #expect(capture.received == false)
    }
}