# Word pictures

The source drawings for the app's word pictures (`svg/`), one file per English word.
The file name is the word in lower case with `-` for spaces and signs
(`orange (colour)` -> `orange-colour.svg`).

## Add or change a picture

1. Draw or edit the SVG here (256 x 256, flat colours, soft shadow at the bottom).
2. Make the PNG files (needs Node and Playwright):
   `node tools/pictures/render.js tools/pictures/svg /tmp/png 320`
3. Turn them into WebP and copy them to `app/assets/pictures/`
   (for example with Python Pillow, quality 82).
4. Add the name to `bundledPictures` in `app/lib/core/pictures.dart`.
   A test checks that the list and the folder match.
