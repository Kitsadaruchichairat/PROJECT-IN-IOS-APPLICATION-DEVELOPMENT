# 🔒 Security Checklist - ข้อมูลที่ต้องปกปิดก่อน Deploy

## ⚠️ ข้อมูลที่พบในโค้ดที่ต้องปกปิด

### 1. Firebase Configuration (GoogleService-Info.plist)
**ไฟล์:** `Project1101133_Insta/GoogleService-Info.plist`

**ข้อมูลที่ต้องปกปิด:**
- `API_KEY`: `AIzaSyBSgvmBjQPIIkvmhxgIVbQ4PyC1jU5AYT0`
- `GCM_SENDER_ID`: `777698243527`
- `PROJECT_ID`: `insta-c7a7a`
- `GOOGLE_APP_ID`: `1:777698243527:ios:99641fbb000e32f5395fe2`
- `STORAGE_BUCKET`: `insta-c7a7a.firebasestorage.app`

**วิธีแก้ไข:**
- ✅ เพิ่ม `GoogleService-Info.plist` ใน `.gitignore` แล้ว
- ⚠️ **ต้องลบไฟล์นี้ออกจาก Git history** (ถ้าเคย commit ไปแล้ว)
- ⚠️ **ต้องสร้างไฟล์ใหม่สำหรับ production** (ใช้ Firebase Console)

---

### 2. ImgBB API Key
**ไฟล์ที่พบ:**
- `Project1101133_Insta/AddProductView.swift` (บรรทัด 26)
- `Project1101133_Insta/Post.swift` (บรรทัด 146)

**API Key:** `2a5fd86575cf67bea177f0cec82691c4`

**วิธีแก้ไข:**
- ควรย้ายไปใช้ Environment Variables หรือ Configuration File
- หรือใช้ Firebase Functions เป็น backend proxy

---

### 3. Imgur Client ID
**ไฟล์:** `Project1101133_Insta/EditProfileView.swift` (บรรทัด 94)

**Client ID:** `e69d5400ab3c44e`

**วิธีแก้ไข:**
- ควรย้ายไปใช้ Environment Variables หรือ Configuration File
- หรือใช้ Firebase Functions เป็น backend proxy

---

## ✅ สิ่งที่ทำแล้ว

1. ✅ สร้าง `.gitignore` เพื่อป้องกันไฟล์ sensitive ไม่ให้ถูก commit
2. ✅ สร้าง `Config.swift` สำหรับอ่าน API keys จาก Config.plist
3. ✅ สร้าง `Config.plist.example` เป็น template
4. ✅ แก้ไขโค้ดให้ใช้ `Config.imgbbAPIKey` และ `Config.imgurClientID` แทน hardcoded keys
5. ✅ เอกสาร `SETUP_INSTRUCTIONS.md` สำหรับคำแนะนำการตั้งค่า
6. ✅ เอกสารนี้เพื่อบันทึกข้อมูลที่ต้องปกปิด

---

## 📋 Checklist ก่อน Deploy

- [x] ย้าย API keys ทั้งหมดไปใช้ Config File (`Config.plist`)
- [x] แก้ไขโค้ดให้ใช้ `Config.swift` แทน hardcoded keys
- [ ] **ลบ `GoogleService-Info.plist` ออกจาก Git history** (⚠️ สำคัญ - ไฟล์นี้ถูก track แล้ว)
- [ ] สร้าง `Config.plist` จาก `Config.plist.example` และใส่ API keys
- [ ] เพิ่ม `Config.plist` ใน Xcode Project (Copy Bundle Resources)
- [ ] สร้าง `GoogleService-Info.plist` ใหม่สำหรับ production environment
- [ ] Rotate (เปลี่ยน) API keys ทั้งหมด (ถ้าเคย commit ไปแล้ว)
- [ ] ตรวจสอบว่าไม่มี hardcoded credentials ในโค้ด
- [ ] ตั้งค่า Firebase Security Rules ให้เหมาะสม
- [ ] ตรวจสอบ API key permissions ใน ImgBB และ Imgur
- [ ] ใช้ API keys ที่มี rate limiting และ restrictions
- [ ] ตั้งค่า monitoring สำหรับ API usage
- [ ] ทดสอบว่า app ทำงานได้ปกติหลังจากใช้ Config file

---

## 🔧 แนะนำการแก้ไข

### วิธีที่ 1: ใช้ Configuration File (แนะนำสำหรับ iOS)

สร้างไฟล์ `Config.plist` (ไม่ commit) และอ่านค่าจากไฟล์:

```swift
// Config.swift
struct Config {
    static var imgbbAPIKey: String {
        guard let path = Bundle.main.path(forResource: "Config", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path),
              let key = plist["IMGBB_API_KEY"] as? String else {
            fatalError("Config.plist not found or IMGBB_API_KEY missing")
        }
        return key
    }
}
```

### วิธีที่ 2: ใช้ Firebase Functions (แนะนำสำหรับ Production)

สร้าง Firebase Function ที่ทำหน้าที่เป็น proxy สำหรับ API calls:

```javascript
// functions/index.js
exports.uploadImage = functions.https.onCall(async (data, context) => {
    // ตรวจสอบ authentication
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }
    
    // เรียก ImgBB API จาก server-side
    // API key ถูกเก็บไว้ใน Firebase Functions config
});
```

---

## ⚠️ คำเตือน

**อย่า commit ข้อมูลเหล่านี้:**
- API keys
- Client IDs/Secrets
- Firebase configuration files
- Database connection strings
- Private keys
- Passwords หรือ credentials ใดๆ

**ถ้าเคย commit ไปแล้ว:**
1. ใช้ `git filter-branch` หรือ `git filter-repo` เพื่อลบออกจาก history
2. Rotate (เปลี่ยน) API keys ทั้งหมดทันที
3. ตรวจสอบ logs ว่ามีการใช้งาน API keys ที่รั่วไหลหรือไม่

