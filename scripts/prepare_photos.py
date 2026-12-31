"""Prepares the photos of the gallery (docs/photo.md, UPD-05 and PRI-02).

For each photo it writes a web version and a thumbnail, without metadata. The originals are only read.

All the photos of one folder, for a new work:
    python scripts/prepare_photos.py folder ~/Pictures/Venice venice
The works chosen in a selection file, which also creates photo/works.json:
    python scripts/prepare_photos.py selection selection.json

The result is in photo/images/<work>/ and photo/images/<work>/thumbs/, as 001.jpg, 002.jpg...
An existing work is replaced only with --replace. Requires Pillow: pip install pillow
"""
import argparse
import io
import json
import re
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageCms, ImageOps

PHOTO = Path(__file__).resolve().parent.parent / "photo"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".tif", ".tiff"}
WEB_SIZE, WEB_QUALITY = 2000, 88        # pixels on the long side, JPEG quality
THUMB_SIZE, THUMB_QUALITY = 700, 80


def load(path: Path) -> Image.Image:
    """Opens a photo with the right orientation, in sRGB and without metadata."""
    with Image.open(path) as original:
        profile = original.info.get("icc_profile")
        image = ImageOps.exif_transpose(original)
        image.load()
    if profile:   # without the profile, the colours would change
        try:
            image = ImageCms.profileToProfile(
                image, ImageCms.ImageCmsProfile(io.BytesIO(profile)), ImageCms.createProfile("sRGB"), outputMode="RGB")
        except ImageCms.PyCMSError as error:
            print(f"  {path.name}: colour profile ignored ({error})", file=sys.stderr)
    image = image.convert("RGB")
    clean = Image.new("RGB", image.size)   # a new image has only the pixels (PRI-02)
    clean.paste(image)
    return clean


def save(image: Image.Image, target: Path, size: int, quality: int) -> None:
    """Saves a copy that fits in a square of the given size. A small photo is never enlarged."""
    copy = image.copy()
    copy.thumbnail((size, size), Image.Resampling.LANCZOS)
    copy.save(target, "JPEG", quality=quality, optimize=True, progressive=True)


def prepare(photos: list[Path], folder: str, replace: bool) -> list[str]:
    """Writes the photos of one work, in the given order. Returns the new file names."""
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", folder):
        sys.exit(f"Invalid folder name: {folder} (use lowercase letters, numbers and hyphens)")
    if not photos:
        sys.exit(f"{folder}: no photos")
    target = PHOTO / "images" / folder
    if target.exists() and not replace:
        sys.exit(f"{folder} already exists: use --replace to write it again")
    temporary = target.with_name(f"{folder}.tmp")   # the work is replaced only when it is complete
    shutil.rmtree(temporary, ignore_errors=True)
    (temporary / "thumbs").mkdir(parents=True)
    names = [f"{number:03}.jpg" for number in range(1, len(photos) + 1)]

    def write(photo: Path, name: str) -> None:
        image = load(photo)
        save(image, temporary / name, WEB_SIZE, WEB_QUALITY)
        save(image, temporary / "thumbs" / name, THUMB_SIZE, THUMB_QUALITY)

    with ThreadPoolExecutor(4) as pool:   # four photos at a time
        list(pool.map(write, photos, names))
    if target.exists():
        shutil.rmtree(target)
    temporary.rename(target)
    print(f"{folder}: {len(names)} photos")
    return names


def prepare_selection(file: Path, replace: bool) -> None:
    works = []
    for work in json.loads(file.read_text(encoding="utf-8")):
        names = prepare([Path(photo) for photo in work["photos"]], work["folder"], replace)
        entry = {"title": work["title"], "categories": work["categories"], "folder": work["folder"]}
        if work.get("cover") in work["photos"]:
            entry["cover"] = names[work["photos"].index(work["cover"])]
        works.append(entry)
    target = PHOTO / "works.json"
    if target.exists() and not replace:
        sys.exit("photo/works.json already exists: use --replace to write it again")
    target.write_text(json.dumps(works, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"photo/works.json: {len(works)} works")


def main() -> None:
    parser = argparse.ArgumentParser(description="Prepares the photos of the gallery.")
    parser.add_argument("--replace", action="store_true", help="write again the works that already exist")
    commands = parser.add_subparsers(dest="command", required=True)
    one = commands.add_parser("folder", help="all the photos of one folder")
    one.add_argument("source", type=Path)
    one.add_argument("work", help="name of the folder on the site, for example venice")
    many = commands.add_parser("selection", help="the works of a selection file")
    many.add_argument("file", type=Path)
    options = parser.parse_args()
    if options.command == "selection":
        prepare_selection(options.file, options.replace)
        return
    photos = sorted(path for path in options.source.expanduser().iterdir()
                    if path.suffix.lower() in EXTENSIONS and not path.name.startswith("."))
    prepare(photos, options.work, options.replace)
    print("Now add the work to photo/works.json")


if __name__ == "__main__":
    main()
