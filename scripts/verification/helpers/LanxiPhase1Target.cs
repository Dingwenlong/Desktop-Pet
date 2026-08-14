using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Windows.Forms;

namespace Lanxi.Verification
{
    internal static class LanxiPhase1TargetProgram
    {
        [STAThread]
        public static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new SafeTargetForm(ParseLogPath(args)));
        }

        private static string ParseLogPath(string[] args)
        {
            const string prefix = "--log=";
            foreach (string argument in args)
            {
                if (!argument.StartsWith(
                        prefix,
                        StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }

                string value = argument.Substring(prefix.Length).Trim('"');
                if (string.IsNullOrWhiteSpace(value) ||
                    !Path.IsPathRooted(value))
                {
                    break;
                }

                return Path.GetFullPath(value);
            }

            throw new ArgumentException("Expected --log=<absolute path>.");
        }
    }

    internal sealed class SafeTargetForm : Form
    {
        private const int TileSize = 40;
        private readonly string logPath;
        private int clickCount;
        private Point? lastClick;

        internal SafeTargetForm(string logPath)
        {
            this.logPath = logPath;
            Text = "LANXI SAFE TARGET";
            StartPosition = FormStartPosition.Manual;
            Location = new Point(80, 80);
            ClientSize = new Size(640, 900);
            FormBorderStyle = FormBorderStyle.None;
            MaximizeBox = false;
            MinimizeBox = false;
            DoubleBuffered = true;
        }

        protected override bool ShowWithoutActivation
        {
            get { return true; }
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            string directory = Path.GetDirectoryName(logPath);
            if (string.IsNullOrEmpty(directory))
            {
                throw new InvalidOperationException("Log directory is missing.");
            }

            Directory.CreateDirectory(directory);
            File.WriteAllText(
                logPath,
                "READY " + Process.GetCurrentProcess().Id + Environment.NewLine,
                new UTF8Encoding(false));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            for (int y = 0; y < ClientSize.Height; y += TileSize)
            {
                for (int x = 0; x < ClientSize.Width; x += TileSize)
                {
                    Color color = ((x / TileSize) + (y / TileSize)) % 2 == 0
                        ? Color.FromArgb(21, 196, 214)
                        : Color.FromArgb(232, 250, 252);
                    using (Brush brush = new SolidBrush(color))
                    {
                        e.Graphics.FillRectangle(brush, x, y, TileSize, TileSize);
                    }
                }
            }

            using (Brush panel = new SolidBrush(Color.FromArgb(230, 0, 38, 48)))
            using (Brush text = new SolidBrush(Color.White))
            using (Font heading = new Font("Segoe UI", 20, FontStyle.Bold))
            using (Font detail = new Font("Segoe UI", 12, FontStyle.Regular))
            {
                e.Graphics.FillRectangle(panel, 24, 24, 430, 120);
                e.Graphics.DrawString("LANXI SAFE TARGET", heading, text, 42, 42);
                string last = lastClick.HasValue
                    ? lastClick.Value.X + "," + lastClick.Value.Y
                    : "none";
                e.Graphics.DrawString(
                    "Local checkerboard only\nClicks: " + clickCount +
                    "  Last: " + last,
                    detail,
                    text,
                    44,
                    88);
            }
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            clickCount++;
            lastClick = e.Location;
            File.AppendAllText(
                logPath,
                "CLICK " + DateTime.UtcNow.ToString("o") +
                " X=" + e.X + " Y=" + e.Y + Environment.NewLine,
                new UTF8Encoding(false));
            Invalidate();
        }
    }
}
