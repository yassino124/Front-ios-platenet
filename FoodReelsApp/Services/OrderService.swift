//
//  OrderService.swift
//  FoodReelsApp
//

import Foundation
import Combine

class OrderService: ObservableObject {
    private let apiService = APIService.shared
    static let shared = OrderService()
    
    private init() {}
    
    // MARK: - Create Order
    func createOrder(reelId: String, quantity: Int, customerNotes: String? = nil,
                    customUnitPrice: Double? = nil, paymentMethod: String? = nil,
                    token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders"
        
        let request = CreateOrderRequest(
            reelId: reelId,
            quantity: quantity,
            customerNotes: customerNotes,
            paymentMethod: paymentMethod,
            customUnitPrice: customUnitPrice
        )
        
        print("🔍 ===== DEBUG ORDER REQUEST =====")
        print("🎯 Reel ID: \(reelId)")
        print("🔢 Quantity: \(quantity)")
        print("📝 Notes: \(customerNotes ?? "nil")")
        print("💰 Custom Price: \(customUnitPrice ?? 0)")
        print("💳 Payment Method: \(paymentMethod ?? "cash")")
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            if let jsonString = String(data: jsonData, encoding: .utf8) {
                print("📤 Request JSON: \(jsonString)")
            }
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    print("✅ Order created successfully")
                    print("📋 Order ID: \(response.data.orderId)")
                    print("🍽️ Dish: \(response.data.dishName)")
                    print("📊 Status: \(response.data.status.rawValue)")
                    print("💳 Payment Status: \(response.data.paymentStatus?.rawValue ?? "unknown")")
                    return response.data
                }
                .mapError { error in
                    print("❌ Order creation failed: \(error.localizedDescription)")
                    return error
                }
                .eraseToAnyPublisher()
        } catch {
            print("❌ Request preparation failed: \(error)")
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // ✅ CORRECTION: Utiliser les nouveaux noms
    func createOrderPaymentIntent(orderId: String, token: String) -> AnyPublisher<OrderPaymentIntentData, Error> {
        let endpoint = "/orders/\(orderId)/create-payment-intent"
        
        print("💳 Création Payment Intent - Détails:")
        print("   📋 Order ID: \(orderId)")
        print("   🎯 Endpoint: \(endpoint)")
        
        return apiService.apiRequest(endpoint, method: "POST", token: token)
            .tryMap { (response: OrderPaymentIntentResponse) in
                print("✅ Payment intent créé avec succès:")
                print("   🆔 Payment Intent ID: \(response.data.paymentIntentId)")
                print("   💰 Amount: \(response.data.amount)")
                print("   🔐 Client Secret: \(response.data.clientSecret)")
                return response.data
            }
            .mapError { error in
                print("❌ Erreur création Payment Intent: \(error)")
                return error
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Confirm Order Payment
    func confirmOrderPayment(orderId: String, paymentIntentId: String, token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/confirm-payment"
        
        let request = ConfirmPaymentRequest(paymentIntentId: paymentIntentId)
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            print("✅ Confirming payment for order: \(orderId)")
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    print("✅ Payment confirmed: \(response.data.orderId)")
                    print("📊 New Status: \(response.data.status.rawValue)")
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Get User Orders
    func getUserOrders(token: String) -> AnyPublisher<[Order], Error> {
        let endpoint = "/orders/my-orders"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: OrdersResponse) in
                return response.data.orders
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Get Managed Orders
    func getManagedOrders(token: String) -> AnyPublisher<[Order], Error> {
        let endpoint = "/orders/managed-orders"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: OrdersResponse) in
                return response.data.orders
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Get Order by ID
    func getOrderById(orderId: String, token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: OrderResponse) in
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Update Order Status
    func updateOrderStatus(orderId: String, status: OrderStatus,
                          estimatedPreparationTime: Int? = nil,
                          pickupInstructions: String? = nil,
                          cancellationReason: String? = nil,
                          token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/status"
        
        var request: [String: Any] = ["status": status.rawValue]
        
        if let estimatedTime = estimatedPreparationTime {
            request["estimated_preparation_time"] = estimatedTime
        }
        
        if let instructions = pickupInstructions {
            request["pickup_instructions"] = instructions
        }
        
        if let reason = cancellationReason {
            request["cancellation_reason"] = reason
        }
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            return apiService.apiRequest(endpoint, method: "PUT", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Cancel Order
    func cancelOrder(orderId: String, reason: String, token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/cancel"
        
        let request: [String: Any] = ["reason": reason]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            return apiService.apiRequest(endpoint, method: "DELETE", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    func markOrderAsCompleted(orderId: String, token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/complete"
        
        print("✅ Marquage commande comme complétée: \(orderId)")
        
        return apiService.apiRequest(endpoint, method: "PUT", token: token)
            .tryMap { (response: OrderResponse) in
                print("✅ Commande marquée comme complétée: \(response.data.orderId)")
                return response.data
            }
            .eraseToAnyPublisher()
    }
    // MARK: - Complete Order
    func completeOrder(orderId: String, token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/complete"
        
        return apiService.apiRequest(endpoint, method: "PUT", token: token)
            .tryMap { (response: OrderResponse) in
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Cancel Order by Restaurant
    func cancelOrderByRestaurant(orderId: String, reason: String, token: String) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/cancel-by-restaurant"
        
        let request: [String: Any] = ["reason": reason]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            return apiService.apiRequest(endpoint, method: "PUT", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    // ✅ AJOUTER CETTE MÉTHODE DANS OrderService.swift

    // MARK: - Accept Order (Restaurant)
    func acceptOrder(
        orderId: String,
        estimatedPreparationTime: Int? = nil,
        acceptanceNotes: String? = nil,
        token: String
    ) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/accept"
        
        var request: [String: Any] = [:]
        
        if let estimatedTime = estimatedPreparationTime {
            request["estimated_preparation_time"] = estimatedTime
        }
        
        if let notes = acceptanceNotes {
            request["acceptance_notes"] = notes
        }
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            print("✅ Acceptation commande: \(orderId)")
            if let time = estimatedPreparationTime {
                print("   ⏱️ Temps estimé: \(time) min")
            }
            
            return apiService.apiRequest(endpoint, method: "PUT", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    print("✅ Commande acceptée: \(response.data.orderId)")
                    print("📊 Nouveau statut: \(response.data.status.rawValue)")
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }

    // MARK: - Reject Order (Restaurant)
    func rejectOrder(
        orderId: String,
        reason: String,
        token: String
    ) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/reject"
        
        let request: [String: Any] = ["reason": reason]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            print("❌ Rejet commande: \(orderId)")
            print("📝 Raison: \(reason)")
            
            return apiService.apiRequest(endpoint, method: "PUT", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    print("❌ Commande rejetée: \(response.data.orderId)")
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    func markOrderAsReady(
        orderId: String,
        pickupInstructions: String? = nil,
        estimatedReadyTime: Int? = nil,
        token: String
    ) -> AnyPublisher<Order, Error> {
        let endpoint = "/orders/\(orderId)/mark-ready"
        
        var request: [String: Any] = [:]
        
        if let instructions = pickupInstructions {
            request["pickup_instructions"] = instructions
        }
        
        if let readyTime = estimatedReadyTime {
            request["estimated_ready_time"] = readyTime
        }
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            print("🎉 Marquage commande comme prête: \(orderId)")
            if let instructions = pickupInstructions {
                print("   📍 Instructions: \(instructions)")
            }
            
            return apiService.apiRequest(endpoint, method: "PUT", body: jsonData, token: token)
                .tryMap { (response: OrderResponse) in
                    print("✅ Commande marquée comme prête: \(response.data.orderId)")
                    print("📊 Nouveau statut: \(response.data.status.rawValue)")
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
}
