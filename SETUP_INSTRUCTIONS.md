# 📋 คำแนะนำการตั้งค่า Config File

## ⚠️ สำคัญ: ต้องทำก่อน Deploy

### ขั้นตอนที่ 1: สร้าง Config.plist

1. คัดลอกไฟล์ `Config.plist.example` เป็น `Config.plist`:
   ```bash
   cp Project1101133_Insta/Config.plist.example Project1101133_Insta/Config.plist
   ```

2. เปิดไฟล์ `Config.plist` และใส่ API keys ของคุณ:
   - `IMGBB_API_KEY`: ใส่ ImgBB API key ของคุณ
   - `IMGUR_CLIENT_ID`: ใส่ Imgur Client ID ของคุณ

### ขั้นตอนที่ 2: เพิ่ม Config.plist ใน Xcode Project

1. เปิด Xcode
2. คลิกขวาที่โฟลเดอร์ `Project1101133_Insta` ใน Project Navigator
3. เลือก "Add Files to Project1101133_Insta..."
4. เลือกไฟล์ `Config.plist`
5. **สำคัญ:** ตรวจสอบว่า "Copy items if needed" ไม่ถูกเลือก (เพราะไฟล์อยู่ในโฟลเดอร์เดียวกันแล้ว)
6. ตรวจสอบว่า Target "Project1101133_Insta" ถูกเลือก
7. คลิก "Add"

### ขั้นตอนที่ 3: ตรวจสอบว่า Config.plist ถูกเพิ่มใน Build Phase

1. ใน Xcode เลือก Project ใน Navigator
2. เลือก Target "Project1101133_Insta"
3. ไปที่แท็บ "Build Phases"
4. ขยาย "Copy Bundle Resources"
5. ตรวจสอบว่า `Config.plist` อยู่ในรายการ (ถ้าไม่มี ให้เพิ่ม)

### ขั้นตอนที่ 4: ตรวจสอบ .gitignore

ตรวจสอบว่า `Config.plist` อยู่ใน `.gitignore` แล้ว (ไม่ควร commit ไฟล์นี้)

---

## 🔒 การลบ GoogleService-Info.plist ออกจาก Git History

**⚠️ สำคัญ:** ไฟล์ `GoogleService-Info.plist` ถูก track ใน Git แล้ว ต้องลบออกจาก Git history

### วิธีที่ 1: ใช้ git filter-branch (สำหรับ Git < 2.24)

```bash
git filter-branch --force --index-filter \
  "git rm --cached --ignore-unmatch Project1101133_Insta/GoogleService-Info.plist" \
  --prune-empty --tag-name-filter cat -- --all
```

### วิธีที่ 2: ใช้ git filter-repo (แนะนำ, ต้องติดตั้งก่อน)

```bash
# ติดตั้ง git-filter-repo (ถ้ายังไม่มี)
pip install git-filter-repo

# ลบไฟล์ออกจาก history
git filter-repo --path Project1101133_Insta/GoogleService-Info.plist --invert-paths
```

### วิธีที่ 3: ใช้ BFG Repo-Cleaner (แนะนำสำหรับ repo ใหญ่)

```bash
# ดาวน์โหลด BFG จาก https://rtyley.github.io/bfg-repo-cleaner/
java -jar bfg.jar --delete-files GoogleService-Info.plist
git reflog expire --expire=now --all
git gc --prune=now --aggressive
```

### หลังจากลบออกจาก Git history:

1. **Rotate (เปลี่ยน) API keys ทั้งหมดทันที:**
   - ไปที่ Firebase Console → Project Settings → General
   - สร้าง API key ใหม่
   - ลบ API key เก่าที่รั่วไหล

2. **Force push (ระวัง!):**
   ```bash
   git push origin --force --all
   git push origin --force --tags
   ```

3. **แจ้งทีม:** แจ้งทีมให้ pull ใหม่และ reset local branch

---

## ✅ Checklist ก่อน Deploy

- [ ] สร้าง `Config.plist` จาก `Config.plist.example`
- [ ] ใส่ API keys ทั้งหมดใน `Config.plist`
- [ ] เพิ่ม `Config.plist` ใน Xcode Project
- [ ] ตรวจสอบว่า `Config.plist` อยู่ใน Copy Bundle Resources
- [ ] ตรวจสอบว่า `Config.plist` อยู่ใน `.gitignore`
- [ ] ลบ `GoogleService-Info.plist` ออกจาก Git history
- [ ] Rotate Firebase API keys (ถ้าเคย commit ไปแล้ว)
- [ ] ทดสอบว่า app ทำงานได้ปกติ
- [ ] Commit และ push การเปลี่ยนแปลง

---

## 🧪 ทดสอบ

หลังจากตั้งค่าเสร็จแล้ว ให้ทดสอบว่า:

1. App สามารถอ่าน API keys จาก `Config.plist` ได้
2. การอัปโหลดรูปภาพทำงานได้ปกติ
3. ไม่มี hardcoded API keys ในโค้ด

---

## 📝 หมายเหตุ

- `Config.plist.example` ถูก commit ใน Git (เป็น template)
- `Config.plist` **ไม่ควร** ถูก commit (อยู่ใน `.gitignore`)
- แต่ละ developer ต้องสร้าง `Config.plist` ของตัวเอง
- สำหรับ production, ใช้ CI/CD secrets หรือ environment variables

