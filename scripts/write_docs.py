import argparse
import glob
import os
import pathlib
import sys
import zipfile
from collections.abc import Iterable
from pathlib import Path
from typing import Any

import common
import frontmatter
import langcodes
import pystache
import requests
from BaseClasses import Tutorial
from common import construct_metadata_release, parse_version
from manifest_manager import load_manifest, save_manifest
from werkzeug.utils import secure_filename

with open("templates/downloads_template.mustache") as f:
    downloads_template = f.read()
with open("templates/index_template.mustache") as f:
    index_template = f.read()


def write_docs(world_stem: str, versions: list[dict[str, Any]], manifest: dict[str, Any], force: bool) -> None:
    if manifest.get("upgrades_into"):
        return

    versions = [v for v in versions if not v.get("ignore", False)]
    if not versions:
        return
    lower_stem = world_stem.lower()
    os.makedirs(f"docs/{lower_stem}", exist_ok=True)

    updated = write_downloads(world_stem, versions, manifest, lower_stem)
    if not updated and not force:
        return

    filenames = copy_documentation(world_stem, versions, manifest, lower_stem)
    print(f"Copied {len(filenames)} documentation files for {world_stem}: {', '.join(filenames)}")

    all_files = glob.glob("**", root_dir=f"docs/{lower_stem}/", recursive=True)
    expected_filenames = set(filenames) | {"downloads.md", "index.md"}
    for filepath in all_files:
        filename = filepath
        if os.path.isdir(os.path.join(f"docs/{lower_stem}/", filepath)):
            continue
        if filename not in expected_filenames:
            os.remove(os.path.join(f"docs/{lower_stem}/", filepath))
            print(f"Removed outdated documentation file: {filepath}")

    pages = [Path(f).stem for f in filenames if f.endswith(".md")]

    def langfile(file_stem: str, front: bool) -> dict[str, str]:
        lang = langcodes.Language.get(file_stem.split("_")[0 if front else 1]).display_name()
        return {"file": file_stem, "lang": lang}

    def stem(file: str) -> str:
        return Path(file).stem

    def unpack_tutorial(t: list) -> Tutorial | None:
        length = len(t)
        missing = len(Tutorial._fields) - length
        if missing > 0:
            return None
        return Tutorial(*t)

    tutorials = [unpack_tutorial(t) for t in manifest.get("tutorials", [])]
    tutorials = [t for t in tutorials if t is not None]
    tutorial_files = {stem(t.file_name) for t in tutorials}
    setup_guides = [langfile(f, False) for f in pages if f.startswith("setup_") if f not in tutorial_files]

    def is_game_info(file: str) -> bool:
        game = manifest.get("game", "") or world_stem
        return file.endswith((f"_{game}", f"_{secure_filename(game)}"))

    game_infos = [langfile(f, True) for f in pages if is_game_info(f)]

    other_files = sorted(set(pages) - {i["file"] for i in setup_guides} - {i["file"] for i in game_infos} - tutorial_files - {"en_Manual_UltimateMarvelVsCapcom3_ManualTeam"})

    collated_tutorials = {}
    for tutorial in tutorials:
        current_tutorial = collated_tutorials.setdefault(tutorial.tutorial_name, {"tutorial_name": tutorial.tutorial_name, "description": tutorial.description, "files": {}})
        current_tutorial["files"][secure_filename(tutorial.file_name).rsplit(".", 1)[0]] = {
            "filename": secure_filename(tutorial.file_name).rsplit(".", 1)[0],
            "authors": ", ".join(tutorial.authors),
            "language": tutorial.language,
        }
        current_tutorial["filelist"] = list(current_tutorial["files"].values())

    index_output = pystache.render(
        index_template,
        {
            "world_stem": world_stem,
            "latest_version": versions[0],
            "game": manifest.get("game", world_stem),
            "manifest": manifest,
            "tutorials": list(collated_tutorials.values()),
            "has_tutorials": len(collated_tutorials) > 0,
            "setup_guides": setup_guides,
            "has_setup_guides": len(setup_guides) > 0,
            "game_info": game_infos,
            "other_files": other_files,
            "has_other_files": len(other_files) > 0,
        },
    )
    index_md_path = f"docs/{lower_stem}/index.md"
    with open(index_md_path, "w", encoding="utf-8") as f:
        f.write(index_output)


def copy_documentation(world_stem: str, versions: list[dict[str, Any]], manifest: dict[str, Any], lower_stem: str) -> list[str]:
    release = construct_metadata_release(world_stem, manifest, versions[0])
    try:
        path = common.repositories.download_remote_world(release, False)
    except requests.exceptions.HTTPError as e:
        if e.response.status_code == 404:
            del manifest["versions"][versions[0]["tag"]]
            save_manifest(Path("index") / f"{world_stem}.json", manifest)
            return []
        print(f"Failed to download {world_stem} for documentation: {e}")
        return []
    filenames = []
    with zipfile.ZipFile(path, "r") as zf:
        directories = [f for f in zipfile.Path(zf).iterdir() if f.is_dir()]
        if not directories:
            print(f"No directories found in zip for {world_stem}")
            return []
        directories = [f for f in directories[0].iterdir() if f.is_dir()]
        docs = next((d for d in directories if d.stem == "docs"), None)
        if docs:
            filenames = copy_doc_files(lower_stem, docs.iterdir())
    return filenames


def copy_doc_files(lower_stem: str, files: Iterable[pathlib.Path | zipfile.Path]) -> list[str]:
    filenames = []
    for doc in files:
        doc_name = secure_filename(doc.name)
        doc_path = f"docs/{lower_stem}/{doc_name}"
        if doc.is_dir():
            os.makedirs(doc_path, exist_ok=True)
            subdir_filenames = copy_doc_files(f"{lower_stem}/{doc.stem}", doc.iterdir())
            filenames.extend([f"{doc.stem}/{subfile}" for subfile in subdir_filenames])
            continue
        filenames.append(doc_name)
        if os.path.exists(doc_path):
            with open(doc_path, "rb") as bf:
                existing = bf.read()
        else:
            existing = None
        if doc.suffix == ".md":
            copy_file_md(doc_path, existing, doc)
        else:
            copy_file_bin(doc_path, existing, doc)
    return filenames


def copy_file_md(doc_path: str, existing: bytes | None, doc: pathlib.Path | zipfile.Path):
    """
    Copy a markdown file, stripping frontmatter
    """
    with doc.open("r", encoding="utf-8", errors="ignore") as f:
        new_content = frontmatter.load(f).content.encode("utf-8")
    if existing == new_content:
        return
    with open(doc_path, "wb") as f:
        f.write(new_content)


def copy_file_bin(doc_path: str, existing: bytes | None, doc: pathlib.Path | zipfile.Path):
    """
    Copy a binary file
    """
    with doc.open("rb") as bf:
        new_content = bf.read()
    if existing == new_content:
        return
    with open(doc_path, "wb") as bf:
        bf.write(new_content)


def write_downloads(world_stem: str, versions: list[dict[str, Any]], manifest: dict[str, Any], lower_stem: str) -> bool:
    output = pystache.render(
        downloads_template,
        {
            "world_stem": world_stem,
            "latest_version": versions[0],
            "game": manifest.get("game", world_stem),
            "manifest": manifest,
            "versions": versions,
        },
    )
    downloads_md_path = f"docs/{lower_stem}/downloads.md"
    if os.path.exists(downloads_md_path):
        with open(downloads_md_path, "r", encoding="utf-8") as f:
            existing = f.read()
    else:
        existing = None
    if existing == output:
        return False
    with open(downloads_md_path, "w", encoding="utf-8") as f:
        f.write(output)
    print(f"Wrote docs/{lower_stem}/downloads.md")
    return True


def run_for_world(world_stem: str) -> None:
    manifest_path = Path("index") / f"{world_stem}.json"
    if not manifest_path.exists():
        print(f"Manifest for world {world_stem} does not exist.")
        sys.exit(1)
    manifest = load_manifest(manifest_path)
    versions = list(manifest.get("versions", {}).values())
    versions.sort(key=lambda v: parse_version(v.get("world_version", "0.0.0")), reverse=True)
    write_docs(world_stem, versions, manifest, True)


if __name__ == "__main__":
    argparser = argparse.ArgumentParser(description="Write documentation files for worlds.")
    argparser.add_argument("world", type=str, nargs="?", help="The stem of the world to write documentation for")

    args = argparser.parse_args()
    if args.world:
        run_for_world(args.world)
    else:
        files = list(pathlib.Path("index").iterdir())
        files.sort(key=lambda x: x.stem.lower())
        for world in files:
            if not world.is_file():
                continue
            if world.suffix != ".json":
                continue
            run_for_world(world.stem)
