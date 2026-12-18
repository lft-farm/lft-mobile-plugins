"""List Android icon resources and export their bitmaps for local visual review."""
import argparse
import re
import subprocess
import zipfile
from pathlib import Path


def collect(manifest, table, xmltree):
    refs = set(re.findall(r":(?:roundIcon|icon)(?:\(.*?\))?=@(0x[\da-fA-F]+)", manifest))
    if not refs:
        raise ValueError("No icon references found. Inspect the merged manifest manually.")
    blocks = re.split(r"(?m)^\s*resource (0x[\da-fA-F]+)\s+", table)
    resources = dict(zip(blocks[1::2], blocks[2::2]))
    visited = set()
    files = {}
    while refs:
        key = refs.pop()
        if key in visited:
            continue
        visited.add(key)
        if key not in resources:
            raise ValueError(f"Unresolved resource {key}. Check split APKs and framework references.")
        block = resources[key]
        refs.update(re.findall(r"@(0x[\da-fA-F]+)", block))
        for file in re.findall(r"\(file\) (res/\S+)", block):
            if file in files:
                continue
            files[file] = block.splitlines()[0]
            if file.endswith(".xml"):
                refs.update(re.findall(r"@(0x[\da-fA-F]+)", xmltree(file)))
    if not files:
        raise ValueError("No icon files resolved. Check resources manually.")
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("output", type=Path, help="New directory for reports and images")
    parser.add_argument("--reject", type=Path, action="append", default=[],
                        help="Known placeholder bitmap for exact pixel comparison (requires Pillow)")
    args = parser.parse_args()

    def dump(*flags):
        return subprocess.check_output(["aapt2", "dump", *flags, args.apk], text=True)

    def xmltree(name):
        return dump("xmltree", "--file", name)

    manifest = xmltree("AndroidManifest.xml")
    files = collect(manifest, dump("resources"), xmltree)
    args.output.mkdir(parents=True, exist_ok=False)
    placeholders = set()
    if args.reject:
        from PIL import Image

        def pixels(path):
            with Image.open(path) as image:
                return image.size, image.convert("RGBA").tobytes()

        placeholders = {pixels(path) for path in args.reject}

    found = []
    with zipfile.ZipFile(args.apk) as archive:
        for i, (file, resource) in enumerate(sorted(files.items())):
            path = args.output / f"{i:03d}-{Path(file).name}"
            print(resource, file, "->", path.name)
            if file.endswith(".xml"):
                path.with_suffix(".txt").write_text(xmltree(file), encoding="utf-8")
            else:
                path.write_bytes(archive.read(file))
                if placeholders and pixels(path) in placeholders:
                    found.append(file)
    if found:
        raise SystemExit("Known placeholder found: " + ", ".join(found))
    print("Inspect the extracted artwork and installed launcher. Extraction alone is not approval.")


if __name__ == "__main__":
    main()
