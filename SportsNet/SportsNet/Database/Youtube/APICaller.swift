//
//  APICaller.swift
//  SportsNet
//
//  Created by Rikki on 9/11/2025.


import Foundation

/// A structure representing a video item returned by the YouTube Data API.
struct YouTubeVideo {
    let videoId: String
    let title: String
    let thumbnailURL: String
    let channelTitle: String
    let description: String
}

class YouTubeAPIManager {

    static let shared = YouTubeAPIManager()

    /// The YouTube Data API v3 key, fetched from Info.plist
    private let apiKey: String = {
        // Try to read from Info.plist
        if let key = Bundle.main.object(forInfoDictionaryKey: "YOUTUBE_API_KEY") as? String, !key.isEmpty {
            return key
        }
        
        return "."
    }()

    private let baseURL = "https://www.googleapis.com/youtube/v3"

    private init() {}


    // MARK: - Search Videos

    /// Searches for YouTube videos based on a query string.
    ///
    /// - Parameters:
    ///   - query: The text to search for.
    ///   - maxResults: The maximum number of results to return (default is 20).
    ///   - completion: A closure to be called upon completion with a `Result` containing an array of `YouTubeVideo` or an `Error`.
    func searchVideos(query: String, maxResults: Int = 20, completion: @escaping (Result<[YouTubeVideo], Error>) -> Void) {
        guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
            completion(.failure(NSError(domain: "YouTubeAPI", code: -1, userInfo: [NSLocalizedDescriptionKey: "API key not configured"])))
            return
        }

        // Encode query for URL
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            completion(.failure(NSError(domain: "YouTubeAPI", code: -2, userInfo: [NSLocalizedDescriptionKey: "Invalid search query"])))
            return
        }

        let urlString = "\(baseURL)/search?part=snippet&q=\(encodedQuery)&type=video&maxResults=\(maxResults)&key=\(apiKey)"

        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "YouTubeAPI", code: -3, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        print("Searching YouTube for: \(query)")

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "YouTubeAPI", code: -4, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            do {
                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    completion(.failure(NSError(domain: "YouTubeAPI", code: -5, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON"])))
                    return
                }

                // Check for API errors
                if let error = json["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    completion(.failure(NSError(domain: "YouTubeAPI", code: -6, userInfo: [NSLocalizedDescriptionKey: message])))
                    return
                }

                guard let items = json["items"] as? [[String: Any]] else {
                    completion(.success([]))
                    return
                }

                let videos = items.compactMap { item -> YouTubeVideo? in
                    guard let id = item["id"] as? [String: Any],
                          let videoId = id["videoId"] as? String,
                          let snippet = item["snippet"] as? [String: Any],
                          let title = snippet["title"] as? String,
                          let thumbnails = snippet["thumbnails"] as? [String: Any],
                          let medium = thumbnails["medium"] as? [String: Any],
                          let thumbnailURL = medium["url"] as? String,
                          let channelTitle = snippet["channelTitle"] as? String else {
                        return nil
                    }

                    let description = snippet["description"] as? String ?? ""

                    return YouTubeVideo(
                        videoId: videoId,
                        title: title,
                        thumbnailURL: thumbnailURL,
                        channelTitle: channelTitle,
                        description: description
                    )
                }

                print("Found \(videos.count) videos")
                completion(.success(videos))

            } catch {
                completion(.failure(error))
            }
        }.resume()
    }


    // MARK: - Validate Video

    /// Checks if a YouTube video exists and is embeddable.
    ///
    /// - Parameters:
    ///   - videoID: The ID of the video to validate.
    ///   - completion: A closure to be called with a `Bool` indicating if the video is valid/embeddable, and an optional error message `String`.
    func validateVideo(videoID: String, completion: @escaping (Bool, String?) -> Void) {
        guard !apiKey.isEmpty && apiKey != "YOUR_API_KEY_HERE" else {
            // Skip validation if no API key is set
            completion(true, nil)
            return
        }

        let urlString = "\(baseURL)/videos?id=\(videoID)&key=\(apiKey)&part=status"

        guard let url = URL(string: urlString) else {
            completion(false, "Invalid URL")
            return
        }

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(false, error.localizedDescription)
                return
            }

            guard let data = data else {
                completion(false, "No data received")
                return
            }

            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let items = json["items"] as? [[String: Any]],
                   !items.isEmpty,
                   let status = items[0]["status"] as? [String: Any],
                   let embeddable = status["embeddable"] as? Bool {
                    completion(embeddable, embeddable ? nil : "Video is not embeddable")
                } else {
                    completion(false, "Video not found")
                }
            } catch {
                completion(false, "Failed to parse response")
            }
        }.resume()
    }


    // MARK: - Helper

    /// Generates the standard YouTube watch URL for a given video ID.
    ///
    /// - Parameter videoID: The ID of the YouTube video.
    /// - Returns: The full URL string to watch the video.
    func getVideoURL(from videoID: String) -> String {
        return "https://www.youtube.com/watch?v=\(videoID)"
    }
}
