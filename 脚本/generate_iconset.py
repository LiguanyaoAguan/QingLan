from pathlib import Path

from PIL import Image


PROJECT_DIR = Path(__file__).resolve().parent.parent
SOURCE_PATH = PROJECT_DIR / "Resources" / "AppIcon" / "AppIconTransparent.png"
ICONSET_DIR = PROJECT_DIR / "Resources" / "AppIcon" / "AppIcon.iconset"

ICON_SIZES = {
    "icon_16x16.png": 16,
    "icon_16x16@2x.png": 32,
    "icon_32x32.png": 32,
    "icon_32x32@2x.png": 64,
    "icon_128x128.png": 128,
    "icon_128x128@2x.png": 256,
    "icon_256x256.png": 256,
    "icon_256x256@2x.png": 512,
    "icon_512x512.png": 512,
    "icon_512x512@2x.png": 1024,
}


def main() -> None:
    ICONSET_DIR.mkdir(parents=True, exist_ok=True)
    source = Image.open(SOURCE_PATH).convert("RGBA")
    for filename, size in ICON_SIZES.items():
        resized = source.resize((size, size), Image.Resampling.LANCZOS)
        resized.save(ICONSET_DIR / filename, format="PNG", optimize=True)


if __name__ == "__main__":
    main()
