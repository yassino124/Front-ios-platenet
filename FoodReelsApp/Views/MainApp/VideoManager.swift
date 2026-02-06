import Foundation
import _PhotosUI_SwiftUI
import SwiftUI
import Photos
import AVKit
import Combine

class VideoManager: ObservableObject {
    @Published var selectedVideo: URL?
    @Published var videoThumbnail: UIImage?
    @Published var galleryVideos: [GalleryVideo] = []
    @Published var isImporting = false
    
    // MARK: - Video Import
    func importVideo(from item: PhotosPickerItem?) async {
        guard let item = item else { return }
        
        await MainActor.run {
            isImporting = true
        }
        
        do {
            if let videoData = try await item.loadTransferable(type: Data.self) {
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent("video_\(UUID().uuidString)")
                    .appendingPathExtension("mov")
                
                try videoData.write(to: tempURL)
                
                await MainActor.run {
                    selectedVideo = tempURL
                    generateThumbnail(for: tempURL)
                    isImporting = false
                }
            }
        } catch {
            await MainActor.run {
                isImporting = false
                print("❌ Error importing video: \(error)")
            }
        }
    }
    
    // MARK: - Thumbnail Generation
    private func generateThumbnail(for url: URL) {
        let asset = AVAsset(url: url)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        
        let time = CMTime(seconds: 1, preferredTimescale: 60)
        
        Task {
            do {
                let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
                let thumbnail = UIImage(cgImage: cgImage)
                
                await MainActor.run {
                    videoThumbnail = thumbnail
                }
            } catch {
                print("❌ Error generating thumbnail: \(error)")
            }
        }
    }
    
    // MARK: - Gallery Management
    func loadGalleryVideos() async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        
        guard status == .authorized else {
            print("❌ Photo library access denied")
            return
        }
        
        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        fetchOptions.predicate = NSPredicate(format: "mediaType = %d", PHAssetMediaType.video.rawValue)
        
        let assets = PHAsset.fetchAssets(with: .video, options: fetchOptions)
        
        var videos: [GalleryVideo] = []
        
        for index in 0..<assets.count {
            let asset = assets[index]
            let galleryVideo = await createGalleryVideo(from: asset)
            if let galleryVideo = galleryVideo {
                videos.append(galleryVideo)
            }
        }
        
        await MainActor.run {
            galleryVideos = videos
        }
    }
    
    private func createGalleryVideo(from asset: PHAsset) async -> GalleryVideo? {
        let options = PHVideoRequestOptions()
        options.version = .current
        options.deliveryMode = .fastFormat
        options.isNetworkAccessAllowed = true
        
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
                guard let avAsset = avAsset,
                      let urlAsset = avAsset as? AVURLAsset else {
                    continuation.resume(returning: nil)
                    return
                }
                
                let duration = avAsset.duration.seconds
                let fileSize = self.getFileSize(from: urlAsset.url)
                let thumbnail = self.generateThumbnailSync(for: urlAsset.url)
                
                let galleryVideo = GalleryVideo(
                    id: asset.localIdentifier,
                    videoURL: urlAsset.url,
                    duration: duration,
                    fileSize: fileSize,
                    thumbnail: thumbnail,
                    creationDate: asset.creationDate ?? Date()
                )
                
                continuation.resume(returning: galleryVideo)
            }
        }
    }
    
    private func getFileSize(from url: URL) -> Int {
        do {
            let resources = try url.resourceValues(forKeys: [.fileSizeKey])
            return resources.fileSize ?? 0
        } catch {
            return 0
        }
    }
    
    private func generateThumbnailSync(for url: URL) -> UIImage? {
        let asset = AVAsset(url: url)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        
        let time = CMTime(seconds: 1, preferredTimescale: 60)
        
        do {
            let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
            return UIImage(cgImage: cgImage)
        } catch {
            return nil
        }
    }
    
    func clearVideo() {
        selectedVideo = nil
        videoThumbnail = nil
    }
}

struct GalleryVideo: Identifiable {
    let id: String
    let videoURL: URL
    let duration: TimeInterval
    let fileSize: Int
    let thumbnail: UIImage?
    let creationDate: Date
    
    var formattedDuration: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.minute, .second]
        formatter.unitsStyle = .positional
        formatter.zeroFormattingBehavior = .pad
        return formatter.string(from: duration) ?? "0:00"
    }
}
