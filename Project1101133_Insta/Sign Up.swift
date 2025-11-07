
import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct SignUpView: View {
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var fullName: String = ""
    @State private var username: String = ""
    @State private var errorMessage: String = ""
    @State private var isLoading = false
    @State private var isSignedUp = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(gradient: Gradient(colors: [Color.pink.opacity(0.6), Color.purple.opacity(0.3)]),
                               startPoint: .top, endPoint: .bottom)
                    .edgesIgnoringSafeArea(.all)

                VStack(spacing: 20) {
                    Image("star")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)
                        .padding(.top, 40)

                    HStack {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(.black)
                        TextField("Gmail", text: $email)
                            .autocapitalization(.none)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(radius: 2)
                    .padding(.horizontal)

                    HStack {
                        Image(systemName: "lock.fill")
                            .foregroundColor(.black)
                        SecureField("Password", text: $password)
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(radius: 2)
                    .padding(.horizontal)

                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.black)
                        TextField("Full name", text: $fullName)
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(radius: 2)
                    .padding(.horizontal)

                    HStack {
                        Image(systemName: "person.crop.circle.fill")
                            .foregroundColor(.black)
                        TextField("Username", text: $username)
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(radius: 2)
                    .padding(.horizontal)

                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.footnote)
                            .padding(.top, 5)
                    }

                    Button(action: {
                        signUp()
                    }) {
                        Text(isLoading ? "Signing Up..." : "Sign Up")
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.red)
                            .cornerRadius(10)
                            .padding(.horizontal)
                    }

                    Spacer()

                    HStack {
                        Text("Already have an account?")
                            .font(.footnote)
                        NavigationLink("Sign In", destination: SignInView())
                            .font(.footnote)
                            .bold()
                            .foregroundColor(.purple)
                    }
                    
                    .padding(.bottom, 20)
                }
                
            }
            
            .background(
                NavigationLink(destination: SignInView(), isActive: $isSignedUp) {
                    EmptyView()
                }
            )
            
        }
        .navigationBarHidden(true)

    }

    private func signUp() {
        if email.isEmpty || password.isEmpty || fullName.isEmpty || username.isEmpty {
            errorMessage = "Please fill in all fields."
            return
        }

        isLoading = true

        Auth.auth().createUser(withEmail: email, password: password) { authResult, error in
            isLoading = false
            if let error = error {
                errorMessage = error.localizedDescription
                return
            }

            guard let user = authResult?.user else {
                return
            }

            // ✅ ตั้งค่า displayName ให้เป็น username (ไม่ใช้ fullName)
            let changeRequest = user.createProfileChangeRequest()
            changeRequest.displayName = username
            changeRequest.commitChanges { error in
                if let error = error {
                    print("Failed to set displayName: \(error.localizedDescription)")
                } else {
                    print("✅ displayName set successfully: \(user.displayName ?? "")")
                }
            }

            // ✅ เก็บข้อมูลเพิ่มใน Firestore
            let db = Firestore.firestore()
            db.collection("users").document(user.uid).setData([
                "username": username,
                "fullName": fullName,
                "email": email
            ]) { error in
                if let error = error {
                    print("Failed to save user info in Firestore: \(error.localizedDescription)")
                } else {
                    print("✅ User info saved in Firestore")
                }
            }

            print("User signed up successfully: \(user.email ?? "")")
            isSignedUp = true
        }
    }
}

struct SignUpView_Previews: PreviewProvider {
    static var previews: some View {
        SignUpView()
    }
}
