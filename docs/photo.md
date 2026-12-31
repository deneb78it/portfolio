# Photo Gallery Specification

This document specifies the photo gallery of the portfolio, which recovers the works of the previous photography site.

**Status:** draft, to be approved.

## 1. Purpose

**Audience:** visitors who are curious about the photography of the author.

**Goals**

- Show the best works at a glance, and the full set to those who want to see more.
- Add or change works by editing one file and uploading photos, without changing the code.

## 2. Definitions

| Term | Meaning |
|---|---|
| Work | A set of photos with a title, for example a photo shoot |
| Cover | The photo that represents a work |
| Category | A group of works, for example "Portraits". A work can be in more than one |
| Works file | `photo/works.json`, the list of the works |

## 3. Functional requirements

### 3.1 Gallery (GAL)

- **GAL-01** The page is at `/photo/` and shows one cover for each work, with its title.
- **GAL-02** The works are in the order of the works file.
- **GAL-03** Above the covers there is one filter for each category, and "All", which is selected at the start.
- **GAL-04** The filters are created from the categories in the works file, in the order in which they first appear.
- **GAL-05** If the works cannot be loaded, the page shows an error message.

### 3.2 Work (WRK)

- **WRK-01** A click on a cover opens the work, with its title and all its photos.
- **WRK-02** A work with only one photo opens directly in the viewer.
- **WRK-03** Each work has its own address, which can be shared. The Back button of the browser returns to the gallery, with the same filter.

### 3.3 Viewer (VIE)

- **VIE-01** A click on a photo shows it as large as the screen allows, without cropping it.
- **VIE-02** The visitor can go to the previous and to the next photo of the work with buttons, with the arrow keys, or by swiping on a phone.
- **VIE-03** The viewer closes with a button or with the Esc key.

### 3.4 Update of the content (UPD)

- **UPD-01** Each work in the works file has a title, one or more categories and a folder. The cover is optional.

```json
[
  {
    "title": "Venice",
    "categories": ["Places"],
    "folder": "venice",
    "cover": "03.jpg"
  }
]
```

- **UPD-02** The photos of a work are all the images in its folder, in the order of their file names. They are not listed in the works file.
- **UPD-03** Without a cover, or if the cover does not exist, the first photo is used.
- **UPD-04** A work whose folder is missing or empty is not shown. The other works stay visible.
- **UPD-05** A script on the author's computer prepares the photos: a web version, at most 2000 pixels on the long side, and a thumbnail. The originals are never changed.

## 4. Privacy and security (PRI)

- **PRI-01** Only the photos chosen by the author are published. Reserved galleries of the previous site are excluded.
- **PRI-02** The published photos contain no metadata, such as the location or the camera serial number.
- **PRI-03** The photos and the works file are only on the site, not in the public repository.
- **PRI-04** The server reads only the image files inside the folder of the photos.
- **PRI-05** Search engines can index the gallery.

## 5. Architecture

1. The script writes the web versions and the thumbnails in `photo/images/<folder>/`.
2. `photo/works.php` reads the works file and the folders, and returns the works with their photos.
3. The page, in plain HTML, CSS and JavaScript, shows them.

No database is needed.

## 6. Look and feel

- Same dark style as the portfolio site, with the photos in evidence.
- English only.
- Usable on a phone. Thumbnails are loaded only when they are about to be visible.

## 7. Out of scope

- Upload of photos from the browser.
- Descriptions, comments and sale of prints.

## 8. Open point

- Link to the gallery: proposed in the header of the CV page, with the text "Photography".
