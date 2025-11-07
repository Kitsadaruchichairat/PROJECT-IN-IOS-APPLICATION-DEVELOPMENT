import SwiftUI
import UIKit
import FirebaseFirestore
import Firebase
import Foundation
import FirebaseAuth

private func getCurrentUser() -> String? {
    return Auth.auth().currentUser?.uid
}

struct CreatePostView: View {
    @State private var caption: String = ""
    @State private var selectedImage: UIImage? = nil
    @State private var isImagePickerPresented: Bool = false
    @State private var isUploading: Bool = false
    @Binding var showCreatePostView: Bool

    var body: some View {
        NavigationView {
            VStack {
                Text("New Post")
                    .font(.headline)
                    .padding()

                Button(action: {
                    isImagePickerPresented = true
                }) {
                    Text("Select Image")
                        .foregroundColor(.blue)
                }
                .padding()

                if let selectedImage = selectedImage {
                    Image(uiImage: selectedImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 200, height: 200)
                        .padding()
                }

                TextField("Enter caption", text: $caption)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()

                Button(action: {
                    uploadImage()
                }) {
                    Text(isUploading ? "Uploading..." : "Post")
                        .foregroundColor(.white)
                        .padding()
                        .background(isUploading ? Color.gray : Color.blue)
                        .cornerRadius(8)
                }
                .padding()
            }
            .sheet(isPresented: $isImagePickerPresented, onDismiss: loadImage) {
                ImagePicker(image: $selectedImage)
            }
            .navigationBarItems(trailing: Button("Cancel") {
                showCreatePostView.toggle()
            })
        }
        .navigationBarHidden(true)
    }

    private func uploadImage() {
        guard let selectedImage = selectedImage else { return }
        isUploading = true

        // ย่อรูปภาพก่อนส่ง upload
        let resizedImage = resizeImage(image: selectedImage, targetSize: CGSize(width: 800, height: 800))

        uploadToImgBB(image: resizedImage) { uploadedUrl in
            DispatchQueue.main.async {
                if let uploadedUrl = uploadedUrl {
                    self.savePost(imageUrl: uploadedUrl)
                } else {
                    print("Error uploading image to ImgBB")
                    self.isUploading = false
                }
            }
        }
    }


    private func savePost(imageUrl: String) {
        let db = Firestore.firestore()
        guard let user = Auth.auth().currentUser else {
            print("Error: User not authenticated.")
            return
        }

        let username = user.displayName ?? "Unknown"

        db.collection("posts").addDocument(data: [
            "username": username,
            "caption": caption,
            "imageURL": imageUrl,
            "likes": 0,
            "timestamp": FieldValue.serverTimestamp(),
            "userID": user.uid
        ]) { error in
            if let error = error {
                print("Error saving post: \(error)")
            } else {
                print("Post saved successfully")
                isUploading = false
                showCreatePostView.toggle()
            }
        }
    }
    func resizeImage(image: UIImage, targetSize: CGSize) -> UIImage {
        let size = image.size
        let widthRatio  = targetSize.width  / size.width
        let heightRatio = targetSize.height / size.height
        var newSize: CGSize
        if(widthRatio > heightRatio) {
            newSize = CGSize(width: size.width * heightRatio, height: size.height * heightRatio)
        } else {
            newSize = CGSize(width: size.width * widthRatio,  height: size.height * widthRatio)
        }
        let rect = CGRect(origin: .zero, size: newSize)
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: rect)
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage ?? image
    }

    // ใช้ ImgBB API แทน Imgur
    private func uploadToImgBB(image: UIImage, completion: @escaping (String?) -> Void) {
        guard let imageData = image.jpegData(compressionQuality: 0.2) else {
            completion(nil)
            return
        }
        
        let base64String = imageData.base64EncodedString()
        print("Base64 string length: \(base64String.count)")
        if base64String.isEmpty {
            print("Error: base64 string is empty")
            completion(nil)
            return
        }

        let apiKey = "2a5fd86575cf67bea177f0cec82691c4"
        let url = URL(string: "https://api.imgbb.com/1/upload?key=\(apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        // URL encode base64 string (เฉพาะบางตัวอักษรที่ไม่ปลอดภัย)
        let allowedCharacters = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~")
        guard let encodedBase64 = base64String.addingPercentEncoding(withAllowedCharacters: allowedCharacters) else {
            print("Error: unable to encode base64 string")
            completion(nil)
            return
        }
        
        let bodyString = "image=\(encodedBase64)"
        request.httpBody = bodyString.data(using: .utf8)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Upload error: \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            guard let data = data else {
                print("No data received from ImgBB")
                completion(nil)
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let dataDict = json["data"] as? [String: Any],
                   let url = dataDict["url"] as? String {
                    print("Image uploaded to ImgBB: \(url)")
                    completion(url)
                } else {
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("ImgBB response: \(jsonString)")
                    }
                    completion(nil)
                }
            } catch {
                print("JSON parse error: \(error.localizedDescription)")
                completion(nil)
            }
        }.resume()
    }




    private func loadImage() {}
}

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?

    func makeCoordinator() -> Coordinator {
        return Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let selectedImage = info[.originalImage] as? UIImage {
                parent.image = selectedImage
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
