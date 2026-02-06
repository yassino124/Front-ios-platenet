import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = EditProfileViewModel()
    @State private var photosPickerItem: PhotosPickerItem?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    profilePhotoSection
                    basicInfoSection
                    personalInfoSection
                    bioSection
                    preferencesSection
                    saveButton
                }
                .padding()
            }
            .navigationTitle("Modifier le profil")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuler") {
                        dismiss()
                    }
                    .foregroundColor(.red)
                }
            }
            .background(Color(.systemGroupedBackground))
            .onAppear {
                if let currentUser = authViewModel.currentUser {
                    viewModel.loadCurrentUser(currentUser)
                }
            }
        }
    }
    
    // MARK: - Sections
    private var profilePhotoSection: some View {
        VStack(spacing: 15) {
            Text("Photo de profil")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 20) {
                ZStack {
                    if let image = viewModel.profileImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 100, height: 100)
                            .clipShape(Circle())
                    } else if let profilePicture = authViewModel.currentUser?.profile_picture,
                              !profilePicture.isEmpty,
                              let url = URL(string: profilePicture) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                        } placeholder: {
                            placeholderProfileImage
                        }
                    } else {
                        placeholderProfileImage
                    }
                    
                    if viewModel.isUploadingImage {
                        ProgressView()
                            .scaleEffect(1.2)
                            .tint(.white)
                            .background(Circle().fill(Color.black.opacity(0.7)).frame(width: 100, height: 100))
                    }
                }
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Changez votre photo")
                        .font(.subheadline)
                    
                    HStack(spacing: 15) {
                        PhotosPicker(selection: $photosPickerItem, matching: .images) {
                            Text("Choisir")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue)
                                .cornerRadius(8)
                        }
                        .onChange(of: photosPickerItem) { newItem in
                            Task {
                                await viewModel.loadImage(from: newItem)
                            }
                        }
                        
                        if viewModel.profileImage != nil {
                            Button("Supprimer") {
                                viewModel.removeProfileImage()
                            }
                            .font(.caption)
                            .foregroundColor(.red)
                        }
                    }
                }
                
                Spacer()
            }
        }
        .cardStyle()
    }
    
    private var basicInfoSection: some View {
        VStack(spacing: 15) {
            Text("Informations de base")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                textFieldSection(title: "Nom d'utilisateur", text: $viewModel.username)
                
                textFieldSection(title: "Email", text: $viewModel.email)
                    .disabled(true)
                    .foregroundColor(.gray)
                
                rolePickerSection
            }
        }
        .cardStyle()
    }
    
    private var personalInfoSection: some View {
        VStack(spacing: 15) {
            Text("Informations personnelles")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                textFieldSection(title: "Nom complet", text: $viewModel.fullName)
            }
        }
        .cardStyle()
    }
    
    private var bioSection: some View {
        VStack(spacing: 15) {
            Text("Bio")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Parlez-nous de vous")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                TextEditor(text: $viewModel.bio)
                    .frame(height: 80)
                    .padding(8)
                    .background(Color(.systemBackground))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )
                
                Text("\(viewModel.bio.count)/150")
                    .font(.caption2)
                    .foregroundColor(viewModel.bio.count > 150 ? .red : .secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .cardStyle()
    }
    
    private var preferencesSection: some View {
        VStack(spacing: 15) {
            Text("Préférences")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Catégories préférées")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(viewModel.availableCategories, id: \.self) { category in
                        CategoryChip(
                            category: category,
                            isSelected: viewModel.preferredCategories.contains(category)
                        ) {
                            viewModel.toggleCategory(category)
                        }
                    }
                }
            }
        }
        .cardStyle()
    }
    
    private var saveButton: some View {
        VStack(spacing: 10) {
            if viewModel.isLoading {
                ProgressView()
                    .scaleEffect(1.2)
            }
            
            Button(action: {
                viewModel.saveProfile(authViewModel: authViewModel) { success in
                    if success {
                        dismiss()
                    }
                }
            }) {
                Text("Sauvegarder")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(viewModel.hasChanges ? Color.blue : Color.gray)
                    .cornerRadius(12)
            }
            .disabled(!viewModel.hasChanges || viewModel.isLoading)
            
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    // MARK: - Helper Views
    private var placeholderProfileImage: some View {
        Circle()
            .fill(Color.gray.opacity(0.3))
            .frame(width: 100, height: 100)
            .overlay(
                Image(systemName: "person.fill")
                    .font(.title)
                    .foregroundColor(.gray)
            )
    }
    
    private var rolePickerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Type de compte")
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack {
                ForEach(["user", "chef", "restaurant"], id: \.self) { role in
                    Button(action: {
                        viewModel.role = role
                    }) {
                        Text(roleDisplayName(role))
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(viewModel.role == role ? .white : .primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(viewModel.role == role ? Color.blue : Color.gray.opacity(0.2))
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }
    
    private func textFieldSection(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            TextField(title, text: text)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }
    
    private func roleDisplayName(_ role: String) -> String {
        switch role {
        case "user": return "Utilisateur"
        case "chef": return "Chef"
        case "restaurant": return "Restaurant"
        default: return role
        }
    }
}

// MARK: - Components
struct CategoryChip: View {
    let category: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(categoryDisplayName(category))
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(isSelected ? Color.blue : Color.gray.opacity(0.2))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(12)
        }
    }
    
    private func categoryDisplayName(_ category: String) -> String {
        switch category {
        case "tunisian": return "Tunisienne"
        case "mediterranean": return "Méditerranéenne"
        case "italian": return "Italienne"
        case "french": return "Française"
        case "asian": return "Asiatique"
        case "mexican": return "Mexicaine"
        case "desserts": return "Desserts"
        case "seafood": return "Fruits de mer"
        default: return category.capitalized
        }
    }
}

// MARK: - View Modifiers
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

extension View {
    func cardStyle() -> some View {
        self.modifier(CardModifier())
    }
}
