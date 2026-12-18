# Working on WhatsThisFor

Run commands from the repository root. The Lua files in WhatsThisFor are the addon. Edit the importer to change the generated snapshot. Keep generated names, notes and credits in English.

## Preparing a release

1. Set the version in WhatsThisFor/WhatsThisFor.toc and add the matching entry to CHANGELOG.md.
2. Run `lua tests/run.lua` with Lua 5.1. Use `lua tests/bench.lua` for offline performance comparisons.
3. Run `python tools/release.py` with Python 3.9 or newer. The build checks the bundled database, legal files, version and addon file list. It does not require WoW or a separate ForeverDB installation.
4. Open the matching version folder under dist. Install the runtime ZIP in a clean test client. Keep the source ZIP and SHA256SUMS.txt with the same release.
5. Complete the in-game checks below before publishing. Record which client build and other addons were active.

## Reporting a problem

Include the addon version, WoW build, item name or ID, steps, expected behavior and actual result. For tooltip conflicts list the other tooltip addons enabled. Remove personal details from screenshots and logs.

## Updating the data

The source ZIP includes the generated Lua, the importer and tests. To regenerate, obtain the [ForeverDB.net addon](https://www.curseforge.com/wow/addons/foreverdb) matching data-report.json. Use a clean copy. Upstream files are separate inputs. Use Python 3.9 or newer.

1. Run `python tools/import_db.py --check` with an optional path to the ForeverDB folder. This compares the candidate with the bundled snapshot without writing outputs.
2. Review any changed files against tools/reviewed.json. Check license terms, source comments and field layouts before manually updating the corresponding SHA-256 values. Unreviewed changes stop generation. Never approve changes solely to clear an error.
3. Run `python tools/import_db.py` with that same folder. For a historical rebuild only, pass `--date YYYY-MM-DD` using the modification date from data-report.json. Review the counts and snapshot hash.
4. Run `python tests/test_import.py` with the same optional folder, then `lua tests/run.lua` with Lua 5.1. Test in the game before distributing. Only the runtime ZIP is for installation. Keep the matching source archive with each release.

The report measures structured recipe and quest references. Forever records without structured data may or may not involve an item. Missing-name counts describe the bundled data before client lookups.

## Release validation for 0.7.0

Offline comparison against 0.6.4 with ForeverDB.net 0.91.2. Median of three fresh LuaJIT 2.0.4 processes on Windows, using tests/bench.lua with stubbed tooltip calls. Heap sizes exclude the interpreter baseline and follow garbage collection. The first hover timed below the 1 ms clock resolution in 0.7.0.

| Metric | 0.6.4 | 0.7.0 |
| --- | ---: | ---: |
| Load (ms) | 43 | 46 |
| Loaded heap (KiB) | 3785 | 4206 |
| First hover (ms) | 9 | <1 |
| Heap after first hover (KiB) | 6906 | 4207 |
| First name query (ms) | 3 | 4 |
| Repeated linen query (ms) | 1.71 | 0.83 |
| Repeated a query (ms) | 7.67 | 1.30 |
| Heap after name searches (KiB) | 6972 | 4773 |

The build trades extra load memory for smaller retained memory after the first tooltip. Warm query loops include 100 searches for linen and 30 for a. The measurements exclude WoW frames, other addons, the network and combat. Use the same data, runtime and test script for comparisons.

### Checks in the Forever client

- Compare frame time and addon memory with WTF enabled and disabled, before and after the first bag hover, using the same location and character.
- Check a normal bag item, an item link, an uncached item and a comparison tooltip. Repeat with ForeverDB and Questie active. Look for duplicate lines or disappearing tooltips.
- Hover over item buttons on the main and additional action bars. Check that the use count remains visible and that the lookup hint is absent. Test Left Alt and a custom binding on the bars and in the bags.
- Check /wtf 14341 across all pages. Verify /wtf linen, Back, Credits and the bound shortcut. Repeat while in combat and check for blocked actions or Lua errors.
