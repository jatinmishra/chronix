//
//  GuestEditView.swift
//  Chronix
//
//  Created by Jatin on 31/07/25.
//

import SwiftUI

public struct GuestEditView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: GuestEditViewModel
    private let isNew: Bool
    @FocusState private var focus: Field?
    @State private var askingToDiscard = false
    @State private var saved = false

    private enum Field { case name, email, phone, notes }

    public init(guest: GuestEntity?) {
        isNew = guest == nil
        _viewModel = StateObject(wrappedValue: GuestEditViewModel(guest: guest))
    }

    private var trimmedName: String { viewModel.guestName.trimmingCharacters(in: .whitespaces) }
    private var emailLooksValid: Bool { viewModel.email.contains("@") }
    private var canSave: Bool { !trimmedName.isEmpty && emailLooksValid && !viewModel.isLoading }

    public var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 14) {
                        hero.entrance(0)
                        contact.entrance(1)
                        notes.entrance(2)
                        if let error = viewModel.errorMessage {
                            Label(error, systemImage: "exclamationmark.circle")
                                .font(.footnote)
                                .foregroundStyle(.red)
                                .card()
                                .transition(.opacity)
                        }
                    }
                    .padding()
                    .animation(Motion.gentle, value: viewModel.errorMessage)
                }
                .scrollDismissesKeyboard(.interactively)
                .background(Color(.systemGroupedBackground))
                .safeAreaInset(edge: .bottom) { saveButton }
                .navigationTitle(viewModel.navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            if viewModel.hasChanges && !saved { askingToDiscard = true } else { dismiss() }
                        } label: { Image(systemName: "xmark") }
                            .accessibilityLabel("Cancel")
                    }
                }
                .disabled(saved)
                .onAppear {
                    if isNew && trimmedName.isEmpty { focus = .name }
                }
            }
            .confirmsDiscarding(viewModel.hasChanges && !saved, isAsking: $askingToDiscard) { dismiss() }
            if saved {
                Color(.systemBackground).opacity(0.92).ignoresSafeArea()
                LottieView(name: "success", onAnimationFinished: { dismiss() })
                    .frame(width: 200, height: 200)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(Motion.gentle, value: saved)
        .haptic(.success, trigger: saved) { isSaved in isSaved }
        .haptic(.error, trigger: viewModel.errorMessage) { error in error != nil }
    }

    // MARK: - Sections

    /// The guest as they will appear in lists, updating while you type.
    private var hero: some View {
        VStack(spacing: 14) {
            Avatar(name: trimmedName, size: 88)
                .contentTransition(.numericText())
                .animation(Motion.snappy, value: trimmedName)
            TextField("Full name", text: $viewModel.guestName)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .focused($focus, equals: .name)
                .submitLabel(.next)
                .onSubmit { focus = .email }
            Capsule()
                .fill(focus == .name ? Color.accentColor : Color(.separator))
                .frame(height: focus == .name ? 2 : 1)
                .animation(Motion.snappy, value: focus)
        }
        .card(padding: 20)
    }

    private var contact: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Contact", icon: "envelope")
            field(icon: "at", focused: focus == .email) {
                TextField("Email", text: $viewModel.email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = .phone }
                if emailLooksValid {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .transition(.scale.combined(with: .opacity))
                        .accessibilityLabel("Email looks valid")
                }
            }
            .animation(Motion.snappy, value: emailLooksValid)
            field(icon: "phone", focused: focus == .phone) {
                TextField("Phone (optional)", text: $viewModel.phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .focused($focus, equals: .phone)
            }
        }
        .card()
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Notes", icon: "text.alignleft")
            TextField("Anything to remember about them?", text: $viewModel.notes, axis: .vertical)
                .lineLimit(3...8)
                .focused($focus, equals: .notes)
                .padding(12)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack(spacing: 8) {
                ForEach([String(localized: "Dietary"), String(localized: "Plus-one"), String(localized: "Access")], id: \.self) { prompt in
                    Button {
                        viewModel.notes += (viewModel.notes.isEmpty ? "" : "\n") + "\(prompt): "
                        focus = .notes
                    } label: {
                        Label(prompt, systemImage: "plus")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }
            }
        }
        .card()
    }

    private var saveButton: some View {
        Button {
            focus = nil
            Task { saved = await viewModel.saveChanges() }
        } label: {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Label(isNew ? LocalizedStringKey("Add guest") : "Save changes", systemImage: "checkmark")
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!canSave)
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func field(icon: String, focused: Bool, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(focused ? Color.accentColor : Color.secondary)
                .frame(width: 20)
                .accessibilityHidden(true)
            content()
        }
        .padding(12)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.accentColor, lineWidth: focused ? 1.5 : 0)
        }
        .animation(Motion.snappy, value: focused)
    }
}
