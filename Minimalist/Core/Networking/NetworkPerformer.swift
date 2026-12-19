import Foundation

protocol NetworkPerformer: Sendable {
    func execute(request: URLRequest) async throws -> Data
}

extension URLSession: NetworkPerformer {
    /// Executes a network request. Enforces successful HTTP status codes before releasing data to the application.
    ///
    /// A non-2xx response is surfaced as a `NetworkHTTPError` carrying the status code. A 401
    /// additionally posts `.minimalistDidReceiveUnauthorized` so the auth layer can force a
    /// sign-out (the active identity was rejected by the backend).
    /// - Parameter request: The target `URLRequest` to fulfill.
    /// - Returns: The downloaded server payload data.
    func execute(request: URLRequest) async throws -> Data {
        let (data, response) = try await data(for: request)

        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            let error = NetworkHTTPError(statusCode: httpResponse.statusCode, data: data)
            if error.isUnauthorized {
                NotificationCenter.default.post(
                    name: .minimalistDidReceiveUnauthorized,
                    object: error
                )
            }
            throw error
        }

        return data
    }
}
