import SwiftUI
import PhotosUI

struct CreateReelView: View {
    @StateObject private var videoManager = VideoManager()
    @StateObject private var createReelViewModel: CreateReelViewModel
    
    @State private var showVideoPicker = false
    @State private var showGallery = false
    @State private var photosPickerItem: PhotosPickerItem?
    @State private var newHashtag = ""
    @Environment(\.dismiss) private var dismiss
    
    // Couleurs orange comme NotificationsView
    private let primaryColor = Color.white // Fond blanc
    private let accentColor = Color.primary // Texte principal
    private let secondaryColor = Color.gray.opacity(0.1) // Arrière-plan secondaire
    private let highlightColor = Color.orange // Couleur d'accent orange
    
    init(authViewModel: AuthViewModel) {
        _createReelViewModel = StateObject(wrappedValue: CreateReelViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Video Preview Section
                    videoPreviewSection
                    
                    // Gallery Section
                    gallerySection
                    
                    // Caption Input
                    captionSection
                    
                    // Hashtags Section
                    hashtagsSection
                    
                    // Categories Section
                    categoriesSection
                    
                    // Location Section
                    locationSection
                    
                    // AI Enhancement Section
                    enhancementSection
                    
                    // AI Suggestions
                    aiSuggestionsSection
                    
                    // Music Selection
                    musicSection
                    
                    // AI Tools
                    aiToolsSection
                    
                    // Create Button
                    createButton
                    
                    // Feedback messages
                    if createReelViewModel.isLoading {
                        ProgressView("Creating your AI reel...")
                            .padding()
                    }
                    
                    if createReelViewModel.reelCreationSuccess {
                        SuccessMessageView()
                    }
                }
                .padding()
            }
            .navigationTitle("Create Reel")
            .navigationBarTitleDisplayMode(.large)
            .background(primaryColor)
            .photosPicker(isPresented: $showVideoPicker, selection: $photosPickerItem, matching: .videos)
            .sheet(isPresented: $showGallery) {
                GalleryView(videoManager: videoManager)
            }
            // ✅ AJOUT: Sheet pour les suggestions de modération
            .sheet(isPresented: $createReelViewModel.showModerationSheet) {
                ModerationSuggestionsSheet(viewModel: createReelViewModel)
            }
            .onChange(of: photosPickerItem) { newItem in
                Task {
                    await videoManager.importVideo(from: newItem)
                    if let videoURL = videoManager.selectedVideo {
                        createReelViewModel.handleVideoSelection(videoURL)
                    }
                }
            }
            .onAppear {
                Task {
                    await videoManager.loadGalleryVideos()
                }
            }
            .alert("Error", isPresented: $createReelViewModel.showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(createReelViewModel.errorMessage ?? "Unknown error")
            }
        }
        .accentColor(highlightColor)
    }
    
    // MARK: - Sections avec thème orange
    
    private var videoPreviewSection: some View {
        VStack(spacing: 15) {
            HStack {
                Text("Video Preview")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(accentColor)
                Spacer()
                
                if videoManager.selectedVideo != nil {
                    Button("Change") {
                        showVideoPicker = true
                    }
                    .foregroundColor(highlightColor)
                    
                    Button("Clear") {
                        videoManager.clearVideo()
                        createReelViewModel.clearVideo()
                    }
                    .foregroundColor(.red)
                    .font(.caption)
                }
            }
            
            ZStack {
                if let thumbnail = videoManager.videoThumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 300)
                        .cornerRadius(20)
                        .clipped()
                        .overlay(
                            ZStack {
                                Circle()
                                    .fill(Color.black.opacity(0.7))
                                    .frame(width: 60, height: 60)
                                
                                Image(systemName: "play.fill")
                                    .font(.title2)
                                    .foregroundColor(.white)
                            }
                        )
                } else {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(
                            LinearGradient(
                                colors: [secondaryColor, secondaryColor.opacity(0.8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 300)
                        .overlay(
                            VStack(spacing: 20) {
                                Image(systemName: "video.badge.plus")
                                    .font(.system(size: 60))
                                    .foregroundColor(highlightColor)
                                
                                VStack(spacing: 10) {
                                    Text("Add Your Video")
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .foregroundColor(accentColor)
                                    
                                    Text("Tap to import a video from your gallery")
                                        .font(.body)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }
                            }
                        )
                }
                
                if videoManager.isImporting {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(highlightColor)
                        .background(
                            Circle()
                                .fill(Color.black.opacity(0.7))
                                .frame(width: 80, height: 80)
                        )
                }
            }
            .onTapGesture {
                showVideoPicker = true
            }
            
        }
        .premiumCard()
    }
    
    private var gallerySection: some View {
        VStack(spacing: 15) {
            HStack {
                Image(systemName: "photo.stack")
                    .foregroundColor(highlightColor)
                Text("My Gallery")
                    .font(.headline)
                    .foregroundColor(accentColor)
                
                Spacer()
                
                if !videoManager.galleryVideos.isEmpty {
                    Text("\(videoManager.galleryVideos.count) videos")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Button("View All") {
                    showGallery = true
                }
                .font(.caption)
                .foregroundColor(highlightColor)
            }
            
            if !videoManager.galleryVideos.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(videoManager.galleryVideos.prefix(5)) { galleryVideo in
                            GalleryThumbnailView(galleryVideo: galleryVideo) {
                                videoManager.selectedVideo = galleryVideo.videoURL
                                videoManager.videoThumbnail = galleryVideo.thumbnail
                                createReelViewModel.handleVideoSelection(galleryVideo.videoURL)
                            }
                        }
                    }
                }
                .frame(height: 100)
            } else {
                HStack {
                    Image(systemName: "video.slash")
                        .foregroundColor(.gray)
                    Text("No videos in gallery")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Spacer()
                }
                .padding()
                .background(secondaryColor)
                .cornerRadius(10)
            }
        }
        .premiumCard()
    }
    
    private var captionSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "text.quote")
                    .foregroundColor(highlightColor)
                Text("Caption")
                    .font(.headline)
                    .foregroundColor(accentColor)
                
                Spacer()
                
                Text("\(createReelViewModel.caption.count)/500")
                    .font(.caption)
                    .foregroundColor(createReelViewModel.caption.count > 500 ? .red : .secondary)
            }
            
            TextField("Describe your reel...", text: $createReelViewModel.caption, axis: .vertical)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .lineLimit(3...6)
        }
        .premiumCard()
    }
    
    private var hashtagsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "number")
                    .foregroundColor(highlightColor)
                Text("Hashtags")
                    .font(.headline)
                    .foregroundColor(accentColor)
            }
            
            if !createReelViewModel.selectedHashtags.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(createReelViewModel.selectedHashtags, id: \.self) { hashtag in
                        HStack(spacing: 4) {
                            Text("#\(hashtag)")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(highlightColor.opacity(0.1))
                                .foregroundColor(highlightColor)
                                .cornerRadius(8)
                            
                            Button(action: {
                                createReelViewModel.removeHashtag(hashtag)
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.caption2)
                                    .foregroundColor(.red)
                            }
                        }
                    }
                }
            }
            
            HStack {
                TextField("Add hashtag...", text: $newHashtag)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button("Add") {
                    createReelViewModel.addHashtag(newHashtag)
                    newHashtag = ""
                }
                .disabled(newHashtag.isEmpty)
                .buttonStyle(.bordered)
                .foregroundColor(highlightColor)
                .tint(highlightColor)
            }
        }
        .premiumCard()
    }
    
    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "tag")
                    .foregroundColor(highlightColor)
                Text("Categories")
                    .font(.headline)
                    .foregroundColor(accentColor)
            }
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 10) {
                ForEach(CuisineCategory.allCases, id: \.self) { category in
                    Button(action: {
                        createReelViewModel.toggleCategory(category)
                    }) {
                        Text(category.displayName)
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(createReelViewModel.selectedCategories.contains(category) ? highlightColor : secondaryColor)
                            .foregroundColor(createReelViewModel.selectedCategories.contains(category) ? .white : accentColor)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .premiumCard()
    }
    
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "location")
                    .foregroundColor(highlightColor)
                Text("Location")
                    .font(.headline)
                    .foregroundColor(accentColor)
            }
            
            TextField("Add location...", text: $createReelViewModel.location)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
        .premiumCard()
    }
    
    private var enhancementSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "wand.and.stars")
                    .foregroundColor(highlightColor)
                Text("AI Enhancement")
                    .font(.headline)
                    .foregroundColor(accentColor)
                Spacer()
                Text(createReelViewModel.selectedEnhancement)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(highlightColor.opacity(0.1))
                    .foregroundColor(highlightColor)
                    .cornerRadius(8)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(createReelViewModel.enhancements, id: \.self) { enhancement in
                        EnhancementButton(
                            title: enhancement,
                            isSelected: createReelViewModel.selectedEnhancement == enhancement
                        ) {
                            createReelViewModel.selectEnhancement(enhancement)
                        }
                    }
                }
            }
        }
        .premiumCard()
    }
    
    private var aiSuggestionsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Toggle(isOn: $createReelViewModel.isAISuggestionsEnabled) {
                HStack {
                    Image(systemName: "brain.head.profile")
                        .foregroundColor(highlightColor)
                    Text("AI Chef Assistant")
                        .font(.headline)
                        .foregroundColor(accentColor)
                }
            }
            .tint(highlightColor)
            
            if createReelViewModel.isAISuggestionsEnabled {
                let suggestion = createReelViewModel.getCurrentAISuggestion()
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(.yellow)
                        Text(suggestion.title)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(accentColor)
                        Spacer()
                        Text("\(suggestion.matchPercentage)% match")
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .cornerRadius(4)
                    }
                    
                    Text(suggestion.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    FlowLayout(spacing: 6) {
                        ForEach(suggestion.hashtags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(highlightColor.opacity(0.1))
                                .foregroundColor(highlightColor)
                                .cornerRadius(8)
                        }
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(highlightColor.opacity(0.2), lineWidth: 1)
                )
            }
        }
        .premiumCard()
    }
    
    private var musicSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "music.note")
                    .foregroundColor(highlightColor)
                Text("Background Music")
                    .font(.headline)
                    .foregroundColor(accentColor)
                Spacer()
                Text(createReelViewModel.selectedMusic)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(highlightColor.opacity(0.1))
                    .foregroundColor(highlightColor)
                    .cornerRadius(8)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(createReelViewModel.musicOptions, id: \.self) { music in
                        EnhancementButton(
                            title: music,
                            isSelected: createReelViewModel.selectedMusic == music
                        ) {
                            createReelViewModel.selectMusic(music)
                        }
                    }
                }
            }
        }
        .premiumCard()
    }
    
    private var aiToolsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "hammer.fill")
                    .foregroundColor(highlightColor)
                Text("AI Tools")
                    .font(.headline)
                    .foregroundColor(accentColor)
                Spacer()
                Text("PRO")
                    .font(.caption2)
                    .fontWeight(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(
                        LinearGradient(
                            colors: [highlightColor, highlightColor.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundColor(.white)
                    .cornerRadius(6)
            }
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 15) {
                ForEach(createReelViewModel.aiTools) { tool in
                    AIToolButton(
                        tool: tool,
                        action: {
                            createReelViewModel.applyAITool(tool)
                        }
                    )
                }
            }
        }
        .premiumCard()
    }
    
    private var createButton: some View {
        Button(action: {
            createReelViewModel.createReel(with: videoManager.selectedVideo)
        }) {
            HStack {
                Image(systemName: "sparkles")
                Text("Create AI Reel")
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [highlightColor, highlightColor.opacity(0.8)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(20)
            .shadow(color: highlightColor.opacity(0.3), radius: 10, x: 0, y: 5)
        }
        .disabled(videoManager.selectedVideo == nil || createReelViewModel.isLoading || createReelViewModel.caption.isEmpty)
        .opacity((videoManager.selectedVideo == nil || createReelViewModel.caption.isEmpty) ? 0.6 : 1.0)
    }
}

// MARK: - Supporting Views avec thème orange

struct GalleryView: View {
    @ObservedObject var videoManager: VideoManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 12) {
                    ForEach(videoManager.galleryVideos) { galleryVideo in
                        GalleryThumbnailView(galleryVideo: galleryVideo) {
                            videoManager.selectedVideo = galleryVideo.videoURL
                            videoManager.videoThumbnail = galleryVideo.thumbnail
                            dismiss()
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("My Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.orange)
                }
            }
        }
    }
}

struct GalleryThumbnailView: View {
    let galleryVideo: GalleryVideo
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 4) {
                ZStack(alignment: .bottomTrailing) {
                    if let thumbnail = galleryVideo.thumbnail {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 110, height: 110)
                            .cornerRadius(8)
                            .clipped()
                    } else {
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 110, height: 110)
                            .cornerRadius(8)
                            .overlay(
                                Image(systemName: "video")
                                    .foregroundColor(.gray)
                            )
                    }
                    
                    Text(galleryVideo.formattedDuration)
                        .font(.caption2)
                        .foregroundColor(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(4)
                        .padding(4)
                }
                
                Text("\(galleryVideo.fileSize / 1024 / 1024) MB")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct EnhancementButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(isSelected ? .white : .orange)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? .orange : .orange.opacity(0.1))
                .cornerRadius(15)
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(.orange.opacity(0.3), lineWidth: isSelected ? 0 : 1)
                )
        }
    }
}

struct AIToolButton: View {
    let tool: AITool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.1))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: tool.icon)
                        .font(.title3)
                        .foregroundColor(.orange)
                    
                    if tool.isPro {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Image(systemName: "crown.fill")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                                    .padding(4)
                            }
                        }
                    }
                }
                
                VStack(spacing: 2) {
                    Text(tool.name)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text(tool.description)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

struct SuccessMessageView: View {
    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text("Reel created successfully!")
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(10)
    }
}

// MARK: - View Extension for premiumCard
extension View {
    func premiumCard() -> some View {
        self.padding()
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
            )
    }
}
struct ModerationSuggestionsSheet: View {
    @ObservedObject var viewModel: CreateReelViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Error Icon
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                        .padding(.top, 20)
                    
                    // Title
                    Text("Content Moderation")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    // Reason
                    if let reason = viewModel.moderationReason {
                        Text(reason)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    
                    // Suggestions Section
                    if viewModel.suggestedCaption != nil || !viewModel.suggestedHashtags.isEmpty {
                        VStack(alignment: .leading, spacing: 20) {
                            Text("AI Suggestions")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            // Suggested Caption
                            if let suggestedCaption = viewModel.suggestedCaption {
                                VStack(alignment: .leading, spacing: 10) {
                                    Label("Suggested Caption", systemImage: "text.quote")
                                        .font(.subheadline)
                                        .foregroundColor(.orange)
                                    
                                    Text(suggestedCaption)
                                        .font(.body)
                                        .padding()
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.orange.opacity(0.1))
                                        .cornerRadius(12)
                                }
                            }
                            
                            // Suggested Hashtags
                            if !viewModel.suggestedHashtags.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    Label("Suggested Hashtags", systemImage: "number")
                                        .font(.subheadline)
                                        .foregroundColor(.orange)
                                    
                                    FlowLayout(spacing: 8) {
                                        ForEach(viewModel.suggestedHashtags, id: \.self) { hashtag in
                                            Text("#\(hashtag)")
                                                .font(.caption)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(Color.orange.opacity(0.1))
                                                .foregroundColor(.orange)
                                                .cornerRadius(8)
                                        }
                                    }
                                }
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                    }
                    
                    // Buttons
                    VStack(spacing: 15) {
                        // Apply Suggestions Button
                        Button(action: {
                            viewModel.applyModerationSuggestions()
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Apply Suggestions")
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(
                                LinearGradient(
                                    colors: [.orange, .orange.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(15)
                        }
                        
                        // Edit Manually Button
                        Button(action: {
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: "pencil")
                                Text("Edit Manually")
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.orange)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(15)
                        }
                        
                        // Cancel Button
                        Button(action: {
                            viewModel.dismissModerationSheet()
                            dismiss()
                        }) {
                            Text("Cancel")
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 5)
                    }
                    .padding(.horizontal)
                }
                .padding()
            }
            .navigationTitle("Moderation Failed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.dismissModerationSheet()
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }
}
