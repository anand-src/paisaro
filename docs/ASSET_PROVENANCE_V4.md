# Paisaro shipping asset provenance

- Official identity source: user-supplied rupee-and-leaf reference, `C:/Users/anand/Pictures/Screenshots/Screenshot 2026-11-25 213437.png`. The incumbent V3 prepared logo/icon assets were retained for V4; no replacement logo was generated.
- `assets/brand/logo.png`: existing prepared Paisaro brand image; displayed with `BoxFit.contain` to preserve proportions.
- `assets/brand/icon_master.png` and `assets/brand/play_store_icon.png`: existing prepared Paisaro icon assets from the supplied identity. Android launcher/adaptive/monochrome/splash resources are retained from the V3 branding work.
- `assets/fonts/Manrope.ttf` and `assets/fonts/NotoSansDevanagari.ttf`: existing bundled font files with their adjacent OFL notices. No runtime font requests.
- Material outline icons: bundled Flutter Material icon font, tree-shaken at build; no network icon provider or competitor icon assets.
- Supplied Mobbin and transaction screenshots: research-only inputs, not production assets. Native before/after screenshots live under `docs/screenshots/` and are test evidence, not bundled app UI.
- No AI-generated shipping image was created for this V4 upgrade. No prompt provenance is implied for retained user-sourced identity assets.

This inventory records provenance without re-encoding existing brand PNGs or claiming that their pixels were newly authored in V4.
