import SwiftUI
import Firebase
import FirebaseFirestore
import FirebaseAuth

struct NotificationView: View {
    @State private var notifications: [NotificationModel] = []
    @State private var followedUsers: Set<String> = []
    @State private var friendIDs: [String] = []

    var body: some View {
        VStack(alignment: .leading) {
            Text("Notifications")
                .font(.title2)
                .bold()
                .padding(.horizontal)
                .padding(.top)

            List {
                ForEach(notifications) { notification in
                    HStack(alignment: .top, spacing: 12) {
                        // ✅ Profile image
                        if let profileURL = notification.profileImageURL, let url = URL(string: profileURL) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .empty: ProgressView().frame(width: 50, height: 50)
                                case .success(let image):
                                    image.resizable().aspectRatio(contentMode: .fill)
                                        .frame(width: 50, height: 50)
                                        .clipShape(Circle())
                                case .failure:
                                    Image(systemName: "person.crop.circle.fill")
                                        .resizable().frame(width: 50, height: 50)
                                        .foregroundColor(.gray)
                                @unknown default: EmptyView()
                                }
                            }
                        } else {
                            Image(systemName: "person.crop.circle.fill")
                                .resizable().frame(width: 50, height: 50).foregroundColor(.gray)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(notification.username).font(.headline)
                            Text(notification.message).font(.caption).foregroundColor(.gray)
                        }

                        Spacer()

                        // ✅ Friend Request Action
                        if notification.type == .friendRequest {
                            if friendIDs.contains(notification.userID) {
                                Text("Friend").foregroundColor(.gray).font(.caption)
                            } else {
                                Button(followedUsers.contains(notification.userID) ? "Following" : "Follow") {
                                    if !followedUsers.contains(notification.userID) {
                                        // ส่งการแจ้งเตือน
                                        sendNotification(to: notification.userID, type: .friendRequest)

                                        // อัปเดตสถานะการติดตามใน Firestore
                                        followedUsers.insert(notification.userID)

                                        let db = Firestore.firestore()
                                        let currentUserID = Auth.auth().currentUser?.uid ?? ""

                                        // อัปเดตให้ผู้ใช้ติดตามใน `following`
                                        db.collection("users").document(currentUserID).collection("following").document(notification.userID).setData([:]) { error in
                                            if let error = error {
                                                print("❌ Failed to update following collection: \(error)")
                                            } else {
                                                print("✅ Successfully added to following")
                                            }
                                        }

                                        // อัปเดตให้ผู้ที่ถูกติดตามเห็นว่าเราเป็นผู้ติดตามใน `followers`
                                        db.collection("users").document(notification.userID).collection("followers").document(currentUserID).setData([:]) { error in
                                            if let error = error {
                                                print("❌ Failed to update followers collection: \(error)")
                                            } else {
                                                print("✅ Successfully added to followers")
                                            }
                                        }

                                        // รีเฟรช UI ให้ปุ่มเปลี่ยนเป็น "Following" ทันที
                                        DispatchQueue.main.async {
                                            self.followedUsers.insert(notification.userID)  // อัปเดตสถานะ UI
                                        }

                                        print("✅ Followed \(notification.username)")
                                    }
                                } 
                                .font(.caption)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Color.gray.opacity(0.2)).cornerRadius(5)
                            }
                        }

                        // ✅ Post Like Image
                        else if notification.type == .postLike {
                            if let postImageURL = notification.postImageURL, let url = URL(string: postImageURL) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty: ProgressView().frame(width: 40, height: 40)
                                    case .success(let image): image.resizable().aspectRatio(contentMode: .fill)
                                            .frame(width: 40, height: 40).cornerRadius(5)
                                    case .failure: Image(systemName: "photo").resizable()
                                            .frame(width: 40, height: 40).foregroundColor(.gray)
                                    @unknown default: EmptyView()
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(PlainListStyle())
        }
        .onAppear {
            fetchNotifications()
            fetchFriendIDs()
        }
        .navigationBarHidden(true)

    }

    // ✅ General Notification Sender
    private func sendNotification(to receiverID: String, type: NotificationType, postImageURL: String? = nil) {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(currentUserID).getDocument { document, error in
            guard let doc = document, doc.exists else {
                print("❌ User doc not found for \(currentUserID)")
                return
            }

            let username = doc.data()?["username"] as? String ?? "Unknown"
            let profileImageURL = doc.data()?["profileImageURL"] as? String ?? ""

            var notificationData: [String: Any] = [
                "username": username,
                "message": type == .friendRequest ? "sent you a friend request." : "liked your post.",
                "type": type.rawValue,
                "userID": currentUserID,
                "profileImageURL": profileImageURL
            ]

            if let postURL = postImageURL, type == .postLike {
                notificationData["postImageURL"] = postURL
            }

            db.collection("notifications").document(receiverID).collection("items")
                .addDocument(data: notificationData) { error in
                    if let error = error {
                        print("❌ Failed to send notification: \(error)")
                    } else {
                        print("✅ Notification \(type.rawValue) sent to \(receiverID)")
                    }
                }
        }
    }

    private func fetchNotifications() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("notifications").document(currentUserID).collection("items")
            .addSnapshotListener { snapshot, error in
                if let snapshot = snapshot {
                    print("📥 Fetched \(snapshot.documents.count) notifications")
                    snapshot.documents.forEach { doc in
                        print("🔔 Notification data: \(doc.data())")
                    }

                    self.notifications = snapshot.documents.compactMap { doc in
                        let data = doc.data()
                        let id = doc.documentID
                        let username = data["username"] as? String ?? ""
                        
                        // ✅ ถ้า username ว่างหรือเป็น Unknown → return nil → ไม่เอา notification นี้
                        if username.isEmpty || username == "Unknown" {
                            return nil
                        }

                        let message = data["message"] as? String ?? ""
                        let typeRaw = data["type"] as? String ?? ""
                        let type = NotificationType(rawValue: typeRaw) ?? .unknown
                        let userID = data["userID"] as? String ?? ""
                        let profileImageURL = data["profileImageURL"] as? String
                        let postImageURL = data["postImageURL"] as? String

                        return NotificationModel(
                            id: id,
                            username: username,
                            message: message,
                            type: type,
                            userID: userID,
                            profileImageURL: profileImageURL,
                            postImageURL: postImageURL
                        )
                    }
                } else if let error = error {
                    print("❌ Error fetching notifications: \(error)")
                }
            }
    }


    private func fetchFriendIDs() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(currentUserID).collection("friends").getDocuments { snapshot, error in
            if let snapshot = snapshot {
                self.friendIDs = snapshot.documents.map { $0.documentID }
            } else {
                self.friendIDs = []
            }
        }
    }

    struct NotificationModel: Identifiable {
        let id: String
        let username: String
        let message: String
        let type: NotificationType
        let userID: String
        let profileImageURL: String?
        let postImageURL: String?
    }

    enum NotificationType: String {
        case friendRequest
        case postLike
        case unknown
    }
}

struct NatiView_Previews: PreviewProvider {
    static var previews: some View {
        NotificationView()
    }
}
