import Testing
@testable import Minimalist

@MainActor
struct MainTabViewModelScheduleNotificationTests {
    
    @Test("Should schedule a notification when authenticated and cart is not empty")
    func scheduleNotification_setNotificationId_whenAuthenticatedAndCartNotEmpty() {
        let vm = MainTabViewModel(
            cartService: MockCartManager(items: [item]),
            isAuthenticated: { true }
        )
        
        vm.scheduleNotification()
        
        #expect(vm.notificationId != nil)
    }
    
    @Test("Should not schedule a notification when unauthenticated")
    func scheduleNotification_doesNothing_whenUnauthenticated() {
        let vm = MainTabViewModel(
            cartService: MockCartManager(items: [item]),
            isAuthenticated: { false }
        )
        
        vm.scheduleNotification()
        
        #expect(vm.notificationId == nil)
    }
    
    @Test("Should not schedule a notification when the cart is empty")
    func scheduleNotification_doesNothing_whenCartIsEmpty() {
        let vm = MainTabViewModel(
            isAuthenticated: { true }
        )
        
        vm.scheduleNotification()
        
        #expect(vm.notificationId == nil)
    }
    
    @Test("Should not schedule a notification when both conditions fail")
    func scheduleNotification_doesNothing_whenGuestAndCartNotEmpty() {
        let vm = MainTabViewModel(
            cartService: MockCartManager(items: [item]),
            isAuthenticated: { false }
        )
        
        vm.scheduleNotification()
        
        #expect(vm.notificationId == nil)
    }
}
