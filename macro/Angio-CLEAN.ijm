// =============================================================================
// Angio-CLEAN - halo-artefact removal for angiogenesis assay images (ImageJ macro)
//
// Angio-CLEAN flattens the uneven background (halo) of in vitro angiogenesis
// (tube-formation) images by subtracting an estimated background, so that
// automated tools such as the Angiogenesis Analyzer for ImageJ quantify the
// vascular network more reliably.
//
// For each image (or each slice of a stack):
//   1. (optional) convert to 8-bit;
//   2. estimate the background: Gaussian blur (default, sigma 30 px),
//      rolling ball or median;
//   3. result = image - background, in 32-bit;
//   4. (optional) invert, convert to the chosen result type, stretch contrast;
//   5. save as <name><suffix>.<ext>.
//
// Written natively in the ImageJ macro language; requires only a standard
// ImageJ/Fiji installation (no extra plugins or dependencies).
//
// RUN (either option):
//   Option 1 (Recommended): Plugins > Macros > Run...  and select this file.
//   Option 2: copy this file into the ImageJ/Fiji "macros" folder and run it
//             the same way, with the file always kept in one place.
//
// This macro and the companion Angio-CLEAN_.jar plug-in open the same dialog
// with the same options and implement the same pipeline. The macro processes
// images one after another; the "Threads" option only speeds up the plug-in
// and never changes the results.
//
// Scripted/headless use: pass an argument string instead of using the dialog,
// e.g.  input=/path/in/|output=/path/out/|method=Gaussian blur|radius=30
// (keys: input output method radius result saturated format suffix strip
//  to8bit invert recursive skip stacks threads csv runlog embed;
//  booleans as true/false).
//
// License: GNU General Public License v3.0 (GPL-3.0-or-later).
// (c) 2024-2026 Francisco Rafael Jimenez-Trinidad and contributors.
// Project:  https://github.com/FRJT-BIO/ANGIO-CLEAN
// =============================================================================

requires("1.53f");

var NAME = "Angio-CLEAN";
var PFX = "angioclean.";
var fileList;     // relative paths of the images to process (filled by collect())
var nFiles;
var csvRows;      // report rows, one string per image
var logRows;      // run-log lines
// settings used inside functions (global)
var method;
var radius;
var to8bit;
var doInvert;
var resultType;
var saturated;
var recursive;
var doStacks;
var threads;

METHODS = newArray("Gaussian blur", "Rolling ball", "Median");
RESULTS = newArray("RGB (like original macro)", "32-bit (raw subtract)", "8-bit", "Same as input");
FORMATS = newArray("TIFF", "PNG", "JPEG");

// ---------------------------------------------------------------- parameters
arg = getArgument();
if (arg != "") {
    // headless / scripted: defaults unless given
    inputDir  = argValue(arg, "input", "");
    outputDir = argValue(arg, "output", "");
    method    = argValue(arg, "method", "Gaussian blur");
    radius    = parseFloat(argValue(arg, "radius", "30"));
    resultType= argValue(arg, "result", "RGB (like original macro)");
    saturated = parseFloat(argValue(arg, "saturated", "0"));
    format    = argValue(arg, "format", "TIFF");
    suffix    = argValue(arg, "suffix", "_processed");
    stripExt  = argBool(arg, "strip", true);
    doStacks  = argBool(arg, "stacks", true);
    threads   = parseInt(argValue(arg, "threads", "1"));
    to8bit    = argBool(arg, "to8bit", true);
    doInvert    = argBool(arg, "invert", false);
    recursive = argBool(arg, "recursive", false);
    skipExist = argBool(arg, "skip", false);
    csvReport = argBool(arg, "csv", true);
    runLog    = argBool(arg, "runlog", true);
    embedMeta = argBool(arg, "embed", true);
    preview   = false;
} else {
    // same dialog, defaults and remembered settings as the plug-in
    Dialog.create(NAME);
    Dialog.addMessage("Folders  (leave 'Input' empty to process the active image)");
    Dialog.addDirectory("Input directory", prefStr("input", ""), 38);
    Dialog.addDirectory("Output directory", prefStr("output", ""), 38);

    Dialog.addMessage("Background estimation");
    Dialog.addChoice("Background method", METHODS, prefChoice("method", METHODS, "Gaussian blur"));
    Dialog.addNumber("Radius or sigma", prefNum("radius", 30), 1, 6, "");
    Dialog.addCheckbox("Convert to 8-bit first (macro default)", prefBool("to8bit", true));

    Dialog.addMessage("Output");
    Dialog.addChoice("Result type", RESULTS, prefChoice("result", RESULTS, "RGB (like original macro)"));
    Dialog.addCheckbox("Invert result", prefBool("invert", false));
    Dialog.addNumber("Saturated pixels (%) for contrast (0 = off)", prefNum("saturated", 0), 2, 6, "");
    Dialog.addChoice("File format", FORMATS, prefChoice("format", FORMATS, "TIFF"));
    Dialog.addString("Filename suffix", prefStr("suffix", "_processed"), 14);
    Dialog.addCheckbox("Strip original extension", prefBool("strip", true));

    Dialog.addMessage("Batch options");
    Dialog.addCheckbox("Recursive subfolders", prefBool("recursive", false));
    Dialog.addCheckbox("Skip existing outputs", prefBool("skip", false));
    Dialog.addCheckbox("Process stacks slice-by-slice", prefBool("stacks", true));
    Dialog.addNumber("Threads", prefNum("threads", defaultThreads()), 0, 6, "");

    Dialog.addMessage("Reproducibility");
    Dialog.addCheckbox("Write CSV report", prefBool("csv", true));
    Dialog.addCheckbox("Write run log", prefBool("runlog", true));
    Dialog.addCheckbox("Embed parameters in image metadata", prefBool("embed", true));
    Dialog.addCheckbox("Preview first image before batch", false);

    Dialog.addHelp("https://github.com/FRJT-BIO/ANGIO-CLEAN");
    Dialog.show();

    inputDir  = Dialog.getString();
    outputDir = Dialog.getString();
    suffix    = Dialog.getString();
    method    = Dialog.getChoice();
    resultType= Dialog.getChoice();
    format    = Dialog.getChoice();
    radius    = Dialog.getNumber();
    saturated = Dialog.getNumber();
    threads   = maxOf(1, round(Dialog.getNumber()));
    to8bit    = Dialog.getCheckbox();
    doInvert  = Dialog.getCheckbox();
    stripExt  = Dialog.getCheckbox();
    recursive = Dialog.getCheckbox();
    skipExist = Dialog.getCheckbox();
    doStacks  = Dialog.getCheckbox();
    csvReport = Dialog.getCheckbox();
    runLog    = Dialog.getCheckbox();
    embedMeta = Dialog.getCheckbox();
    preview   = Dialog.getCheckbox();

    setPref("input", inputDir);  setPref("output", outputDir);
    setPref("method", method);   setPref("radius", jnum(radius));
    setPref("to8bit", tf(to8bit)); setPref("invert", tf(doInvert));
    setPref("result", resultType); setPref("saturated", jnum(saturated));
    setPref("format", format);   setPref("suffix", suffix);
    setPref("strip", tf(stripExt));
    setPref("recursive", tf(recursive)); setPref("skip", tf(skipExist));
    setPref("stacks", tf(doStacks)); setPref("threads", "" + threads);
    setPref("csv", tf(csvReport)); setPref("runlog", tf(runLog));
    setPref("embed", tf(embedMeta));
}

if (isNaN(radius) || radius <= 0)
    exit(NAME + ": Radius or sigma must be a positive number.");

ext = ".tif"; saveTag = "Tiff";
if (format == "PNG")  { ext = ".png"; saveTag = "PNG"; }
if (format == "JPEG") { ext = ".jpg"; saveTag = "Jpeg"; }

// --------------------------------------------- single-image (active image) mode
if (inputDir == "") {
    if (nImages == 0)
        exit(NAME + ": No input folder given and no image is open.\n"
           + "Open an image, or choose an input folder for batch mode.");
    srcTitle = getTitle();
    run("Duplicate...", "title=AngioCLEAN_src duplicate");
    resID = processImage(getImageID());
    selectImage(resID);
    newTitle = "" + stripExtension(srcTitle) + suffix;
    rename(newTitle);
    if (embedMeta) setMetadata("Info", provenance(srcTitle));
    showStatus(NAME + ": processed active image.");
    exit();
}

// ---------------------------------------------------------------- batch mode
inputDir = withSlash(inputDir);
if (!File.isDirectory(inputDir))
    exit(NAME + ": Input folder does not exist:\n" + inputDir);
if (outputDir == "")
    exit(NAME + ": Please choose an output folder for batch mode.");
outputDir = withSlash(outputDir);
makeDirs(outputDir);
if (!File.isDirectory(outputDir))
    exit(NAME + ": Could not create output folder:\n" + outputDir);

fileList = newArray(0); nFiles = 0;
collect(inputDir, "");
if (nFiles == 0) exit(NAME + ": No image files found in:\n" + inputDir);
fileList = Array.trim(fileList, nFiles);
Array.sort(fileList);

if (preview && getArgument() == "") {
    setBatchMode(true);
    open(inputDir + fileList[0]);
    pID = processImage(getImageID());
    selectImage(pID);
    rename("PREVIEW: " + baseName(fileList[0]));
    setBatchMode("show");
    go = getBoolean("Preview of the first image is shown.\nProceed to process all images?",
                    "Process all", "Cancel");
    selectImage(pID); close();
    setBatchMode(false);
    if (!go) exit(NAME + ": cancelled at preview.");
}

setBatchMode(true);
csvRows = newArray(0); logRows = newArray(0);
nOk = 0; nSkip = 0; nFail = 0;
t0 = getTime();
print("==== " + NAME + " ====");
print(replace(provenance("(batch of " + nFiles + " files)"), "\n", "  |  "));

for (i = 0; i < nFiles; i++) {
    rel = fileList[i];
    name = baseName(rel);
    sub = subDir(rel);
    targetDir = outputDir;
    if (recursive && sub != "") { targetDir = outputDir + sub; makeDirs(targetDir); }
    if (stripExt) outName = "" + stripExtension(name) + suffix + ext;
    else outName = "" + name + suffix + ext;
    outPath = targetDir + outName;
    showProgress(i, nFiles);

    if (skipExist && File.exists(outPath)) {
        nSkip++;
        addRow("" + csvCell(name) + ",skipped,,,,,,,");
        addLog("SKIP  " + name);
        continue;
    }
    t1 = getTime();
    open(inputDir + rel);
    srcID = getImageID();
    inType = typeName();
    resID = processImage(srcID);
    selectImage(resID);
    if (embedMeta) setMetadata("Info", provenance(name));
    saveAs(saveTag, outPath);
    getRawStatistics(nPix, mean, mn, mx);
    dt = getTime() - t1;
    addRow("" + csvCell(name) + ",ok," + getWidth() + "," + getHeight() + "," + inType + ","
           + typeName() + "," + fmt4g(mn) + "," + fmt4g(mx) + "," + dt);
    close();
    nOk++;
    addLog("OK    " + name + " -> " + outName + "  (" + dt + " ms)");
}
setBatchMode(false);
showProgress(1);

summary = "Done. " + nOk + " processed, " + nSkip + " skipped, " + nFail
        + " failed  (" + d2s((getTime() - t0) / 1000, 1) + " s, 1 thread(s))";
print("---------------------------");
print(summary);
showStatus(NAME + ": " + summary);

stamp = timeStamp();
if (csvReport) {
    Array.sort(csvRows);
    txt = "filename,status,width,height,input_type,output_type,min,max,time_ms\n";
    for (k = 0; k < csvRows.length; k++) txt = txt + csvRows[k] + "\n";
    File.saveString(txt, outputDir + "AngioCLEAN_report_" + stamp + ".csv");
    print("CSV report: " + outputDir + "AngioCLEAN_report_" + stamp + ".csv");
}
if (runLog) {
    Array.sort(logRows);
    txt = NAME + " run log\n" + provenance("(batch)") + "\n"
        + "input_dir=" + inputDir + "\n" + "output_dir=" + outputDir + "\n"
        + "threads=1\n"
        + "format=" + format + "  suffix=" + suffix + "\n"
        + "----------------------------------------\n";
    for (k = 0; k < logRows.length; k++) txt = txt + logRows[k] + "\n";
    txt = txt + "----------------------------------------\n" + summary + "\n";
    File.saveString(txt, outputDir + "AngioCLEAN_run_" + stamp + ".log");
    print("Run log: " + outputDir + "AngioCLEAN_run_" + stamp + ".log");
}

// =============================================================================
// Core algorithm
// =============================================================================

// Processes the image with the given ID (closed afterwards) and returns the ID
// of the new result. Stacks are processed slice by slice unless
// "Process stacks slice-by-slice" is off, in which case only the current
// slice is processed (as in the plug-in).
function processImage(id) {
    selectImage(id);
    n = nSlices;
    if (n > 1 && doStacks) {
        for (s = 1; s <= n; s++) {
            selectImage(id);
            setSlice(s);
            run("Duplicate...", "title=AngioCLEAN_slice");
            sID = getImageID();
            r = processSingle(sID);
            selectImage(r);
            rename("AngioCLEAN_res_" + IJ.pad(s, 5));
        }
        selectImage(id); close();
        run("Images to Stack", "name=AngioCLEAN_result title=AngioCLEAN_res_ use");
        return getImageID();
    }
    if (n > 1) {
        // slice-by-slice off: like the plug-in, the whole stack is converted
        // to 8-bit (if asked) and only the current slice is processed
        if (to8bit && (bitDepth() != 8 || isIndexed())) run("8-bit");
        run("Duplicate...", "title=AngioCLEAN_cur");
        cID = getImageID();
        selectImage(id); close();
        return processSingle(cID);
    }
    return processSingle(id);
}

// Single 2-D image; closes the input and returns the ID of the result.
function processSingle(id) {
    selectImage(id);
    // 1) optional 8-bit (any type other than 8-bit grey, including indexed colour)
    if (to8bit && (bitDepth() != 8 || isIndexed())) run("8-bit");
    inDepth = bitDepth();
    inIndexed = isIndexed();
    srcT = "AngioCLEAN_in" + id;
    rename(srcT);
    // 2) background estimate on a copy
    run("Duplicate...", "title=AngioCLEAN_bg");
    bID = getImageID();
    if (method == "Gaussian blur")
        run("Gaussian Blur...", "sigma=" + radius);
    else if (method == "Rolling ball")
        run("Subtract Background...", "rolling=" + radius + " create");
    else
        run("Median...", "radius=" + radius);
    // 3) subtract in 32-bit
    imageCalculator("Subtract create 32-bit", srcT, "AngioCLEAN_bg");
    rID = getImageID();
    selectImage(bID); close();
    selectImage(id); close();
    selectImage(rID);
    // 4) optional invert
    if (doInvert) run("Invert");
    // 5) result type
    if (resultType == "RGB (like original macro)") run("RGB Color");
    else if (resultType == "8-bit") run("8-bit");
    else if (resultType == "Same as input" && !inIndexed) {
        if (inDepth == 8) run("8-bit");
        else if (inDepth == 16) run("16-bit");
        else if (inDepth == 24) run("RGB Color");
    }
    // 6) optional contrast stretch
    if (saturated > 0) run("Enhance Contrast", "saturated=" + saturated);
    return getImageID();
}

// =============================================================================
// Helpers
// =============================================================================

function provenance(source) {
    getDateAndTime(y, mo, dw, d, h, mi, sec, ms);
    date = "" + y + "-" + IJ.pad(mo + 1, 2) + "-" + IJ.pad(d, 2) + " "
         + IJ.pad(h, 2) + ":" + IJ.pad(mi, 2) + ":" + IJ.pad(sec, 2);
    return NAME + "\ndate=" + date + "\nsource=" + source + "\nmethod=" + method
         + "\nradius_or_sigma=" + jnum(radius) + "\nconvert_to_8bit=" + tf(to8bit)
         + "\ninvert=" + tf(doInvert) + "\nresult_type=" + resultType
         + "\nsaturated_percent=" + jnum(saturated) + "\nimagej=" + call("ij.IJ.getFullVersion")
         + "\njava=" + call("java.lang.System.getProperty", "java.version");
}

function tf(b) { if (b) return "true"; return "false"; }

// number written as Java writes a double (30.0, 0.35)
function jnum(v) {
    if (v == round(v)) return d2s(v, 1);
    return "" + v;
}

// number written as Java's %.4g (same CSV as the plug-in)
function fmt4g(v) {
    if (v == 0) return "0.000";
    e = floor(Math.log10(abs(v)));
    r = parseFloat(d2s(v / pow(10, e), 3));
    if (abs(r) >= 10) e = e + 1;
    if (e >= -4 && e < 4) return d2s(v, 3 - e);
    m = d2s(v / pow(10, e), 3);
    sg = "+"; if (e < 0) sg = "-";
    return m + "e" + sg + IJ.pad(abs(e), 2);
}

function csvCell(t) {
    if (indexOf(t, ",") >= 0 || indexOf(t, "\"") >= 0)
        return "\"" + replace(t, "\"", "\"\"") + "\"";
    return t;
}

function defaultThreads() {
    return parseInt(call("ij.util.ThreadUtil.getNbCpus"));
}

function typeName() {
    b = bitDepth();
    if (isIndexed()) return "8-bit-color";
    if (b == 24) return "RGB";
    if (b == 8) return "8-bit";
    if (b == 16) return "16-bit";
    if (b == 32) return "32-bit";
    return "?";
}

function collect(root, rel) {
    list = getFileList(root + rel);
    for (k = 0; k < list.length; k++) {
        item = list[k];
        if (endsWith(item, "/")) {
            if (recursive) collect(root, rel + item);
        } else if (!startsWith(item, ".") && isImage(item)) {
            if (nFiles == fileList.length) fileList = Array.concat(fileList, newArray(64));
            fileList[nFiles] = rel + item;
            nFiles++;
        }
    }
}

function isImage(n) {
    exts = newArray(".tif", ".tiff", ".jpg", ".jpeg", ".png", ".bmp", ".gif");
    l = toLowerCase(n);
    for (k = 0; k < exts.length; k++) if (endsWith(l, exts[k])) return true;
    return false;
}

function addRow(r) { csvRows = Array.concat(csvRows, r); }
function addLog(l) { logRows = Array.concat(logRows, l); print(l); }

function baseName(p) {
    k = lastIndexOf(p, "/");
    if (k < 0) return p;
    return substring(p, k + 1);
}
function subDir(p) {
    k = lastIndexOf(p, "/");
    if (k < 0) return "";
    return substring(p, 0, k + 1);
}
function stripExtension(n) {
    k = lastIndexOf(n, ".");
    if (k > 0) return substring(n, 0, k);
    return n;
}
function withSlash(d) {
    if (endsWith(d, "/") || endsWith(d, "\\")) return d;
    return d + File.separator;
}
function makeDirs(d) {
    if (File.isDirectory(d)) return;
    d2 = d;
    if (endsWith(d2, "/") || endsWith(d2, "\\")) d2 = substring(d2, 0, lengthOf(d2) - 1);
    parent = File.getParent(d2);
    if (parent != "" && !File.isDirectory(parent)) makeDirs(parent);
    File.makeDirectory(d2);
}
function timeStamp() {
    getDateAndTime(y, mo, dw, d, h, mi, sec, ms);
    return "" + y + IJ.pad(mo + 1, 2) + IJ.pad(d, 2) + "_" + IJ.pad(h, 2)
         + IJ.pad(mi, 2) + IJ.pad(sec, 2);
}

// remembered settings (shared with the plug-in through ImageJ's preferences)
function prefStr(key, def) { return call("ij.Prefs.get", PFX + key, def); }
function prefNum(key, def) {
    v = parseFloat(call("ij.Prefs.get", PFX + key, "" + def));
    if (isNaN(v)) return def;
    return v;
}
function prefBool(key, def) {
    v = call("ij.Prefs.get", PFX + key, "" + def);
    if (v == "true" || v == "1") return true;
    if (v == "false" || v == "0") return false;
    return def;
}
function prefChoice(key, allowed, def) {
    v = call("ij.Prefs.get", PFX + key, def);
    for (k = 0; k < allowed.length; k++) if (allowed[k] == v) return v;
    return def;
}
function setPref(key, value) { call("ij.Prefs.set", PFX + key, value); }

function argBool(s, key, def) {
    v = argValue(s, key, "" + def);
    if (v == "true" || v == "1") return true;
    return false;
}

function argValue(s, key, def) {
    parts = split(s, "|");
    for (k = 0; k < parts.length; k++) {
        if (startsWith(parts[k], key + "=")) return substring(parts[k], lengthOf(key) + 1);
    }
    return def;
}

// 8-bit image with a colour lookup table (ImageJ "8-bit Color" type)
function isIndexed() {
    if (bitDepth() != 8) return false;
    if (is("grayscale")) return false;
    return true;
}
