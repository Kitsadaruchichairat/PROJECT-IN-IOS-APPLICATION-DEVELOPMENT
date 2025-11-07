import SwiftUI
import FirebaseAuth

struct ResetPasswordView: View {
    @State private var email: String = ""
    @State private var errorMessage: String = ""
    @State private var isLoading = false
    @State private var isEmailSent = false
    
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(gradient: Gradient(colors: [Color.pink.opacity(0.6), Color.purple.opacity(0.3)]),
                               startPoint: .top, endPoint: .bottom)
                    .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 20) {
                    // Logo
                    Image("star")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)
                        .padding(.top, 40)
                    
                    // Gmail TextField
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
                    
                    // Error message
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.footnote)
                            .padding(.top, 5)
                    }
                    
                    // Reset Password Button
                    Button(action: {
                        resetPassword()  // เมื่อกดปุ่ม Reset Password
                    }) {
                        Text(isLoading ? "Sending..." : "Reset Password")
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.red)
                            .cornerRadius(10)
                            .padding(.horizontal)
                    }
                    
                    Spacer()
                    
                    // Sign in option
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
        }
        .navigationTitle("Reset Password")
        .navigationBarHidden(true)

    }
    
    // ฟังก์ชันสำหรับการรีเซ็ตรหัสผ่าน
    private func resetPassword() {
        // ตรวจสอบว่ามีอีเมลหรือไม่
        if email.isEmpty {
            errorMessage = "Please enter your email."
            return
        }
        
        isLoading = true
        
        // ใช้ Firebase Authentication ส่งลิงก์การรีเซ็ตรหัสผ่านไปยังอีเมล
        Auth.auth().sendPasswordReset(withEmail: email) { error in
            isLoading = false
            if let error = error {
                errorMessage = error.localizedDescription
            } else {
                isEmailSent = true
                errorMessage = "A password reset link has been sent to your email."
            }
        }
    }
}

struct ResetPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ResetPasswordView()
    }
}
