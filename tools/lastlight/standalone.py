"""Make a standalone Godot project without adding editor files to a Playdeck module."""
import argparse
import json
import pathlib
import zipfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
GAME = ROOT / "games" / "lastlight"


def main():
    version = json.loads((GAME / "game.json").read_text(encoding="utf-8"))["version"]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", nargs="?", default=f"LastLight-{version}.zip")
    args = parser.parse_args()
    project = (HERE / "project.godot.in").read_text(encoding="utf-8")
    with zipfile.ZipFile(args.output, "x", compression=zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("project.godot", project.replace("@VERSION@", version))
        for path in sorted(GAME.iterdir()):
            if path.suffix in {".tscn", ".gd", ".gdshader"} or path.name == "README.md":
                archive.write(path, path.name)
        archive.write(ROOT / "tests" / "lastlight.gd", "tests/lastlight.gd")
    print(args.output)


if __name__ == "__main__":
    main()
