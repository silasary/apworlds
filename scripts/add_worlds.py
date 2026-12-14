import argparse
import csv
import json
import os
import pathlib
import re
from time import sleep
from typing import NamedTuple

import gspread
import manifest_manager
import openpyxl
import requests
from common import filtered_url, get_or_add_github_repo, update_index_from_github
from manifest_manager import index_manager
from worlds.apworld_manager.world_manager import RepositoryManager

REPO_REGEX = re.compile(
    r"""
    (https://
    (?:
    github\.com|
    codeberg\.org)
    /[a-zA-Z0-9_\-\.]+/[a-zA-Z0-9_\-\.]+)
""",
    re.VERBOSE | re.IGNORECASE,
)


class TextWithHyperlink(NamedTuple):
    text: str
    hyperlink: str


if os.path.exists("queue.txt"):
    with open("queue.txt") as f:
        queue = [line.strip() for line in set(f.readlines()) if line.strip()]
else:
    queue = []

parser = argparse.ArgumentParser(description="Add worlds to the index")
parser.add_argument("--dark", default=False, action="store_true", help="Add worlds as After Dark")
parser.add_argument("--unready", default=False, action="store_true", help="Add worlds as Unready")
parser.add_argument("--ready", default=False, action="store_true", help="Unflag things as Unready")
parser.add_argument("--scan-forks", default=False, action="store_true", help="Scan forks for worlds")
parser.add_argument("--spreadsheet", default=False, action="store_true", help="Add worlds from the spreadsheet")
parser.add_argument("--awesomes-spreadsheet", default=False, action="store_true", help="Add worlds from the spreadsheet")
parser.add_argument("--allow-uppercase", default=False, action="store_true", help="Allow uppercase letters in filenames")
parser.add_argument("--scan-file", default=None, help="Scan a file for repo URLs to add to the index")
parser.add_argument("url", nargs="*", help="URL to add to the index")
args = parser.parse_args()
if args.url:
    queue.extend(args.url)

failed: list[str] = []
ad_games: list[str] = []

if args.scan_forks:
    parents = ["https://github.com/ArchipelagoMW/Archipelago"]
    while parents:
        parent = parents.pop(0)
        repo = get_or_add_github_repo(parent)

        page = 1
        try:
            forks = repo.fetch(repo.url + "/forks?per_page=100&page=" + str(page))
            while forks:
                for fork in forks:
                    if fork.get("status") == 404:
                        continue

                    queue.append(fork["html_url"])
                    if fork["html_url"] not in parents:
                        parents.append(fork["html_url"])
                page += 1
                forks = repo.fetch(repo.url + "/forks?per_page=100&page=" + str(page))
        except ConnectionError as e:
            print(f"Failed to fetch forks for {parent}: {e}")

spreadsheet = None
tabs = [0]
if args.spreadsheet:
    tabs = [58422002, 857819707]
    spreadsheet = "1iuzDTOAvdoNe8Ne8i461qGNucg5OuEoF-Ikqs8aUQZw"
elif args.awesomes_spreadsheet:
    # A sheet with a lot more games, but a much lower bar for inclusion.  Many worlds that are probably not playable enough to be discoverable
    spreadsheet = "11rQWNdF4dAuVq-bfsECvZnONyJujcp5O6Q_2Strish0"


def fetch_spreadsheet_rows_api(spreadsheet: str, tabs: list[int]) -> list[dict[str, str]]:
    API_KEY = os.getenv("SHEETS_API_KEY")
    if not API_KEY:
        print("No API key found for Google Sheets API")
        return []
    gc = gspread.api_key(API_KEY)

    sheet = gc.open_by_key(spreadsheet)

    all_rows: list[dict[str, str]] = []
    for ws in sheet.worksheets():
        if ws.id in tabs:
            rows = ws.get()

            while rows[0][0] != "Game":
                rows.pop(0)

            return []
            # still WIP

            parsed = csv.DictReader(rows)
            all_rows.extend(parsed)
    return all_rows


def fetch_spreadsheet_rows_csv(spreadsheet: str, tabs: list[int]) -> list[dict[str, str]]:
    all_rows: list[dict[str, str]] = []
    for gid in tabs:
        SPREADSHEET_URL = f"https://docs.google.com/spreadsheets/d/{spreadsheet}/export?gid={gid}&format=csv"
        response = requests.get(SPREADSHEET_URL)
        response.raise_for_status()
        rows = response.text.splitlines()
        while rows[0].split(",")[0] != "Game":
            rows.pop(0)
        parsed = csv.DictReader(rows)
        all_rows.extend(parsed)
    return all_rows


def fetch_spreadsheet_rows_xlsx(spreadsheet: str, tabs: list[int]) -> list[dict[str, str]]:
    all_rows: list[dict[str, str]] = []
    for gid in tabs:
        SPREADSHEET_URL = f"https://docs.google.com/spreadsheets/d/{spreadsheet}/export?gid={gid}&format=xlsx"
        response = requests.get(SPREADSHEET_URL)
        response.raise_for_status()
        with open("temp.xlsx", "wb") as f:
            f.write(response.content)

        wb = openpyxl.load_workbook("temp.xlsx")
        sheet = wb.worksheets[0]
        rows = list(sheet.rows)
        while rows[0][0].value != "Game":
            rows.pop(0)
        headers = [c.value for c in rows[0]]
        rows.pop(0)
        parsed = [{headers[i]: TextWithHyperlink(text=c.value, hyperlink=c.hyperlink.target) if c.hyperlink else c.value for i, c in enumerate(row)} for row in rows]
        all_rows.extend(parsed)
    return all_rows


games_without_links = set()
game_info = {}
if spreadsheet:

    def extract_apworld_link(row: dict[str, str]) -> str | None:
        where_to_find = row.get("Links & Downloads", "")
        if not where_to_find:
            where_to_find = row.get("APWorld Link", "")
        if not where_to_find:
            where_to_find = row.get("Where can you get the APWorld and Client?", "")
        if not where_to_find:
            where_to_find = row.get("Where can you get the APWorld or program?", "")
        if isinstance(where_to_find, TextWithHyperlink):
            where_to_find = where_to_find.hyperlink
        if where_to_find:
            return where_to_find.strip()
        return ""

    all_rows = fetch_spreadsheet_rows_xlsx(spreadsheet, tabs)
    if not all_rows:
        print("Failed to fetch spreadsheet with API, falling back to csv download")
        all_rows = fetch_spreadsheet_rows_csv(spreadsheet, tabs)

    for row in all_rows:
        if isinstance(row.get("Game", ""), float):
            # 2048
            row["Game"] = str(int(row["Game"]))
        elif row["Game"] is None:
            continue
        if wheretofind := extract_apworld_link(row):
            repolinks = REPO_REGEX.findall(wheretofind)
            for link in repolinks:
                queue.append(link + f"[{row['Game'].strip()}]")
            if not repolinks:
                games_without_links.add(row["Game"].strip())

            # queue.extend(repolinks)

        if row.get("18+ / Unrated", False) or row.get("Playable in", "").lower() == "after dark":
            ad_games.append(row["Game"].strip())
        game_info[row["Game"].strip()] = row

if args.scan_file:
    print(f"Scanning {args.scan_file} for repo URLs")
    with open(args.scan_file) as f:
        text = f.read()
        matches = REPO_REGEX.findall(text)
        if matches:
            for match in matches:
                queue.append(match)
                print(f"Found {match} in {args.scan_file}")
        if "- [X] This world is AD" in text:
            args.dark = True
    if not queue:
        print(f"No repo URLs found in {args.scan_file}")
        print(f"Full text of {args.scan_file}:\n```\n{text}\n```")

if not queue:
    with open("queue.txt", "w") as f:
        f.write("")


def save():
    with open("queue.txt", "w") as f:
        f.write("\n".join(queue))
    if failed:
        with open("failed.txt", "w") as f:
            f.write("\n".join(failed))


sheet_to_manifest_mapping = {
    "Setup Guides": ("setup_guide_url", True),
    "Disclosures": ("sheet_disclosure", False),
    "Stability": ("sheet_stability", False),
}

spreadsheet_aliases = {}
with open("scripts/spreadsheet_aliases.json") as f:
    data = json.load(f)
    if data and "aliases" in data:
        spreadsheet_aliases = data["aliases"]
num_aliases = len(spreadsheet_aliases)


def update_manifest_with_sheet_data(manifest: dict) -> None:
    info = game_info.get(manifest.get("game"))
    if info:
        modified = False
        for sheet_field, (manifest_field, flatten) in sheet_to_manifest_mapping.items():
            if sheet_field not in info:
                continue
            value = info[sheet_field]
            if flatten and isinstance(value, TextWithHyperlink):
                value = value.hyperlink

            if sheet_field in info and manifest.get(manifest_field) != value:
                manifest[manifest_field] = value
                modified = True
        if modified:
            manifest_manager.save_manifest(world=None, manifest=manifest)


default_flags = {}
if args.dark:
    default_flags["after_dark"] = True
if args.unready:
    default_flags["unready"] = True
added_worlds = []

queue = list(set(queue))
for url in queue.copy():
    if not url:
        queue.remove(url)
        continue
    repositories = RepositoryManager()
    github = url.strip()
    github = github.split("/releases", 1)[0]
    game_name_filter = None
    if m := filtered_url.match(github):
        github_url, game_name_filter = m.groups()
        manifest = index_manager.manifests_by_game.get(game_name_filter)
        if not manifest and game_name_filter in spreadsheet_aliases:
            manifest = index_manager.manifests_by_game.get(spreadsheet_aliases[game_name_filter])
        if not manifest:
            found = False
        elif isinstance(manifest_url := manifest.get("github"), str) and manifest_url == github_url:  # noqa: SIM114
            found = True
        elif isinstance(manifest_url, list) and github_url in manifest_url:
            found = True
        else:
            found = False

        if manifest and found:
            print(f"Skipping {github_url} because it is already in the index for {game_name_filter}")
            queue.remove(url)
            update_manifest_with_sheet_data(manifest)
            continue

    manifests = update_index_from_github(None, {}, github_url=github, default_flags=default_flags)
    for world, manifest in manifests.items():
        # if not args.allow_uppercase and not world.islower():
        #     print(f"Skipping {world} due to uppercase letters in filename")
        #     continue
        print(f"Added {world} from {github}")
        added_worlds.append(manifest.get("game", world) or "")
        if manifest.get("game") in ad_games and "after_dark" not in manifest.setdefault("flags", []):
            manifest["flags"].append("after_dark")
            manifest_manager.save_manifest(world=pathlib.Path("index", world + ".json"), manifest=manifest)
        if args.ready and "unready" in manifest.get("flags", []):
            manifest["flags"].remove("unready")
            manifest_manager.save_manifest(world=pathlib.Path("index", world + ".json"), manifest=manifest)
        update_manifest_with_sheet_data(manifest)
    if not manifests:
        failed.append(github)
    if game_name_filter and len(manifests) == 1 and (manifest := next(iter(manifests.values()))) and manifest.get("game") and manifest.get("game") != game_name_filter:
        print(f"Spreadsheet mismatch: \"{game_name_filter}\": \"{manifest.get('game')}\"")
        spreadsheet_aliases.setdefault(game_name_filter, manifest.get("game"))

    print(f"Finished {github}")
    queue.remove(url)
    save()
    sleep(2)

for world in index_manager.files:
    if world.is_dir():
        pass
    else:
        manifest = manifest_manager.load_manifest(world)
        if not manifest:
            print(f"Failed to load manifest for {world}")
            continue
        if manifest.get("game") in games_without_links:
            games_without_links.remove(manifest["game"])
            if args.ready and "unready" in manifest.get("flags", []):
                manifest["flags"].remove("unready")

for game in games_without_links:
    print(f"{game} is in the spreadsheet, but was not found in the index and did not have a link to a repo")

all_names = ",".join(added_worlds)
print(f"Added worlds: {all_names}")
if os.environ.get("GITHUB_OUTPUT"):
    with open(os.environ["GITHUB_OUTPUT"], "a") as f:
        f.write(f"ADDED_WORLDS={all_names}\n")

if len(spreadsheet_aliases) != num_aliases:
    with open("scripts/spreadsheet_aliases.json", "w") as f:
        json.dump({"aliases": spreadsheet_aliases}, f, indent=2, sort_keys=True)
