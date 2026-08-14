using System;
using System.Collections.Generic;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Placement
{
    public readonly struct DockPlacement
    {
        public DockPlacement(
            DockAnchor anchor,
            DesktopPoint topLeft,
            bool fullyVisible)
        {
            Anchor = anchor;
            TopLeft = topLeft;
            FullyVisible = fullyVisible;
        }

        public DockAnchor Anchor { get; }

        public DesktopPoint TopLeft { get; }

        public bool FullyVisible { get; }
    }

    public sealed class DockPlacementSolver
    {
        public DockPlacement Solve(
            DesktopRect target,
            DesktopRect pet,
            DesktopRect workArea,
            int gap,
            IReadOnlyList<DockAnchor> preference)
        {
            if (gap < 0)
            {
                throw new ArgumentOutOfRangeException(nameof(gap));
            }

            if (preference == null)
            {
                throw new ArgumentNullException(nameof(preference));
            }

            if (preference.Count == 0)
            {
                throw new ArgumentException(
                    "At least one dock anchor is required.",
                    nameof(preference));
            }

            var firstAnchor = preference[0];
            var firstCandidate = CalculateCandidate(firstAnchor, target, pet, gap);

            for (var index = 0; index < preference.Count; index++)
            {
                var anchor = preference[index];
                var candidate = index == 0
                    ? firstCandidate
                    : CalculateCandidate(anchor, target, pet, gap);
                var candidateRect = new DesktopRect(
                    candidate.X,
                    candidate.Y,
                    pet.Width,
                    pet.Height);

                if (workArea.Contains(candidateRect))
                {
                    return new DockPlacement(anchor, candidate, true);
                }
            }

            return new DockPlacement(
                firstAnchor,
                ClampIntoWorkArea(firstCandidate, pet, workArea),
                false);
        }

        private static DesktopPoint CalculateCandidate(
            DockAnchor anchor,
            DesktopRect target,
            DesktopRect pet,
            int gap)
        {
            checked
            {
                switch (anchor)
                {
                    case DockAnchor.RightBottom:
                        return new DesktopPoint(
                            target.Right + gap,
                            target.Bottom - pet.Height);
                    case DockAnchor.LeftBottom:
                        return new DesktopPoint(
                            target.Left - gap - pet.Width,
                            target.Bottom - pet.Height);
                    case DockAnchor.Top:
                        return new DesktopPoint(
                            target.Left + ((target.Width - pet.Width) / 2),
                            target.Top - gap - pet.Height);
                    case DockAnchor.Bottom:
                        return new DesktopPoint(
                            target.Left + ((target.Width - pet.Width) / 2),
                            target.Bottom + gap);
                    case DockAnchor.Free:
                        return pet.TopLeft;
                    default:
                        throw new ArgumentOutOfRangeException(nameof(anchor), anchor, null);
                }
            }
        }

        private static DesktopPoint ClampIntoWorkArea(
            DesktopPoint candidate,
            DesktopRect pet,
            DesktopRect workArea)
        {
            var x = pet.Width > workArea.Width
                ? workArea.Left
                : Clamp(candidate.X, workArea.Left, workArea.Right - pet.Width);
            var y = pet.Height > workArea.Height
                ? workArea.Top
                : Clamp(candidate.Y, workArea.Top, workArea.Bottom - pet.Height);

            return new DesktopPoint(x, y);
        }

        private static int Clamp(int value, int minimum, int maximum)
        {
            return Math.Min(Math.Max(value, minimum), maximum);
        }
    }
}
