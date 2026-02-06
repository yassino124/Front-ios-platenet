//
//  CreateRestaurantScreen.swift
//

import SwiftUI
import PhotosUI

struct CreateRestaurantScreen: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = CreateRestaurantViewModel()
    @State private var showImagePicker = false
    @State private var showDishSheet = false
    @State private var showSuccessAlert = false
    @State private var showPermissionAlert = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGray6).ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        photoSection
                        infoSection
                        menuSection
                        submitButton
                    }
                    .padding()
                }
            }
            .navigationTitle("Create Restaurant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Test") {
                        viewModel.testCreateRestaurant()
                    }
                    .disabled(!viewModel.isUserAuthenticated)
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePickerSimple(selectedImage: $viewModel.restaurantImage)
            }
            .sheet(isPresented: $showDishSheet) {
                AddDishView { dish in
                    viewModel.addDish(dish)
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
            .alert("Success", isPresented: $viewModel.isSuccess) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Restaurant created successfully!")
            }
            .alert("Permission Required", isPresented: $showPermissionAlert) {
                Button("Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This app needs access to your photos to select restaurant images. Please enable photo access in Settings.")
            }
            .overlay {
                if viewModel.isLoading {
                    loadingOverlay
                }
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            
            Text("Share your culinary passion")
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            if !viewModel.isUserAuthenticated {
                Text("Please log in to create a restaurant")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4)
    }
    
    // MARK: - Photo Section
    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Restaurant Photo")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button("Choose Photo") {
                    checkPhotoPermission()
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(!viewModel.isUserAuthenticated)
            }
            
            // Photo preview
            if let restaurantImage = viewModel.restaurantImage {
                Image(uiImage: restaurantImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
                    .cornerRadius(12)
                    .clipped()
                    .overlay(alignment: .topTrailing) {
                        Button {
                            viewModel.restaurantImage = nil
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
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
                    .overlay {
                        VStack {
                            Image(systemName: "photo")
                                .font(.system(size: 40))
                                .foregroundColor(.gray)
                            Text("No photo selected")
                                .foregroundColor(.gray)
                        }
                    }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4)
    }
    
    // MARK: - Info Section
    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Restaurant Details")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    TextField("Restaurant Name *", text: $viewModel.name)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    if viewModel.showNameError {
                        Text("Restaurant name is required")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    TextField("Address *", text: $viewModel.address)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    if viewModel.showAddressError {
                        Text("Address is required")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                TextField("Description (Optional)", text: $viewModel.description, axis: .vertical)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .lineLimit(4...6)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4)
    }
    
    // MARK: - Menu Section
    private var menuSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Menu")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("\(viewModel.dishes.count) dishes")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Button("Add Dish") {
                    showDishSheet = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(!viewModel.isUserAuthenticated)
            }
            
            if viewModel.dishes.isEmpty {
                Text("No dishes added yet")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(Array(viewModel.dishes.enumerated()), id: \.offset) { index, dish in
                        DishRowView(dish: dish, onDelete: {
                            viewModel.removeDish(at: index)
                        })
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4)
    }
    
    // MARK: - Submit Button
    private var submitButton: some View {
        Button {
            viewModel.createRestaurant {
                dismiss()
            }
        } label: {
            if viewModel.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
            } else {
                Text("Create Restaurant")
                    .fontWeight(.bold)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .background(viewModel.isUserAuthenticated ? Color.orange : Color.gray)
        .foregroundColor(.white)
        .cornerRadius(16)
        .disabled(viewModel.isLoading || !viewModel.isUserAuthenticated)
    }
    
    // MARK: - Loading Overlay
    private var loadingOverlay: some View {
        ProgressView()
            .scaleEffect(1.5)
            .padding()
            .background(Color.black.opacity(0.8))
            .foregroundColor(.white)
            .cornerRadius(10)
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
}

// MARK: - Supporting Views
struct DishRowView: View {
    let dish: DishUI
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            if let image = dish.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 60)
                    .cornerRadius(8)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Image(systemName: "fork.knife")
                            .foregroundColor(.orange)
                    }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(dish.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                if !dish.description.isEmpty {
                    Text(dish.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Text("$\(dish.price)")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
            }
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

// Ajoutez cette structure dans le même fichier
struct ImagePickerSimple: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.presentationMode) private var presentationMode
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePickerSimple
        
        init(_ parent: ImagePickerSimple) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
