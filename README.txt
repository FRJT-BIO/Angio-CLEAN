========================================================================
  ANGIO-CLEAN
========================================================================

A free, open-source ImageJ/Fiji tool that removes the halo artefact
from in vitro angiogenesis assay images to improve automated
quantification.

Angio-CLEAN flattens the uneven background (halo) of tube-formation
images by subtracting an estimated background, so that automated tools
such as the Angiogenesis Analyzer for ImageJ quantify the vascular
network more reliably. It runs in batch on whole folders, keeps a
record of the parameters used for every image, and needs no
programming.

Two interchangeable ways to run it, both implementing the same pipeline
with the same options and results:

  macro/Angio-CLEAN.ijm     self-contained ImageJ macro (no plugins or
                            dependencies)
  plugin/Angio-CLEAN_.jar   pre-built Java plug-in for the Plugins menu

License : GNU General Public License v3.0 (see the LICENSE file)


------------------------------------------------------------------------
  GET THE FILES
------------------------------------------------------------------------

  On the GitHub page click the green "Code" button and choose
  "Download ZIP" (or run
  git clone https://github.com/FRJT-BIO/ANGIO-CLEAN.git), then unzip it.


------------------------------------------------------------------------
  A. RUN AS A MACRO (no dependencies, recommended)
------------------------------------------------------------------------

  Option 1 (Recommended) - run it from the menu (easiest):
    In ImageJ/Fiji open  Plugins > Macros > Run...  and select
    macro/Angio-CLEAN.ijm  from the unzipped folder. Nothing to copy or
    install.

  Option 2 - copy the file:
    Copy  macro/Angio-CLEAN.ijm  into your  Fiji.app/macros  folder,
    then run it the same way (Plugins > Macros > Run...), with the file
    always kept in one place.


------------------------------------------------------------------------
  B. RUN AS A PRE-BUILT PLUG-IN
------------------------------------------------------------------------

  Use  plugin/Angio-CLEAN_.jar  (or download it from the repository's
  "Releases" page).

  Option 1 (Recommended) - install it from the menu (easiest):
    In ImageJ/Fiji open  Plugins > Install... , select
    Angio-CLEAN_.jar , then restart ImageJ/Fiji. It appears under
    Plugins > Angio-CLEAN...

  Option 2 - copy the file:
    Copy  Angio-CLEAN_.jar  into your  Fiji.app/plugins  folder and
    restart ImageJ/Fiji. Run it from  Plugins > Angio-CLEAN...

  No compilation or dependencies required.

  KEEP THE UNDERSCORE in Angio-CLEAN_.jar. ImageJ only scans a plug-in
  JAR whose file name contains an underscore; renamed to
  Angio-CLEAN.jar the plug-in will not appear in the menu. The menu
  command is still "Angio-CLEAN...".

  Compatibility: the plug-in is built for Java 8, so it runs on
  ImageJ/Fiji installations bundling Java 8 or any newer Java.


------------------------------------------------------------------------
  USAGE
------------------------------------------------------------------------

  Both the macro and the plug-in open the same dialog:

  Folders (leave Input empty to process the active image)
  Input directory      Folder of images to process. Leave empty to
                       process the image currently open instead.
  Output directory     Where processed images are written (batch).

  Background estimation
  Background method    Gaussian blur (default), Rolling ball, Median.
  Radius or sigma      Sigma for Gaussian, radius for the others
                       (pixels; default 30).
  Convert to 8-bit     On (default) = validated pipeline. Off = keep
  first                the native bit depth (e.g. 16-bit).

  Output
  Result type          RGB (like original macro) (default),
                       32-bit (raw subtract), 8-bit, Same as input.
  Invert result        Flip intensities (for dark-on-light vessels).
  Saturated pixels (%) Optional contrast stretch (0 = off, default).
  File format          TIFF (default) / PNG / JPEG.
  Filename suffix      Appended to each output name (_processed).
  Strip original       On (default): img.tif -> img_processed.tif.
  extension            Off: img.tif_processed.tif.

  Batch options
  Recursive subfolders Process sub-folders, mirroring the structure.
  Skip existing        Do not reprocess files already produced.
  Process stacks       On (default): every slice of a multi-page image
  slice-by-slice       is processed. Off: only the current slice.
  Threads              Images processed in parallel by the plug-in
                       (default: all CPU cores). Results do not depend
                       on it; the macro works one image at a time.

  Reproducibility
  CSV report / log     Reproducibility outputs (see below).
  Embed parameters     Store the exact settings in each output image.
  Preview first        Show the first result and confirm before the
                       whole batch.

  Supported inputs:  .tif .tiff .jpg .jpeg .png .bmp .gif
  Settings are remembered between sessions and shared by the macro and
  the plug-in.

  Note: with "Convert to 8-bit first" off, 16-bit or 32-bit images
  processed with the Gaussian blur can differ by a few grey levels
  between macro and plug-in (ImageJ's Gaussian Blur command uses a finer
  kernel for those bit depths). With the defaults, and for 8-bit and RGB
  images, the results are identical.

  Algorithm (for each image or slice):
    1. (optional) convert to 8-bit;
    2. estimate the background (Gaussian / rolling ball / median);
    3. result = image - background, in 32-bit float;
    4. (optional) invert, convert to the chosen result type, stretch;
    5. save.
  The defaults (Gaussian blur, sigma 30, 8-bit, RGB, TIFF) are the
  validated Angio-CLEAN pipeline.

  Outputs (in the output folder):
    - <name>_processed.<ext> : the processed image.
    - AngioCLEAN_report_<timestamp>.csv : per-image status, size,
      type, min/max, time.
    - AngioCLEAN_run_<timestamp>.log : full parameter set, software
      versions, per-file log.
    - The exact parameters are also embedded in each output image's
      metadata (Image > Show Info... in ImageJ).


------------------------------------------------------------------------
  BUILD FROM SOURCE
------------------------------------------------------------------------

  The plug-in source is in src/ (GPL-3.0). End users do not need it.

  Option A - Maven (standard ImageJ ecosystem):
      mvn clean package
      -> target/Angio-CLEAN_-1.0.0.jar

  Option B - No Maven (self-contained script):
      ./build.sh
      -> Angio-CLEAN_.jar

  build.sh fetches the dependency-free ImageJ1 source, compiles it into
  a local ij.jar, then builds the plug-in (targeting Java 8).

  Tests:
      ./build.sh
      mkdir -p .test
      javac -cp ij.jar:Angio-CLEAN_.jar -d .test \
            src/test/java/TestAngioCLEAN.java \
            src/test/java/TestMacroEquivalence.java
      xvfb-run -a java -cp ij.jar:Angio-CLEAN_.jar:.test TestAngioCLEAN
      xvfb-run -a java -cp ij.jar:Angio-CLEAN_.jar:.test \
            TestMacroEquivalence macro/Angio-CLEAN.ijm


------------------------------------------------------------------------
  HOW TO CITE
------------------------------------------------------------------------

  Angio-CLEAN is free to use under the GPL-3.0 license. If you use it
  in work that leads to a publication, please also cite the article
  describing the tool:

      Jimenez-Trinidad FR, Sardine Rama A, et al. Angio-CLEAN: a
      user-friendly, open-source ImageJ/Fiji tool to improve image
      quality for automated angiogenesis quantification.
      DOI: to be added upon publication.

  A CITATION.cff file is included, so GitHub shows a "Cite this
  repository" button in the sidebar.


------------------------------------------------------------------------
  LICENSE
------------------------------------------------------------------------

  GNU General Public License v3.0 (see the LICENSE file).
  (c) 2024-2026 Francisco Rafael Jimenez-Trinidad and contributors.


------------------------------------------------------------------------
  ACKNOWLEDGEMENTS
------------------------------------------------------------------------

  Built on ImageJ (Wayne Rasband, NIH). Companion tool to SMART-Wound
  (https://github.com/FRJT-BIO/SMART-WOUND).
