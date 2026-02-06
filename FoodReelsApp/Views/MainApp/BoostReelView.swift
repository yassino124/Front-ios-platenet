import SwiftUI

struct BoostReelView: View {
    let reel: Reel
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var boostViewModel: BoostViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedTab = 0
    @State private var showPaymentSheet = false
    @State private var showCancelAlert = false
    
    init(reel: Reel, authViewModel: AuthViewModel) {
        self.reel = reel
        self.authViewModel = authViewModel
        _boostViewModel = StateObject(wrappedValue: BoostViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ✨ Gradient de fond moderne
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(.systemBackground),
                        Color.orange.opacity(0.03)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 28) {
                        reelPreviewCard
                        
                        if selectedTab == 0 {
                            boostPackagesSection
                            targetAudienceSection
                            estimationCard
                        } else {
                            statsSection
                        }
                        
                        if let error = boostViewModel.errorMessage {
                            errorBanner(error)
                        }
                        
                        if let success = boostViewModel.successMessage {
                            successBanner(success)
                        }
                        
                        actionButtons
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Booster ce Reel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .padding(8)
                            .background(Color(.systemGray6))
                            .clipShape(Circle())
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Picker("", selection: $selectedTab) {
                        Text("Boost").tag(0)
                        Text("Stats").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)
                }
            }
        }
        .sheet(isPresented: $showPaymentSheet) {
            StripeBoostPaymentContainerView(boostViewModel: boostViewModel)
        }
        .alert("Annuler le Boost", isPresented: $showCancelAlert) {
            Button("Non", role: .cancel) { }
            Button("Oui, annuler", role: .destructive) {
                cancelBoost()
            }
        } message: {
            Text("Êtes-vous sûr de vouloir annuler le boost de ce reel?")
        }
        .onChange(of: boostViewModel.boostInitialized) { initialized in
            if initialized {
                showPaymentSheet = true
            }
        }
        .onAppear {
            if selectedTab == 1 {
                boostViewModel.fetchBoostStats(reel.reel_id)
            }
        }
    }
    
    // MARK: - Reel Preview (Amélioré)
    
    private var reelPreviewCard: some View {
        HStack(spacing: 16) {
            // Thumbnail avec effet glassmorphism
            AsyncImage(url: URL(string: reel.thumbnail_url ?? "")) { phase in
                switch phase {
                case .empty:
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .overlay(
                            ProgressView()
                                .tint(.orange)
                        )
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .failure:
                    Rectangle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [.orange.opacity(0.3), .red.opacity(0.3)]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            Image(systemName: "photo.fill")
                                .foregroundColor(.white)
                                .font(.title)
                        )
                @unknown default:
                    EmptyView()
                }
            }
            .frame(width: 110, height: 110)
            .cornerRadius(20)
            .shadow(color: .orange.opacity(0.2), radius: 10, x: 0, y: 5)
            
            VStack(alignment: .leading, spacing: 10) {
                Text(reel.caption)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                HStack(spacing: 12) {
                    statPill(icon: "heart.fill", count: reel.likes_count, color: .pink)
                    statPill(icon: "eye.fill", count: reel.views_count, color: .blue)
                }
                
                if reel.isBoosted == true {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 11))
                        Text("BOOSTÉ")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(0.5)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [.orange, .red]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(8)
                    .shadow(color: .orange.opacity(0.4), radius: 5, x: 0, y: 2)
                }
            }
            
            Spacer()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.08), radius: 15, x: 0, y: 5)
        )
    }
    
    // MARK: - Boost Packages (Amélioré)
    
    private var boostPackagesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: "bolt.circle.fill")
                    .font(.title2)
                    .foregroundColor(.orange)
                
                Text("Choisissez votre pack")
                    .font(.system(size: 22, weight: .bold))
                
                Spacer()
            }
            
            ForEach(BoostPackage.packages) { package in
                PackageCard(
                    package: package,
                    isSelected: boostViewModel.selectedPackage?.id == package.id,
                    onSelect: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            boostViewModel.selectPackage(package)
                        }
                    }
                )
            }
        }
    }
    
    // MARK: - Target Audience (Amélioré)
    
    private var targetAudienceSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: "person.3.fill")
                    .font(.title2)
                    .foregroundColor(.purple)
                
                Text("Cibler votre audience")
                    .font(.system(size: 22, weight: .bold))
                
                Spacer()
            }
            
            Text("Sélectionnez les catégories pour un ciblage précis")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            FlowLayout(spacing: 10) {
                ForEach(audienceCategories, id: \.self) { category in
                    AudienceChip(
                        category: category,
                        isSelected: boostViewModel.targetAudience.contains(category),
                        onToggle: {
                            withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                                boostViewModel.toggleAudience(category)
                            }
                        }
                    )
                }
            }
        }
    }
    
    private var audienceCategories: [String] {
        return [
            "Tunisian", "Mediterranean", "Italian", "Asian",
            "Fast Food", "Healthy", "Vegetarian", "Desserts",
            "Street Food", "Fine Dining", "Home Cooking"
        ]
    }
    
    // MARK: - Estimation Card (Amélioré)
    
    private var estimationCard: some View {
        VStack(spacing: 0) {
            // Header avec gradient
            HStack {
                Image(systemName: "chart.bar.fill")
                    .font(.title3)
                    .foregroundColor(.white)
                Text("Estimation de Boost")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(20)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [.purple, .blue]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            
            // Content
            VStack(spacing: 16) {
                estimationRow(
                    icon: "dollarsign.circle.fill",
                    label: "Montant",
                    value: boostViewModel.formattedAmount(boostViewModel.totalAmount),
                    color: .green
                )
                
                Divider()
                
                estimationRow(
                    icon: "eye.fill",
                    label: "Impressions estimées",
                    value: boostViewModel.formattedImpressions(boostViewModel.estimatedImpressions),
                    color: .blue
                )
                
                Divider()
                
                estimationRow(
                    icon: "clock.fill",
                    label: "Durée",
                    value: "\(boostViewModel.durationDays) jour\(boostViewModel.durationDays > 1 ? "s" : "")",
                    color: .orange
                )
                
                if !boostViewModel.targetAudience.isEmpty {
                    Divider()
                    
                    estimationRow(
                        icon: "person.3.fill",
                        label: "Audience ciblée",
                        value: "\(boostViewModel.targetAudience.count) catégorie\(boostViewModel.targetAudience.count > 1 ? "s" : "")",
                        color: .purple
                    )
                }
            }
            .padding(20)
            .background(Color(.systemBackground))
        }
        .cornerRadius(24)
        .shadow(color: .purple.opacity(0.15), radius: 15, x: 0, y: 8)
    }
    
    // MARK: - Stats Section (Amélioré)
    
    private var statsSection: some View {
        Group {
            if boostViewModel.isLoading {
                VStack(spacing: 20) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.orange)
                    
                    Text("Chargement des statistiques...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(60)
            } else if let stats = boostViewModel.boostStats {
                StatsDetailView(stats: stats)
            } else {
                VStack(spacing: 24) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [.orange.opacity(0.2), .red.opacity(0.2)]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 100, height: 100)
                        
                        Image(systemName: "chart.bar.xaxis")
                            .font(.system(size: 40))
                            .foregroundColor(.orange)
                    }
                    
                    VStack(spacing: 8) {
                        Text("Aucune statistique")
                            .font(.title3)
                            .fontWeight(.bold)
                        
                        Text("Boostez votre reel pour voir les stats en temps réel")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(50)
            }
        }
    }
    
    // MARK: - Action Buttons (Améliorés)
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            if reel.isBoosted == true {
                Button(action: {
                    showCancelAlert = true
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                        Text("Annuler le Boost")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [.red, .red.opacity(0.8)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
                    .shadow(color: .red.opacity(0.4), radius: 15, x: 0, y: 8)
                }
            } else {
                Button(action: {
                    boostViewModel.boostReel(reel.reel_id)
                }) {
                    HStack(spacing: 12) {
                        if boostViewModel.isLoading {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(1.2)
                        } else {
                            Image(systemName: "bolt.fill")
                                .font(.title3)
                            Text("Booster ce Reel")
                                .font(.system(size: 17, weight: .bold))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        boostViewModel.isValidBoost ?
                            LinearGradient(
                                gradient: Gradient(colors: [.orange, .red]),
                                startPoint: .leading,
                                endPoint: .trailing
                            ) :
                            LinearGradient(
                                gradient: Gradient(colors: [.gray.opacity(0.5), .gray.opacity(0.5)]),
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                    )
                    .cornerRadius(16)
                    .shadow(
                        color: boostViewModel.isValidBoost ? Color.orange.opacity(0.5) : Color.clear,
                        radius: 15,
                        x: 0,
                        y: 8
                    )
                }
                .disabled(!boostViewModel.isValidBoost || boostViewModel.isLoading)
                .scaleEffect(boostViewModel.isValidBoost ? 1 : 0.98)
                .animation(.spring(response: 0.3), value: boostViewModel.isValidBoost)
            }
        }
    }
    
    // MARK: - Helper Views (Améliorés)
    
    private func statPill(icon: String, count: Int, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11))
            Text("\(count)")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundColor(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.15))
        .cornerRadius(10)
    }
    
    private func estimationRow(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.system(size: 18))
            }
            
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
        }
    }
    
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
                .font(.title3)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.red)
            
            Spacer()
            
            Button(action: {
                boostViewModel.clearMessages()
            }) {
                Text("OK")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.red)
            }
        }
        .padding(16)
        .background(Color.red.opacity(0.1))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.red.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func successBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.title3)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.green)
            
            Spacer()
        }
        .padding(16)
        .background(Color.green.opacity(0.1))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.green.opacity(0.3), lineWidth: 1)
        )
    }
    
    // MARK: - Actions
    
    private func cancelBoost() {
        boostViewModel.cancelBoost(reel.reel_id) { success in
            if success {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - Package Card Component (Amélioré)
struct PackageCard: View {
    let package: BoostPackage
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 0) {
                // Header avec gradient
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(package.name)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(isSelected ? .white : .primary)
                        
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("$")
                                .font(.title3)
                                .fontWeight(.bold)
                            Text(String(format: "%.2f", package.amount))
                                .font(.system(size: 32, weight: .heavy))
                        }
                        .foregroundColor(isSelected ? .white : .orange)
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 12) {
                        if package.isPopular {
                            Text("POPULAIRE")
                                .font(.system(size: 10, weight: .black))
                                .tracking(0.5)
                                .foregroundColor(.orange)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white)
                                .cornerRadius(8)
                        }
                        
                        ZStack {
                            Circle()
                                .fill(isSelected ? Color.white.opacity(0.2) : Color.gray.opacity(0.1))
                                .frame(width: 32, height: 32)
                            
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 28))
                                .foregroundColor(isSelected ? .white : .gray)
                        }
                    }
                }
                .padding(20)
                .background(
                    isSelected ?
                        LinearGradient(
                            gradient: Gradient(colors: [.orange, .red]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ) :
                        LinearGradient(
                            gradient: Gradient(colors: [.clear, .clear]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                )
                
                // Features
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(package.features, id: \.self) { feature in
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color.green.opacity(0.15))
                                    .frame(width: 24, height: 24)
                                
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.green)
                            }
                            
                            Text(feature)
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(20)
                .background(Color(.systemBackground))
            }
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        isSelected ?
                            LinearGradient(
                                gradient: Gradient(colors: [.orange, .red]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ) :
                            LinearGradient(
                                gradient: Gradient(colors: [.gray.opacity(0.2), .gray.opacity(0.2)]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .shadow(
                color: isSelected ? Color.orange.opacity(0.3) : Color.black.opacity(0.05),
                radius: isSelected ? 20 : 8,
                x: 0,
                y: isSelected ? 10 : 4
            )
            .scaleEffect(isSelected ? 1.02 : 1)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Audience Chip Component (Amélioré)
struct AudienceChip: View {
    let category: String
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            Text(category)
                .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    isSelected ?
                        LinearGradient(
                            gradient: Gradient(colors: [.purple, .purple.opacity(0.8)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        ) :
                        LinearGradient(
                            gradient: Gradient(colors: [Color(.systemGray6), Color(.systemGray6)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                )
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isSelected ? Color.purple.opacity(0.3) : Color.clear, lineWidth: 1)
                )
                .shadow(
                    color: isSelected ? Color.purple.opacity(0.3) : Color.clear,
                    radius: isSelected ? 8 : 0,
                    x: 0,
                    y: isSelected ? 4 : 0
                )
        }
        .scaleEffect(isSelected ? 1.05 : 1)
    }
}

// MARK: - Stats Detail View (Amélioré - garde la structure mais améliore visuellement)
struct StatsDetailView: View {
    let stats: BoostStats
    
    var body: some View {
        VStack(spacing: 24) {
            performanceCard
            metricsCard
            timelineCard
        }
    }
    
    private var performanceCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                Text("Performance")
                    .font(.system(size: 20, weight: .bold))
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Impressions")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(stats.performance.impressions) / \(stats.performance.max_impressions)")
                        .font(.system(size: 14, weight: .bold))
                }
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.blue.opacity(0.1))
                        
                        RoundedRectangle(cornerRadius: 10)
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [.blue, .cyan]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * CGFloat(stats.performance.impressions) / CGFloat(stats.performance.max_impressions))
                    }
                }
                .frame(height: 12)
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                statBox(title: "Clics", value: "\(stats.performance.clicks)", color: .green)
                statBox(title: "Engagement", value: "\(stats.performance.engagement)", color: .purple)
                statBox(title: "Taux d'impression", value: "\(stats.performance.impression_rate)%", color: .blue)
                statBox(title: "Taux d'engagement", value: "\(stats.performance.engagement_rate)%", color: .orange)
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.08), radius: 15, x: 0, y: 5)
        )
    }
    
    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .font(.title2)
                    .foregroundColor(.green)
                
                Text("Métriques")
                    .font(.system(size: 20, weight: .bold))
                
                Spacer()
            }
            
            VStack(spacing: 16) {
                metricRow(label: "Coût par clic (CPC)", value: "$\(stats.metrics.cpc)")
                Divider()
                metricRow(label: "Coût pour 1000 vues (CPM)", value: "$\(stats.metrics.cpm)")
                Divider()
                metricRow(label: "Retour sur investissement", value: "\(stats.metrics.roi)%")
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.08), radius: 15, x: 0, y: 5)
        )
    }
    
    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Chronologie")
                .font(.headline)
                .fontWeight(.bold)
            
            VStack(spacing: 12) {
                if let boostedAt = stats.timeline.boosted_at {
                    timelineRow(label: "Début", date: boostedAt)
                }
                if let expiresAt = stats.timeline.expires_at {
                    timelineRow(label: "Fin", date: expiresAt)
                }
                HStack {
                    Text("Jours restants")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(stats.budget.remaining_days)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    private func statBox(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func metricRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
    
    private func timelineRow(label: String, date: Date) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(date, style: .date)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
}
