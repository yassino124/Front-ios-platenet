//
//  AddDishView.swift
//

import SwiftUI
import PhotosUI
import Combine

struct AddDishView: View {
    @Environment(\.dismiss) private var dismiss
    let onAdd: (DishUI) -> Void
    
    @State private var name = ""
    @State private var description = ""
    @State private var price = ""
    @State private var dishImage: UIImage?
    @State private var showImagePicker = false
    @State private var showNameError = false
    @State private var showPermissionAlert = false
    public init(onAdd: @escaping (DishUI) -> Void) {
        self.onAdd = onAdd
    }
    // AI Suggestions States
    @State private var dishNameSuggestions: [String] = []
    @State private var isSuggesting = false
    @State private var showSuggestions = false
    @State private var suggestionTask: Task<Void, Never>?
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        NavigationView {
            Form {
                // Image Picker Section
                imageSection
                
                // Name Section with AI Suggestions
                nameSection
                
                // AI Suggestions Dropdown
                suggestionsSection
                
                // Description Section
                descriptionSection
                
                // Price Section
                priceSection
                
                // Add Button
                addButton
            }
            .navigationTitle("Add New Dish")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        suggestionTask?.cancel()
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePickerSimple(selectedImage: $dishImage)
            }
            .alert("Permission Required", isPresented: $showPermissionAlert) {
                Button("Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This app needs access to your photos to select dish images. Please enable photo access in Settings.")
            }
            .onChange(of: dishImage) { _ in
                // Reset suggestions when image changes
                resetSuggestions()
            }
            .onChange(of: name) { newValue in
                handleNameChange(newValue)
            }
            .onDisappear {
                suggestionTask?.cancel()
            }
        }
    }
    
    // MARK: - Image Section
    private var imageSection: some View {
        Section {
            VStack(spacing: 12) {
                HStack {
                    Button("Gallery") {
                        showPredefinedImages()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    
                    Button("Upload") {
                        checkPhotoPermission()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    
                    Spacer()
                }
                
                ZStack {
                    if let image = dishImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 160)
                            .cornerRadius(12)
                            .overlay(alignment: .topTrailing) {
                                Button {
                                    dishImage = nil
                                    resetSuggestions()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                        .background(Color.white)
                                        .clipShape(Circle())
                                }
                                .padding(8)
                            }
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                LinearGradient(
                                    colors: [.orange.opacity(0.1), .orange.opacity(0.05)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 160)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.orange.opacity(0.3), lineWidth: 2)
                            )
                            .overlay {
                                VStack(spacing: 8) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.system(size: 48))
                                        .foregroundColor(.orange.opacity(0.6))
                                    
                                    Text("No photo selected")
                                        .foregroundColor(.secondary)
                                    Text("Select a photo to get AI suggestions")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                    }
                }
            }
            .padding(.vertical, 8)
        } header: {
            Text("Dish Photo")
        } footer: {
            if dishImage == nil {
                Text("💡 Select a photo first to get AI name suggestions")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
    }
    
    // MARK: - Name Section with AI
    private var nameSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    TextField("Dish Name *", text: $name)
                        .overlay(
                            HStack {
                                Image(systemName: "fork.knife")
                                    .foregroundColor(.orange)
                                Spacer()
                            }
                        )
                    
                    if isSuggesting {
                        ProgressView()
                            .scaleEffect(0.8)
                            .padding(.leading, 4)
                    }
                }
                
                if showNameError {
                    Text("Name is required")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                
                if dishImage != nil && name.isEmpty && !isSuggesting {
                    Text("🤖 Start typing to get AI suggestions")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
        } header: {
            Text("Dish Information")
        }
    }
    
    // MARK: - AI Suggestions Section
    private var suggestionsSection: some View {
        Group {
            if showSuggestions && !dishNameSuggestions.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AI Suggestions:")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                        
                        LazyVStack(spacing: 8) {
                            ForEach(dishNameSuggestions, id: \.self) { suggestion in
                                Button {
                                    name = suggestion
                                    showSuggestions = false
                                } label: {
                                    HStack {
                                        Image(systemName: "sparkles")
                                            .foregroundColor(.purple)
                                            .font(.caption)
                                        
                                        Text(suggestion)
                                            .font(.subheadline)
                                            .foregroundColor(.primary)
                                            .multilineTextAlignment(.leading)
                                        
                                        Spacer()
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.purple.opacity(0.1))
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
    
    // MARK: - Description Section
    private var descriptionSection: some View {
        Section {
            TextField("Description (Optional)", text: $description, axis: .vertical)
                .lineLimit(2...3)
                .overlay(
                    HStack {
                        Image(systemName: "text.alignleft")
                            .foregroundColor(.orange)
                        Spacer()
                    }
                )
        }
    }
    
    // MARK: - Price Section
    private var priceSection: some View {
        Section {
            TextField("Price (TND)", text: $price)
                .keyboardType(.decimalPad)
                .overlay(
                    HStack {
                        Image(systemName: "dollarsign.circle")
                            .foregroundColor(.orange)
                        Spacer()
                    }
                )
        }
    }
    
    // MARK: - Add Button
    private var addButton: some View {
        Section {
            Button {
                showNameError = name.isEmpty
                guard !name.isEmpty else { return }
                
                let dish = DishUI(
                    name: name,
                    description: description,
                    price: price,
                    image: dishImage
                )
                
                onAdd(dish)
                dismiss()
            } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Add Dish")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .listRowBackground(Color.clear)
    }
    
    // MARK: - Helper Methods
    
    private func checkPhotoPermission() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        
        switch status {
        case .authorized, .limited:
            showImagePicker = true
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
                DispatchQueue.main.async {
                    if newStatus == .authorized || newStatus == .limited {
                        showImagePicker = true
                    } else {
                        showPermissionAlert = true
                    }
                }
            }
        case .denied, .restricted:
            showPermissionAlert = true
        @unknown default:
            showPermissionAlert = true
        }
    }
    
    private func showPredefinedImages() {
        print("📸 Show predefined dish images gallery")
        // À implémenter: Montrer une galerie d'images prédéfinies
    }
    
    private func resetSuggestions() {
        suggestionTask?.cancel()
        dishNameSuggestions = []
        showSuggestions = false
        isSuggesting = false
    }
    
    private func handleNameChange(_ newValue: String) {
        showNameError = false
        
        // Cancel previous task
        suggestionTask?.cancel()
        
        // Only fetch suggestions if image is selected and user is typing
        guard dishImage != nil, !newValue.isEmpty else {
            resetSuggestions()
            return
        }
        
        // Debounce: Wait 0.8 seconds after user stops typing
        suggestionTask = Task {
            do {
                try await Task.sleep(nanoseconds: 800_000_000) // 0.8 seconds
                
                if !Task.isCancelled && !newValue.isEmpty && dishImage != nil {
                    await getAISuggestions()
                }
            } catch {
                // Task was cancelled, do nothing
            }
        }
    }
    
    private func getAISuggestions() async {
        guard let image = dishImage else { return }
        
        await MainActor.run {
            isSuggesting = true
            showSuggestions = false
        }
        
        do {
            // Convert UIImage to temporary file
            let tempImageURL = try saveImageToTempFile(image)
            
            // Utiliser la méthode async
            let suggestions = try await restaurantService.suggestDishNameAsync(imageUrl: tempImageURL.absoluteString)
            
            await MainActor.run {
                if !suggestions.isEmpty {
                    dishNameSuggestions = suggestions
                    showSuggestions = true
                    print("✅ AI Suggestions received: \(suggestions.count)")
                } else {
                    dishNameSuggestions = []
                    showSuggestions = false
                }
                isSuggesting = false
            }
        } catch {
            print("❌ Error getting AI suggestions: \(error)")
            await MainActor.run {
                dishNameSuggestions = []
                showSuggestions = false
                isSuggesting = false
            }
        }
    }
    
    private func saveImageToTempFile(_ image: UIImage) throws -> URL {
        let tempDirectory = FileManager.default.temporaryDirectory
        let tempFilename = "dish_ai_\(UUID().uuidString).jpg"
        let tempFileURL = tempDirectory.appendingPathComponent(tempFilename)
        
        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            throw NSError(domain: "AddDishView", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to convert image to JPEG"])
        }
        
        try imageData.write(to: tempFileURL)
        return tempFileURL
    }
}
