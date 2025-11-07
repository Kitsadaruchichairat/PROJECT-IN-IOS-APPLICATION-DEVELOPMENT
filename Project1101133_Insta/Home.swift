import SwiftUI
import Firebase
import FirebaseFirestore
import FirebaseAuth

struct Post: Identifiable {
    var id: String?
    var userID: String
    var username: String
    var caption: String
    var imageURL: String?
    var likes: Int
    var timestamp: Timestamp?
    var profileImageURL: String?
    var date: Date? {
        timestamp?.dateValue()
    }
    var likedUsers: [String] // เก็บผู้ที่ไลค์โพสต์นี้
    var hasLiked: Bool = false
}
struct HomeView: View {
    @State var posts: [Post] = []
    @State private var showCreatePostView: Bool = false
    @State private var isAuthenticated: Bool = true
    @State private var refreshID = UUID()
    @State private var products: [ShopProduct] = []
    @State private var hasGeneratedLikeNotifications: Bool = false
    @State private var isPostsLoaded: Bool = false
    @State private var userProfileImages: [String: String] = [:]
    
    
    var body: some View {
        TabView {
            NavigationView {
                ScrollView {
                    if posts.isEmpty {
                        Text("No posts yet")
                            .foregroundColor(.gray)
                            .padding(.top, 100)
                    } else {
                       
                        LazyVStack {
                            ForEach($posts) { $post in
                                
                                
                                VStack(alignment: .leading, spacing: 10) {
                                    NavigationLink(destination: UserProfileView(userID: post.userID, userViewModel: UserViewModel(userId: post.userID))) {
                                        HStack {
                                            if let profileImageUrl = userProfileImages[post.userID],
                                               !profileImageUrl.isEmpty,
                                               let profileURL = URL(string: profileImageUrl) {
                                                AsyncImage(url: profileURL) { phase in
                                                    switch phase {
                                                    case .empty:
                                                        ProgressView()
                                                            .frame(width: 40, height: 40)
                                                    case .success(let image):
                                                        image.resizable()
                                                            .scaledToFill()
                                                            .frame(width: 40, height: 40)
                                                            .clipShape(Circle())
                                                    case .failure:
                                                        Image(systemName: "person.circle.fill")
                                                            .resizable()
                                                            .scaledToFill()
                                                            .frame(width: 40, height: 40)
                                                            .foregroundColor(.gray)
                                                    @unknown default:
                                                        EmptyView()
                                                    }
                                                }
                                            } else {
                                                Image(systemName: "person.circle.fill")
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 40, height: 40)
                                                    .foregroundColor(.gray)
                                            }
                                            
                                            Text(post.username)
                                                .font(.headline)
                                                .padding(.leading, 8)
                                        }
                                    }
                                    
                                    
                                    
                                    
                                    if let imageUrl = post.imageURL, !imageUrl.isEmpty, let url = URL(string: imageUrl), imageUrl.starts(with: "http") {
                                        AsyncImage(url: url) { phase in
                                            switch phase {
                                            case .empty:
                                                ProgressView()
                                                    .frame(width: UIScreen.main.bounds.width, height: 250)
                                            case .success(let image):
                                                image.resizable()
                                                    .scaledToFill()
                                                    .frame(width: UIScreen.main.bounds.width, height: 250)
                                                    .clipped()
                                            case .failure:
                                                Image(systemName: "photo")
                                                    .resizable()
                                                    .scaledToFit()
                                                    .frame(width: UIScreen.main.bounds.width, height: 250)
                                                    .foregroundColor(.gray)
                                            @unknown default:
                                                EmptyView()
                                            }
                                        }
                                    } else {
                                        Image(systemName: "photo")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: UIScreen.main.bounds.width, height: 250)
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Text(post.caption)
                                        .font(.subheadline)
                                        .padding(.vertical, 5)
                                    
                                    HStack {
                                        Button(action: {
                                            // เปลี่ยนสถานะการไลค์ใน Binding
                                            post.hasLiked.toggle()
                                            // อัปเดตจำนวนไลค์ใน UI
                                            post.likes = post.hasLiked ? post.likes + 1 : post.likes - 1
                                            likePost(postID: post.id ?? "")
                                        }) {
                                            Image(systemName: post.hasLiked ? "heart.fill" : "heart") // เปลี่ยนไอคอนตามสถานะ
                                                .foregroundColor(post.hasLiked ? .red : .gray)
                                        }
                                        Text("\(post.likes) likes")
                                            .font(.subheadline)
                                    }
                                    .padding(.bottom, 10)
                                }
                                .padding()
                                Divider()
                            }
                        }
                    }
                }
                .navigationBarBackButtonHidden(true)
                .onAppear {
                    
                    // โหลดโพสต์ครั้งเดียวเมื่อหน้าแรก
                    if !isPostsLoaded {  // เช็คว่าโพสต์ถูกโหลดแล้ว
                        
                                            listenForPosts()
                                            isPostsLoaded = true  // อัปเดตสถานะว่าโพสต์ถูกโหลดแล้ว
                                        }
                                        loadProductsFromFirestore { loadedProducts in
                                            self.products = loadedProducts
                                            print("🔥 Total products fetched:", products.count)
                                        }
                    generateLikeNotificationsIfMissing()  // ← ✅ เรียกฟังก์ชันเพิ่ม notification ย้อนหลัง
                    hasGeneratedLikeNotifications = true
                    
                }
                .navigationTitle("Home")
                .navigationBarBackButtonHidden(true)
            }
            .tabItem {
                Image(systemName: "house.fill")
                Text("Home")
            }
            
            NavigationView {
                FindFriendView(friendManager: SharedFriendManager())
            }
            .tabItem {
                Image(systemName: "magnifyingglass")
                Text("Search")
            }
            
            Button(action: {
                showCreatePostView.toggle()
            }) {
                VStack {
                    Image(systemName: "plus.circle.fill")
                        .font(.largeTitle)
                        .foregroundColor(.black)
                    Text("Create")
                }
            }
            .tabItem {
                Image(systemName: "plus.circle.fill")
                Text("Create")
            }
            
            NavigationView {
                NotificationView()
            }
            .tabItem {
                Image(systemName: "bell.fill")
                Text("Notifications")
            }
            
            ProfileView(isAuthenticated: $isAuthenticated)
                .tabItem {
                    Image(systemName: "person.circle.fill")
                    Text("Profile")
                }
        }
        .accentColor(.black)
        .sheet(isPresented: $showCreatePostView, onDismiss: {
            listenForPosts()
            refreshID = UUID()
        }) {
            CreatePostView(showCreatePostView: $showCreatePostView)
        }
        .navigationBarHidden(true)

    }
    func fetchUserProfiles(for posts: [Post]) {
        let db = Firestore.firestore()
        let userIDs = Set(posts.map { $0.userID })
        
        for userID in userIDs {
            db.collection("users").document(userID).getDocument { document, error in
                if let data = document?.data(), let imageURL = data["profileImageURL"] as? String {
                    DispatchQueue.main.async {
                        self.userProfileImages[userID] = imageURL
                    }
                } else {
                    print("No profile image for user \(userID)")
                }
            }
        }
    }
    private func listenForPosts() {
        let db = Firestore.firestore()
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }

        // โหลดเพื่อน ผู้ติดตาม ผู้ที่ติดตาม
        db.collection("users").document(currentUserID).collection("friends").getDocuments { friendsSnap, error in
            if let error = error {
                print("❌ Error getting friends: \(error)")
                return
            }
            var friendIDs = friendsSnap?.documents.map { $0.documentID } ?? []

            db.collection("users").document(currentUserID).collection("followers").getDocuments { followersSnap, error in
                if let error = error {
                    print("❌ Error getting followers: \(error)")
                    return
                }
                friendIDs += followersSnap?.documents.map { $0.documentID } ?? []

                db.collection("users").document(currentUserID).collection("following").getDocuments { followingSnap, error in
                    if let error = error {
                        print("❌ Error getting following: \(error)")
                        return
                    }
                    friendIDs += followingSnap?.documents.map { $0.documentID } ?? []

                    // รวม currentUserID ด้วยเพื่อดึงโพสต์ตัวเองด้วย
                    friendIDs.append(currentUserID)

                    // ดึงโพสต์ของเพื่อนและตัวเอง
                    db.collection("posts")
                        .order(by: "timestamp", descending: true)
                        .getDocuments { postSnap, error in
                            if let error = error {
                                print("❌ Error getting posts: \(error)")
                                return
                            }

                            var fetchedPosts: [Post] = []

                            postSnap?.documents.forEach { doc in
                                let data = doc.data()
                                let userID = data["userID"] as? String ?? ""
                                if friendIDs.contains(userID) {
                                    let post = Post(
                                        id: doc.documentID,
                                        userID: userID,
                                        username: data["username"] as? String ?? "Unknown",
                                        caption: data["caption"] as? String ?? "",
                                        imageURL: data["imageURL"] as? String ?? "",
                                        likes: data["likes"] as? Int ?? 0,
                                        timestamp: data["timestamp"] as? Timestamp,
                                        likedUsers: data["likedUsers"] as? [String] ?? [],
                                        hasLiked: (data["likedUsers"] as? [String] ?? []).contains(currentUserID)
                                    )
                                    fetchedPosts.append(post)
                                }
                            }

                            DispatchQueue.main.async {
                                self.posts = fetchedPosts
                                print("🔥 Total posts fetched: \(fetchedPosts.count)")
                                fetchUserProfiles(for: fetchedPosts)
                            }
                        }
                }
            }
        }
    }






    private func likePost(postID: String) {
            let db = Firestore.firestore()
            let postRef = db.collection("posts").document(postID)
            guard let currentUserID = Auth.auth().currentUser?.uid else {
                print("❌ User not authenticated")
                return
            }

            postRef.getDocument { document, error in
                if let error = error {
                    print("❌ Error fetching document:", error)
                    return
                }

                guard let document = document, document.exists else {
                    print("❌ Post document does not exist")
                    return
                }

                let ownerID = document.data()?["userID"] as? String ?? ""
                let postImageURL = document.data()?["imageURL"] as? String ?? ""

                // ส่ง notification หากไม่ใช่เจ้าของโพสต์
                if currentUserID != ownerID {
                    sendLikeNotification(to: ownerID, postImageURL: postImageURL)
                }

                var likedUsers = document.data()?["likedUsers"] as? [String] ?? []
                var currentLikes = document.data()?["likes"] as? Int ?? 0

                // เช็คว่า user ได้ไลค์โพสต์นี้หรือยัง
                if likedUsers.contains(currentUserID) {
                    likedUsers.removeAll { $0 == currentUserID }
                    currentLikes -= 1
                } else {
                    likedUsers.append(currentUserID)
                    currentLikes += 1
                }

                // อัปเดตฐานข้อมูล
                postRef.updateData([
                    "likes": currentLikes,
                    "likedUsers": likedUsers
                ]) { error in
                    if let error = error {
                        print("❌ Error updating likes:", error)
                    } else {
                        print("✅ Like status updated successfully")
                    }
                }
            }
        }
    

    private func generateLikeNotificationsIfMissing() {
        let db = Firestore.firestore()

        db.collection("posts").getDocuments { snapshot, error in
            guard let snapshot = snapshot else { return }

            for doc in snapshot.documents {
                let data = doc.data()
                let likedUsers = data["likedUsers"] as? [String] ?? []
                let postOwnerID = data["userID"] as? String ?? ""
                let postImageURL = data["imageURL"] as? String ?? ""

                for likerID in likedUsers {
                    db.collection("users").document(likerID).getDocument { userDoc, error in
                        let likerUsername = userDoc?.data()?["username"] as? String ?? ""
                        let likerProfileImageURL = userDoc?.data()?["profileImageURL"] as? String ?? ""

                        // ✅ ถ้า username ว่าง → ข้าม (ไม่สร้าง notification)
                        guard !likerUsername.isEmpty else {
                            print("⚠️ Skipped empty username for userID: \(likerID)")
                            return
                        }

                        let notificationData: [String: Any] = [
                            "username": likerUsername,
                            "message": "liked your post.",
                            "type": "postLike",
                            "userID": likerID,
                            "profileImageURL": likerProfileImageURL,
                            "postImageURL": postImageURL
                        ]

                        let notificationQuery = db.collection("notifications")
                            .document(postOwnerID)
                            .collection("items")
                            .whereField("userID", isEqualTo: likerID)
                            .whereField("type", isEqualTo: "postLike")
                            .whereField("postImageURL", isEqualTo: postImageURL)

                        notificationQuery.getDocuments { snapshot, error in
                            if let snapshot = snapshot, snapshot.isEmpty {
                                // ✅ ถ้ายังไม่มี → เพิ่ม notification
                                db.collection("notifications").document(postOwnerID).collection("items")
                                    .addDocument(data: notificationData) { err in
                                        if let err = err {
                                            print("❌ Error adding like notification: \(err)")
                                        } else {
                                            print("✅ Like notification added for \(postOwnerID)")
                                        }
                                    }
                            } else {
                                print("🔔 Notification already exists for \(likerID) on post \(postOwnerID)")
                            }
                        }
                    }
                }
            }
        }
    }

    

    private func sendLikeNotification(to ownerID: String, postImageURL: String) {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        
        db.collection("users").document(currentUserID).getDocument { document, error in
            if let document = document, document.exists {
                let likerUsername = document.data()?["username"] as? String ?? "Unknown"
                let likerProfileImageURL = document.data()?["profileImageURL"] as? String ?? ""
                
                let notificationData: [String: Any] = [
                    "username": likerUsername,
                    "message": "liked your post.",
                    "type": "postLike",
                    "userID": currentUserID,
                    "profileImageURL": likerProfileImageURL,
                    "postImageURL": postImageURL
                ]
                
                db.collection("notifications").document(ownerID).collection("items").getDocuments { snapshot, error in
                    guard let snapshot = snapshot else { return }
                    for doc in snapshot.documents {
                        if let username = doc.data()["username"] as? String, username == "Unknown" {
                            let userID = doc.data()["userID"] as? String ?? ""
                            db.collection("users").document(userID).getDocument { userDoc, _ in
                                if let userDoc = userDoc, userDoc.exists {
                                    let actualUsername = userDoc.data()?["username"] as? String ?? "DefaultName"
                                    db.collection("notifications").document(ownerID).collection("items").document(doc.documentID).updateData([
                                        "username": actualUsername
                                    ]) { err in
                                        if let err = err {
                                            print("❌ Failed to update username: \(err)")
                                        } else {
                                            print("✅ Updated username for notification \(doc.documentID)")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    func loadProductsFromFirestore(completion: @escaping ([ShopProduct]) -> Void) {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        
        db.collection("users").document(userID).collection("products").getDocuments { snapshot, error in
            if let error = error {
                print("❌ Error fetching products:", error)
                completion([])
            } else {
                var fetchedProducts: [ShopProduct] = []
                snapshot?.documents.forEach { doc in
                    let data = doc.data()
                    let name = data["name"] as? String ?? ""
                    let price = data["price"] as? String ?? ""
                    let link = data["link"] as? String
                    let imageURL = data["imageURL"] as? String
                    let product = ShopProduct(
                           id: doc.documentID,   // เพิ่ม id จาก documentID
                           name: name,
                           price: price,
                           imageURL: imageURL,
                           link: link
                       )
                    
                    fetchedProducts.append(product)
                }
                completion(fetchedProducts)
            }
        }
    }
    
    
}
    struct HomeView_Previews: PreviewProvider {
        static var previews: some View {
            HomeView()
        }
    }

