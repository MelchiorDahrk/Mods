"""Build the three standalone Nexus ZIPs from the mod's data files."""

from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "00 Core"
MWSE = ROOT / "01 MWSE"
OPENMW = ROOT / "01 OpenMW"
XBOX_UI = ROOT / "02 Original XBOX UI Recreated (OpenMW)"
PACKAGES = {
    "MWSE": (CORE, MWSE),
    "OpenMW": (CORE, OPENMW),
    "XBOX UI Recreated (OpenMW)": (CORE, OPENMW, XBOX_UI),
}


def package_files(components):
    names = set()
    for component in components:
        files = sorted(path for path in component.rglob("*") if path.is_file())
        if not files:
            raise FileNotFoundError(f"No package files found in {component}")
        for path in files:
            name = path.relative_to(component).as_posix()
            if name.casefold() in names:
                raise ValueError(f"Duplicate archive path: {name} from {component}")
            names.add(name.casefold())
            yield path, name


def main():
    output = ROOT / "dist"
    output.mkdir(exist_ok=True)
    # Build every archive before replacing the previous release files.
    archives = {}
    try:
        for variant, components in PACKAGES.items():
            destination = output / f"Official Xbox Achievements - {variant}.zip"
            with NamedTemporaryFile(dir=output, suffix=".tmp", delete=False) as staging:
                archives[destination] = Path(staging.name)
                with ZipFile(staging, "w", compression=ZIP_DEFLATED) as package:
                    for path, name in package_files(components):
                        package.write(path, name)
        for destination, archive in archives.items():
            archive.replace(destination)
            print(destination)
    finally:
        for archive in archives.values():
            archive.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
