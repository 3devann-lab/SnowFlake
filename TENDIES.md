# .tendies file format

A `.tendies` file is a zip archive holding the folder tree that gets restored into
iOS PosterBoard to install a wallpaper. SnowFlake imports these, applies them, and
(through the built-in editor) lets you open one, change its files, and save it back.

## Top-level folder

The name of the top folder inside the zip decides how it is restored:

| Top folder | Where it goes | IDs |
|---|---|---|
| `container` | straight into the PosterBoard app container, kept as-is | not randomized |
| `descriptor` / `descriptors` | into the descriptors store for the current OS (the `61` folder on iOS 17+, `59` on iOS 16) | randomized to avoid clashes |

The descriptor format is the safer one for collections because the IDs are
regenerated on restore.

## Routing by folder name (descriptor format)

Keywords in the folder name select which PosterBoard extension receives it:

- default (no keyword): Collections — `com.apple.WallpaperKit.CollectionsPoster`
- `mercury`: Mercury Poster — `com.apple.MercuryPoster`
- `photos` or `video`: Suggested Photos — `com.apple.PhotosUIPrivate.PhotosPosterProvider`
- `ordered`: keep the collection order

## Inside a descriptor

Each wallpaper is a folder named with a UUID under `descriptors/`:

```
descriptors/
  <UUID>/
    com.apple.posterkit.provider.descriptor.identifier   # a number id (plain text)
    com.apple.posterkit.provider.contents.userInfo        # plist
    Wallpaper.plist                                       # plist
    version/
      1/
        bg/assets/...     # background image assets
        fg/assets/...     # foreground image assets
        fg.ca/main.caml   # Core Animation layer (for animated layers)
```

The identifier files and the `identifier` / `wallpaperRepresentingIdentifier` keys in
the plists tie a descriptor together. When SnowFlake imports a descriptor-format
file it rewrites these to a fresh id so the new wallpaper does not overwrite an
existing one.

## Editing one

In the app: main screen → the pencil button → **Open a .tendies file**.

- Folders and files are listed; tap to open.
- `.plist` files show their top-level values for editing; nested values are kept as-is.
- Text files (like the identifier) open in a plain editor.
- Images show a preview with **Replace**.
- Add files or folders with **+**, rename or delete with a swipe.
- **Export** zips the tree back into a `.tendies` to save or share.

**New from scratch** creates an empty `descriptors/<UUID>/` with the three id files.
It will not render a wallpaper until it has real assets, so the easiest way to make
one is to open a working `.tendies` and swap its images.

## Notes

- The layout changes between iOS versions, and some asset files are Core Animation
  archives (`.ca` / `.caml`), so test on a device after editing.
- References: the structure here follows the
  [Nugget documentation](https://github.com/leminlimez/Nugget/blob/main/documentation.md).
