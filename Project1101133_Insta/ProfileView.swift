import SwiftUI
import PhotosUI
import UIKit
import FirebaseAuth
import FirebaseFirestore

struct ProfileView: View {
    @State private var showingBuyAlert = false
    @State private var selectedProductName = ""
    @Binding var isAuthenticated: Bool
    @State private var selectedTab: ProfileTab = .posts
    @State private var profileImage: UIImage? = nil
    @State private var showEditProfile = false
    @State private var products: [ShopProduct] = []
    @State private var posts: [Post] = []  // ประกาศตัวแปร posts
    @State private var showPostDetailView = false
    @State private var selectedPost: Post?
    //เพิ่มตรงนี้
    @State private var postCount: Int = 0
    @State private var followerCount: Int = 0
    @State private var followingCount: Int = 0
    @StateObject var userViewModel = UserViewModel()
    


    @Environment(\.openURL) var openURL

    var username: String {
        Auth.auth().currentUser?.displayName ?? "Unknown"
    }

    var body: some View {
        VStack {
            topBar
            

            VStack(spacing: 16) {
                profileHeader
                editProfileButton
                tabSelector
                tabContentView
            }
            .padding(.top)
            .alert(isPresented: $showingBuyAlert) {
                Alert(
                    title: Text("Confirm Purchase"),
                    message: Text("Buy \(selectedProductName)?"),
                    dismissButton: .default(Text("OK"))
                )
            }
        }
        .onAppear {
            loadProfileImageFromFirestore()
            loadProductsFromFirestore()
            loadPostsFromFirestore()
            loadStatsFromFirestore() //เพิ่มตรงนี้
        }
        .navigationBarHidden(true)

    }

    private var topBar: some View {
        HStack {
            Text("Profile")
                .font(.title2)
                .bold()
            Spacer()
            Button("Logout") {
                logout()
            }
            .foregroundColor(.black)
        }
        .padding(.horizontal)
    }

    private var profileHeader: some View {
        HStack(alignment: .center) {
            profileImageView
            Spacer()
            statsView
        }
        .padding(.horizontal)
    }
    private func deleteProductFromFirestore(productId: String) {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        db.collection("users").document(userID).collection("products").document(productId).delete { error in
            if let error = error {
                print("❌ Failed to delete product from Firestore: \(error.localizedDescription)")
            } else {
                print("✅ Product deleted from Firestore successfully")
            }
        }
    }
    private var profileImageView: some View {
        VStack {
            Group {
                if let profileImage = profileImage {
                    Image(uiImage: profileImage)
                        .resizable()
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .foregroundColor(.gray)
                }
            }
            .aspectRatio(contentMode: .fill)
            .frame(width: 80, height: 80)
            .clipShape(Circle())
        }
    }

    private var statsView: some View {
        HStack(spacing: 20) {
            statItem(title: "Post", value: postCount)
                    statItem(title: "Followers", value: followerCount)
                    statItem(title: "Following", value: followingCount)
        }
        .font(.subheadline)
    }

    private func statItem(title: String, value: Int) -> some View {
        VStack {
            Text("\(value)")
                .bold()
            Text(title)
        }
    }

    private var editProfileButton: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(username)
                    .bold()
                Spacer()
            }
            Button(action: {
                showEditProfile = true
            }) {
                Text("Edit profile")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(6)
            }
            .sheet(isPresented: $showEditProfile) {
                EditProfileView(products: $products, profileImage: $profileImage)
            }
        }
        .padding(.horizontal)
    }

    private func loadProfileImageFromFirestore() {
        guard let user = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        db.collection("users").document(user.uid).getDocument { document, error in
            if let document = document, document.exists {
                if let imageUrl = document.data()?["profileImageURL"] as? String,
                   let url = URL(string: imageUrl) {
                    URLSession.shared.dataTask(with: url) { data, _, error in
                        if let data = data, let uiImage = UIImage(data: data) {
                            DispatchQueue.main.async {
                                self.profileImage = uiImage.fixedOrientation()
                            }
                        }
 else {
                            print("❌ Error loading image from URL: \(error?.localizedDescription ?? "Unknown error")")
                        }
                    }.resume()
                }
            } else {
                print("❌ No profile image URL found in Firestore")
            }
        }
    }

    private var tabSelector: some View {
        HStack {
            Spacer()
            Button(action: {
                withAnimation {
                    selectedTab = .posts
                }
            }) {
                Image(systemName: "square.grid.3x3\(selectedTab == .posts ? ".fill" : "")")
                    .font(.title2)
                    .foregroundColor(selectedTab == .posts ? .black : .gray)
            }
            Spacer()
            Button(action: {
                withAnimation {
                    selectedTab = .shop
                }
            }) {
                Image(systemName: "bag\(selectedTab == .shop ? ".fill" : "")")
                    .font(.title2)
                    .foregroundColor(selectedTab == .shop ? .black : .gray)
            }
            Spacer()
        }
        .padding(.horizontal, 80)
        .padding(.top, 10)
    }

    private var tabContentView: some View {
        Group {
            if selectedTab == .posts {
                ScrollView {
                    postsGrid
                        .padding(.top, 1)
                }
            } else {
                ScrollView {
                    shopView
                        .padding(.top, 1)
                }
            }
        }
    }

    private var shopView: some View {
        Group {
            if products.isEmpty {
                shopPlaceholder
            } else {
                shopGrid
            }
        }
    }

    private var shopGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
            ForEach(products.indices, id: \.self) { index in
                ProductCardView(
                    product: products[index],
                    showingBuyAlert: $showingBuyAlert,
                    selectedProductName: $selectedProductName,
                    onDelete: {
                        deleteProductFromFirestore(productId: products[index].id) // <-- เพิ่มตรงนี้
                        products.remove(at: index)
                    },
                    openURL: openURL
                )
            }
        }
        .padding()
    }
    private func deletePostFromFirestore(postId: String) {
        let db = Firestore.firestore()
        db.collection("posts").document(postId).delete { error in
            if let error = error {
                print("❌ Failed to delete post: \(error.localizedDescription)")
            } else {
                print("✅ Post deleted successfully")
                // โหลดโพสต์ใหม่หลังลบ
                loadPostsFromFirestore()
            }
        }
    }


    private func loadPostsFromFirestore() {
        guard let username = Auth.auth().currentUser?.displayName else {
            print("❌ No username available")
            return
        }
        print("Username: \(username)")  // ตรวจสอบค่า username

        let db = Firestore.firestore()
        db.collection("posts").whereField("username", isEqualTo: username).getDocuments { snapshot, error in
            if let error = error {
                print("❌ Error fetching posts:", error)
            } else {
                if snapshot?.isEmpty ?? true {
                    print("❌ No posts found for this username")
                } else {
                    var fetchedPosts: [Post] = []
                    snapshot?.documents.forEach { doc in
                        let data = doc.data()
                        print("Post Data: \(data)")  // ตรวจสอบข้อมูลที่ดึงมาจาก Firestore
                        let id = doc.documentID
                        let username = data["username"] as? String ?? "Unknown"
                        let caption = data["caption"] as? String ?? ""
                        let likes = data["likes"] as? Int ?? 0
                        let imageURL = data["imageURL"] as? String ?? ""
                        
                        let post = Post(id: id, username: username, caption: caption, likes: likes, imageURL: imageURL)
                            fetchedPosts.append(post)
                        fetchedPosts.append(post)  // เก็บข้อมูลโพสต์
                    }
                    DispatchQueue.main.async {
                        self.posts = fetchedPosts  // อัปเดตข้อมูลโพสต์ใน state
                        print("✅ Loaded \(self.posts.count) posts into ProfileView")
                        print(self.posts)  // ตรวจสอบโพสต์ที่โหลด
                    }
                }
            }
        }
    }



    struct Post: Identifiable{
        var id: String
        var username: String
        var caption: String
        var likes: Int
        var imageURL: String
    }


    
    private var postsGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 3), spacing: 1) {
            ForEach(posts) { post in
                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 4) {
                        AsyncImage(url: URL(string: post.imageURL)) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .frame(height: 120)
                            case .success(let image):
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(height: 120)
                                    .clipped()
                                    .onTapGesture {
                                        showPostDetail(post: post)
                                    }
                            case .failure:
                                Image(systemName: "photo")
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(height: 120)
                                    .foregroundColor(.gray)
                            @unknown default:
                                EmptyView()
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(post.caption)
                                .font(.caption2)
                                .lineLimit(1)
                            Text("❤️ \(post.likes)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding([.leading, .trailing, .bottom], 4)
                    }
                    .background(Color.white)
                    
                    Button(action: {
                        deletePostFromFirestore(postId: post.id)
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                            .padding(6)
                    }
                }
            }
        }
    }

    private func showPostDetail(post: Post) {
        // เปิดหน้าต่างแสดงรายละเอียดโพสต์
        // สามารถใช้ NavigationLink หรือ .sheet เพื่อแสดง
        // เช่น การใช้ sheet ในการแสดง PostDetailView
        self.selectedPost = post
        self.showPostDetailView.toggle()
    }



    private func loadProductsFromFirestore() {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(userID).collection("products").getDocuments { snapshot, error in
            if let error = error {
                print("❌ Error fetching products:", error)
            } else {
                var fetchedProducts: [ShopProduct] = []
                snapshot?.documents.forEach { doc in
                    let data = doc.data()
                    let id = doc.documentID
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
                DispatchQueue.main.async {
                    self.products = fetchedProducts
                    print("✅ Loaded \(self.products.count) products into ProfileView")
                }
            }
        }
    }

    private var shopPlaceholder: some View {
        VStack(spacing: 16) {
            Image(systemName: "bag")
                .resizable()
                .frame(width: 50, height: 50)
                .foregroundColor(.gray)
            Text("No Shop Items")
                .foregroundColor(.gray)
        }
        .padding(.top, 50)
    }

    private func logout() {
        do {
            try Auth.auth().signOut()
            isAuthenticated = false

            if let window = UIApplication.shared.windows.first {
                window.rootViewController = UIHostingController(rootView: SignInView())
                window.makeKeyAndVisible()
            }
        } catch {
            print("❌ Error signing out: \(error.localizedDescription)")
        }
    }
   private func loadStatsFromFirestore() {
        guard let user = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        let userDocRef = db.collection("users").document(user.uid)

        // นับจำนวนโพสต์
        db.collection("posts").whereField("username", isEqualTo: user.displayName ?? "")
            .getDocuments { snapshot, error in
                if let posts = snapshot?.documents {
                    DispatchQueue.main.async {
                        self.postCount = posts.count
                    }
                }
            }

        // นับจำนวน follower จาก subcollection "followers"
        userDocRef.collection("followers").getDocuments { snapshot, error in
            if let error = error {
                print("Error loading followers subcollection: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.followerCount = 0
                }
            } else {
                DispatchQueue.main.async {
                    self.followerCount = snapshot?.documents.count ?? 0
                }
            }
        }

        // นับจำนวน following จาก subcollection "following"
        userDocRef.collection("following").getDocuments { snapshot, error in
            if let error = error {
                print("Error loading following subcollection: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.followingCount = 0
                }
            } else {
                DispatchQueue.main.async {
                    self.followingCount = snapshot?.documents.count ?? 0
                }
            }
        }
    }



}

enum ProfileTab {
    case posts
    case shop
}



struct ProductCardView: View {
    var product: ShopProduct
    @Binding var showingBuyAlert: Bool
    @Binding var selectedProductName: String
    @State private var isEditMode: Bool = false
    var onDelete: () -> Void
    var openURL: OpenURLAction

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 8) {
                if let imageURL = product.imageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ProgressView()
                                .frame(height: 120)
                        case .success(let image):
                            image.resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(height: 120)
                                .cornerRadius(10)
                        case .failure:
                            Image(systemName: "photo")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(height: 120)
                                .foregroundColor(.gray)
                        @unknown default:
                            EmptyView()
                        }
                    }
                } else {
                    Image(systemName: "photo")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 120)
                        .foregroundColor(.gray)
                }


                Text(product.name)
                    .font(.headline)
                    .lineLimit(1)

                Text("฿\(product.price)")
                    .font(.subheadline)
                    .foregroundColor(.red)

                Button(action: {
                    if isEditMode {
                        onDelete()
                    } else if let link = product.link {
                        let formattedLink = link.hasPrefix("http") ? link : "https://\(link)"
                        if let url = URL(string: formattedLink) {
                            openURL(url)
                        } else {
                            selectedProductName = product.name
                            showingBuyAlert = true
                        }
                    } else {
                        selectedProductName = product.name
                        showingBuyAlert = true
                    }
                }) {
                    Text(isEditMode ? "Delete" : "Buy")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(isEditMode ? Color.red : Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
            }
            .padding()
            .background(Color.white)
            .cornerRadius(10)
            .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)

            Button(action: {
                isEditMode.toggle()
            }) {
                Image(systemName: "pencil.circle.fill")
                    .foregroundColor(.gray)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            .padding(6)
        }
    }
}
extension UIImage {
    func fixedOrientation() -> UIImage {
        if self.imageOrientation == .up {
            return self
        }

        UIGraphicsBeginImageContextWithOptions(self.size, false, self.scale)
        self.draw(in: CGRect(origin: .zero, size: self.size))
        let normalizedImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return normalizedImage
    }
}

#Preview {
    ProfileView(isAuthenticated: .constant(true))
}
