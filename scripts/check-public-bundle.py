"""Audit the signed app or its ZIP without loading any user's Application Support folder."""
import hashlib
from pathlib import Path, PurePosixPath
import sys
import zipfile

RESOURCES = "Contents/Resources/TinyMe_TinyMe.bundle/Contents/Resources/StudioResources/"
APP_FILES = {
    "Contents/_CodeSignature/CodeResources",
    "Contents/Info.plist",
    "Contents/MacOS/TinyMe",
    "Contents/Resources/TinyMe.icns",
    "Contents/Resources/TinyMe_TinyMe.bundle/Contents/Info.plist",
}


def expected_resources():
    # The manifest is reviewed in version control. Never derive it from the build being checked.
    manifest = Path(__file__).with_name("public-resources.sha256")
    items = {}
    for entry in manifest.read_text().splitlines():
        digest, name = entry.split("  ", 1)
        if PurePosixPath(name).name != name or not name or len(digest) != 64:
            raise ValueError("Invalid public resource entry")
        items[RESOURCES + name] = digest
    return items


def audit(app):
    hashes = expected_resources()
    expected = APP_FILES.union(hashes)
    directories = {str(parent) for name in expected for parent in PurePosixPath(name).parents}
    seen = set()

    def check(name, is_dir, symlink, read):
        if symlink or name in seen or name not in (directories if is_dir else expected):
            raise ValueError(f"Unexpected entry in public app: {name}")
        if not is_dir:
            seen.add(name)
        if name in hashes and hashlib.sha256(read()).hexdigest() != hashes[name]:
            raise ValueError(f"Unreviewed change to public asset: {name}")

    if app.is_dir():
        for path in app.rglob("*"):
            check(path.relative_to(app).as_posix(), path.is_dir(), path.is_symlink(), path.read_bytes)
    else:
        with zipfile.ZipFile(app) as archive:
            for entry in archive.infolist():
                path = PurePosixPath(entry.filename)
                if not path.parts or path.parts[0] != "TinyMe.app" or ".." in path.parts:
                    raise ValueError(f"Unexpected entry in public archive: {path}")
                link = (entry.external_attr >> 16) & 0o170000 == 0o120000
                check(str(path.relative_to("TinyMe.app")), entry.is_dir(), link, lambda: archive.read(entry))
    if expected - seen:
        raise ValueError(f"Missing public files: {sorted(expected - seen)}")
    print(f"Privacy check passed for {app.name}: {len(hashes)} verified resources, {len(seen)} files total.")


if __name__ == "__main__":
    for target in sys.argv[1:]:
        audit(Path(target))
    if len(sys.argv) == 1:
        raise SystemExit("Specify TinyMe.app or TinyMe-macOS.zip")
