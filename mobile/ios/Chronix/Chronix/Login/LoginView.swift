//
//  LoginView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct LoginView: View {
    @StateObject private var viewModel: LoginViewModel
    
    public init(onLoginSuccess: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: LoginViewModel(onLoginSuccess: onLoginSuccess))
    }

    public var body: some View {
        VStack(spacing: 20) {
            Text("Chronix")
                .font(.largeTitle).bold()

            TextField("Email", text: $viewModel.email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .autocapitalization(.none)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(8)

            SecureField("Password", text: $viewModel.password)
                .textContentType(.password)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(8)
            
            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
            }

            Button(action: viewModel.login) {
                Text("Login")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isLoading)
            
            Button("Don't have an account? Sign Up") {
                // TODO: Implement signup flow
            }
            .font(.footnote)
        }
        .padding()
    }
}
