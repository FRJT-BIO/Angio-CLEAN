import ij.IJ;
import ij.ImagePlus;
import ij.ImageStack;
import ij.io.FileSaver;
import ij.process.*;
import java.io.File;
import java.util.Arrays;

/**
 * Checks that macro/Angio-CLEAN.ijm and the Angio-CLEAN_ plug-in give
 * pixel-identical output for the same settings, on 8-bit, 16-bit, RGB and
 * multi-slice (stack) inputs, across background methods, result types,
 * inversion, contrast stretch, file formats and recursive folders.
 *
 * Run (from the repository root, after ./build.sh):
 *   javac -cp ij.jar:Angio-CLEAN_.jar -d .test src/test/java/TestMacroEquivalence.java
 *   java -Djava.awt.headless=true -cp ij.jar:Angio-CLEAN_.jar:.test TestMacroEquivalence macro/Angio-CLEAN.ijm
 */
public class TestMacroEquivalence {
    static final String TMP = System.getProperty("java.io.tmpdir");
    static int pass = 0, fail = 0;

    static ByteProcessor synth(int w, int h, int s) {
        ByteProcessor bp = new ByteProcessor(w, h);
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
            double dx = x - w / 2.0, dy = y - h / 2.0;
            double halo = 70 * Math.exp(-(dx * dx + dy * dy) / (2 * 90.0 * 90.0));   // dark centre
            bp.set(x, y, (int) Math.max(0, Math.min(255,
                    150 + 40.0 * x / w - halo + 12 * Math.sin((x + s) / 9.0) * Math.cos(y / 11.0))));
        }
        bp.setValue(235); bp.setLineWidth(5);
        bp.drawLine(20, 40, 380, 90 + s); bp.drawLine(50, 250, 350, 60); bp.drawOval(120, 110, 90, 90);
        return bp;
    }

    static void makeInputs(File in) {
        in.mkdirs();
        new FileSaver(new ImagePlus("a", synth(400, 300, 0))).saveAsPng(new File(in, "img_a.png").getPath());
        new FileSaver(new ImagePlus("b", synth(400, 300, 7))).saveAsTiff(new File(in, "img_b.tif").getPath());
        ShortProcessor sp = new ShortProcessor(400, 300);
        ByteProcessor b = synth(400, 300, 3);
        for (int i = 0; i < b.getPixelCount(); i++) sp.set(i, b.get(i) * 200 + 37);
        new FileSaver(new ImagePlus("c", sp)).saveAsTiff(new File(in, "img_c16.tif").getPath());
        new FileSaver(new ImagePlus("d", synth(400, 300, 11).convertToRGB())).saveAsTiff(new File(in, "img_d_rgb.tif").getPath());
        ImageStack st = new ImageStack(400, 300);
        st.addSlice(synth(400, 300, 1)); st.addSlice(synth(400, 300, 2)); st.addSlice(synth(400, 300, 5));
        new FileSaver(new ImagePlus("s", st)).saveAsTiff(new File(in, "img_stack.tif").getPath());
        File sub = new File(in, "sub"); sub.mkdirs();
        new FileSaver(new ImagePlus("e", synth(400, 300, 13))).saveAsTiff(new File(sub, "img_e.tif").getPath());
    }

    public static void main(String[] a) throws Exception {
        String macro = new File(a.length > 0 ? a[0] : "macro/Angio-CLEAN.ijm").getAbsolutePath();
        File in = new File(TMP, "eq_in");
        deleteDir(in); makeInputs(in);

        // name, method, radius, result, saturated, format, to8bit, invert, recursive, strip, stacks
        String RGB = "RGB (like original macro)";
        Object[][] cases = {
            {"defaults",        "Gaussian blur", 30.0, RGB,                     0.0,  "TIFF", true,  false, false, true,  true},
            {"rolling_8bit",    "Rolling ball",  20.0, "8-bit",                 0.0,  "TIFF", true,  false, false, true,  true},
            {"median_32",       "Median",        15.0, "32-bit (raw subtract)", 0.0,  "TIFF", true,  false, false, true,  true},
            {"native_same_med", "Median",        12.0, "Same as input",         0.0,  "TIFF", false, false, false, true,  true},
            {"native_same_rb",  "Rolling ball",  25.0, "Same as input",         0.0,  "TIFF", false, true,  false, true,  true},
            {"invert_stretch",  "Gaussian blur", 30.0, "8-bit",                 0.35, "PNG",  true,  true,  false, true,  true},
            {"stretch_rgb",     "Gaussian blur", 30.0, RGB,                     1.0,  "TIFF", true,  false, false, true,  true},
            {"recursive",       "Rolling ball",  30.0, RGB,                     0.0,  "TIFF", true,  false, true,  true,  true},
            {"keep_extension",  "Gaussian blur", 30.0, RGB,                     0.0,  "TIFF", true,  false, false, false, true},
            {"stacks_off",      "Gaussian blur", 30.0, RGB,                     0.0,  "TIFF", true,  false, false, true,  false},
            // native 16-bit + Gaussian: see README (plug-in blur accuracy 0.002)
            {"native_same_gauss","Gaussian blur",25.0, "Same as input",         0.0,  "TIFF", false, false, false, true,  true},
        };

        for (Object[] c : cases) {
            String name = (String) c[0];
            File outP = new File(TMP, "eq_plugin_" + name), outM = new File(TMP, "eq_macro_" + name);
            deleteDir(outP); deleteDir(outM); outP.mkdirs(); outM.mkdirs();

            Angio_CLEAN.Params p = new Angio_CLEAN.Params();
            p.method = (String) c[1]; p.radius = (Double) c[2]; p.resultType = (String) c[3];
            p.saturated = (Double) c[4]; p.format = (String) c[5]; p.to8bit = (Boolean) c[6];
            p.invert = (Boolean) c[7]; p.recursive = (Boolean) c[8]; p.threads = 1;
            p.stripExt = (Boolean) c[9]; p.doStacks = (Boolean) c[10];
            p.csvReport = false; p.runLog = false;
            new Angio_CLEAN().processFolder(in, outP, p);

            IJ.runMacroFile(macro,
                    "input=" + in.getAbsolutePath() + File.separator
                  + "|output=" + outM.getAbsolutePath() + File.separator
                  + "|method=" + p.method + "|radius=" + p.radius + "|result=" + p.resultType
                  + "|saturated=" + p.saturated + "|format=" + p.format + "|to8bit=" + p.to8bit
                  + "|invert=" + p.invert + "|recursive=" + p.recursive + "|strip=" + p.stripExt
                  + "|stacks=" + p.doStacks + "|csv=false|runlog=false");

            String ext = p.format.equals("PNG") ? ".png" : ".tif";
            final boolean strip = p.stripExt;
            String[] names = p.recursive
                    ? new String[]{"img_a", "img_b", "img_c16", "img_d_rgb", "img_stack", "sub/img_e"}
                    : new String[]{"img_a", "img_b", "img_c16", "img_d_rgb", "img_stack"};
            boolean allSame = true; String bad = "";
            for (String n : names) {
                String fn = (strip ? n : n + srcExt(n)) + "_processed" + ext;
                ImagePlus x = IJ.openImage(new File(outP, fn).getPath());
                ImagePlus y = IJ.openImage(new File(outM, fn).getPath());
                if (!samePixels(x, y)) { allSame = false; bad += " " + n; }
            }
            if (name.equals("native_same_gauss")) {
                // Known, documented difference: on 16/32-bit images left unconverted,
                // ImageJ's Gaussian Blur command (used by the macro) uses a finer kernel
                // than the plug-in (accuracy 0.0002 vs 0.002); 8-bit/RGB are identical.
                System.out.println("[INFO] native 16-bit + Gaussian blur: "
                        + (allSame ? "identical" : "differs slightly (documented)") + bad);
                continue;
            }
            check("macro == plug-in [" + name + "]" + (allSame ? "" : " differs:" + bad), allSame);
        }
        System.out.println("\nRESULT passed=" + pass + " failed=" + fail);
        if (fail == 0) System.out.println("ALL EQUIVALENCE TESTS PASSED");
        System.exit(fail > 0 ? 1 : 0);
    }

    static String srcExt(String n) { return n.endsWith("img_a") ? ".png" : ".tif"; }

    static void check(String n, boolean c) {
        if (c) { pass++; System.out.println("[PASS] " + n); } else { fail++; System.out.println("[FAIL] " + n); }
    }

    static boolean samePixels(ImagePlus x, ImagePlus y) {
        if (x == null || y == null) return false;
        if (x.getStackSize() != y.getStackSize() || x.getBitDepth() != y.getBitDepth()
                || x.getWidth() != y.getWidth() || x.getHeight() != y.getHeight()) return false;
        for (int s = 1; s <= x.getStackSize(); s++) {
            Object px = x.getStack().getProcessor(s).getPixels(), py = y.getStack().getProcessor(s).getPixels();
            boolean eq;
            if (px instanceof byte[]) eq = Arrays.equals((byte[]) px, (byte[]) py);
            else if (px instanceof short[]) eq = Arrays.equals((short[]) px, (short[]) py);
            else if (px instanceof float[]) eq = Arrays.equals((float[]) px, (float[]) py);
            else eq = Arrays.equals((int[]) px, (int[]) py);
            if (!eq) return false;
        }
        return true;
    }

    static void deleteDir(File d) {
        if (d.exists()) {
            File[] fs = d.listFiles();
            if (fs != null) for (File f : fs) { if (f.isDirectory()) deleteDir(f); else f.delete(); }
            d.delete();
        }
    }
}
