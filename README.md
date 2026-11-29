<p align="center">
  <img src="MyFileOrganizer/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="160" alt="MyFileOrganizer icon">
</p>

<h1 align="center">MyFileOrganizer</h1>

<p align="center">
  A lightweight macOS app that keeps your Downloads folder tidy.<br>
  New downloads land in a staging <b>Container</b>, then get sorted by type or bundled into packages with a single shortcut.
</p>

---

## Features

- **Automatic collection.** Every new file in Downloads is moved into a staging folder called *Konteyner* (Container).
- **Sorting by type.** Images, documents, videos, music, apps, archives and code each get their own folder.
- **30-minute grace period.** Files wait in the Container so you can decide what to do with them. If you do nothing for 30 minutes after the last download, they are sorted automatically.
- **Packages.** Bundle everything in the Container into a project folder (`ActiveJob1`, `ActiveJob2`, …), add it to an existing package, or later sort a package back out.
- **Pack in order.** Give the Container a name, and its files are renamed in download order (`Operating Systems 1.pdf`, `Operating Systems 2.mp4`, …) and packed into a new folder with that name.
- **Collect by keyword.** Type a word such as `internship` to find every matching file across Downloads and the app's folders and pack them together.
- **Global shortcuts.** Do all of the above from any app without opening a window.
- **Stays out of your way.** No Dock icon. The menu bar icon only appears while the Container has files in it. Starts silently at login.

> The app's interface and the folders it creates use Turkish names. English translations are given below.

---

## How it works

```
Browser downloads a file
        │
        ▼
  Downloads/Konteyner          ◀── the menu bar icon appears
        │
        ├─ Distribute (⌃⌥L)     → sorted into the "Gelen …" folders by file type
        ├─ New Package (⌃⌥P)    → Downloads/ActiveJob5/
        ├─ Add to Last (⌃⌥O)    → Downloads/ActiveJob4/
        ├─ Pack in Order (⌃⌥I)  → Downloads/Operating Systems/Operating Systems 1…N
        │
        └─ no action for 30 min → distributed automatically
```

---

## Folders

The app creates these folders inside `~/Downloads`. If you delete or rename one, it is recreated automatically.

| Folder | English | What goes there |
|---|---|---|
| `Konteyner` | Container | Staging area for new downloads |
| `Gelen Görseller` | Incoming Images | `.jpg`, `.png`, `.heic`, `.gif`, … |
| `Gelen Belgeler` | Incoming Documents | `.pdf`, `.docx`, `.pages`, `.xlsx`, `.pptx`, `.txt`, `.epub`, … |
| `Gelen Videolar` | Incoming Videos | `.mp4`, `.mov`, … |
| `Gelen Müzik` | Incoming Music | `.mp3`, `.wav`, `.m4a`, `.flac`, … |
| `Gelen Uygulamalar` | Incoming Apps | `.app`, `.dmg`, `.pkg` |
| `Gelen Arşivler` | Incoming Archives | `.zip`, `.rar`, `.7z`, `.tar`, `.gz`, … |
| `Gelen Kod` | Incoming Code | Source files, scripts, `.json`, `.csv`, `.xml`, `.yaml` |
| `Diğer` | Other | Anything that doesn't fit above |

The "Gelen" (*Incoming*) prefix keeps these folders from being confused with macOS's own Documents, Music and Pictures folders. It also groups them together when Finder sorts by name.

---

## Usage

### The Container window
Open the app from Spotlight (⌘ Space → "MyFileOrganizer") or click the menu bar icon and choose **Konteyner'ı Aç**. The window lists what is waiting in the Container, the folder each file would be sorted into, and a countdown to automatic distribution.

### Distribute
**Dağıt** (*Distribute*) moves every file in the Container into its matching folder. You are asked to confirm first.

### Packages
Packages are regular folders in Downloads that the app keeps track of. Open the **Paket…** menu in the window or the menu bar:

| Option | What it does |
|---|---|
| **Yeni Paket** (*New Package*) | Moves the whole Container into a new `ActiveJobN` folder |
| **Adlandırarak Paketle…** (*Pack in Order*) | Asks for a name, renames files in download order and packs them into a new folder with that name |
| **Son Pakete Ekle** (*Add to Last Package*) | Adds the Container to the most recently created package |
| **Pakete Ekle ▸** (*Add to Package*) | Adds the Container to a package you pick from the list |
| **Paketi Dağıt ▸** (*Distribute Package*) | Sorts a package's files into the "Gelen" folders. Subfolders are left untouched, and an empty package is moved to the Trash |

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
- **Combining with an older batch.** Move the old files (not the folder) back into the Container and pack again. Their creation dates are preserved, so they keep their place at the start of the numbering.

### Collect by keyword
Press **⌃⌥U** (or click **Topla…**) and type a word.

- **Where it searches.** File names in the Downloads root, the Container, the "Gelen" folders and `Diğer`. Packages and your own folders are not searched.
- **Matching.** Upper/lower case and accents don't matter.
- **Before packing.** All matches are selected by default. Untick anything you don't want, then click **Paketle** (*Pack*) to move them into a new package named after the word.

---

## Keyboard shortcuts

All shortcuts work system-wide, even while you are in another app.

| Shortcut | Action | Active |
|---|---|---|
| **⌃⌥P** | New Package | While the Container has files |
| **⌃⌥O** | Add to Last Package | While the Container has files |
| **⌃⌥I** | Pack in Order | While the Container has files |
| **⌃⌥L** | Distribute (asks for confirmation) | While the Container has files |
| **⌃⌥U** | Collect by keyword | Always |

⌃ = Control, ⌥ = Option. On a Turkish Q keyboard, ⌃⌥I is the **ı** key.

When the Container is empty, the first four shortcuts are released so other apps can use them. The shortcuts are registered with macOS, so the app never listens to your keyboard and needs no Accessibility permission.

---

## Settings

Find these under the gear menu in the window or in the menu bar menu:

- **Yeni İndirilenleri Konteyner'a Topla** (*Collect New Downloads*): turns automatic collection on or off.
- **Oturum Açınca Başlat** (*Launch at Login*): enabled on first launch. You can also manage it in System Settings › General › Login Items.
- **Uygulamadan Çık** (*Quit*): there is no Dock icon, so quit from here.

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

- macOS 27 or later
- Xcode 27 or later to build

## Building

1. Clone the repository.
2. Open `MyFileOrganizer.xcodeproj` in Xcode.
3. Select the **MyFileOrganizer** scheme and press **⌘R**.

The app runs in the App Sandbox and only requests read/write access to the Downloads folder.

> **Heads-up:** on first launch the app moves the files currently in your Downloads root into the Container. They will be sorted 30 minutes later unless you act on them. Your folders are not touched.
