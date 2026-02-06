import SwiftUI
import PhotosUI
import Combine

class EditProfileViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var profileImage: UIImage?
    @Published var username: String = ""
    @Published var email: String = ""
    @Published var fullName: String = ""
    @Published var bio: String = ""
    @Published var role: String = "user"
    @Published var preferredCategories: [String] = []
    
    @Published var isLoading: Bool = false
    @Published var isUploadingImage: Bool = false
    @Published var hasChanges: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var shouldDeleteImage: Bool = false
    
    // MARK: - Properties
    var availableCategories: [String] = [
        "tunisian", "mediterranean", "italian", "french",
        "asian", "mexican", "desserts", "seafood"
    ]
    
    private var originalUser: User?  // ✅ var pour pouvoir le modifier
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    init() {
        setupChangeObserver()
    }
    
    // MARK: - Change Observer
    private func setupChangeObserver() {
        Publishers.CombineLatest4(
            $username,
            $fullName,
            $bio,
            $preferredCategories
        )
        .debounce(for: 0.3, scheduler: RunLoop.main)
        .sink { [weak self] _ in
            self?.checkForChanges()
        }
        .store(in: &cancellables)
        
        Publishers.CombineLatest(
            $profileImage,
            $shouldDeleteImage
        )
        .debounce(for: 0.1, scheduler: RunLoop.main)
        .sink { [weak self] _ in
            self?.checkForChanges()
        }
        .store(in: &cancellables)
    }
    
    private func checkForChanges() {
        guard let original = originalUser else {
            hasChanges = false
            return
        }
        
        hasChanges =
            username != original.username ||
            fullName != (original.full_name ?? "") ||
            bio != (original.bio ?? "") ||
            role != original.role ||
            preferredCategories != (original.preferred_categories ?? []) ||
            profileImage != nil ||
            shouldDeleteImage
    }
    
    // MARK: - Load User Data
    func loadCurrentUser(_ user: User?) {
        guard let user = user else {
            print("⚠️ Aucun utilisateur à charger")
            return
        }
        
        print("📥 Chargement des données utilisateur: \(user.username)")
        
        originalUser = user
        username = user.username
        email = user.email
        fullName = user.full_name ?? ""
        bio = user.bio ?? ""
        role = user.role
        preferredCategories = user.preferred_categories ?? []
        profileImage = nil
        shouldDeleteImage = false
        hasChanges = false
    }
    
    // MARK: - Image Management
    func loadImage(from item: PhotosPickerItem?) async {
        guard let item = item else { return }
        
        await MainActor.run {
            isUploadingImage = true
            errorMessage = nil
        }
        
        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                
                let compressedImage = compressImage(image, maxSizeKB: 500)
                
                await MainActor.run {
                    self.profileImage = compressedImage
                    self.shouldDeleteImage = false
                    self.isUploadingImage = false
                    print("✅ Image chargée: \(data.count / 1024) KB -> Compressée")
                }
            }
        } catch {
            await MainActor.run {
                self.errorMessage = "Erreur lors du chargement de l'image"
                self.isUploadingImage = false
                print("❌ Erreur chargement image: \(error.localizedDescription)")
            }
        }
    }
    
    private func compressImage(_ image: UIImage, maxSizeKB: Int) -> UIImage {
        let maxBytes = maxSizeKB * 1024
        var compression: CGFloat = 1.0
        var imageData = image.jpegData(compressionQuality: compression)
        
        while let data = imageData, data.count > maxBytes && compression > 0.1 {
            compression -= 0.1
            imageData = image.jpegData(compressionQuality: compression)
        }
        
        if let data = imageData, let compressedImage = UIImage(data: data) {
            print("🗜️ Image compressée: \(data.count / 1024) KB (quality: \(compression))")
            return compressedImage
        }
        
        return image
    }
    
    func removeProfileImage() {
        profileImage = nil
        shouldDeleteImage = true
        print("🗑️ Image marquée pour suppression")
    }
    
    // MARK: - Category Management
    func toggleCategory(_ category: String) {
        if preferredCategories.contains(category) {
            preferredCategories.removeAll { $0 == category }
            print("➖ Catégorie retirée: \(category)")
        } else {
            preferredCategories.append(category)
            print("➕ Catégorie ajoutée: \(category)")
        }
    }
    
    // MARK: - Save Profile
    func saveProfile(authViewModel: AuthViewModel, completion: @escaping (Bool) -> Void) {
        print("\n💾 Tentative de sauvegarde du profil...")
        
        // Validation
        guard validateInput(completion: completion) else {
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        logProfileData()
        
        // TODO: Remplacer par votre vraie API
        // uploadProfileData(authViewModel: authViewModel, completion: completion)
        
        // SIMULATION (à remplacer)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.simulateSaveProfile(authViewModel: authViewModel, completion: completion)
        }
    }
    
    // MARK: - Validation
    private func validateInput(completion: @escaping (Bool) -> Void) -> Bool {
        if username.isEmpty {
            errorMessage = "Nom d'utilisateur requis"
            print("❌ Validation échouée: username vide")
            completion(false)
            return false
        }
        
        if username.count < 3 {
            errorMessage = "3 caractères minimum pour le nom d'utilisateur"
            print("❌ Validation échouée: username trop court (\(username.count) chars)")
            completion(false)
            return false
        }
        
        if bio.count > 150 {
            errorMessage = "La bio ne peut pas dépasser 150 caractères"
            print("❌ Validation échouée: bio trop longue (\(bio.count) chars)")
            completion(false)
            return false
        }
        
        print("✅ Validation réussie")
        return true
    }
    
    // MARK: - Logging
    private func logProfileData() {
        print("📊 Données à sauvegarder:")
        print("   - Username: \(username)")
        print("   - Full Name: \(fullName.isEmpty ? "nil" : fullName)")
        print("   - Email: \(email)")
        print("   - Bio: \(bio.isEmpty ? "nil" : bio)")
        print("   - Role: \(role)")
        print("   - Categories: \(preferredCategories)")
        print("   - Nouvelle image: \(profileImage != nil)")
        print("   - Supprimer image: \(shouldDeleteImage)")
    }
    
    // MARK: - Simulation (à remplacer par vraie API)
    private func simulateSaveProfile(authViewModel: AuthViewModel, completion: @escaping (Bool) -> Void) {
        guard let original = originalUser else {
            errorMessage = "Erreur: Utilisateur non trouvé"
            isLoading = false
            print("❌ Erreur: originalUser est nil")
            completion(false)
            return
        }
        
        // Gérer l'URL de l'image
        var newProfilePictureURL: String? = original.profile_picture
        
        if shouldDeleteImage {
            newProfilePictureURL = nil
            print("🗑️ Image supprimée du profil")
        } else if let _ = profileImage {
            // Simuler l'upload avec une URL unique + timestamp pour éviter le cache
            let timestamp = Int(Date().timeIntervalSince1970)
            newProfilePictureURL = "https://picsum.photos/200/200?random=\(timestamp)"
            print("📤 Image uploadée (simulée): \(newProfilePictureURL ?? "")")
        }
        
        // Créer l'utilisateur mis à jour
        let updatedUser = original.copyWith(
            username: username,
            full_name: fullName.isEmpty ? nil : fullName,
            profile_picture: newProfilePictureURL,
            bio: bio.isEmpty ? nil : bio,
            preferred_categories: preferredCategories.isEmpty ? nil : preferredCategories,
            role: role
        )
        
        // Mettre à jour dans AuthViewModel
        authViewModel.updateCurrentUser(updatedUser)
        
        // Mettre à jour l'état
        isLoading = false
        successMessage = "Profil mis à jour avec succès !"
        
        print("✅ Profil sauvegardé avec succès")
        print("📊 Nouvelles données:")
        print("   - Username: \(updatedUser.username)")
        print("   - Full Name: \(updatedUser.full_name ?? "nil")")
        print("   - Bio: \(updatedUser.bio ?? "nil")")
        print("   - Profile Picture: \(updatedUser.profile_picture ?? "nil")")
        
        // Réinitialiser les flags
        profileImage = nil
        shouldDeleteImage = false
        originalUser = updatedUser  // ✅ Mise à jour de l'original
        hasChanges = false
        
        completion(true)
    }
    
    // MARK: - API Functions (à implémenter)
    
    /// Upload l'image vers le serveur et retourne l'URL
    private func uploadImage(_ image: UIImage, completion: @escaping (String?) -> Void) {
        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            print("❌ Impossible de convertir l'image en JPEG")
            completion(nil)
            return
        }
        
        print("📤 Upload de l'image: \(imageData.count / 1024) KB")
        
        // TODO: Implémenter votre API d'upload
        /*
        guard let token = UserDefaults.standard.string(forKey: "authToken"),
              let userId = originalUser?.user_id else {
            completion(nil)
            return
        }
        
        let url = URL(string: "https://votre-api.com/users/\(userId)/profile-picture")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"profile.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("❌ Upload error: \(error.localizedDescription)")
                    completion(nil)
                    return
                }
                
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let imageURL = json["url"] as? String {
                    print("✅ Image uploadée: \(imageURL)")
                    completion(imageURL)
                } else {
                    print("❌ Réponse invalide du serveur")
                    completion(nil)
                }
            }
        }.resume()
        */
        
        // Simulation pour l'instant
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            completion("https://example.com/profile-\(UUID().uuidString).jpg")
        }
    }
    
    /// Met à jour le profil utilisateur sur le serveur
    private func updateUserProfile(
        authViewModel: AuthViewModel,
        profilePictureURL: String?,
        completion: @escaping (Bool) -> Void
    ) {
        guard let original = originalUser else {
            errorMessage = "Erreur: Utilisateur non trouvé"
            isLoading = false
            completion(false)
            return
        }
        
        print("🔄 Mise à jour du profil sur le serveur...")
        
        // TODO: Implémenter votre API de mise à jour
        /*
        guard let token = UserDefaults.standard.string(forKey: "authToken") else {
            errorMessage = "Non authentifié"
            isLoading = false
            completion(false)
            return
        }
        
        let url = URL(string: "https://votre-api.com/users/\(original.user_id)")!
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var body: [String: Any] = [
            "username": username,
            "role": role
        ]
        
        if !fullName.isEmpty { body["full_name"] = fullName }
        if !bio.isEmpty { body["bio"] = bio }
        if let profilePictureURL = profilePictureURL {
            body["profile_picture"] = profilePictureURL
        }
        if !preferredCategories.isEmpty {
            body["preferred_categories"] = preferredCategories
        }
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    self.errorMessage = "Erreur: \(error.localizedDescription)"
                    self.isLoading = false
                    completion(false)
                    return
                }
                
                if let data = data,
                   let updatedUser = try? JSONDecoder().decode(User.self, from: data) {
                    authViewModel.updateCurrentUser(updatedUser)
                    self.successMessage = "Profil mis à jour avec succès !"
                    self.isLoading = false
                    self.originalUser = updatedUser
                    self.hasChanges = false
                    completion(true)
                } else {
                    self.errorMessage = "Erreur lors de la mise à jour"
                    self.isLoading = false
                    completion(false)
                }
            }
        }.resume()
        */
        
        // Utiliser la simulation pour l'instant
        simulateSaveProfile(authViewModel: authViewModel, completion: completion)
    }
    
    /// Fonction principale pour uploader les données
    private func uploadProfileData(authViewModel: AuthViewModel, completion: @escaping (Bool) -> Void) {
        guard let original = originalUser else {
            errorMessage = "Erreur: Utilisateur non trouvé"
            isLoading = false
            completion(false)
            return
        }
        
        print("🚀 Début de l'upload des données...")
        
        // 1. Upload de l'image si nécessaire
        if let newImage = profileImage {
            print("📤 Upload de la nouvelle image...")
            uploadImage(newImage) { [weak self] imageURL in
                guard let self = self else { return }
                
                if let imageURL = imageURL {
                    self.updateUserProfile(
                        authViewModel: authViewModel,
                        profilePictureURL: imageURL,
                        completion: completion
                    )
                } else {
                    self.errorMessage = "Erreur lors de l'upload de l'image"
                    self.isLoading = false
                    completion(false)
                }
            }
        } else if shouldDeleteImage {
            print("🗑️ Suppression de l'image...")
            updateUserProfile(
                authViewModel: authViewModel,
                profilePictureURL: nil,
                completion: completion
            )
        } else {
            print("ℹ️ Pas de changement d'image")
            updateUserProfile(
                authViewModel: authViewModel,
                profilePictureURL: original.profile_picture,
                completion: completion
            )
        }
    }
}
