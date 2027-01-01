// Google Cloud Console「meowlog」專案的 Web 用戶端（meowlog web application）的 client ID
// 傳給 google_sign_in 的 serverClientId；client ID 不是祕密，會被打包進 APK
// Android 用戶端（debug、release）不需要寫在程式碼裡，Google 以套件名稱與 SHA-1 核對
const googleServerClientId = '546556557719-9d3h2mp7049jfhlsc4r956n1uad5n7sk.apps.googleusercontent.com';

// Google 雲端的 scope
const googleDriveScopes = ['https://www.googleapis.com/auth/drive.appdata'];
