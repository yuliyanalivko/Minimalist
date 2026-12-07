import SwiftUI

/// Sign-in screen with email + password authentication.
struct SignInView: View {
    @State private var viewModel: SignInViewModel
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case email
        case password
    }
    
    var onPresentSignUp: (() -> Void)?
    var onSuccessDismiss: (() -> Void)?
    
    init(viewModel: SignInViewModel? = nil,
         onPresentSignUp: (() -> Void)? = nil,
         onSuccessDismiss: (() -> Void)? = nil) {
        self._viewModel = State(wrappedValue: viewModel ?? SignInViewModel())
        self.onPresentSignUp = onPresentSignUp
        self.onSuccessDismiss = onSuccessDismiss
    }
    
    private var isFormComplete: Bool {
        !viewModel.email.isEmpty && !viewModel.password.isEmpty
    }
    
    var body: some View {
        SheetContainerView(title: "Sign in") {
            VStack(spacing: 30) {
                Image(systemName: "person.badge.key.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 56, height: 56)
                    .foregroundStyle(Color.AppColor.primary)
                
                VStack(spacing: 24) {
                    emailField
                    passwordField
                }
            }
            .defaultHorizontalScreenPadding()
        } footer: {
            VStack(spacing: 16) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.AppFont.caption)
                        .foregroundStyle(Color.AppColor.error)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                
                Button {
                    Task { await viewModel.handleSubmit() }
                } label: {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Next")
                            .font(.AppFont.headline)
                            .textCase(.uppercase)
                            .frame(maxWidth: .infinity)
                        
                    }
                }
                .disabled(viewModel.isLoading || !isFormComplete)
                .buttonStyle(PrimaryButtonStyle())
                
                Button {
                    onPresentSignUp?()
                } label: {
                    HStack(spacing: 4) {
                        Text("Don't have an account?")
                            .font(.AppFont.body)
                            .foregroundStyle(Color.AppColor.textSecondary)
                        
                        Text("Sign up")
                            .font(.AppFont.body)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.AppColor.primary)
                    }
                }
                .buttonStyle(.plain)
            }
            .defaultHorizontalScreenPadding()
            .frame(maxWidth: .infinity)
        }
        .task {
            focusedField = .email
        }
        .onChange(of: viewModel.successDismissed) { _, _ in
            onSuccessDismiss?()
        }
    }
    
    private var emailField: some View {
        TextField("Email", text: $viewModel.email)
            .font(.AppFont.inputText)
            .keyboardType(.emailAddress)
            .autocapitalization(.none)
            .disableAutocorrection(true)
            .textFieldStyle(.plain)
            .focused($focusedField, equals: .email)
            .onSubmit {
                focusedField = .password
            }
    }
    
    private var passwordField: some View {
        SecureField("Password", text: $viewModel.password)
            .font(.AppFont.inputText)
            .textFieldStyle(.plain)
            .focused($focusedField, equals: .password)
            .onSubmit {
                if isFormComplete { Task { await viewModel.handleSubmit() } }
            }
    }
}
