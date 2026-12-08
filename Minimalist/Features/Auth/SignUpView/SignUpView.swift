import SwiftUI

/// Sign-up screen with email, password confirmation, and name.
struct SignUpView: View {
    @State private var viewModel: SignUpViewModel
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case name
        case email
        case password
        case confirmPassword
    }
    
    var onPresentSignIn: (() -> Void)?
    var onSuccessDismiss: (() -> Void)?
    
    init(viewModel: SignUpViewModel? = nil,
         onPresentSignIn: (() -> Void)? = nil,
         onSuccessDismiss: (() -> Void)? = nil) {
        self._viewModel = State(wrappedValue: viewModel ?? SignUpViewModel())
        self.onPresentSignIn = onPresentSignIn
        self.onSuccessDismiss = onSuccessDismiss
    }
    
    private var isFormComplete: Bool {
        !viewModel.name.isEmpty &&
        !viewModel.email.isEmpty &&
        !viewModel.password.isEmpty &&
        !viewModel.confirmPassword.isEmpty
    }
    
    var body: some View {
        SheetContainerView(title: "Sign up") {
            VStack(spacing: 30) {
                Image(systemName: "person.badge.plus")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 56, height: 56)
                    .foregroundStyle(Color.AppColor.primary)
                
                VStack(spacing: 24) {
                    nameField
                    emailField
                    passwordField
                    confirmPasswordField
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
                    onPresentSignIn?()
                } label: {
                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .font(.AppFont.body)
                            .foregroundStyle(Color.AppColor.textSecondary)
                        
                        Text("Sign in")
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
            focusedField = .name
        }
        .onChange(of: viewModel.successDismissed) { _, _ in
            onSuccessDismiss?()
        }
    }
    
    private var nameField: some View {
        TextField("Name", text: $viewModel.name)
            .font(.AppFont.inputText)
            .textFieldStyle(.plain)
            .focused($focusedField, equals: .name)
            .onSubmit {
                focusedField = .email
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
                focusedField = .confirmPassword
            }
    }
    
    private var confirmPasswordField: some View {
        SecureField("Confirm password", text: $viewModel.confirmPassword)
            .font(.AppFont.inputText)
            .textFieldStyle(.plain)
            .focused($focusedField, equals: .confirmPassword)
            .onSubmit {
                if isFormComplete { Task { await viewModel.handleSubmit() } }
            }
    }
}

#Preview {
    NavigationStack { SignUpView() }
}
