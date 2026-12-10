# Fantastic Media Compressor

macOS (13+) drag & drop image optimizer in Swift, in the spirit of ImageOptim.

Drop files or whole folders onto the window (or the Dock icon). Each image is recompressed,
the compressed file replaces the original, and the original goes to the Trash.
Resolution is never changed.

| Format | Encoder | Default quality |
|--------|---------|-----------------|
| JPEG   | JPEGli (`cjpegli`) | 90 |
| PNG    | `pngquant` | 80 |
| GIF    | `gifsicle --lossy` | 80 |
| Video (MP4/MOV/M4V) | H.265 / HEVC via AVFoundation + VideoToolbox (hardware on Apple Silicon) | constant quality 65 (HandBrake-like), AAC 160 kbps |

* Metadata (EXIF, XMP, ICC, IPTC; PNG text/eXIf/iCCP chunks) is copied from the original.
* If the result is not smaller, the original is left untouched.
* Sliders in the window change the qualities (saved between launches).

## Build

```bash
./scripts/build_cjpegli.sh   # builds JPEGli from libjxl sources
brew install pngquant gifsicle dylibbundler
./scripts/build_app.sh
open "build/Fantastic Media Compressor.app"
```
The script bundles the encoders into the app. For development, `swift run` also works
(encoders are then taken from Homebrew).

## Video

* Encoded to H.265 (HEVC), hardware-accelerated on M1 and newer. HDR (HLG/PQ) sources are kept 10-bit with their color tags.
* Adjustable in *Настройки*: constant quality or average bitrate, max height, audio AAC kbps or copy.
* Tags are preserved (QuickTime/iTunes metadata, GPS, camera make/model, creation date); file created/modified dates are kept.
* Resolution is not changed unless a max height is chosen.
