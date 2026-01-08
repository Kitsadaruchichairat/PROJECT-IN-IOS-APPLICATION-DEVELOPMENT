import SwiftUI
import PhotosUI
import UIKit
import FirebaseAuth
import FirebaseFirestore

struct EditProfileView: View {
    @Binding var products: [ShopProduct]
    @Binding var profileImage: UIImage?

    var userEmail: String {
        Auth.auth().currentUser?.email ?? "unknown_email"
    }

    @State private var selectedProfileImageItem: PhotosPickerItem? = nil
    @State private var isShowingAddProductView = false
    @State private var isUploading = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("รูปโปรไฟล์")) {
                    VStack {
                        if let profileImage = profileImage {
                            Image(uiImage: profileImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                        } else {
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .foregroundColor(.gray)
                                .frame(width: 120, height: 120)
                        }

                        PhotosPicker(selection: $selectedProfileImageItem, matching: .images) {
                            Text(isUploading ? "กำลังอัปโหลด..." : "เปลี่ยนรูปโปรไฟล์")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                    .onChange(of: selectedProfileImageItem) { newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self),
                               let uiImage = UIImage(data: data) {
                                isUploading = true
                                uploadProfileImageToImgur(image: uiImage) { imageUrl in
                                    if let imageUrl = imageUrl {
                                        saveProfileImageURLToFirestore(imageUrl: imageUrl)
                                        profileImage = uiImage
                                    }
                                    isUploading = false
                                }
                            }
                        }
                    }
                }

                Section(header: Text("อีเมลผู้ใช้ (Login Email)")) {
                    Text(userEmail)
                        .font(.footnote)
                        .foregroundColor(.gray)
                }

                Section {
                    Button(action: {
                        isShowingAddProductView = true
                    }) {
                        Text("เพิ่มสินค้าใหม่")
                            .frame(maxWidth: .infinity, alignment: .center)
                            .foregroundColor(.blue)
                    }
                }
            }
            .navigationBarTitle("แก้ไขโปรไฟล์", displayMode: .inline)
            .sheet(isPresented: $isShowingAddProductView) {
                AddProductView(products: $products)
            }
        }
        .navigationBarHidden(true)

    }

    private func uploadProfileImageToImgur(image: UIImage, completion: @escaping (String?) -> Void) {
        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            completion(nil)
            return
        }

        let url = URL(string: "https://api.imgur.com/3/image")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Client-ID \(Config.imgurClientID)", forHTTPHeaderField: "Authorization")

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"image\"; filename=\"image.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Upload error: \(error.localizedDescription)")
                completion(nil)
                return
            }

            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataDict = json["data"] as? [String: Any],
                  let link = dataDict["link"] as? String else {
                if let data = data,
                   let jsonString = String(data: data, encoding: .utf8) {
                    print("Imgur Response: \(jsonString)")
                }
                completion(nil)
                return
            }

            print("✅ Image uploaded to Imgur: \(link)")
            completion(link)
        }.resume()
    }

    private func saveProfileImageURLToFirestore(imageUrl: String) {
        guard let user = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        db.collection("users").document(user.uid).setData([
            "profileImageURL": imageUrl
        ], merge: true) { error in
            if let error = error {
                print("❌ Error saving profile image URL: \(error)")
            } else {
                print("✅ Profile image URL saved to Firestore")
            }
        }
    }
}
