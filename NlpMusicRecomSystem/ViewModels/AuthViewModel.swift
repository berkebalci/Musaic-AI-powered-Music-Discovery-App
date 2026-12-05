//
//  AuthViewModel.swift
//  NlpMusicRecomSystem
//
import Foundation
import Combine
import AuthenticationServices

/// Drives LoginView and SignUpView — holds field state, loading flag,
/// and surfaces user-readable error messages.
@MainActor
final class AuthViewModel: ObservableObject {

    // MARK: - Published State

    @Published var email: String = ""
    @Published var password: String = ""
    @Published var confirmPassword: String = ""
    @Published var isLoading: Bool = false
    @Published var isSigningOut: Bool = false
    /// `true` from the moment the user re-authenticates with Apple until the account is fully deleted
    /// (token revoke, server data, Firebase). RootView shows a blocking progress overlay meanwhile.
    @Published var isDeletingAccount: Bool = false
    @Published var errorMessage: String? = nil

    // MARK: - Private

    /// Single owner of the auth session. This view model only drives form / loading / error state.
    private let authManager: AuthManager

    // MARK: - Init

    init(authManager: AuthManager) {
        self.authManager = authManager
    }

    // MARK: - Actions

    func signIn() async {
        guard validate(mode: .signIn) else { return }
        isLoading = true
        errorMessage = nil
        do {
            try await authManager.signIn(email: email, password: password)
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
        isLoading = false
    }
    func handlewithSignInWithAppleRequest(request: ASAuthorizationAppleIDRequest){
        authManager.prepareAppleSignInRequest(request)
    }
    func handlewithSignInWithAppleCompletition(result: Result<ASAuthorization,Error>) {
        switch result {
        case .failure:
            errorMessage = AppStrings.Auth.Validation.appleSignInFailed
            isLoading = false
        case .success(let authorization):
            Task {
                do {
                    // Nonce doğrulama, Firebase girişi ve isim kaydı serviste yapılır
                    try await authManager.signInWithApple(authorization: authorization)
#if DEBUG
                    print("Apple ile giriş başarılı")
#endif
                    
                } catch {
                    self.errorMessage = AppStrings.Auth.Validation.loginFailed(error.localizedDescription)
                }
            }
        }
    }

    /// Called by the delete-account sheet's Sign in with Apple button.
    /// The request is prepared with `handlewithSignInWithAppleRequest(request:)`;
    /// this receives the re-authentication result.
    func handleDeleteAccountWithAppleCompletion(result: Result<ASAuthorization, Error>) {
        isLoading = true

        switch result {
        case .failure(let error):
            self.errorMessage = AppStrings.Auth.Validation.appleVerificationFailed(error.localizedDescription)
            self.isLoading = false

        case .success(let authorization):
            isDeletingAccount = true
            Task {
                defer {
                    self.isLoading = false
                    self.isDeletingAccount = false
                }
                do {
                    // Reauth, token revoke, server data and Firebase deletion happen in the service;
                    // AuthManager then clears the session, which makes RootView show the login screen.
                    try await authManager.deleteAccount(authorization: authorization)
                    self.errorMessage = nil
                } catch {
#if DEBUG
                    print("❌ Hesap silme başarısız: \(error)")
#endif
                    self.errorMessage = AppStrings.Auth.Validation.deleteAccountFailed(error.localizedDescription)
                }
            }
        }
    }

    func signUp() async {
        guard validate(mode: .signUp) else { return }
        isLoading = true
        errorMessage = nil
        do {
            try await authManager.signUp(email: email, password: password)
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
        isLoading = false
    }

    func signOut() async {
        guard !isSigningOut else { return }
        isSigningOut = true
        defer { isSigningOut = false }
        await authManager.signOut()
    }

    func clearFields() {
        email = ""
        password = ""
        confirmPassword = ""
        errorMessage = nil
    }

    // MARK: - Validation

    private enum Mode { case signIn, signUp }

    private func validate(mode: Mode) -> Bool {
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = AppStrings.Auth.Validation.enterEmail
            return false
        }
        guard email.contains("@") else {
            errorMessage = AppStrings.Auth.Validation.invalidEmailFormat
            return false
        }
        guard password.count >= 6 else {
            errorMessage = AppStrings.Auth.Validation.passwordTooShort
            return false
        }
        if mode == .signUp {
            guard password == confirmPassword else {
                errorMessage = AppStrings.Auth.Validation.passwordsDoNotMatch
                return false
            }
        }
        return true
    }

    // MARK: - Error Mapping

    private func friendlyMessage(for error: Error) -> String {
        let nsError = error as NSError
        switch nsError.code {
        case 17004: return AppStrings.Auth.Validation.invalidCredentials
        case 17007: return AppStrings.Auth.Validation.accountAlreadyExists
        case 17008: return AppStrings.Auth.Validation.badlyFormattedEmail
        case 17009: return AppStrings.Auth.Validation.incorrectPassword
        case 17011: return AppStrings.Auth.Validation.userNotFound
        case 17020: return AppStrings.Auth.Validation.networkError
        default:    return error.localizedDescription
        }
    }
}
