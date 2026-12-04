import Testing
import SwiftUI
@testable import Minimalist

@Suite @MainActor
struct FavoritesRouterTests {

    @Test("path should be empty")
    func init_emptyPath() {
        let router = FavoritesRouter()
        
        #expect(router.path.count == 0)
    }
}
