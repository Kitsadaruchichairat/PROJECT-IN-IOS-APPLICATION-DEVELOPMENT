//
//  UserModel.swift
//  Project1101133_Insta
//
//  Created by student on 13/5/2568 BE.
//

import Foundation

struct UserModel: Identifiable {
    var id: String
    var username: String
    var email: String
    var profileImageURL: String
    var followers: [String]
    var following: [String]

    init(id: String, data: [String: Any]) {
        self.id = id
        self.username = data["username"] as? String ?? ""
        self.email = data["email"] as? String ?? ""
        self.profileImageURL = data["profileImageURL"] as? String ?? ""
        self.followers = data["followers"] as? [String] ?? []
        self.following = data["following"] as? [String] ?? []
    }
}

