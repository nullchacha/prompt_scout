# Prompt Scout

A lightweight native macOS menu bar app for saving, searching, and copying AI prompts — fully offline, local-first, and private.

---

## What it does

- Lives in your menu bar — no Dock icon, no clutter
- Save prompts with an optional title, content, and hashtags
- Search across all prompts instantly (title, content, or tags)
- Copy any prompt to clipboard in one click
- Mark favorites and filter by them
- Edit or delete prompts with confirmation
- All data stored locally in SQLite — nothing leaves your machine

---

## Requirements

- macOS 13 Ventura or later
- Swift command line tools (ships with Xcode or installable separately)

To check if Swift is available:

```bash
swift --version
```

If not installed, run:

```bash
xcode-select --install
```

---

## Build and run

Clone the repo and run the build script:

```bash
git clone <your-repo-url>
cd prompt_scout
./build.sh
```

The script will:
1. Compile the Swift source with `swift build`
2. Create a `.app` bundle at `.build/PromptScout.app`
3. Sign it with an ad-hoc signature
4. Launch it automatically

Look for the **magnifying-glass icon** in your menu bar after launch.

> First build takes about 60 seconds. Subsequent builds are under 1 second.

---

## Rebuilding after changes

```bash
./build.sh
```

To kill an existing instance before relaunching:

```bash
pkill -x PromptScout; ./build.sh
```

---

## Usage

| Action | How |
|---|---|
| Open app | Click the `⊕` icon in the menu bar |
| Close app | Click `✕` in the header, press `Esc`, or click anywhere outside |
| New prompt | Click `+` in the header or press `⌘N` |
| Search | Type in the search bar — matches title, content, and hashtags |
| Filter favorites | Click the `★` icon in the header |
| Copy prompt | Click the copy icon on hover, or use the row context menu |
| Edit prompt | Click the blue `✎` button on any row |
| Delete prompt | Click the red `🗑` button — confirms before deleting |
| View full prompt | Click anywhere on the row body |

---

## Data storage

Prompts are saved to:

```
~/Library/Application Support/PromptScout/PromptScout.sqlite
```

No account, no sync, no network requests.

---

## Project structure

```
PromptScout/
├── PromptScoutApp.swift          — app entry point, menu bar + popover setup
├── Views/
│   ├── MainPromptScoutView.swift — main popover UI
│   ├── PromptEditorView.swift    — create / edit sheet
│   ├── PromptRowView.swift       — individual list row
│   ├── PromptDetailView.swift    — full prompt viewer
│   └── EmptyStateView.swift      — empty state placeholder
├── Model/
│   ├── Prompt.swift              — data model
│   ├── DatabaseManager.swift     — SQLite wrapper
│   └── HashtagParser.swift       — hashtag extraction
├── Controller/
│   ├── PromptController.swift    — business logic and state
│   └── ClipboardManager.swift    — clipboard copy
└── Helpers/
    ├── Constants.swift
    └── DateFormatterHelper.swift
```

Built with Swift, SwiftUI, SQLite3, and Combine. MVC architecture. No third-party dependencies.
