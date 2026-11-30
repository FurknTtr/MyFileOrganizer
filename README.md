<p align="center">
  <img src="MyFileOrganizer/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="160" alt="MyFileOrganizer icon">
</p>

<h1 align="center">MyFileOrganizer</h1>

<p align="center">
  A lightweight macOS app that keeps your Downloads folder tidy.<br>
  New downloads land in an <b>Inbox</b>, then get sorted onto shelves by type or bundled into packages with a single shortcut.
</p>

---

## Features

- **Automatic collection.** Every new file in Downloads is moved into a staging folder called **Inbox**.
- **Sorting by type.** Images, documents, videos, audio, installers, archives and code each get their own folder inside a single **Shelves** folder.
- **30-minute grace period.** Files wait in the Inbox so you can decide what to do with them. If you do nothing for 30 minutes after the last download, they are sorted automatically.
- **Packages.** Bundle everything in the Inbox into a project folder (`ActiveJob1`, `ActiveJob2`, …), add it to an existing package, or later sort a package back out.
- **Pack in order.** Give the Inbox a name, and its files are renamed in download order (`Operating Systems 1.pdf`, `Operating Systems 2.mp4`, …) and packed into a new folder with that name.
- **Collect by keyword.** Type a word such as `internship` to find every matching file across Downloads and Shelves and pack them together.
- **Global shortcuts.** Do all of the above from any app without opening a window.
- **Stays out of your way.** No Dock icon. The menu bar icon only appears while the Inbox has files in it. Starts silently at login.
- **English and Turkish.** The interface follows your system language. Folder names are always in English, so they stay the same if you switch languages.

---

## Installation

1. Download **`MyFileOrganizer.zip`** from the [latest release](../../releases/latest).
2. Unzip it and drag **MyFileOrganizer** into your **Applications** folder.
3. Open the app.

### "Apple could not verify…" warning
The app isn't signed with an Apple Developer ID, so macOS blocks it the first time you open it. This only needs to be done once:

1. Open the app and close the warning.
2. Go to **System Settings › Privacy & Security**.
3. Scroll down and click **Open Anyway** next to the MyFileOrganizer message, then confirm.

If you'd rather not do this, you can build the app yourself from source (see [Building](#building)).

### On first launch
- The Inbox window opens and the app adds itself to **Login Items**. macOS may show a notification about this.
- If macOS asks for permission to access your Downloads folder, click **Allow**.
- Files already sitting in your Downloads root are moved into the Inbox (your folders are not touched). They are sorted 30 minutes later unless you act on them.

---

## How it works

```
Browser downloads a file
        │
        ▼
  Downloads/Inbox              ◀── the menu bar icon appears
        │
        ├─ Distribute (⌃⌥L)     → sorted into Downloads/Shelves/… by file type
        ├─ New Package (⌃⌥P)    → Downloads/ActiveJob5/
        ├─ Add to Last (⌃⌥O)    → Downloads/ActiveJob4/
        ├─ Pack in Order (⌃⌥I)  → Downloads/Operating Systems/Operating Systems 1…N
        │
        └─ no action for 30 min → distributed automatically
```

---

## Folders

The app only adds two folders to `~/Downloads`. Everything it sorts goes inside **Shelves**:

```
Downloads/
  Inbox/          staging area for new downloads
  Shelves/
    Shelf Images/       .jpg, .png, .heic, .gif, …
    Shelf Docs/         .pdf, .docx, .pages, .xlsx, .pptx, .txt, .epub, …
    Shelf Videos/       .mp4, .mov, …
    Shelf Audio/        .mp3, .wav, .m4a, .flac, …
    Shelf Installers/   .app, .dmg, .pkg
    Shelf Archives/     .zip, .rar, .7z, .tar, .gz, …
    Shelf Code/         source files, scripts, .json, .csv, .xml, .yaml
    Other/              anything that doesn't fit above
  ActiveJob1/ …   your packages
```

If you delete or rename one of these folders, it is recreated automatically. Your own folders in Downloads are never touched.

> **Tip:** drag **Shelves** into the Finder sidebar to reach your sorted files in one click.

---

## Usage

### The Inbox window
Open the app from Spotlight (⌘ Space → "MyFileOrganizer") or click the menu bar icon and choose **Open Inbox**. The window lists what is waiting in the Inbox, the Shelves folder each file would be sorted into, and a countdown to automatic distribution.

### Distribute
**Distribute** moves every file in the Inbox into its matching folder in Shelves. You are asked to confirm first.

### Packages
Packages are regular folders in Downloads that the app keeps track of. Open the **Package…** menu in the window or the menu bar:

| Option | What it does |
|---|---|
| **New Package** | Moves the whole Inbox into a new `ActiveJobN` folder |
| **Pack in Order…** | Asks for a name, renames files in download order and packs them into a new folder with that name |
| **Add to Last Package** | Adds the Inbox to the most recently created package |
| **Add to Package ▸** | Adds the Inbox to a package you pick from the list |
| **Distribute Package ▸** | Sorts a package's files into Shelves. Subfolders are left untouched, and an empty package is moved to the Trash |

- **Renaming.** You can rename a package folder freely in Finder. The app identifies packages by a hidden tag (an extended attribute), not by name.
- **Numbering.** Package numbers are never reused, even if you delete or rename an older package.

### Pack in order
Say you downloaded 9 files for an *Operating Systems* course. Press **⌃⌥I**, type `Operating Systems` and press Return:

```
Downloads/Operating Systems/
  Operating Systems 1.pdf
  Operating Systems 2.pdf
  Operating Systems 3.mp4
  …
```

- **Order.** Files are numbered by creation date, which is when the browser started the download.
- **Always a new folder.** If a folder with that name already exists, the new package is called `Operating Systems (1)`.
- **Combining with an older batch.** Move the old files (not the folder) back into the Inbox and pack again. Their creation dates are preserved, so they keep their place at the start of the numbering.

### Collect by keyword
Press **⌃⌥U** (or click **Collect…**) and type a word.

- **Where it searches.** File names in the Downloads root, the Inbox and every folder in Shelves. Packages and your own folders are not searched.
- **Matching.** Upper/lower case and accents don't matter.
- **Before packing.** All matches are selected by default. Untick anything you don't want, then click **Pack** to move them into a new package named after the word.

---

## Keyboard shortcuts

All shortcuts work system-wide, even while you are in another app.

| Shortcut | Action | Active |
|---|---|---|
| **⌃⌥P** | New Package | While the Inbox has files |
| **⌃⌥O** | Add to Last Package | While the Inbox has files |
| **⌃⌥I** | Pack in Order | While the Inbox has files |
| **⌃⌥L** | Distribute (asks for confirmation) | While the Inbox has files |
| **⌃⌥U** | Collect by keyword | Always |

⌃ = Control, ⌥ = Option. On a Turkish Q keyboard, ⌃⌥I is the **ı** key.

When the Inbox is empty, the first four shortcuts are released so other apps can use them. The shortcuts are registered with macOS, so the app never listens to your keyboard and needs no Accessibility permission.

---

## Settings

Find these under the gear menu in the window or in the menu bar menu:

- **Collect New Downloads into Inbox**: turns automatic collection on or off.
- **Launch at Login**: enabled on first launch. You can also manage it in System Settings › General › Login Items.
- **Quit MyFileOrganizer**: there is no Dock icon, so quit from here.

---

## What the app never does

- **Touch your folders.** Folders you create in Downloads stay where they are. Only files are collected. App bundles such as `.app` count as files.
- **Move unfinished downloads.** Files ending in `.crdownload`, `.download`, `.part`, etc. are ignored until they finish.
- **Overwrite anything.** If a file with the same name exists, the new one is saved as `file (1).pdf`.
- **Delete files.** Emptied packages go to the Trash, so you can restore them.
- **Look outside Downloads.**

---

## Performance

- **Idle CPU.** The app doesn't poll. macOS notifies it when the Downloads folder changes (via kqueue), so it uses essentially no CPU while idle.
- **Moves are instant.** Moving files within the same disk only updates their location; nothing is copied.
- **Windows.** The window is created only when you open it and freed when you close it.

---

## Requirements

- macOS 14 (Sonoma) or later. Developed and tested on macOS 27; the app targets macOS 14 and builds without changes, so it should work on macOS 14 and later.
- Xcode 27 or later to build

## Building

1. Clone the repository.
2. Open `MyFileOrganizer.xcodeproj` in Xcode.
3. Select the **MyFileOrganizer** scheme and press **⌘R**.

The app runs in the App Sandbox and only requests read/write access to the Downloads folder.

> **Heads-up:** on first launch the app moves the files currently in your Downloads root into the Inbox. They will be sorted 30 minutes later unless you act on them. Your folders are not touched.
