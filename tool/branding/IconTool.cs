// Builds the app icons from assets/branding/icon-source.png (see
// tool/branding/make_icons.ps1). System.Drawing only; no external tools.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;

public static class IconTool
{
    // Background of the source: navy, lighter in the middle.
    public static readonly Color Edge = Color.FromArgb(18, 38, 80);
    public static readonly Color Middle = Color.FromArgb(32, 74, 122);

    static byte[] Pixels(Bitmap b, out int stride)
    {
        var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        stride = d.Stride;
        var px = new byte[d.Stride * b.Height];
        Marshal.Copy(d.Scan0, px, 0, px.Length);
        b.UnlockBits(d);
        return px;
    }

    static void Write(Bitmap b, byte[] px)
    {
        var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        Marshal.Copy(px, 0, d.Scan0, px.Length);
        b.UnlockBits(d);
    }

    // A pixel that belongs to the picture, not to the navy background.
    static bool IsArt(byte bl, byte g, byte r)
    {
        int lum = (r * 3 + g * 6 + bl) / 10;
        bool navy = bl > r + 25 && bl > g && lum < 95;
        return !navy && lum > 40;
    }

    /// Bounding box of the picture inside [area].
    public static Rectangle ArtBounds(Bitmap src, Rectangle area, int minRun)
    {
        int stride; var px = Pixels(src, out stride);
        int x0 = int.MaxValue, y0 = int.MaxValue, x1 = -1, y1 = -1;
        for (int y = area.Top; y < area.Bottom; y++)
        {
            int run = 0;
            for (int x = area.Left; x < area.Right; x++)
            {
                int i = y * stride + x * 4;
                if (IsArt(px[i], px[i + 1], px[i + 2])) { run++; } else { run = 0; }
                if (run >= minRun)
                {
                    int xs = x - run + 1;
                    if (xs < x0) x0 = xs; if (x > x1) x1 = x;
                    if (y < y0) y0 = y; if (y > y1) y1 = y;
                }
            }
        }
        return Rectangle.FromLTRB(x0, y0, x1 + 1, y1 + 1);
    }

    /// The navy background, square, full bleed.
    public static Bitmap Background(int size)
    {
        var b = new Bitmap(size, size, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(b))
        using (var path = new GraphicsPath())
        {
            g.Clear(Edge);
            float r = size * 0.72f;
            path.AddEllipse(size / 2f - r, size * 0.46f - r, 2 * r, 2 * r);
            using (var brush = new PathGradientBrush(path))
            {
                brush.CenterColor = Middle;
                brush.SurroundColors = new[] { Edge };
                brush.CenterPoint = new PointF(size / 2f, size * 0.46f);
                g.FillPath(brush, path);
            }
        }
        return b;
    }

    /// [crop] of [src], scaled to [scale] × size wide and centred, with its
    /// background faded out near the edges: transparent outside, so it can be
    /// laid on any navy background.
    public static Bitmap Art(Bitmap src, Rectangle crop, int size, float scale, float centerY, int feather)
    {
        var cut = new Bitmap(crop.Width, crop.Height, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(cut))
        {
            g.DrawImage(src, new Rectangle(0, 0, crop.Width, crop.Height), crop, GraphicsUnit.Pixel);
        }
        int stride; var px = Pixels(cut, out stride);
        for (int y = 0; y < cut.Height; y++)
        {
            for (int x = 0; x < cut.Width; x++)
            {
                int i = y * stride + x * 4;
                byte bl = px[i], gr = px[i + 1], r = px[i + 2];
                // Background pixels become transparent, art stays; a soft
                // edge near the crop border hides what is left.
                int d = Math.Min(Math.Min(x, y), Math.Min(cut.Width - 1 - x, cut.Height - 1 - y));
                double edge = Math.Min(1.0, d / (double)feather);
                double a = IsArt(bl, gr, r) ? 1.0 : Bgness(bl, gr, r);
                px[i + 3] = (byte)(255 * a * edge);
            }
        }
        Write(cut, px);
        int w = (int)(size * scale), h = (int)(w * crop.Height / (double)crop.Width);
        var outB = new Bitmap(size, size, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(outB))
        {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.DrawImage(cut, new Rectangle((size - w) / 2, (int)(size * centerY - h / 2.0), w, h));
        }
        cut.Dispose();
        return outB;
    }

    // Opacity for a pixel that is not clearly art: glow around the glass and
    // shadows stay partly visible, flat navy disappears.
    static double Bgness(byte bl, byte g, byte r)
    {
        int lum = (r * 3 + g * 6 + bl) / 10;
        double t = (lum - 55) / 45.0;
        return Math.Max(0, Math.Min(1, t));
    }

    /// A flat version of the picture for 16 to 32 px: the magnifier with the
    /// lightning bolt, in the source's colours, on the navy background. The
    /// book and the speed lines would only blur at that size.
    public static Bitmap Glyph(int size)
    {
        var b = Background(size);
        float s = size / 100f;
        using (var g = Graphics.FromImage(b))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            // Handle, from the lens towards the bottom left.
            using (var handle = new Pen(Color.FromArgb(214, 48, 58), 15 * s))
            {
                handle.StartCap = LineCap.Round; handle.EndCap = LineCap.Round;
                g.DrawLine(handle, 37 * s, 63 * s, 17 * s, 83 * s);
            }
            // Lens: light blue glass in a silver rim (the source's dark rim vanishes
            // on navy at 16 px).
            var lens = new RectangleF(30 * s, 12 * s, 56 * s, 56 * s);
            using (var path = new GraphicsPath())
            {
                path.AddEllipse(lens);
                using (var glass = new PathGradientBrush(path))
                {
                    glass.CenterColor = Color.FromArgb(205, 240, 250);
                    glass.SurroundColors = new[] { Color.FromArgb(92, 178, 214) };
                    glass.CenterPoint = new PointF(52 * s, 32 * s);
                    g.FillEllipse(glass, lens);
                }
            }
            using (var rim = new Pen(Color.FromArgb(176, 190, 210), 7 * s)) { g.DrawEllipse(rim, lens); }
            // Bolt.
            var bolt = new[]
            {
                new PointF(63 * s, 19 * s), new PointF(48 * s, 42 * s), new PointF(57 * s, 42 * s),
                new PointF(51 * s, 61 * s), new PointF(68 * s, 35 * s), new PointF(59 * s, 35 * s),
                new PointF(66 * s, 19 * s),
            };
            using (var fill = new SolidBrush(Color.FromArgb(252, 196, 40))) { g.FillPolygon(fill, bolt); }
            using (var edge = new Pen(Color.FromArgb(214, 130, 20), 1.6f * s)) { g.DrawPolygon(edge, bolt); }
        }
        return b;
    }

    public static Bitmap Over(Bitmap under, Bitmap over)
    {
        var b = new Bitmap(under);
        using (var g = Graphics.FromImage(b)) { g.DrawImage(over, 0, 0, b.Width, b.Height); }
        return b;
    }

    public static Bitmap Resize(Bitmap src, int size)
    {
        var b = new Bitmap(size, size, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(b))
        {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.DrawImage(src, 0, 0, size, size);
        }
        return b;
    }

    /// The same, inside a rounded square with transparent corners.
    public static Bitmap Rounded(Bitmap src, int size, float radius)
    {
        var b = new Bitmap(size, size, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(b))
        using (var path = new GraphicsPath())
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            float d = radius * 2 * size;
            path.AddArc(0, 0, d, d, 180, 90);
            path.AddArc(size - d, 0, d, d, 270, 90);
            path.AddArc(size - d, size - d, d, d, 0, 90);
            path.AddArc(0, size - d, d, d, 90, 90);
            path.CloseFigure();
            using (var brush = new TextureBrush(Resize(src, size)))
            {
                g.FillPath(brush, path);
            }
        }
        return b;
    }

    public static void SavePng(Bitmap b, string path)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        b.Save(path, ImageFormat.Png);
    }

    /// A .ico with PNG images of the given sizes (Windows Vista and later).
    public static void SaveIco(IList<Bitmap> images, string path)
    {
        var pngs = new List<byte[]>();
        foreach (var im in images)
        {
            using (var ms = new MemoryStream()) { im.Save(ms, ImageFormat.Png); pngs.Add(ms.ToArray()); }
        }
        using (var f = new BinaryWriter(File.Create(path)))
        {
            f.Write((short)0); f.Write((short)1); f.Write((short)images.Count);
            int offset = 6 + 16 * images.Count;
            for (int i = 0; i < images.Count; i++)
            {
                int s = images[i].Width;
                f.Write((byte)(s >= 256 ? 0 : s)); f.Write((byte)(s >= 256 ? 0 : s));
                f.Write((byte)0); f.Write((byte)0);
                f.Write((short)1); f.Write((short)32);
                f.Write(pngs[i].Length); f.Write(offset);
                offset += pngs[i].Length;
            }
            foreach (var p in pngs) f.Write(p);
        }
    }
}
