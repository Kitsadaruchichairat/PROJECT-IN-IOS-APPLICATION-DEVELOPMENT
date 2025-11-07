//
//  UserViewModel.swift
//  Project1101133_Insta
//
//  Created by student on 13/5/2568 BE.
//

import Foundation
import SwiftUI
import Firebase
import FirebaseAuth

class UserViewModel: ObservableObject {
    @Published var user: UserModel?
    @Published var isFollowing: Bool = false
    @Published var followersCount: Int = 0
    @Published var followingCount: Int = 0

    private var listener: ListenerRegistration?
    private let currentUserID = Auth.auth().currentUser?.uid

    init(userId: String? = nil) {
        let uidToFetch = userId ?? currentUserID
        if let uid = uidToFetch {
            fetchUser(userId: uid)
            fetchFollowersCount(userId: uid)
            fetchFollowingCount(userId: uid)
            if let currentUID = currentUserID, currentUID != uid {
                checkFollowStatus(targetUserId: uid)
            }
        }
    }

    func fetchUser(userId: String) {
        let db = Firestore.firestore()
        listener = db.collection("users").document(userId).addSnapshotListener { snapshot, error in
            guard let data = snapshot?.data(), error == nil else { return }
            self.user = UserModel(id: userId, data: data)
        }
    }

    func fetchFollowersCount(userId: String) {
        let db = Firestore.firestore()
        db.collection("users").document(userId).collection("followers").getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching followers:", error.localizedDescription)
                DispatchQueue.main.async {
                    self.followersCount = 0
                }
                return
            }
            DispatchQueue.main.async {
                self.followersCount = snapshot?.documents.count ?? 0
            }
        }
    }

    func fetchFollowingCount(userId: String) {
        let db = Firestore.firestore()
        db.collection("users").document(userId).collection("following").getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching following:", error.localizedDescription)
                DispatchQueue.main.async {
                    self.followingCount = 0
                }
                return
            }
            DispatchQueue.main.async {
                self.followingCount = snapshot?.documents.count ?? 0
            }
        }
    }

    func checkFollowStatus(targetUserId: String) {
        guard let currentUID = currentUserID else { return }
        let db = Firestore.firestore()
        db.collection("users").document(targetUserId).collection("followers").document(currentUID).getDocument { document, error in
            DispatchQueue.main.async {
                self.isFollowing = document?.exists ?? false
            }
        }
    }

    func toggleFollow(targetUserId: String) {
        guard let myId = currentUserID else { return }
        let db = Firestore.firestore()

        let targetFollowersRef = db.collection("users").document(targetUserId).collection("followers").document(myId)
        let myFollowingRef = db.collection("users").document(myId).collection("following").document(targetUserId)

        if isFollowing {
            // Unfollow: ลบ doc ใน followers และ following
            targetFollowersRef.delete { error in
                if let error = error {
                    print("Error unfollowing (followers):", error.localizedDescription)
                }
            }
            myFollowingRef.delete { error in
                if let error = error {
                    print("Error unfollowing (following):", error.localizedDescription)
                }
            }
            DispatchQueue.main.async {
                self.isFollowing = false
                self.followersCount -= 1
                self.followingCount -= 1
            }
        } else {
            // Follow: สร้าง doc ใน followers และ following
            targetFollowersRef.setData(["timestamp": Timestamp()]) { error in
                if let error = error {
                    print("Error following (followers):", error.localizedDescription)
                }
            }
            myFollowingRef.setData(["timestamp": Timestamp()]) { error in
                if let error = error {
                    print("Error following (following):", error.localizedDescription)
                }
            }
            DispatchQueue.main.async {
                self.isFollowing = true
                self.followersCount += 1
                self.followingCount += 1
            }
        }
    }

    deinit {
        listener?.remove()
    }
}
