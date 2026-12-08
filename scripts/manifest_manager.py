import json
import os
import pathlib

import yaml

index = pathlib.Path("index")

do_upgrades_into = not os.getenv("CI")
dirty = []


class IndexManager:
    def __init__(self) -> None:
        self.manifests_by_filename: dict[str, dict] = {}
        self.manifests_by_game: dict[str, dict] = {}
        self.files: list[pathlib.Path] = []

    def load_index(self) -> None:
        directory = index
        self.load_directory(directory)

    def load_directory(self, directory: pathlib.Path) -> None:
        for file in directory.iterdir():
            if file.is_dir():
                self.load_directory(file)
                continue
            if file.suffix not in (".json", ".yaml"):
                continue
            manifest = self.load_manifest(file)
            if not manifest:
                continue
            self.files.append(file)
            self.manifests_by_filename[file.stem] = manifest
            if game := manifest.get("game"):
                if game in self.manifests_by_game:
                    if "obsolete" in manifest.get("_filename", ""):
                        continue
                    if "obsolete" in self.manifests_by_game[game].get("_filename", ""):
                        self.manifests_by_game[game] = manifest
                        continue
                    a = self.manifests_by_game[game]
                    b = manifest
                    print(f"Warning: Duplicate game entry for {game}: {a['_filename']}; {b['_filename']}")
                    at = max([v["created_at"] for v in a.get("versions", {}).values()], default="")
                    bt = max([v["created_at"] for v in b.get("versions", {}).values()], default="")
                    if bt > at:
                        self.manifests_by_game[game] = b
                        if do_upgrades_into:
                            a["upgrades_into"] = os.path.basename(b["_filename"])
                            dirty.append((a["_filename"], a))
                        print(f"Picked {b['_filename']} as the latest for {game}")
                    else:
                        self.manifests_by_game[game] = a
                        if do_upgrades_into:
                            b["upgrades_into"] = os.path.basename(a["_filename"])
                            dirty.append((b["_filename"], b))
                        print(f"Picked {a['_filename']} as the latest for {game}")
                else:
                    self.manifests_by_game[game] = manifest

    def load_manifest(self, file_path: pathlib.Path, github_url: str = "", default_flags=None) -> dict:
        try:
            if (file_path := file_path.with_suffix(".json")).exists():
                manifest = json.loads(file_path.read_text())
            elif (file_path := file_path.with_suffix(".yaml")).exists():
                manifest = yaml.safe_load(file_path.read_text())
            elif github_url:
                manifest = {"game": "", "github": github_url, "_new": True}
                if default_flags:
                    manifest["flags"] = default_flags
            else:
                manifest = {}
            manifest["_filename"] = str(file_path.absolute())
            return manifest
        except json.decoder.JSONDecodeError as e:
            print(f"Failed to parse {file_path}: {e}")
            try:
                manifest = yaml.safe_load(file_path.read_text())
                manifest["_filename"] = str(file_path.absolute())
                print("- Successfully parsed as YAML")
                return manifest
            except yaml.YAMLError as e:
                print(f"Also failed to parse as YAML: {e}")
            raise


index_manager = IndexManager()
index_manager.load_index()


def load_manifest(file_path: pathlib.Path, github_url: str = "", default_flags=None) -> dict:
    if index_manager.manifests_by_filename.get(file_path.stem):
        return index_manager.manifests_by_filename[file_path.stem]
    return index_manager.load_manifest(file_path, github_url, default_flags)


def save_manifest(world: pathlib.Path | None, manifest: dict) -> None:
    _manifest = manifest.copy()
    path = _manifest.pop("_filename", None)
    _manifest.pop("_new", None)
    if path:
        world = pathlib.Path(path)
    elif world is None:
        raise ValueError("World path must be specified for saving the manifest")
    else:
        manifest["_filename"] = str(world.absolute())

    if "upgrades_into" in manifest and world.parent.absolute() == index.absolute():
        world.unlink()
        world = pathlib.Path(index.absolute(), "obsolete", world.name)

    should_be_yaml = len(manifest.get("versions", [])) == 0
    if should_be_yaml:
        write_yaml_file(world.with_suffix(".yaml"), _manifest)
    else:
        write_json_file(world.with_suffix(".json"), _manifest)


def write_json_file(file_path: pathlib.Path, data: dict) -> None:
    yaml_path = file_path.with_suffix(".yaml")
    if yaml_path.exists():
        yaml_path.unlink()
    file_path.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")


def write_yaml_file(file_path: pathlib.Path, data: dict) -> None:
    json_path = file_path.with_suffix(".json")
    if json_path.exists():
        json_path.unlink()
    for key, value in list(data.items()):
        if isinstance(value, tuple) and hasattr(value, "_fields"):
            # Convert namedtuples into normal lists
            data[key] = list(value)
    file_path.write_text(yaml.safe_dump(data, sort_keys=True))


for path, manifest in dirty:
    save_manifest(path, manifest)
dirty.clear()
