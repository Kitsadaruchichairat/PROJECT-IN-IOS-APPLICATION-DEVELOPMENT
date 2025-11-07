import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

struct Product: Identifiable {
var id: String
var name: String
var price: Double
var imageURL: String
}



struct UserProfileView: View {
    
let userID: String


@State private var userPosts: [Post] = []
@State private var isFollowing = false
 
@State private var selectedTab: Tab = .posts
@State private var products: [ShopProduct] = []
@State private var showingBuyAlert = false
@State private var selectedProductName: String = ""
@State private var imagesCache: [String: UIImage] = [:] // Cache for images
@State private var username: String = ""
@State private var profileImageURL: String = ""
@StateObject var userViewModel: UserViewModel //เพิ่มตรงนี้
    @State private var followersCount = 0
    @State private var followingCount = 0

       



@Environment(\.openURL) var openURL

    enum Tab {
        case posts
        case shop
    }


var body: some View {
    VStack {
        // Header Profile
        HStack(alignment: .top) {
            AsyncImage(url: URL(string: profileImageURL)) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                        .frame(width: 80, height: 80)
                case .success(let image):
                    image
                        .resizable()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                case .failure(_):
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .frame(width: 80, height: 80)
                        .foregroundColor(.gray)
                @unknown default:
                    EmptyView()
                }
            }
            .padding(.trailing, 10)


            VStack(alignment: .leading) {
                Text(username)
                    .font(.title2)
                    .bold()
                //แก้ตรงนี้
                HStack {
                    statItem(title: "Post", value: userPosts.count)
                    statItem(title: "Followers", value: followersCount)   // ใช้ตัวแปร @State ในนี้แทน
                        statItem(title: "Following", value: followingCount)
                }
            }

            Spacer()
        }
        .padding()

        // Follow Button
        Button(action: {
            userViewModel.toggleFollow(targetUserId: userViewModel.user?.id ?? "")  //เพิ่มตรงนี้
            toggleFollow()
        }) {
            Text(userViewModel.isFollowing ? "Unfollow" : "Follow")
                .frame(maxWidth: .infinity)
                .padding()
                .background(isFollowing ? Color.gray : Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
        }
        .padding(.horizontal)
        

        Divider()

        // Custom Tab Selector
        tabSelector

        // Tab Content
        tabContentView
    }
    .navigationTitle("Profile")
    .onAppear {
        fetchUserProfile()
        fetchUserPosts()
        checkFollowStatus()
        fetchFollowersCount()
        fetchProducts()
        fetchFollowingCount()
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
        ForEach(products) { product in
            ProductCardView(
                product: product,
                showingBuyAlert: $showingBuyAlert,
                selectedProductName: $selectedProductName,
                onDelete: {
                    products.removeAll { $0.id == product.id }
                },
                openURL: openURL
            )
        }
    }
    .padding()
}

    private var postsGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 3), spacing: 1) {
            ForEach(userPosts, id: \.id) { post in
                AsyncImage(url: URL(string: post.imageURL ?? "")) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(height: 120)
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 120)
                            .clipped()
                    case .failure(_):
                        Image(systemName: "photo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 120)
                            .foregroundColor(.gray)
                    @unknown default:
                        EmptyView()
                    }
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

func statItem(title: String, value: Int) -> some View {
    VStack {
        Text("\(value)")
            .font(.headline)
        Text(title)
            .font(.caption)
    }
    .frame(maxWidth: .infinity)
}
    
    @State private var isLoading = true
    @State private var errorMessage: String?

    func fetchUserProfile() {
        isLoading = true
        let db = Firestore.firestore()
        db.collection("users").document(userID).getDocument { document, error in
            isLoading = false
            if let error = error {
                errorMessage = error.localizedDescription
                return
            }
            if let document = document, document.exists {
                let data = document.data()
                self.username = data?["username"] as? String ?? "Unknown User"
                self.profileImageURL = data?["profileImageURL"] as? String ?? ""
            }
        }
    }



    func fetchUserPosts() {
            let db = Firestore.firestore()
            db.collection("posts")
                .whereField("userID", isEqualTo: userID)
                .order(by: "timestamp", descending: true)
                .getDocuments { snapshot, error in
                    if let documents = snapshot?.documents {
                        let posts = documents.map { doc -> Post in
                            let data = doc.data()
                            return Post(
                                id: doc.documentID,
                                userID: data["userID"] as? String ?? "",
                                username: data["username"] as? String ?? "",
                                caption: data["caption"] as? String ?? "",
                                imageURL: data["imageURL"] as? String,
                                likes: data["likes"] as? Int ?? 0,
                                timestamp: data["timestamp"] as? Timestamp,
                                likedUsers: data["likedUsers"] as? [String] ?? []
                            )
                        }
                        DispatchQueue.main.async {
                            self.userPosts = posts
                        }
                    }
                }
        }


    func fetchFollowersCount() {
        let db = Firestore.firestore()
        db.collection("users").document(userID).collection("followers").getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching followers:", error.localizedDescription)
                DispatchQueue.main.async { self.followersCount = 0 }
                return
            }
            DispatchQueue.main.async {
                self.followersCount = snapshot?.documents.count ?? 0
            }
        }
    }

    func fetchFollowingCount() {
        let db = Firestore.firestore()
        db.collection("users").document(userID).collection("following").getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching following:", error.localizedDescription)
                DispatchQueue.main.async { self.followingCount = 0 }
                return
            }
            DispatchQueue.main.async {
                self.followingCount = snapshot?.documents.count ?? 0
            }
        }
    }

func checkFollowStatus() {
    guard let currentUserID = Auth.auth().currentUser?.uid else { return }
    let db = Firestore.firestore()
    db.collection("users").document(userID).collection("followers").document(currentUserID).getDocument { doc, error in
        self.isFollowing = doc?.exists ?? false
    }
}

    func toggleFollow() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        let followerRef = db.collection("users").document(userID).collection("followers").document(currentUserID)

        if isFollowing {
            followerRef.delete { error in
                if error == nil {
                    DispatchQueue.main.async { isFollowing = false }
                    fetchFollowersCount() // โหลดใหม่
                }
            }
        } else {
            followerRef.setData(["timestamp": Timestamp()]) { error in
                if error == nil {
                    DispatchQueue.main.async { isFollowing = true }
                    fetchFollowersCount() // โหลดใหม่
                }
            }
        }
    }


    func fetchProducts() {
        print("Start fetching products...")

        let db = Firestore.firestore()
        db.collection("users").document(userID).collection("products").getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching products: \(error.localizedDescription)")
                return
            }
            guard let documents = snapshot?.documents else {
                print("No documents found in products subcollection")
                return
            }

            print("Documents count: \(documents.count)")

            let products = documents.compactMap { doc -> ShopProduct? in
                let data = doc.data()

                var priceValue: Double = 0.0
                if let priceDouble = data["price"] as? Double {
                    priceValue = priceDouble
                } else if let priceString = data["price"] as? String, let priceDoubleFromString = Double(priceString) {
                    priceValue = priceDoubleFromString
                } else {
                    print("Invalid price for doc \(doc.documentID)")
                    return nil
                }

                print("Loaded product: \(data["name"] ?? "Unknown") with price: \(priceValue)")

                return ShopProduct(
                    id: doc.documentID,
                    name: data["name"] as? String ?? "Unknown",
                    price: String(format: "%.2f", priceValue),
                    imageURL: data["imageURL"] as? String ?? "",
                    link: data["link"] as? String
                )
            }

            print("Total products fetched: \(products.count)")

            DispatchQueue.main.async {
                self.products = products
            }
        }
    }


    func loadImage(from urlString: String) -> UIImage? {
        if let cachedImage = imagesCache[urlString] {
            return cachedImage
        }

        guard let url = URL(string: urlString) else { return nil }

        var loadedImage: UIImage?
        let data = try? Data(contentsOf: url)
        if let imageData = data, let image = UIImage(data: imageData) {
            loadedImage = image
            imagesCache[urlString] = image
        }
        
        return loadedImage
    }




}
//แก้ตรงนี้
struct UserProfileView_Previews: PreviewProvider {
    static var previews: some View {
       
        let mockUserViewModel = UserViewModel()
        NavigationView {
            UserProfileView(userID: "exampleUserID123", userViewModel: mockUserViewModel)
        }
    }
}

