# Working on WhatsThisFor (WTF)

These instructions apply throughout this repository.

## Product and audience

Kacttus Software makes **WhatsThisFor (WTF)**, a free addon for **World of
Warcraft: Forever**. It helps players decide what to keep, sell, discard or
store by showing which recipes and quests use an item. Design for players
sorting their bags, gathering materials, leveling professions or questing.
Keep the addon useful to someone who has never looked up an item ID.

- Keep the product small and focused on item uses. Ask before expanding
  into inventory management, price tracking, quest routing or automation.
- Keep all features free. Do not add monetization, donation prompts,
  advertising or paid integrations without explicit approval.
- CurseForge is the primary player distribution channel. Use the
  [official GitHub repository](https://github.com/kacttssw/WhatsThisFor)
  for source and releases and [GitHub Issues](https://github.com/kacttssw/WhatsThisFor/issues)
  for bug reports and feedback. The repository owner is `kacttssw` and
  `peucampos` is a collaborator.
- Use the question-mark-shaped scythe as the project's visual identity.
  Keep the silhouette recognizable at small sizes.

## Collaboration and language

- Communicate with the maintainer in Brazilian Portuguese. Write code,
  comments, documentation, interface text and public materials in English.
  Give the maintainer copy-ready English text for external forms.
- Respect the scope of each conversation. In product management threads,
  work on documentation, distribution, publishing and outreach. Leave code
  changes, code review, builds and technical tests to development threads
  unless the maintainer explicitly requests them.
- The maintainer operates external accounts manually. Do not automate the
  browser or operate those accounts. Guide one screen at a time, request
  a cropped screenshot when needed and keep the progress checklist in the
  conversation. Distinguish proposals, submissions, approvals and live releases.

## Player experience and compatibility

- Keep the tooltip compact. Show a count on hover and details on demand.
  Preserve native tooltips, familiar WoW controls, the configurable lookup
  shortcut (Left Alt by default) and the `/wtf` fallback. Keep searches
  by English name, ID and item link easy to discover. Preserve navigation
  back to the player's results.
- Show quantities, profession requirements, quest givers and zones where
  known. Count each recipe or quest ID once. Explain that zero means no
  matching entry in the bundled data. Never imply that an item is safe to
  sell or that the count reflects the character's progress.
- Target the Forever client. Check `WhatsThisFor/WhatsThisFor.toc` and the
  validated client build before claiming compatibility. Do not infer support
  for other WoW flavors or assume their APIs work in Forever.
- Keep frequent tooltip operations cheap. Prefer prepared indexes, bounded
  result lists and on-demand work. Avoid repeated full scans, unnecessary
  allocations and new runtime dependencies. Preserve normal game behavior
  in combat, with uncached items and alongside other tooltip addons.

## Data and licensing

- Ship a reviewed, modified subset of the **ForeverDB.net addon**. Players
  need no separate ForeverDB installation, API key or online lookup.
  Website and API data have separate terms. Do not substitute them for the
  addon snapshot. Follow `CONTRIBUTING.md` for regeneration and provenance
  checks. Do not hand-edit generated data or bypass upstream review.
- WhatsThisFor uses **GPL-3.0-only**. Preserve the root `LICENSE` and
  `LICENSE.txt`, `COPYING.txt`, `ForeverDB-LICENSE.txt` and
  `NOTICE.txt` in the addon directory. Keep original file headers, including
  the ForeverDB.net data notices, modification notices and credits for
  CMaNGOS classic-db and QuestieDB.
- The additional GPLv3 section 7(b) attribution term applies to ForeverDB.net
  material. The project's legal notices, in-game credits and public credits
  sections must retain the following credit with its link.

  Data from ForeverDB.net (https://foreverdb.net)

  Respect Blizzard Entertainment's ownership of World of Warcraft. Do not
  imply endorsement by Blizzard or ForeverDB.net.

## Documentation, Git and releases

- Read `README.md` for player behavior and limitations, `CONTRIBUTING.md`
  for build and validation procedures, and `CHANGELOG.md` for release
  history. Keep these documents aligned with the shipped behavior. Use
  plain English, concrete examples and verified claims. Keep temporary
  tasks, moderation status and current version numbers out of this file.
- Check Git status before editing. Preserve existing work, including changes
  from other conversations. Keep changes scoped. Never commit, push, create
  a tag, submit or publish without explicit authorization for that action.
- Agree on version changes with the maintainer first. Match the TOC version,
  changelog entry, archive version, Git tag and release notes. Describe
  player-visible changes and relevant limitations. Check that every public
  claim applies to the exact build being distributed.
- Before release, confirm the documented checks were completed for that
  build. Use the versioned **runtime ZIP** under `dist/` for CurseForge.
  It must contain `WhatsThisFor/WhatsThisFor.toc` at that path. Keep the
  corresponding source ZIP and `SHA256SUMS.txt` with the GitHub release.
  Never offer a test build, repository download or source ZIP as the
  player installation package.
