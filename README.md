# Angio-CLEAN

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

**A free, open-source ImageJ/Fiji tool that removes the halo artefact from in vitro angiogenesis assay images to improve automated quantification.**

Angio-CLEAN flattens the uneven background (halo) of tube-formation images by
subtracting an estimated background, so that automated tools such as the
Angiogenesis Analyzer for ImageJ quantify the vascular network more reliably.
It runs in batch on whole folders, keeps a record of the parameters used for
every image, and needs no programming.

Angio-CLEAN ships **two interchangeable ways to run it**, both implementing the
same pipeline with the same options and results - use whichever you prefer:

- **`macro/Angio-CLEAN.ijm`** - a self-contained **ImageJ macro** (no plugins or
  dependencies; runs on any standard ImageJ/Fiji).
- **`plugin/Angio-CLEAN_.jar`** - a pre-built **Java plug-in** for the Plugins menu.

<p align="center">
  <img src="docs/icon.png" width="120" alt="Angio-CLEAN icon">
</p>

---

Angio-CLEAN can be run **as a macro** (A) or **as a pre-built plug-in** (B).
Both open the same dialog and give the same results - pick whichever is easier.

First, get the files: on this GitHub page click the green **Code** button and
choose **Download ZIP** (or run
`git clone https://github.com/FRJT-BIO/ANGIO-CLEAN.git`), then unzip it.

## A. Run as a macro (no dependencies, recommended)

The macro is written natively in the ImageJ macro language and needs only a
standard ImageJ/Fiji installation.

- **Option 1 (Recommended) - run it from the menu (easiest):** in ImageJ/Fiji
  open **Plugins > Macros > Run...** and select **`macro/Angio-CLEAN.ijm`** from
  the unzipped folder. That is all - nothing to copy or install.
- **Option 2 - copy the file:** copy **`macro/Angio-CLEAN.ijm`** into your
  **`Fiji.app/macros`** folder, then run it the same way
  (**Plugins > Macros > Run...**), with the file always kept in one place.

## B. Run as a pre-built plug-in

Use **`plugin/Angio-CLEAN_.jar`** (or download it from the
[latest release](https://github.com/FRJT-BIO/ANGIO-CLEAN/releases)).

- **Option 1 (Recommended) - install it from the menu (easiest):** in ImageJ/Fiji
  open **Plugins > Install...**, select **`Angio-CLEAN_.jar`**, then **restart**
  ImageJ/Fiji. It appears under **Plugins > Angio-CLEAN...**.
- **Option 2 - copy the file:** copy **`Angio-CLEAN_.jar`** into your
  **`Fiji.app/plugins`** folder and **restart** ImageJ/Fiji. Run it from
  **Plugins > Angio-CLEAN...**.

No compilation or dependencies required.

> **Keep the underscore in `Angio-CLEAN_.jar`.** ImageJ only scans a plug-in JAR
> whose file name contains an underscore; renaming it to `Angio-CLEAN.jar` makes
> the plug-in invisible (it will not appear in the menu). The underscore shows
> only in the file name - the menu command is still **Angio-CLEAN...**.

> **Which should I use?** Either - they open the same dialog, implement the
> same algorithm and give the same results. The macro is the simplest (nothing
> to compile, nothing to install); the plug-in adds a menu entry under Plugins,
> processes large batches in parallel (the macro processes images one after
> another) and offers a scriptable API.

> **Compatibility:** the plug-in is built for **Java 8** (class file version 52),
> so it runs on ImageJ/Fiji installations bundling Java 8 or any newer Java.

---

## Usage

Run it (**Plugins > Angio-CLEAN...** for the plug-in, or **Plugins > Macros >
Run...** for the macro). Both open the **same dialog**:

**Folders** (leave *Input* empty to process the active image)

| Field | Meaning |
|---|---|
| **Input directory** | Folder of images to process. *Leave empty to process the currently open image instead.* |
| **Output directory** | Where processed images are written (batch mode). |

**Background estimation**

| Field | Meaning |
|---|---|
| **Background method** | `Gaussian blur` (default), `Rolling ball` or `Median`. |
| **Radius or sigma** | Sigma for the Gaussian blur, radius for the other methods, in pixels (default **30**). |
| **Convert to 8-bit first (macro default)** | On (default) = validated pipeline. Off = keep the native bit depth (e.g. 16-bit). |

**Output**

| Field | Meaning |
|---|---|
| **Result type** | `RGB (like original macro)` (default), `32-bit (raw subtract)`, `8-bit` or `Same as input`. |
| **Invert result** | Flip intensities (for dark-on-light vessels). |
| **Saturated pixels (%) for contrast (0 = off)** | Optional contrast stretch (`0` = off, default). |
| **File format** | TIFF (default) / PNG / JPEG. |
| **Filename suffix** | Appended to each output name (default `_processed`). |
| **Strip original extension** | On (default): `img.tif` -> `img_processed.tif`. Off: `img.tif_processed.tif`. |

**Batch options**

| Field | Meaning |
|---|---|
| **Recursive subfolders** | Process sub-folders, mirroring the structure in the output. |
| **Skip existing outputs** | Do not reprocess files already produced. |
| **Process stacks slice-by-slice** | On (default): every slice of a multi-page image is processed. Off: only the current (first) slice. |
| **Threads** | Number of images processed in parallel by the plug-in (default: all CPU cores). Results do not depend on it; the macro always works one image at a time. |

**Reproducibility**

| Field | Meaning |
|---|---|
| **Write CSV report / Write run log** | Reproducibility outputs (see below). |
| **Embed parameters in image metadata** | Store the exact settings in each output image. |
| **Preview first image before batch** | Show the first result and confirm before the whole batch. |

Supported inputs: `.tif .tiff .jpg .jpeg .png .bmp .gif`. All settings are
remembered between sessions, and the macro and the plug-in share them.

### Algorithm

For each image (or slice):

1. *(optional)* convert to 8-bit;
2. estimate the background (Gaussian blur / rolling ball / median);
3. `result = image - background` in **32-bit** float;
4. *(optional)* invert, convert to the chosen result type, stretch contrast;
5. save.

The defaults (`Gaussian blur`, sigma 30, 8-bit, RGB, TIFF) are the validated
Angio-CLEAN pipeline.

### Outputs

In the output folder:

- `<name>_processed.<ext>` - the processed image (suffix and format as chosen).
- `AngioCLEAN_report_<timestamp>.csv` - per-image status, size, type, min/max, time.
- `AngioCLEAN_run_<timestamp>.log` - full parameter set, software versions, per-file log.
- The exact parameters are also **embedded in each output image's metadata**
  (`Image > Show Info...` in ImageJ).

---

## Build from source

The plug-in source is in `src/` (GPL-3.0). End users do not need it.

### Option A - Maven (standard ImageJ ecosystem)

```bash
mvn clean package
# -> target/Angio-CLEAN_-1.0.0.jar
```

If Maven says the parent version doesn't exist, set the `<version>` of
`pom-scijava` in `pom.xml` to the latest from
https://github.com/scijava/pom-scijava/releases .

### Option B - No Maven (self-contained script)

```bash
./build.sh
# -> Angio-CLEAN_.jar  (also produces ij.jar for tests)
```

`build.sh` fetches the dependency-free ImageJ1 source from GitHub, compiles it
into a local `ij.jar`, then builds the plug-in (targeting Java 8).

### Tests

```bash
./build.sh
mkdir -p .test
javac -cp ij.jar:Angio-CLEAN_.jar -d .test src/test/java/TestAngioCLEAN.java src/test/java/TestMacroEquivalence.java
xvfb-run -a java -cp ij.jar:Angio-CLEAN_.jar:.test TestAngioCLEAN
xvfb-run -a java -cp ij.jar:Angio-CLEAN_.jar:.test TestMacroEquivalence macro/Angio-CLEAN.ijm
```

`TestAngioCLEAN` checks, among others, that the default output is
**pixel-identical** to a hand-computed reference of the pipeline, the
reproducibility outputs, stack and 16-bit handling, and that multi-threaded
results match single-threaded. `TestMacroEquivalence` checks that the macro and
the plug-in give **pixel-identical** results on 8-bit, 16-bit, RGB and stack
inputs across background methods, result types, inversion, contrast stretch,
file formats, recursive folders, extension stripping and stack handling.

One documented exception: when *Convert to 8-bit first* is switched off and a
16-bit or 32-bit image is processed with the Gaussian blur, the plug-in uses a
Gaussian kernel accuracy of 0.002 while ImageJ's *Gaussian Blur...* command
(used by the macro) uses 0.0002 for those bit depths, so values can differ by a
few grey levels. With the default settings, and for 8-bit and RGB images, the
results are identical.

---

## How to cite

Angio-CLEAN is free to use under the GPL-3.0 license. If you use it in work that
leads to a publication, please **also cite the article describing the tool**:

> Jimenez-Trinidad FR, Sardiné Rama A, et al. Angio-CLEAN: a user-friendly,
> open-source ImageJ/Fiji tool to improve image quality for automated
> angiogenesis quantification. **DOI: to be added upon publication.**

A [`CITATION.cff`](CITATION.cff) file is included, so GitHub shows a
**"Cite this repository"** button in the sidebar.

## License

[GNU General Public License v3.0](LICENSE) (c) 2024-2026 Francisco Rafael Jimenez
Trinidad and contributors.

## Acknowledgements

Built on [ImageJ](https://imagej.net) (Wayne Rasband, NIH). Companion tool to
[SMART-Wound](https://github.com/FRJT-BIO/SMART-WOUND).
