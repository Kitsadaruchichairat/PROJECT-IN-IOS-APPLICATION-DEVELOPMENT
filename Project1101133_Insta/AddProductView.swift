import SwiftUI
import PhotosUI
import FirebaseAuth
import FirebaseFirestore

let db = Firestore.firestore()

func saveProductToFirestore(_ product: ShopProduct, userId: String) {
    let productData: [String: Any] = [
        "name": product.name,
        "price": product.price,
        "link": product.link ?? "",
        "imageURL": product.imageURL ?? ""
    ]

    db.collection("users").document(userId).collection("products").addDocument(data: productData) { error in
        if let error = error {
            print("❌ Error saving product to Firestore:", error.localizedDescription)
        } else {
            print("✅ Product saved to Firestore successfully for user:", userId)
        }
    }
}

func uploadToImgur(image: UIImage, completion: @escaping (String?) -> Void) {
    let apiKey = "2a5fd86575cf67bea177f0cec82691c4" // ใช้ API key ที่คุณมี
    guard let url = URL(string: "https://api.imgbb.com/1/upload?key=\(apiKey)"),
          let imageData = image.jpegData(compressionQuality: 0.8) else {
        completion(nil)
        return
    }

    let base64Image = imageData.base64EncodedString()
    let encodedImage = base64Image.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
    let body = "image=\(encodedImage)"


    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    request.httpBody = body.data(using: .utf8)

    URLSession.shared.dataTask(with: request) { data, response, error in
        if let error = error {
            print("❌ Upload error:", error.localizedDescription)
            completion(nil)
            return
        }

        if let httpResponse = response as? HTTPURLResponse {
            print("🌐 HTTP Status Code:", httpResponse.statusCode)
        }

        guard let data = data else {
            print("❌ No data from imgbb")
            completion(nil)
            return
        }

        // DEBUG: พิมพ์ response string ทั้งหมด
        if let rawString = String(data: data, encoding: .utf8) {
            print("🌐 Raw imgbb response:", rawString)
        } else {
            print("🌐 Raw imgbb response: (ไม่สามารถแปลงเป็นข้อความได้)")
        }

        do {
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let dataDict = json["data"] as? [String: Any],
               let link = dataDict["url"] as? String {
                print("✅ imgbb upload success, link:", link)
                completion(link)
            } else {
                print("❌ Failed to parse imgbb response")
                completion(nil)
            }
        } catch {
            print("❌ JSON parse error:", error.localizedDescription)
            completion(nil)
        }
    }.resume()
}




struct AddProductView: View {
    @Binding var products: [ShopProduct]
    @State private var newProductName = ""
    @State private var newProductPrice: String = ""
    @State private var newProductLink = ""
    @State private var selectedProductImageItem: PhotosPickerItem? = nil
    @State private var newProductUIImage: UIImage? = nil // สำหรับ preview
    @State private var newProductImageURL: String = ""   // สำหรับเก็บลิงก์อัปโหลด



    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("ชื่อสินค้า")) {
                    TextField("ชื่อสินค้า", text: $newProductName)
                }

                Section(header: Text("ราคา")) {
                    TextField("ราคา", text: $newProductPrice)
                        .keyboardType(.decimalPad)
                }

                Section(header: Text("ลิงก์รูปภาพสินค้า")) {
                    TextField("วางลิงก์รูปภาพ (เช่น https://...)", text: $newProductImageURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)

                    if let url = URL(string: newProductImageURL),
                        !newProductImageURL.isEmpty {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .frame(height: 150)
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 150)
                                    .cornerRadius(8)
                            case .failure:
                                Image(systemName: "xmark.octagon")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 100)
                                    .foregroundColor(.red)
                            @unknown default:
                                EmptyView()
                            }
                        }
                    }
                }

                Section(header: Text("ลิงก์สินค้า")) {
                    TextField("วางลิงก์สินค้า (เช่น Shopee)", text: $newProductLink)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }

                Section {
                    Button(action: {
                        addNewProduct()
                    }) {
                        Text("เพิ่มสินค้า")
                            .frame(maxWidth: .infinity, alignment: .center)
                            .foregroundColor(.blue)
                    }
                }
            }
            .navigationBarTitle("เพิ่มสินค้า", displayMode: .inline)
            .onChange(of: selectedProductImageItem) { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        let fixedImage = uiImage.fixedOrientation()
                        self.newProductUIImage = fixedImage // ✅ ใช้ตัวแปร UIImage สำหรับแสดง

                        // ✅ upload รูปไป imgbb และเก็บลิงก์ไว้ใน String
                        uploadToImgur(image: fixedImage) { url in
                            DispatchQueue.main.async {
                                if let url = url {
                                    self.newProductImageURL = url
                                    print("✅ Uploaded image URL: \(url)")
                                } else {
                                    print("❌ Failed to upload image")
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationBarHidden(true)

    }

    func addNewProduct() {
        guard !newProductName.isEmpty,
              !newProductPrice.isEmpty,
              let _ = Double(newProductPrice),
              let userID = Auth.auth().currentUser?.uid else {
            print("❌ Invalid product input or unauthenticated user")
            return
        }

       
            let newProduct = ShopProduct(
                id: UUID().uuidString,
                name: newProductName,
                price: newProductPrice,
                imageURL: newProductImageURL,
                link: newProductLink
            )

            DispatchQueue.main.async {
                products.append(newProduct)
            }

            saveProductToFirestore(newProduct, userId: userID)

            // Reset fields (do this on main thread)
            DispatchQueue.main.async {
                newProductName = ""
                newProductPrice = ""
                newProductImageURL = ""
                newProductLink = ""
            }
        }
    }

