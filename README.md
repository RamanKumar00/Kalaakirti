<p align="center">
  <img src="lib/assets/app_icon.png" alt="Kalaakriti Logo" width="150" height="150" style="border-radius: 30px;">
</p>

<h1 align="center">✨ Kalaakriti</h1>

<p align="center">
  <strong>A Premium Wallpaper Experience</strong>
</p>

<p align="center">
  <em>Discover stunning high-quality wallpapers with an elegant, modern interface</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart">
  <img src="https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase">
  <img src="https://img.shields.io/badge/Pexels_API-05A081?style=for-the-badge&logo=pexels&logoColor=white" alt="Pexels">
</p>

---

## 📱 About

**Kalaakriti** (meaning "Art Piece" in Hindi) is a beautifully designed Flutter wallpaper application that brings thousands of stunning high-resolution wallpapers to your fingertips. With its premium glassmorphic UI, smooth animations, and powerful features, Kalaakriti transforms the way you personalize your device.

## ✨ Features

### 🎨 **Wallpaper Discovery**
- **Curated Collections**: Browse through categories like Nature, Abstract, Architecture, Space, Animals, and more
- **Smart Search**: Find exactly what you're looking for with powerful keyword search
- **Color-Based Search**: Search wallpapers by color palette
- **High Resolution**: All wallpapers sourced from Pexels in stunning HD/4K quality

### 💜 **Favorites & Collections**
- **Save Favorites**: Heart your favorite wallpapers for quick access
- **Local Storage**: Favorites are stored locally using Hive for offline access
- **Quick Actions**: Easily manage your collection with intuitive gestures

### 📲 **Wallpaper Management**
- **Set Wallpaper**: Apply wallpapers to Home Screen, Lock Screen, or Both
- **Download**: Save wallpapers directly to your gallery
- **Share**: Share beautiful wallpapers with friends and family
- **Full-Screen Preview**: View wallpapers in immersive full-screen mode with zoom support

### ⚙️ **Advanced Settings**
- **Auto-Wallpaper**: Automatically change wallpapers at set intervals
- **Daily Notifications**: Get reminded to refresh your wallpaper
- **Customizable Preferences**: Configure wallpaper location, source, and timing

### 🔐 **User Authentication**
- **Secure Login/Signup**: Powered by Supabase authentication
- **Password Recovery**: Easy forgot password functionality
- **Account Management**: Manage your profile and preferences

### 🎯 **Premium UI/UX**
- **Glassmorphism Design**: Modern frosted glass aesthetic throughout
- **Smooth Animations**: Delightful micro-interactions and transitions
- **Dark Mode**: Eye-friendly dark theme optimized for OLED displays
- **Responsive Layout**: Beautiful on any screen size

## 🛠️ Tech Stack

| Technology | Purpose |
|------------|---------|
| **Flutter** | Cross-platform mobile framework |
| **Dart** | Programming language |
| **Supabase** | Backend & Authentication |
| **Pexels API** | High-quality wallpaper source |
| **Hive** | Local storage for favorites |
| **Cached Network Image** | Efficient image caching |
| **Photo View** | Zoomable image preview |

## 📦 Dependencies

```yaml
dependencies:
  flutter: sdk
  http: ^1.1.0
  cached_network_image: ^3.4.1
  photo_view: ^0.15.0
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  path_provider: ^2.0.14
  fluttertoast: ^8.2.1
  video_player: ^2.10.0
  share_plus: ^10.1.4
  flutter_cache_manager: ^3.4.1
  wallpaper_manager_flutter: ^1.0.1
  permission_handler: ^11.3.1
  gal: ^2.3.0
  dio: ^5.7.0
  shared_preferences: ^2.3.5
  supabase_flutter: ^2.8.3
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (>=3.9.2)
- Dart SDK
- Android Studio / VS Code
- A Pexels API key ([Get one here](https://www.pexels.com/api/))
- Supabase project ([Create one here](https://supabase.com/))

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/RamanKumar00/kaalakirti.git
   cd kaalakirti
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure API Keys**
   
   Update the following in your code:
   - Pexels API key in `lib/home_screen.dart`
   - Supabase URL and Anon Key in `lib/main.dart`

4. **Run the app**
   ```bash
   flutter run
   ```

## 📁 Project Structure

```
lib/
├── main.dart              # App entry point & navigation
├── splash_screen.dart     # Animated splash screen
├── auth_screens.dart      # Login & Signup screens
├── auth_service.dart      # Supabase authentication service
├── home_screen.dart       # Main wallpaper browsing screen
├── wallpaper.dart         # Full-screen wallpaper view
├── settings_screen.dart   # App settings & preferences
├── services.dart          # Utility services
├── notification_service.dart # Daily notification handler
└── assets/
    └── app_icon.png       # App icon
```

## 🎨 Design Philosophy

Kalaakriti embraces modern design principles:

- **Glassmorphism**: Frosted glass effects with subtle transparency
- **Gradient Accents**: Beautiful purple-to-pink gradients throughout
- **Micro-Animations**: Smooth transitions that delight users
- **Minimalism**: Clean, uncluttered interface focused on content
- **Accessibility**: High contrast text for readability

## 🔮 Roadmap

- [ ] Video wallpaper support
- [ ] Custom collections
- [ ] Cloud sync for favorites
- [ ] Widget for quick wallpaper access
- [ ] AI-powered wallpaper recommendations
- [ ] Multiple language support

## 🤝 Contributing

Contributions are welcome! Feel free to:

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🙏 Acknowledgments

- [Pexels](https://www.pexels.com/) for providing the amazing wallpaper API
- [Supabase](https://supabase.com/) for backend infrastructure
- [Flutter](https://flutter.dev/) team for the incredible framework

---

<p align="center">
  Made with ❤️ by <a href="https://github.com/RamanKumar00">Raman Kumar</a>
</p>

<p align="center">
  ⭐ Star this repo if you find it helpful!
</p>
