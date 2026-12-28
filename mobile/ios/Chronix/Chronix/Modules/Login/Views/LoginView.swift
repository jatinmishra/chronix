//
//  LoginView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct LoginView: View {
    @StateObject private var viewModel: LoginViewModel

    private enum Field { case name, email, password }
    @FocusState private var focus: Field?
    @State private var shakes = 0

    public init(onLoginSuccess: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: LoginViewModel(onLoginSuccess: onLoginSuccess))
    }

    private var canSubmit: Bool {
        !viewModel.isLoading
            && viewModel.email.contains("@")
            && !viewModel.password.isEmpty
            && (!viewModel.isSigningUp || (!viewModel.name.isEmpty && viewModel.password.count >= 8))
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BrandMark(size: 76)
                    .padding(.top, 48)
                    .entrance(0)
                Text(viewModel.isSigningUp ? LocalizedStringKey("Create your account") : "Welcome back")
                    .font(.largeTitle.bold())
                    .contentTransition(.opacity)
                    .entrance(1)
                Text(viewModel.isSigningUp ? LocalizedStringKey("Start planning your first event.") : "Log in to manage your events.")
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)

                if viewModel.isSigningUp {
                    TextField("Name", text: $viewModel.name)
                        .textContentType(.name)
                        .focused($focus, equals: .name)
                        .modifier(FieldStyle(focused: focus == .name))
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                TextField("Email", text: $viewModel.email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = .password }
                    .modifier(FieldStyle(focused: focus == .email))
                    .entrance(2)
                SecureField(viewModel.isSigningUp ? LocalizedStringKey("Password (8+ characters)") : "Password", text: $viewModel.password)
                    .textContentType(viewModel.isSigningUp ? .newPassword : .password)
                    .focused($focus, equals: .password)
                    .submitLabel(.go)
                    .onSubmit { if canSubmit { viewModel.login() } }
                    .modifier(FieldStyle(focused: focus == .password))
                    .entrance(3)

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .modifier(Shake(amount: CGFloat(shakes)))
                        .transition(.opacity)
                }

                Button(action: viewModel.login) {
                    Group {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Text(viewModel.isSigningUp ? LocalizedStringKey("Create account") : "Log in").fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canSubmit)

                Button(viewModel.isSigningUp ? LocalizedStringKey("Already have an account? Log in") : "New to Chronix? Sign up") {
                    viewModel.errorMessage = nil
                    withAnimation(Motion.gentle) { viewModel.isSigningUp.toggle() }
                }
                .font(.footnote)
            }
            .padding(24)
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground))
        .onChange(of: viewModel.errorMessage) { _, error in
            if error != nil { withAnimation(.linear(duration: 0.4)) { shakes += 1 } }
        }
        .haptic(.error, trigger: shakes)
    }
}

private struct FieldStyle: ViewModifier {
    let focused: Bool

    func body(content: Content) -> some View {
        content
            .card()
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: focused ? 1.5 : 0)
            }
            .animation(Motion.snappy, value: focused)
    }
}

/// A short side-to-side shake for a rejected entry.
private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(amount * .pi * 4), y: 0))
    }
}
