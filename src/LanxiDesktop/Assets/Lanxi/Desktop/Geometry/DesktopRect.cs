using System;

namespace Lanxi.Desktop.Geometry
{
    public readonly struct DesktopRect : IEquatable<DesktopRect>
    {
        public DesktopRect(int x, int y, int width, int height)
        {
            if (width < 0)
            {
                throw new ArgumentOutOfRangeException(nameof(width));
            }

            if (height < 0)
            {
                throw new ArgumentOutOfRangeException(nameof(height));
            }

            X = x;
            Y = y;
            Width = width;
            Height = height;
        }

        public int X { get; }

        public int Y { get; }

        public int Width { get; }

        public int Height { get; }

        public int Left => X;

        public int Top => Y;

        public int Right => checked(X + Width);

        public int Bottom => checked(Y + Height);

        public DesktopPoint TopLeft => new DesktopPoint(Left, Top);

        public bool Contains(DesktopRect other)
        {
            return other.Left >= Left &&
                   other.Top >= Top &&
                   other.Right <= Right &&
                   other.Bottom <= Bottom;
        }

        public bool Equals(DesktopRect other)
        {
            return X == other.X &&
                   Y == other.Y &&
                   Width == other.Width &&
                   Height == other.Height;
        }

        public override bool Equals(object obj)
        {
            return obj is DesktopRect other && Equals(other);
        }

        public override int GetHashCode()
        {
            unchecked
            {
                var hashCode = X;
                hashCode = (hashCode * 397) ^ Y;
                hashCode = (hashCode * 397) ^ Width;
                hashCode = (hashCode * 397) ^ Height;
                return hashCode;
            }
        }

        public override string ToString()
        {
            return $"({X}, {Y}, {Width}, {Height})";
        }

        public static bool operator ==(DesktopRect left, DesktopRect right)
        {
            return left.Equals(right);
        }

        public static bool operator !=(DesktopRect left, DesktopRect right)
        {
            return !left.Equals(right);
        }
    }
}
