using System;

namespace Lanxi.Desktop.Geometry
{
    public readonly struct DesktopPoint : IEquatable<DesktopPoint>
    {
        public DesktopPoint(int x, int y)
        {
            X = x;
            Y = y;
        }

        public int X { get; }

        public int Y { get; }

        public bool Equals(DesktopPoint other)
        {
            return X == other.X && Y == other.Y;
        }

        public override bool Equals(object obj)
        {
            return obj is DesktopPoint other && Equals(other);
        }

        public override int GetHashCode()
        {
            unchecked
            {
                return (X * 397) ^ Y;
            }
        }

        public override string ToString()
        {
            return $"({X}, {Y})";
        }

        public static bool operator ==(DesktopPoint left, DesktopPoint right)
        {
            return left.Equals(right);
        }

        public static bool operator !=(DesktopPoint left, DesktopPoint right)
        {
            return !left.Equals(right);
        }
    }
}
