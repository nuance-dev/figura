# Figura - A Free MacOS (14+) Native Background Remover

> New: [**Muestro**](https://github.com/nuance-dev/muestro) opens any file, on Mac, Windows, Linux and in the [browser](https://nuance-dev.github.io/muestro/desk/). Free and open source.

![image](https://github.com/user-attachments/assets/dc2dc142-ef86-4655-9034-2cb1e52db842)


A sleek, free native macOS app that removes backgrounds from images with a minimal interface and modern design. It's fast!

Note: This app wraps macOS's own native background removing functionality, and it requires macOS version 14+

## Features
- **One-Click Background Removal**: Instantly remove backgrounds from any image
- **Multiple Input Methods**: Drag & drop, paste (⌘V), or click to upload
- **Native Performance**: Built with SwiftUI and Vision framework for optimal processing
- **Dark and Light modes**: Because we care about your eyes
  

https://github.com/user-attachments/assets/2599e483-8a5e-4147-8a81-c647a6e9f1cb



## Review and export

Open an image (⌘O), drop it anywhere in the window, or paste (⌘V). Apple Vision
processes the image on your Mac. The separate update checker contacts GitHub for
release information. Cancelling a replacement keeps the last successful cutout.

- Press ⌘1 for **Cutout**, ⌘2 for **Compare**, ⌘3 for **Original** or ⌘4 for **Mask**.
- In Compare, drag the divider or focus it and use the arrow keys. The original is
  on the left. In Mask, white shows visible pixels and gray shows partial transparency.
- Use the background swatches to check edges. Choose 100% or 200% and scroll to pan.
- Copy (⌘C) and Export PNG (⌘S) always use the full-size transparent result.
  Preview backgrounds, zoom and the comparison divider never appear in the PNG.
  Choose a new filename when exporting. Existing files are preserved.
- Clear (⌘⌫) returns to the drop target. The original file stays on disk.

### Local checks

With Swift 6, run the review checks from the repository root. On macOS 14 or
later with Xcode 16 or later, also run the PNG checks, the synthetic Vision and cancellation test, and an unsigned build.

```sh
checks=$(mktemp -d)
swiftc Figura/Resources/Review.swift Tests/ReviewChecks.swift -o "$checks/review" && "$checks/review"
# macOS only
swiftc -target "$(uname -m)-apple-macosx14.0" Figura/Resources/CutoutEngine.swift Tests/PNGChecks.swift -o "$checks/png" && "$checks/png"
swiftc -target "$(uname -m)-apple-macosx14.0" Figura/Resources/{Review,CutoutEngine,Editor}.swift Tests/VisionChecks.swift -o "$checks/vision" && "$checks/vision"
xcodebuild -project Figura.xcodeproj -scheme Figura -configuration Debug CODE_SIGNING_ALLOWED=NO build
# Optional native view captures in a logged-in Mac session, using synthetic pixels
swiftc -target "$(uname -m)-apple-macosx14.0" Figura/Resources/{Review,CutoutEngine,Editor}.swift \
  Figura/Views/{ContentView,DropZoneView,LoaderView,ReviewCanvas}.swift Tests/Capture.swift \
  -o "$checks/capture" && "$checks/capture" "$checks/images"
```

For a manual pass, try a rotated phone photo, an image with partial transparency,
a file without a clear subject and a non-image file. Check cancellation, rapid
replacement, keyboard access in two windows, and export while viewing the mask.

## 💻 Get it

Download from the [releases](https://github.com/nuance-dev/Figura/releases/) page.

## 🥑 Fun facts?
- v1 was made with Claude Sonnet 3.5 in under 4 hours
- Yes, I love cats

![Screenshot 2024-10-25 at 1 11 45 AM](https://github.com/user-attachments/assets/7d90b952-8049-4036-8761-285df0164985)

## 🤝 Contributing
We welcome contributions! Here's how you can help:

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

Please ensure your PR:
- Follows the existing code style
- Includes appropriate tests
- Updates documentation as needed

## 📝 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🔗 Links
- Website: [Nuance](https://nuanc.me)
- Report issues: [GitHub Issues](https://github.com/nuance-dev/Figura/issues)
- Follow updates: [@Nuanced](https://twitter.com/Nuancedev)
