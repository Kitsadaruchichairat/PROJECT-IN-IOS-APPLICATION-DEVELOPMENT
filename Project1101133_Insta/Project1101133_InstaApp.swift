import SwiftUI
import FirebaseCore
import FirebaseFirestore

// AppDelegate สำหรับการตั้งค่า Firebase
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()  // เชื่อมต่อกับ Firebase
        return true
    }
}

@main
struct Project1101133_InstaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate  // ใช้ AppDelegate ผ่าน property
    
    var body: some Scene {
        WindowGroup {
            SignInView()  // หน้าหลักที่จะแสดง
        }
    }
}
