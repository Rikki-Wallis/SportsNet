//
//  StorageManager.swift
//  SportsNet
//
//  Created by Rikki on 5/10/2025.
//
import FirebaseStorage
import Foundation
import UIKit
import CryptoKit

public class StorageManager {

    // MARK: - Class Attributes
    public static let shared = StorageManager()
    private let storage = Storage.storage().reference()

    // MARK: - Caches
    private let imageCache = NSCache<NSString, UIImage>()
    private let diskCacheURL: URL = {
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        return urls[0].appendingPathComponent("ImageCache")
    }()

    private init() {
        // Initialize the disk cache directory if it doesn't exist
        try? FileManager.default.createDirectory(at: diskCacheURL, withIntermediateDirectories: true)
    }

    // MARK: - Uploads
    public func uploadProfileImage(_ image: UIImage, userID: String, completion: @escaping (Result<URL, Error>) -> Void) {
        uploadImage(image, path: "users/profile_photos/\(userID).jpg", completion: completion)
    }

    public func uploadClubProfileImage(_ image: UIImage, clubID: String, completion: @escaping (Result<URL, Error>) -> Void) {
        uploadImage(image, path: "clubs/profile_photos/\(clubID).jpg", completion: completion)
    }

    public func uploadUserPhotoPost(model: UserPost, image: UIImage, userID: String, completion: @escaping (Result<URL, Error>) -> Void) {
        guard model.postType == .photo else {
            completion(.failure(StorageManagerError.invalidPostType))
            return
        }
        let fileName = UUID().uuidString
        let path = "posts/\(userID)/\(fileName).jpg"
        uploadImage(image, path: path, completion: completion)
    }

    private func uploadImage(_ image: UIImage, path: String, completion: @escaping (Result<URL, Error>) -> Void) {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            completion(.failure(StorageManagerError.invalidImageData))
            return
        }
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        let ref = storage.child(path)
        ref.putData(data, metadata: metadata) { [weak self] _, error in
            guard error == nil else {
                completion(.failure(StorageManagerError.failedToUpload))
                return
            }
            self?.getRemoteURL(for: path, completion: completion)
        }
    }

    // MARK: - Remote URL
    public func getRemoteURL(for path: String, completion: @escaping (Result<URL, Error>) -> Void) {
        storage.child(path).downloadURL { url, error in
            if let url = url, error == nil {
                completion(.success(url))
            } else {
                completion(.failure(StorageManagerError.failedToDownload))
            }
        }
    }

    // MARK: - Helper: Generate Unique Cache Filename
    /// Generates a unique, filesystem-safe filename from a URL or path using MD5 hash
    private func cacheFileName(for path: String) -> String {
        // Use MD5 hash of the full path to create a unique filename
        let data = Data(path.utf8)
        let hash = Insecure.MD5.hash(data: data)
        let hashString = hash.map { String(format: "%02x", $0) }.joined()
        
        // Preserve the file extension if present
        if let ext = path.components(separatedBy: ".").last?.components(separatedBy: "?").first {
            return "\(hashString).\(ext)"
        }
        return hashString
    }

    // MARK: - Image Downloads with Cache
    public func downloadImage(for path: String, completion: @escaping (Result<UIImage, Error>) -> Void) {
        // Check Memory Cache
        if let cachedImage = imageCache.object(forKey: path as NSString) {
            completion(.success(cachedImage))
            return
        }

        // Check Local File URL (for paths starting with 'file://')
        if path.hasPrefix("file://"), let fileURL = URL(string: path), let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) {
            imageCache.setObject(image, forKey: path as NSString)
            completion(.success(image))
            return
        }

        // Check Disk Cache - use unique hash-based filename
        let fileName = cacheFileName(for: path)
        let localFileURL = diskCacheURL.appendingPathComponent(fileName)

        if FileManager.default.fileExists(atPath: localFileURL.path), let data = try? Data(contentsOf: localFileURL), let image = UIImage(data: data) {
            imageCache.setObject(image, forKey: path as NSString)
            completion(.success(image))
            return
        }

        // Helper function to fetch from remote URL, cache, and complete
        let fetchRemote: (URL) -> Void = { [weak self] url in
            URLSession.shared.dataTask(with: url) { data, _, error in
                guard let data = data, error == nil, let image = UIImage(data: data) else {
                    DispatchQueue.main.async {
                        completion(.failure(StorageManagerError.failedToDownload))
                    }
                    return
                }

                // Save to memory and disk cache
                self?.imageCache.setObject(image, forKey: path as NSString)
                try? data.write(to: localFileURL)

                DispatchQueue.main.async {
                    completion(.success(image))
                }
            }.resume()
        }

        // 4. Try Direct Remote URL (if path is a full HTTPS URL)
        if path.hasPrefix("http"), let url = URL(string: path) {
            fetchRemote(url)
            return
        }

        // 5. Otherwise, treat as Firebase Storage path and retrieve its download URL first
        storage.child(path).downloadURL { url, error in
            guard let url = url, error == nil else {
                completion(.failure(StorageManagerError.failedToDownload))
                return
            }
            fetchRemote(url)
        }
    }

    // MARK: - Deletion
    public func deleteFile(at path: String, completion: @escaping (Result<Void, Error>) -> Void) {
        // Remove from memory cache
        imageCache.removeObject(forKey: path as NSString)

        // Remove from disk cache using hash-based filename
        let diskFileURL = diskCacheURL.appendingPathComponent(cacheFileName(for: path))
        try? FileManager.default.removeItem(at: diskFileURL)

        // Delete from Firebase Storage
        storage.child(path).delete { error in
            if let error = error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }

    public func clearAllCache() {
        // Clear memory cache
        imageCache.removeAllObjects()

        // Clear disk cache by deleting and recreating the directory
        try? FileManager.default.removeItem(at: diskCacheURL)
        try? FileManager.default.createDirectory(at: diskCacheURL, withIntermediateDirectories: true)
    }
}

// MARK: - Errors
public enum StorageManagerError: Error {
    case failedToUpload
    case failedToDownload
    case invalidImageData
    case invalidPostType
}

// MARK: - Post Types
public enum UserPostType {
    case photo
    case video
}

// MARK: - Model
public struct UserPost {
    let postType: UserPostType
}
