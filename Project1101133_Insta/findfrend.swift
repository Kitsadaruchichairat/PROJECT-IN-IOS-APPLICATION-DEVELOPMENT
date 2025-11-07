import SwiftUI
import Firebase
import FirebaseFirestore
import FirebaseAuth

class SharedFriendManager: ObservableObject {
    @Published var friendIDs: [String] = []
    @Published var mutualFriendIDs: Set<String> = []

    func fetchFriendIDs() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(currentUserID).collection("friends").getDocuments { snapshot, error in
            if let snapshot = snapshot {
                DispatchQueue.main.async {
                    self.friendIDs = snapshot.documents.map { $0.documentID }
                }
            } else {
                DispatchQueue.main.async {
                    self.friendIDs = []
                }
            }
        }
    }

    func checkMutualFriend(userID: String) {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(userID).collection("friends").document(currentUserID).getDocument { doc, error in
            if let doc = doc, doc.exists {
                DispatchQueue.main.async {
                    self.mutualFriendIDs.insert(userID)
                }
            }
        }
    }
}

struct FindFriendView: View {
    @ObservedObject var friendManager: SharedFriendManager
    @State private var users: [UserModel] = []
    @State private var addedFriends: Set<String> = []

    var body: some View {
        VStack {
            Text("Find Friends")
                .font(.largeTitle)
                .bold()
                .padding()

            List(users) { user in
                HStack {
                    if let profileURL = user.profileImageURL, let url = URL(string: profileURL) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView().frame(width: 40, height: 40)
                            case .success(let image):
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 40, height: 40)
                                    .clipShape(Circle())
                            case .failure:
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .frame(width: 40, height: 40)
                                    .foregroundColor(.gray)
                            @unknown default:
                                EmptyView()
                            }
                        }
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .frame(width: 40, height: 40)
                            .foregroundColor(.gray)
                    }

                    VStack(alignment: .leading) {
                        Text(user.username)
                            .font(.headline)
                        Text(user.email)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    Spacer()

                    if friendManager.mutualFriendIDs.contains(user.uid) || friendManager.friendIDs.contains(user.uid) || addedFriends.contains(user.uid) {
                        Text("Friend")
                            .foregroundColor(.gray)
                            .font(.caption)
                    } else {
                        Button("Add") {
                            addFriend(userID: user.uid)
                            addedFriends.insert(user.uid)
                        }
                        .foregroundColor(.blue)
                        .padding(5)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(5)
                    }
                }
                .padding(.vertical, 5)
            }
        }
        .onAppear {
            fetchUsers()
            friendManager.fetchFriendIDs()
        }
        .navigationBarHidden(true)

    }

    private func fetchUsers() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        db.collection("users").getDocuments { snapshot, error in
            if let snapshot = snapshot {
                self.users = snapshot.documents.compactMap { doc in
                    let data = doc.data()
                    let uid = doc.documentID
                    if uid == currentUserID { return nil }

                    if let username = data["username"] as? String, !username.isEmpty {
                        let email = data["email"] as? String ?? ""
                        let profileImageURL = data["profileImageURL"] as? String
                        friendManager.checkMutualFriend(userID: uid) // ✅ check mutual
                        return UserModel(uid: uid, username: username, email: email, profileImageURL: profileImageURL)
                    } else {
                        return nil
                    }
                }
            }
        }
    }

    private func addFriend(userID: String) {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(currentUserID).collection("friends").document(userID).setData(["added": true]) { error in
            if let error = error {
                print("❌ Failed to add friend: \(error)")
                return
            }

            print("✅ Friend added successfully: \(userID)")
            friendManager.checkMutualFriend(userID: userID)

            db.collection("users").document(currentUserID).getDocument { document, error in
                if let document = document, document.exists {
                    let username = document.data()?["username"] as? String ?? "Unknown"
                    let profileImageURL = document.data()?["profileImageURL"] as? String ?? ""

                    let notificationData: [String: Any] = [
                        "username": username,
                        "message": "sent you a friend request.",
                        "type": "friendRequest",
                        "userID": currentUserID,
                        "profileImageURL": profileImageURL
                    ]

                    db.collection("notifications")
                        .document(userID)
                        .collection("items")
                        .addDocument(data: notificationData) { error in
                            if let error = error {
                                print("❌ Failed to send notification: \(error)")
                            } else {
                                print("✅ Notification sent to \(userID)")
                            }
                        }
                } else {
                    print("❌ Could not fetch current user's data")
                }
            }
        }
    }

    struct UserModel: Identifiable {
        let id = UUID()
        let uid: String
        let username: String
        let email: String
        let profileImageURL: String?
    }
}

struct FindFriendView_Previews: PreviewProvider {
    static var previews: some View {
        FindFriendView(friendManager: SharedFriendManager())
    }
}
