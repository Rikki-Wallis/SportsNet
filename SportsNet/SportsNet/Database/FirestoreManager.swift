//
//  FirestoreManager.swift
//  SportsNet
//
//  Created by Rikki on 6/10/2025.
//  Updated by ChatGPT on 11/10/2025
//

import FirebaseFirestore
import UIKit

/// Centralized manager for all Firestore operations.
/// Provides generic methods for fetching, adding, updating, and deleting documents.
public final class FirestoreManager {

    public static let shared = FirestoreManager()
    private let db = Firestore.firestore()
    private init() {}


    // MARK: - User Creation

    /// Creates a new user document in the Firestore database.
    ///
    /// - Parameters:
    ///   - userRequest: Struct containing user registration info.
    ///   - userUID: Unique ID assigned by Firebase Auth.
    ///   - completion: Closure called with success status and optional error.
    public func createUser(with userRequest: RegisterUserRequest, userUID: String, completion: @escaping (Bool, Error?) -> Void) {
        db.collection("users").document(userUID).setData([
            "username": userRequest.username,
            "email": userRequest.email,
            "handle": userRequest.handle,
            "password": userRequest.password,
            "id": userUID
        ]) { error in
            if let error = error {
                completion(false, error)
                return
            }
            completion(true, nil)
        }
    }


    // MARK: - Fetch Single Field

    /// Fetches a single field from a document.
    ///
    /// - Parameters:
    ///   - collection: Firestore collection name.
    ///   - documentID: Document ID to fetch.
    ///   - fieldName: Field key to fetch.
    ///   - type: Type to decode the field into.
    ///   - completion: Returns the field value or error.
    public func fetchField<T>(for collection: String, with documentID: String, fieldName: String, as type: T.Type = T.self, completion: @escaping (T?, Error?) -> Void) {
        let docRef = db.collection(collection).document(documentID)

        docRef.getDocument { snapshot, error in
            if let error = error {
                completion(nil, error)
                return
            }

            // Attempt to retrieve the specified field value and cast it to the expected type
            guard let data = snapshot?.data(), let value = data[fieldName] as? T else {
                completion(nil, nil)
                return
            }

            completion(value, nil)
        }
    }


    // MARK: - Fetch Document (Generic)

    /// Fetches a single document and decodes it into a Codable struct.
    ///
    /// - Parameters:
    ///   - collection: Firestore collection name.
    ///   - documentID: Document ID to fetch.
    ///   - type: Codable type to decode into.
    ///   - completion: Returns the decoded object or error.
    public func fetchDocument<T: Codable>(from collection: String, with documentID: String, as type: T.Type, completion: @escaping (Result<T, Error>) -> Void) {
        db.collection(collection).document(documentID).getDocument { snapshot, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let snapshot = snapshot, snapshot.exists else {
                completion(.failure(NSError(domain: "FirestoreManager", code: 404, userInfo: [NSLocalizedDescriptionKey: "Document not found."])))
                return
            }

            do {
                // Decode the document data into the specified Codable type
                if let model = try snapshot.data(as: T?.self) {
                    completion(.success(model))
                } else {
                    completion(.failure(NSError(domain: "FirestoreManager", code: 500, userInfo: [NSLocalizedDescriptionKey: "Decoding failed."])))
                }
            } catch {
                completion(.failure(error))
            }
        }
    }


    // MARK: - Fetch Collection

    /// Fetches all documents in a collection.
    ///
    /// - Parameters:
    ///   - collection: Collection name.
    ///   - type: Codable type.
    ///   - completion: Returns array of objects or error.
    func fetchCollection<T: Decodable>(from collection: String, as type: T.Type, completion: @escaping (Result<[T], Error>) -> Void) {
        Firestore.firestore().collection(collection).getDocuments { snapshot, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let documents = snapshot?.documents else {
                completion(.success([]))
                return
            }

            var results: [T] = []

            for document in documents {
                do {
                    var decoded = try document.data(as: T.self)

                    // If the model has an `id` property (e.g., Post), set it using the document ID
                    if var post = decoded as? Post {
                        post.id = document.documentID
                        results.append(post as! T)
                    } else {
                        results.append(decoded)
                    }

                } catch {
                    print("Decoding error: \(error)")
                }
            }

            completion(.success(results))
        }
    }


    // MARK: - Fetch Documents With Query

    /// Fetches documents matching a field query.
    ///
    /// - Parameters:
    ///   - collection: Collection name.
    ///   - field: The field key to query.
    ///   - value: The value to match.
    ///   - type: Codable type.
    ///   - completion: Returns array of objects or error.
    public func fetchDocumentsWhere<T: Codable>(from collection: String, field: String, isEqualTo value: Any, as type: T.Type, completion: @escaping (Result<[T], Error>) -> Void) {
        db.collection(collection).whereField(field, isEqualTo: value).getDocuments { snapshot, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let documents = snapshot?.documents else {
                completion(.success([]))
                return
            }

            do {
                let objects = try documents.compactMap { try $0.data(as: T.self) }
                completion(.success(objects))
            } catch {
                completion(.failure(error))
            }
        }
    }


    // MARK: - Add / Set Document

    /// Adds a new document with an auto-generated ID.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - data: The Codable object to store.
    ///   - completion: Optional closure returning the new document ID or error.
    public func addDocument<T: Codable>(to collection: String, data: T, completion: ((Result<String, Error>) -> Void)? = nil) {
        do {
            let ref = try db.collection(collection).addDocument(from: data)
            completion?(.success(ref.documentID))
        } catch {
            completion?(.failure(error))
        }
    }


    /// Sets (creates or overwrites) a document with a specific ID.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - documentID: The ID to use for the document.
    ///   - data: The Codable object to store.
    ///   - completion: Optional closure returning an error if one occurs.
    public func setDocument<T: Codable>(to collection: String, with documentID: String, data: T, completion: ((Error?) -> Void)? = nil) {
        do {
            // Use merge: true to update fields or create the document if it doesn't exist
            try db.collection(collection).document(documentID).setData(from: data, merge: true) { error in
                completion?(error)
            }
        } catch {
            completion?(error)
        }
    }


    // MARK: - Update Fields

    /// Updates specific fields in a document.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - documentID: The ID of the document to update.
    ///   - fields: A dictionary of fields and their new values.
    ///   - completion: Optional closure returning an error if one occurs.
    public func updateFields(in collection: String, documentID: String, fields: [String: Any], completion: ((Error?) -> Void)? = nil) {
        db.collection(collection).document(documentID).updateData(fields) { error in
            completion?(error)
        }
    }


    // MARK: - Delete Document

    /// Deletes a document from a collection.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - documentID: The ID of the document to delete.
    ///   - completion: Optional closure returning an error if one occurs.
    public func deleteDocument(from collection: String, documentID: String, completion: ((Error?) -> Void)? = nil) {
        db.collection(collection).document(documentID).delete { error in
            completion?(error)
        }
    }


    // MARK: - Real-Time Listener

    /// Listens to a collection and returns Codable objects in real-time.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - type: The Codable type to decode into.
    ///   - completion: A closure returning an array of objects or an error.
    /// - Returns: A `ListenerRegistration` object to manage the listener.
    @discardableResult
    public func listenToCollection<T: Codable>(from collection: String, as type: T.Type, completion: @escaping (Result<[T], Error>) -> Void) -> ListenerRegistration {
        return db.collection(collection).addSnapshotListener { snapshot, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let documents = snapshot?.documents else {
                completion(.success([]))
                return
            }

            do {
                let objects = try documents.compactMap { try $0.data(as: T.self) }
                completion(.success(objects))
            } catch {
                completion(.failure(error))
            }
        }
    }


    // MARK: - Utility

    /// Increments a numeric field atomically.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - documentID: The document ID.
    ///   - field: The field key to increment.
    ///   - amount: The value to increment by (default is 1).
    ///   - completion: Optional closure returning an error if one occurs.
    public func incrementField(in collection: String, documentID: String, field: String, by amount: Int = 1, completion: ((Error?) -> Void)? = nil) {
        db.collection(collection).document(documentID).updateData([field: FieldValue.increment(Int64(amount))], completion: completion)
    }


    /// Checks if a document exists.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - documentID: The document ID to check.
    ///   - completion: A closure returning a boolean indicating existence.
    public func exists(in collection: String, documentID: String, completion: @escaping (Bool) -> Void) {
        db.collection(collection).document(documentID).getDocument { snapshot, _ in
            completion(snapshot?.exists ?? false)
        }
    }


    /// Fetches all messages for a given chat, ordered by timestamp.
    ///
    /// - Parameters:
    ///   - chatId: The ID of the chat document.
    ///   - completion: A closure returning an array of decoded `Message` objects or an error.
    func fetchMessages(for chatId: String, completion: @escaping (Result<[Message], Error>) -> Void) {
        let messagesRef = db.collection("chats")
            .document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: false)

        messagesRef.getDocuments { snapshot, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let documents = snapshot?.documents else {
                completion(.success([]))
                return
            }

            do {
                let messages = try documents.compactMap { try $0.data(as: Message.self) }
                completion(.success(messages))
            } catch {
                completion(.failure(error))
            }
        }
    }


    /// Listens for new messages in real-time for a given chat, ordered by timestamp.
    ///
    /// - Parameters:
    ///   - chatId: The ID of the chat document.
    ///   - completion: A closure returning an array of decoded `Message` objects or an error.
    /// - Returns: A `ListenerRegistration` object to manage the listener.
    @discardableResult
    func listenToMessages(for chatId: String, completion: @escaping (Result<[Message], Error>) -> Void) -> ListenerRegistration {
        let messagesRef = db.collection("chats")
            .document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: false)

        return messagesRef.addSnapshotListener { snapshot, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let documents = snapshot?.documents else {
                completion(.success([]))
                return
            }

            do {
                let messages = try documents.compactMap { try $0.data(as: Message.self) }
                completion(.success(messages))
            } catch {
                completion(.failure(error))
            }
        }
    }


    /// Atomically appends a value to an array field in a document.
    /// If the document does not exist, it will be created with the array field.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - documentID: The document ID to update.
    ///   - field: The field key of the array to modify.
    ///   - value: The value to append.
    ///   - completion: Optional closure returning an error if one occurs.
    public func appendToArray(in collection: String, documentID: String, field: String, value: Any, completion: ((Error?) -> Void)? = nil) {
        let docRef = db.collection(collection).document(documentID)

        // Use Firestore's atomic arrayUnion to add the value
        docRef.updateData([
            field: FieldValue.arrayUnion([value])
        ]) { error in
            if let error = error {
                // If the error is because the document doesn't exist, create it with the array
                if (error as NSError).code == FirestoreErrorCode.notFound.rawValue {
                    docRef.setData([field: [value]], merge: true) { setError in
                        completion?(setError)
                    }
                } else {
                    completion?(error)
                }
            } else {
                completion?(nil)
            }
        }
    }


    /// Fetches documents whose specified field starts with the given query string.
    /// This relies on Firestore's prefix search technique.
    ///
    /// - Parameters:
    ///   - collection: The collection name.
    ///   - field: The field key to search within (must be indexed).
    ///   - queryString: The prefix string to match.
    ///   - type: The Codable type to decode into.
    ///   - completion: A closure returning an array of objects or an error.
    public func fetchDocumentsWhereFieldContains<T: Codable>(
        from collection: String,
        field: String,
        queryString: String,
        as type: T.Type,
        completion: @escaping (Result<[T], Error>) -> Void
    ) {
        // Lowercase for case-insensitive search
        let lowercasedQuery = queryString.lowercased()

        // Firestore trick for prefix search: search up to the next Unicode character after the query
        let endString = lowercasedQuery + "\u{f8ff}"

        db.collection(collection)
            .order(by: field)
            .start(at: [lowercasedQuery])
            .end(at: [endString])
            .getDocuments { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let documents = snapshot?.documents else {
                    completion(.success([]))
                    return
                }

                do {
                    let results = try documents.compactMap { try $0.data(as: T.self) }
                    completion(.success(results))
                } catch {
                    completion(.failure(error))
                }
            }
    }


    /// Fetches multiple documents from Firestore given their IDs and returns them as decoded structs.
    ///
    /// - Parameters:
    ///   - collection: The Firestore collection (e.g. `users`).
    ///   - ids: Array of document IDs to fetch.
    ///   - type: The struct type to decode each document into.
    ///   - completion: Completion handler with `[T]` on success or `Error` on failure.
    func fetchDocuments<T: Decodable>(from collection: String, withIDs ids: [String], as type: T.Type, completion: @escaping (Result<[T], Error>) -> Void) {
        guard !ids.isEmpty else {
            completion(.success([]))
            return
        }

        var items: [T] = []
        let group = DispatchGroup()

        // Fetch each document individually
        for id in ids {
            group.enter()
            Firestore.firestore()
                .collection(collection)
                .document(id)
                .getDocument { snapshot, error in
                    defer { group.leave() }

                    if let error = error {
                        print("Failed to fetch document \(id): \(error.localizedDescription)")
                        return
                    }

                    guard let document = snapshot, document.exists else { return }

                    do {
                        let decoded = try document.data(as: T.self)
                        items.append(decoded)
                    } catch {
                        print("Decoding error for \(id): \(error)")
                    }
                }
        }

        // Complete once all fetches are done
        group.notify(queue: .main) {
            completion(.success(items))
        }
    }


    /// Atomically removes a value from an array field in a document.
    ///
    /// - Parameters:
    ///   - collection: The Firestore collection name (e.g. "users").
    ///   - documentID: The document ID to update.
    ///   - field: The field key of the array to modify.
    ///   - value: The value to remove (must match exactly).
    ///   - completion: Optional closure returning an error if one occurs.
    public func removeFromArray(
        in collection: String,
        documentID: String,
        field: String,
        value: Any,
        completion: ((Error?) -> Void)? = nil
    ) {
        let docRef = db.collection(collection).document(documentID)

        docRef.updateData([
            field: FieldValue.arrayRemove([value])
        ]) { error in
            if let error = error {
                print("Error removing from array in \(collection)/\(documentID): \(error.localizedDescription)")
            }
            completion?(error)
        }
    }


    // MARK: - Fetch Formation

    /// Fetches the formation data stored within a team document.
    ///
    /// - Parameters:
    ///   - teamID: The ID of the team document.
    ///   - completion: A closure returning the decoded `Formation` object or an error.
    func fetchFormation(for teamID: String, completion: @escaping (Result<Formation, Error>) -> Void) {
        fetchDocument(from: "teams", with: teamID, as: Team.self) { result in
            switch result {
            case .success(let team):
                if let formationData = team.formation {
                    completion(.success(formationData))
                } else {
                    // Return empty formation if none exists within the team document
                    completion(.success(Formation(timestamp: Date(), team_id: teamID, rows: [])))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }


    // MARK: - Save / Update Formation

    /// Saves or updates the formation for a team by updating the `formation` field in the team document.
    ///
    /// - Parameters:
    ///   - formation: The `Formation` object to save.
    ///   - teamID: The ID of the team document to update.
    ///   - completion: Optional closure returning an error if one occurs.
    func saveFormation(_ formation: Formation, for teamID: String, completion: ((Error?) -> Void)? = nil) {
        do {
            // Encode the Formation object into data for storage
            let data = try Firestore.Encoder().encode(formation)
            updateFields(in: "teams", documentID: teamID, fields: ["formation": data], completion: completion)
        } catch {
            completion?(error)
        }
    }


    /// Creates or sets a sub-collection inside a document by deleting existing documents and adding new ones via a batch.
    ///
    /// - Parameters:
    ///   - parentCollection: Name of the parent collection.
    ///   - documentID: ID of the parent document.
    ///   - subCollection: Name of the sub-collection to create.
    ///   - data: Array of Codable objects to populate the sub-collection.
    ///   - completion: Closure returning optional error.
    func createSubCollection<T: Codable>(
        parentCollection: String,
        documentID: String,
        subCollection: String,
        data: [T],
        completion: ((Error?) -> Void)? = nil
    ) {
        let batch = db.batch()
        let parentRef = db.collection(parentCollection).document(documentID)

        // Remove existing documents in the sub-collection first
        db.collection(parentCollection)
            .document(documentID)
            .collection(subCollection)
            .getDocuments { snapshot, error in
                if let error = error {
                    completion?(error)
                    return
                }

                // Delete existing docs if any
                snapshot?.documents.forEach { batch.deleteDocument($0.reference) }

                // Add new documents
                for item in data {
                    do {
                        let docRef = parentRef.collection(subCollection).document()
                        try batch.setData(from: item, forDocument: docRef)
                    } catch {
                        completion?(error)
                        return
                    }
                }

                batch.commit { error in
                    completion?(error)
                }
            }
    }


    /// Updates (edits) a document within a sub-collection, or adds a new document if `documentIDInSub` is nil.
    ///
    /// - Parameters:
    ///   - parentCollection: Name of the parent collection.
    ///   - documentID: ID of the parent document.
    ///   - subCollection: Name of the sub-collection to update.
    ///   - documentIDInSub: Optional specific document ID in the sub-collection to update. If nil, a new document is added.
    ///   - data: Codable object representing the updated data.
    ///   - completion: Closure returning optional error.
    func updateSubCollection<T: Codable>(
        parentCollection: String,
        documentID: String,
        subCollection: String,
        documentIDInSub: String? = nil,
        data: T,
        completion: ((Error?) -> Void)? = nil
    ) {
        let collectionRef = db.collection(parentCollection)
            .document(documentID)
            .collection(subCollection)

        do {
            if let docID = documentIDInSub {
                // Update specific document
                let docRef = collectionRef.document(docID)
                try docRef.setData(from: data, merge: true, completion: completion)
            } else {
                // Add a new document
                let docRef = collectionRef.document()
                try docRef.setData(from: data, merge: true, completion: completion)
            }
        } catch {
            completion?(error)
        }
    }


    /// Fetches all documents from a sub-collection and decodes them into an array of Codable structs.
    ///
    /// - Parameters:
    ///   - parentCollection: Name of the parent collection.
    ///   - documentID: ID of the parent document.
    ///   - subCollection: Name of the sub-collection to fetch.
    ///   - completion: Closure returning an array of decoded objects or an error.
    func fetchSubCollection<T: Codable>(
        parentCollection: String,
        documentID: String,
        subCollection: String,
        completion: @escaping ([T]?, Error?) -> Void
    ) {
        db.collection(parentCollection)
            .document(documentID)
            .collection(subCollection)
            .getDocuments { snapshot, error in
                if let error = error {
                    completion(nil, error)
                    return
                }

                guard let documents = snapshot?.documents else {
                    completion([], nil)
                    return
                }

                do {
                    let items = try documents.compactMap {
                        try $0.data(as: T.self)
                    }
                    completion(items, nil)
                } catch {
                    completion(nil, error)
                }
            }
    }


    /// Resets all persisted Firestore data for offline storage.
    ///
    /// - Parameter completion: A closure returning a boolean status and optional error.
    public func resetPersistence(completion: @escaping (Bool, Error?) -> Void) {
        let db = Firestore.firestore()

        db.clearPersistence { error in
            if let error = error {
                print("Failed to clear Firestore persistence: \(error)")
                completion(false, error)
            } else {
                print("Firestore persistence cleared successfully")
                completion(true, nil)
            }
        }
    }


    /// Deletes the main user document from the "users" collection.
    ///
    /// - Parameters:
    ///   - userUID: The unique ID of the user document to delete.
    ///   - completion: A closure returning a boolean status and optional error.
    public func deleteUserData(userUID: String, completion: @escaping (Bool, Error?) -> Void) {
        let userRef = db.collection("users").document(userUID)

        // Delete main user document
        userRef.delete { error in
            if let error = error {
                print("Failed to delete user document: \(error)")
                completion(false, error)
            } else {
                print("User document deleted successfully")
                completion(true, nil)
            }
        }
    }
}
