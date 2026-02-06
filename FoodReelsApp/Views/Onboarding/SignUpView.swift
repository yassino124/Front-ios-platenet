import SwiftUI
import Combine
import PhotosUI

struct SignUpView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = SignUpViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 10) {
                    Text("Join FPlateNet")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Create your culinary profile")
                        .foregroundColor(.white.opacity(0.8))
                }
                
                // Profile Image Section
                VStack(spacing: 15) {
                    Text("Profile Picture")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.1))
                            .frame(width: 100, height: 100)
                        
                        if viewModel.isUploadingImage {
                            ProgressView()
                                .tint(.white)
                        } else if let image = viewModel.profileImage {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                        } else {
                            Image(systemName: "person.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 80, height: 80)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        
                        // Camera button
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Button(action: {
                                    viewModel.showingImagePicker = true
                                }) {
                                    Image(systemName: "camera.fill")
                                        .foregroundColor(.white)
                                        .frame(width: 30, height: 30)
                                        .background(AppColors.primary)
                                        .clipShape(Circle())
                                }
                            }
                        }
                        .frame(width: 100, height: 100)
                    }
                    
                    Text(viewModel.profileImage == nil ? "Add Photo" : "Change Photo")
                        .font(.caption)
                        .foregroundColor(AppColors.primary)
                }
                
                // Form
                VStack(spacing: 20) {
                    // First Name & Last Name
                    HStack(spacing: 15) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("First Name")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.white.opacity(0.8))
                            
                            CustomTextField(
                                placeholder: "Enter your first name",
                                text: $viewModel.firstName,
                                icon: "person"
                            )
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Last Name")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.white.opacity(0.8))
                            
                            CustomTextField(
                                placeholder: "Enter your last name",
                                text: $viewModel.lastName,
                                icon: "person"
                            )
                        }
                    }
                    
                    // Username
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Username")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.8))
                        
                        CustomTextField(
                            placeholder: "Choose a username",
                            text: $viewModel.username,
                            icon: "at"
                        )
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    }
                    
                    // Email
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.8))
                        
                        CustomTextField(
                            placeholder: "Enter your email",
                            text: $viewModel.email,
                            icon: "envelope"
                        )
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    }
                    
                    // Password Field with Validation
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.8))
                        
                        CustomTextField(
                            placeholder: "Create a password",
                            text: $viewModel.password,
                            isSecure: true,
                            icon: "lock"
                        )
                        .overlay(
                            HStack {
                                Spacer()
                                if !viewModel.password.isEmpty {
                                    Image(systemName: viewModel.isPasswordStrong ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundColor(viewModel.passwordStrengthColor)
                                        .padding(.trailing, 40)
                                }
                            }
                        )
                        
                        if !viewModel.password.isEmpty {
                            HStack {
                                Text(viewModel.passwordStrengthText)
                                    .font(.caption)
                                    .foregroundColor(viewModel.passwordStrengthColor)
                                Spacer()
                            }
                        }
                    }
                    
                    // Confirm Password Field with Validation
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Confirm Password")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.8))
                        
                        CustomTextField(
                            placeholder: "Confirm your password",
                            text: $viewModel.confirmPassword,
                            isSecure: true,
                            icon: "lock"
                        )
                        .overlay(
                            HStack {
                                Spacer()
                                if !viewModel.confirmPassword.isEmpty {
                                    Image(systemName: viewModel.passwordsMatch ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundColor(viewModel.confirmPasswordColor)
                                        .padding(.trailing, 40)
                                }
                            }
                        )
                        
                        if !viewModel.confirmPassword.isEmpty {
                            HStack {
                                Text(viewModel.confirmPasswordStatus)
                                    .font(.caption)
                                    .foregroundColor(viewModel.confirmPasswordColor)
                                Spacer()
                            }
                        }
                    }
                    
                    // Cuisine Preferences
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "fork.knife")
                                .foregroundColor(.white.opacity(0.7))
                            Text("Favorite Cuisine Categories")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.white)
                        }
                        
                        Text("Select your preferred cuisine types")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 10) {
                            ForEach(viewModel.cuisineOptions, id: \.self) { cuisine in
                                CuisineChip(
                                    title: cuisine.displayName,
                                    isSelected: viewModel.selectedCuisines.contains(cuisine.rawValue)
                                ) {
                                    viewModel.toggleCuisine(cuisine.rawValue)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    
                    // Account Type Selection
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "person.badge.key")
                                .foregroundColor(.white.opacity(0.7))
                            Text("Account Type")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.white)
                        }
                        
                        Picker("Account Type", selection: $viewModel.accountType) {
                            ForEach(viewModel.accountTypes, id: \.self) { type in
                                Text(type.displayName).tag(type)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(8)
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                }
                .padding(.horizontal, 40)
                
                // Error Message
                if let error = authViewModel.errorMessage {
                    VStack {
                        if error.contains("mot de passe") || error.contains("password") || error.contains("lettre") || error.contains("chiffre") {
                            PasswordErrorView(errorMessage: "Le mot de passe doit contenir au moins une lettre et un chiffre")
                                .padding(.horizontal, 25)
                        } else {
                            // Simple error message design
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.orange)
                                Spacer()
                            }
                            .padding()
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(8)
                            .padding(.horizontal, 25)
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: authViewModel.errorMessage)
                }
                
                // Loading State
                if authViewModel.isLoading {
                    ProgressView("Creating your account...")
                        .foregroundColor(.white)
                        .padding()
                }
                
                // Sign Up Button
                Button("Create Account") {
                    viewModel.signUp(authViewModel: authViewModel)
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 40)
                .disabled(!viewModel.isFormValid || authViewModel.isLoading)
                .opacity((viewModel.isFormValid && !authViewModel.isLoading) ? 1.0 : 0.6)
                
                // Login Link
                HStack {
                    Text("Already have an account?")
                        .foregroundColor(.white.opacity(0.8))
                    
                    Button("Sign In") {
                        dismiss()
                    }
                    .foregroundColor(AppColors.primary)
                    .fontWeight(.semibold)
                }
                .font(.subheadline)
                
                Spacer()
            }
            .padding(.vertical, 40)
        }
        .background(AnimatedGradientBackground())
        .sheet(isPresented: $viewModel.showingImagePicker) {
            ImagePicker(selectedImage: $viewModel.profileImage, isUploading: $viewModel.isUploadingImage)
        }
        .onChange(of: authViewModel.isOnboardingComplete) { complete in
            if complete {
                dismiss()
            }
        }
        .onTapGesture {
            hideKeyboard()
        }
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Binding var isUploading: Bool
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            parent.isUploading = true
            
            if let image = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
                // Compress image
                if let compressedImage = compressImage(image) {
                    parent.selectedImage = compressedImage
                } else {
                    parent.selectedImage = image
                }
            }
            
            parent.isUploading = false
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isUploading = false
            parent.dismiss()
        }
        
        private func compressImage(_ image: UIImage) -> UIImage? {
            let maxFileSize = 1024 * 1024 // 1MB
            var compression: CGFloat = 1.0
            var imageData = image.jpegData(compressionQuality: compression)
            
            while (imageData?.count ?? 0) > maxFileSize && compression > 0.1 {
                compression -= 0.1
                imageData = image.jpegData(compressionQuality: compression)
            }
            
            if let imageData = imageData {
                return UIImage(data: imageData)
            }
            return nil
        }
    }
}

// MARK: - Beautiful Password Error View
struct PasswordErrorView: View {
    let errorMessage: String
    
    var body: some View {
        VStack(spacing: 12) {
            // Icon and Title
            HStack(spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.title2)
                    .foregroundColor(.orange)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Password Requirements")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    
                    Text("Please fix the following issue")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Spacer()
            }
            
            // Error Message
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.body)
                    .foregroundColor(.red)
                
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer()
            }
            .padding(12)
            .background(Color.red.opacity(0.1))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
            )
            
            // Requirements List
            VStack(alignment: .leading, spacing: 8) {
                Text("Password must contain:")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white.opacity(0.8))
                
                HStack(alignment: .top, spacing: 15) {
                    VStack(alignment: .leading, spacing: 6) {
                        RequirementRow(icon: "textformat.abc", text: "At least one letter", isMet: true)
                        RequirementRow(icon: "number", text: "At least one number", isMet: true)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        RequirementRow(icon: "character", text: "6 characters minimum", isMet: true)
                        RequirementRow(icon: "checkmark.shield", text: "Strong password", isMet: false)
                    }
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.05))
            .cornerRadius(8)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.orange.opacity(0.15),
                            Color.orange.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
                .shadow(color: Color.orange.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
}

struct RequirementRow: View {
    let icon: String
    let text: String
    let isMet: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(isMet ? .green : .white.opacity(0.6))
                .frame(width: 16)
            
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isMet ? .green : .white.opacity(0.7))
            
            Spacer()
            
            Image(systemName: isMet ? "checkmark.circle.fill" : "circle")
                .font(.caption2)
                .foregroundColor(isMet ? .green : .white.opacity(0.4))
        }
    }
}

// MARK: - SignUpViewModel avec image de profil
class SignUpViewModel: ObservableObject {
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var username = ""
    @Published var selectedCuisines: [String] = []
    @Published var accountType: UserRole = .user
    @Published var profileImage: UIImage?
    @Published var showingImagePicker = false
    @Published var isUploadingImage = false
    
    let cuisineOptions: [CuisineCategory] = [
        .tunisian, .mediterranean, .italian, .french
    ]
    
    let accountTypes: [UserRole] = [.user, .chef, .restaurant]
    
    var fullName: String {
        return "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
    }
    
    // MARK: - Form Validation
    var isFormValid: Bool {
        !firstName.isEmpty &&
        !lastName.isEmpty &&
        !email.isEmpty &&
        !password.isEmpty &&
        !confirmPassword.isEmpty &&
        !username.isEmpty &&
        passwordsMatch &&
        isPasswordStrong &&
        username.count >= 3 &&
        isValidEmail
    }
    
    var isValidEmail: Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    // MARK: - Password Validation
    var passwordsMatch: Bool {
        return password == confirmPassword && !password.isEmpty
    }
    
    var isPasswordStrong: Bool {
        return password.count >= 6
    }
    
    var passwordStrengthText: String {
        if password.isEmpty {
            return ""
        } else if password.count < 6 {
            return "Password must be at least 6 characters"
        } else {
            return "✓ Password strength: Good"
        }
    }
    
    var confirmPasswordStatus: String {
        if confirmPassword.isEmpty {
            return ""
        } else if !passwordsMatch {
            return "✗ Passwords do not match"
        } else {
            return "✓ Passwords match"
        }
    }
    
    var passwordStrengthColor: Color {
        if password.isEmpty {
            return .gray
        } else if password.count < 6 {
            return .red
        } else {
            return .green
        }
    }
    
    var confirmPasswordColor: Color {
        if confirmPassword.isEmpty {
            return .gray
        } else if !passwordsMatch {
            return .red
        } else {
            return .green
        }
    }
    
    func toggleCuisine(_ cuisine: String) {
        if selectedCuisines.contains(cuisine) {
            selectedCuisines.removeAll { $0 == cuisine }
        } else {
            selectedCuisines.append(cuisine)
        }
    }
    
    func signUp(authViewModel: AuthViewModel) {
        authViewModel.register(
            username: username,
            email: email,
            password: password,
            fullName: fullName,
            role: accountType.rawValue,
            preferredCategories: selectedCuisines
        )
    }
}

// MARK: - CuisineChip
struct CuisineChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(isSelected ? .white : AppColors.primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? AppColors.primary : AppColors.primary.opacity(0.1))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppColors.primary.opacity(0.3), lineWidth: 1)
                )
        }
    }
}

// MARK: - SocialSignUpButton
struct SocialSignUpButton: View {
    let icon: String
    let brand: String
    
    var body: some View {
        Button(action: {
            // Handle social sign up
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.white)
                Text(brand)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.8))
            }
            .frame(width: 80, height: 60)
            .background(Color.white.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Custom Text Field
struct CustomTextField: View {
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.white.opacity(0.7))
                .frame(width: 20)
            
            if isSecure {
                SecureField(placeholder, text: $text)
                    .foregroundColor(.white)
                    .accentColor(AppColors.primary)
            } else {
                TextField(placeholder, text: $text)
                    .foregroundColor(.white)
                    .accentColor(AppColors.primary)
            }
        }
        .padding()
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppColors.primary)
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - Extensions
extension UserRole {
    var displayName: String {
        switch self {
        case .user: return "Foodie"
        case .chef: return "Chef"
        case .restaurant: return "Restaurant"
        }
    }
}

// MARK: - Helper Functions
private func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
