import SwiftUI

/// Displays a prompt to authenticate when accessing a gated feature.
struct AuthRequiredPromptView: View {
    var title: String = "Sign in required"
    var message: String = "You need to be signed in to use this feature."
    var actionLabel: String = "Sign In"
    
    var onAction: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill")
                .font(.AppFont.headline)
                .foregroundStyle(Color.AppColor.textSecondary)
            
            Text(title)
                .font(.AppFont.headline)
                .multilineTextAlignment(.center)
            
            Text(message)
                .font(.AppFont.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.AppColor.textSecondary)
            
            Button(actionLabel) {
                onAction?()
            }
            .buttonStyle(PrimaryButtonStyle())
            .frame(maxWidth: 200)
        }
        .padding(.horizontal, 40)
    }
}

#Preview {
    AuthRequiredPromptView {
        // no-op for preview
    }
}
