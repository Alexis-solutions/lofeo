//
//  UserProfileManager.swift
//  Lofeo
//
//  Created by Anita Barman Lalani on 01/12/26.
//


import Foundation
import FirebaseDatabase
import FirebaseAuth

class UserProfileManager {

    static let shared = UserProfileManager()

    private let databaseRef = Database.database().reference()

    private init() {}

    func fetchUserProfile(
        completion: @escaping (Result<UserProfile, Error>) -> Void
    ) {

        guard let email = Auth.auth().currentUser?.email else {
            completion(.failure(UserProfileError.userNotAuthenticated))
            return
        }

        // Same key format used during signup
        let dbEmail = email.replacingOccurrences(
            of: ".",
            with: "*"
        )

        let ref = databaseRef
            .child("UserDB")
            .child(dbEmail)

        ref.observeSingleEvent(of: .value) { snapshot in

            guard let value = snapshot.value as? [String: Any],
                  JSONSerialization.isValidJSONObject(value),
                  let data = try? JSONSerialization.data(
                    withJSONObject: value
                  ) else {

                completion(.failure(UserProfileError.profileNotFound))
                return
            }

            do {
                let decoder = JSONDecoder()
                let profile = try decoder.decode(
                    UserProfile.self,
                    from: data
                )

                DispatchQueue.main.async {
                    completion(.success(profile))
                }

            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
}

enum UserProfileError: Error {
    case userNotAuthenticated
    case profileNotFound
}
