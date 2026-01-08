import Foundation

/// Configuration manager สำหรับอ่าน API keys จาก Config.plist
struct Config {
    private static var plist: [String: Any]? {
        guard let path = Bundle.main.path(forResource: "Config", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path) as? [String: Any] else {
            print("⚠️ Warning: Config.plist not found. Please create Config.plist from Config.plist.example")
            return nil
        }
        return plist
    }
    
    /// ImgBB API Key สำหรับอัปโหลดรูปภาพ
    static var imgbbAPIKey: String {
        guard let plist = plist,
              let key = plist["IMGBB_API_KEY"] as? String,
              !key.isEmpty,
              key != "YOUR_IMGBB_API_KEY_HERE" else {
            fatalError("❌ IMGBB_API_KEY not found in Config.plist or not configured. Please set your API key in Config.plist")
        }
        return key
    }
    
    /// Imgur Client ID สำหรับอัปโหลดรูปโปรไฟล์
    static var imgurClientID: String {
        guard let plist = plist,
              let clientID = plist["IMGUR_CLIENT_ID"] as? String,
              !clientID.isEmpty,
              clientID != "YOUR_IMGUR_CLIENT_ID_HERE" else {
            fatalError("❌ IMGUR_CLIENT_ID not found in Config.plist or not configured. Please set your Client ID in Config.plist")
        }
        return clientID
    }
}

