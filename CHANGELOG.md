# Changelog

All notable changes to Angio-CLEAN are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/).

## [1.0.0]
### Added - first public release
- **Angio-CLEAN** removes the halo artefact from in vitro angiogenesis
  (tube-formation) assay images by subtracting an estimated background, so that
  automated tools such as the Angiogenesis Analyzer for ImageJ quantify the
  vascular network more reliably.
- Shipped two interchangeable, identical-result ways to run it: the
  **`Angio-CLEAN.ijm`** macro (`macro/`) and the pre-built **`Angio-CLEAN_.jar`**
  plug-in (`plugin/`). Both open the same dialog, implement the same pipeline and
  give pixel-identical output.
- Background estimation by Gaussian blur (default, sigma 30 px), rolling ball or
  median filter; optional 8-bit conversion, inversion and contrast stretch;
  result as RGB, 32-bit, 8-bit or the input type.
- Batch processing of a folder (optionally with subfolders) or of the active
  image; stacks processed slice by slice; TIFF, PNG or JPEG output; optional
  preview of the first image; settings remembered between sessions and shared
  by the macro and the plug-in.
- Reproducibility outputs: a per-image CSV report, a run log, and the exact
  parameters embedded in each output image's metadata.
- Self-contained `build.sh` (no Maven required) and headless test suites,
  including a test that the macro and the plug-in give pixel-identical results.
