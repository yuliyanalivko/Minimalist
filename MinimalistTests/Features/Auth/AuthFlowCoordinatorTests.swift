import Testing
import SwiftUI
@testable import Minimalist

@MainActor
struct AuthFlowCoordinatorTests {

    @Test("initial activeSheet should be nil")
    func init_activeSheet_nil() {
        let coordinator = AuthFlowCoordinator()
        #expect(coordinator.activeSheet == nil)
    }

    @Test("presentSignIn sets activeSheet to signIn")
    func presentSignIn_setsActiveSheet() {
        let coordinator = AuthFlowCoordinator()
        coordinator.presentSignIn()
        #expect(coordinator.activeSheet?.id == 1)
    }

    @Test("presentSignUp sets activeSheet to signUp")
    func presentSignUp_setsActiveSheet() {
        let coordinator = AuthFlowCoordinator()
        coordinator.presentSignUp()
        #expect(coordinator.activeSheet?.id == 2)
    }

    @Test("dismiss clears activeSheet")
    func dismiss_clearsActiveSheet() {
        let coordinator = AuthFlowCoordinator()
        coordinator.presentSignIn()
        #expect(coordinator.activeSheet != nil)
        coordinator.dismiss()
        #expect(coordinator.activeSheet == nil)
    }

    @Test("presentSignUp after signIn replaces the sheet")
    func presentSignUp_afterSignIn_replacesSheet() {
        let coordinator = AuthFlowCoordinator()
        coordinator.presentSignIn()
        coordinator.presentSignUp()
        #expect(coordinator.activeSheet?.id == 2)
    }

    @Test("multiple dismiss calls are safe")
    func multipleDismiss_safe() {
        let coordinator = AuthFlowCoordinator()
        coordinator.dismiss()
        coordinator.dismiss()
        coordinator.dismiss()
        #expect(coordinator.activeSheet == nil)
    }
}
