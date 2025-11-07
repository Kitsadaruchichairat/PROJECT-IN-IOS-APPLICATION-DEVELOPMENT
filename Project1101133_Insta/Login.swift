import SwiftUI
import FirebaseAuth // ใช้งาน Firebase Authentication

struct SignInView: View {
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var errorMessage: String = ""
    @State private var isLoading = false
    @State private var isLoggedIn = false // ใช้เพื่อตรวจสอบว่าผู้ใช้เข้าสู่ระบบแล้วหรือไม่
    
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
                    
                    // User icon
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .frame(width: 100, height: 100)
                        .foregroundColor(.black)
                    
                    // Username label
                    Text("Username")
                        .font(.headline)
                        .foregroundColor(.black)
                    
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
                    
                    // Password SecureField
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
                    
                    // Forgot password
                    HStack {
                        Spacer()
                        NavigationLink(destination: ResetPasswordView()) {
                            Text("Forgot password?")
                                .font(.footnote)
                                .foregroundColor(.purple)
                                .padding(.trailing)
                        }
                        .navigationBarBackButtonHidden(true)
                    }
                    
                    // Error message display
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.footnote)
                            .padding(.top, 5)
                    }
                    
                    // Sign In Button
                    Button(action: {
                        signIn()  // เมื่อกดปุ่ม Sign In จะเรียกฟังก์ชันนี้
                    }) {
                        Text(isLoading ? "Signing In..." : "Sign In")
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.red)
                            .cornerRadius(10)
                            .padding(.horizontal)
                    }
                    
                    Spacer()
                    
                    // Sign up option
                    HStack {
                        Text("Don't have an account?")
                            .font(.footnote)
                        NavigationLink(destination: SignUpView()) {
                            Text("Sign Up")
                                .font(.footnote)
                                .bold()
                                .foregroundColor(.purple)
                        }
                        
                        .padding(.horizontal ,0)
                    }
                }
            }
            .background(
                NavigationLink(destination: HomeView(), isActive: $isLoggedIn) {
                    EmptyView()  // เมื่อการล็อกอินสำเร็จจะเปลี่ยนหน้าไปที่ HomeView
                }
            )
        }
        .navigationBarHidden(true)

    }
    
    // ฟังก์ชัน Sign In
    private func signIn() {
        // ตรวจสอบว่ามีข้อมูลในฟิลด์หรือไม่
        if email.isEmpty || password.isEmpty {
            errorMessage = "Please fill in all fields."
            return
        }
        
        isLoading = true
        
        // ใช้ Firebase สำหรับการเข้าสู่ระบบ
        Auth.auth().signIn(withEmail: email, password: password) { authResult, error in
            isLoading = false
            if let error = error {
                // แสดงข้อความผิดพลาดอย่างง่าย
                errorMessage = "Incorrect email or password."
                return
            }
            
            // หากเข้าสู่ระบบสำเร็จ
            guard let user = authResult?.user else {
                return
            }
            
            // เปลี่ยนไปหน้า HomeView (หรือหน้าอื่น ๆ หลังจากเข้าสู่ระบบสำเร็จ)
            print("User signed in successfully: \(user.email ?? "")")
            
            // ตั้งค่าสถานะการเข้าสู่ระบบ
            isLoggedIn = true
        }
    }
}

struct SignInView_Previews: PreviewProvider {
    static var previews: some View {
        SignInView()
    }
}
