//
//  CreateRestaurantViewModel.swift
//

import Foundation
import Combine
import UIKit

class CreateRestaurantViewModel: ObservableObject {
    @Published var name = ""
    @Published var address = ""
    @Published var description = ""
    @Published var restaurantImage: UIImage?
    @Published var dishes: [DishUI] = []
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var showNameError = false
    @Published var showAddressError = false
    @Published var isSuccess = false
    @Published var isUserAuthenticated = false
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        checkAuthentication()
    }
    
    private func checkAuthentication() {
        if let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty {
            isUserAuthenticated = true
            print("✅ User is authenticated")
        } else {
            isUserAuthenticated = false
            print("❌ User is NOT authenticated")
        }
    }
    
    func createRestaurant(onSuccess: @escaping () -> Void) {
        guard isUserAuthenticated else {
            errorMessage = "You must be logged in to create a restaurant"
            showError = true
            return
        }
        
        // Validation des champs requis
        showNameError = name.isEmpty
        showAddressError = address.isEmpty
        
        guard !name.isEmpty && !address.isEmpty else {
            errorMessage = "Please fill in all required fields"
            showError = true
            return
        }
        
        isLoading = true
        isSuccess = false
        
        print("🔄 Starting restaurant creation...")
        print("📝 Name: \(name)")
        print("📍 Address: \(address)")
        
        // Convertir les plats UI en CreateDishDto
        let menuDishes = dishes.map { dish in
            CreateDishDto(
                name: dish.name,
                description: dish.description.isEmpty ? nil : dish.description,
                price: Double(dish.price) ?? 0.0,
                image: dish.image != nil ? "dish_\(UUID().uuidString).jpg" : nil
            )
        }
        
        // Préparer la photo - soit image uploadée, soit photo prédéfinie
        let photoName = "restaurant_\(UUID().uuidString).jpg"
        
        let request = CreateRestaurantRequest(
            name: name,
            address: address,
            description: description.isEmpty ? nil : description,
            photo: photoName, // On utilise le nom du fichier qu'on va uploader
            menu: menuDishes.isEmpty ? nil : menuDishes
        )
        
        restaurantService.createRestaurant(request)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                switch completion {
                case .finished:
                    print("✅ Restaurant creation completed")
                case .failure(let error):
                    print("❌ Restaurant creation failed: \(error)")
                    self?.handleCreationError(error)
                }
            } receiveValue: { [weak self] restaurant in
                print("🎉 Restaurant created successfully: \(restaurant.name)")
                self?.handleRestaurantCreationSuccess(restaurant: restaurant, onSuccess: onSuccess)
            }
            .store(in: &cancellables)
    }
    
    private func handleCreationError(_ error: Error) {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .userAuthenticationRequired, .userCancelledAuthentication:
                errorMessage = "Authentication failed. Please log in again."
            case .notConnectedToInternet:
                errorMessage = "No internet connection. Please check your network."
            default:
                errorMessage = "Network error: \(error.localizedDescription)"
            }
        } else {
            errorMessage = "Error: \(error.localizedDescription)"
        }
        showError = true
    }
    
    private func handleRestaurantCreationSuccess(restaurant: Restaurant, onSuccess: @escaping () -> Void) {
        // Uploader l'image principale du restaurant si elle existe
        if let image = restaurantImage {
            uploadRestaurantImage(restaurantId: restaurant.id, image: image) {
                // Après l'upload de l'image principale, uploader les images des plats
                self.uploadDishImages(restaurantId: restaurant.id) {
                    self.finalizeCreation(onSuccess: onSuccess)
                }
            }
        } else {
            // Si pas d'image, uploader seulement les images des plats
            uploadDishImages(restaurantId: restaurant.id) {
                self.finalizeCreation(onSuccess: onSuccess)
            }
        }
    }
    
    private func uploadRestaurantImage(restaurantId: String, image: UIImage, completion: @escaping () -> Void) {
        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            print("❌ Failed to convert restaurant image to data")
            completion()
            return
        }
        
        print("🖼️ Uploading restaurant main image...")
        
        restaurantService.uploadRestaurantImage(restaurantId: restaurantId, imageData: imageData)
            .receive(on: DispatchQueue.main)
            .sink { completionStatus in
                switch completionStatus {
                case .finished:
                    print("✅ Restaurant main image uploaded successfully")
                case .failure(let error):
                    print("❌ Restaurant main image upload failed: \(error)")
                }
                completion()
            } receiveValue: { message in
                print("📸 \(message)")
            }
            .store(in: &cancellables)
    }
    
    private func uploadDishImages(restaurantId: String, completion: @escaping () -> Void) {
        // Pour l'instant, on ne gère pas l'upload des images de plats
        // Vous pouvez implémenter cette fonctionnalité plus tard
        print("🍽️ Dish images upload would happen here")
        completion()
    }
    
    private func finalizeCreation(onSuccess: @escaping () -> Void) {
        isSuccess = true
        resetForm()
        onSuccess()
    }
    
    private func resetForm() {
        name = ""
        address = ""
        description = ""
        restaurantImage = nil
        dishes = []
    }
    
    // MARK: - Dish Management
    
    func addDish(_ dish: DishUI) {
        dishes.append(dish)
    }
    
    func removeDish(at index: Int) {
        guard index >= 0 && index < dishes.count else { return }
        dishes.remove(at: index)
    }
    
    // Test method
    func testCreateRestaurant() {
        guard isUserAuthenticated else {
            errorMessage = "Please log in first to test restaurant creation"
            showError = true
            return
        }
        
        name = "Test Restaurant"
        address = "123 Test Street"
        description = "This is a test restaurant created with the new backend"
        
        // Ajouter un plat de test
        let testDish = DishUI(
            name: "Test Dish",
            description: "A delicious test dish",
            price: "12.99",
            image: nil
        )
        dishes = [testDish]
        
        createRestaurant {
            print("Test completed")
        }
    }
}
