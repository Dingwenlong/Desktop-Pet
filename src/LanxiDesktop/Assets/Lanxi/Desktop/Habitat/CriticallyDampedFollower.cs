using System;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Habitat
{
    public sealed class CriticallyDampedFollower
    {
        private const double MaximumDeltaSeconds = 0.05;

        private readonly double smoothTimeSeconds;
        private readonly double snapDistancePixels;
        private double velocityX;
        private double velocityY;

        public CriticallyDampedFollower(
            DesktopRect workArea,
            double smoothTimeSeconds = 0.18)
        {
            if (workArea.Width <= 0 || workArea.Height <= 0)
            {
                throw new ArgumentOutOfRangeException(nameof(workArea));
            }

            if (double.IsNaN(smoothTimeSeconds) ||
                double.IsInfinity(smoothTimeSeconds) ||
                smoothTimeSeconds <= 0d)
            {
                throw new ArgumentOutOfRangeException(nameof(smoothTimeSeconds));
            }

            this.smoothTimeSeconds = smoothTimeSeconds;
            snapDistancePixels = Math.Sqrt(
                ((double)workArea.Width * workArea.Width) +
                ((double)workArea.Height * workArea.Height));
        }

        public DesktopPoint Step(
            DesktopPoint current,
            DesktopPoint target,
            float deltaSeconds)
        {
            var offsetX = (double)target.X - current.X;
            var offsetY = (double)target.Y - current.Y;
            var distance = Math.Sqrt((offsetX * offsetX) + (offsetY * offsetY));
            if (distance > snapDistancePixels)
            {
                ResetVelocity();
                return target;
            }

            if (current == target)
            {
                ResetVelocity();
                return target;
            }

            var delta = ClampDelta(deltaSeconds);
            if (delta <= 0d)
            {
                return current;
            }

            var nextX = SmoothAxis(
                current.X,
                target.X,
                ref velocityX,
                delta);
            var nextY = SmoothAxis(
                current.Y,
                target.Y,
                ref velocityY,
                delta);

            var result = new DesktopPoint(
                RoundAndClamp(nextX, current.X, target.X),
                RoundAndClamp(nextY, current.Y, target.Y));
            if (result == target)
            {
                ResetVelocity();
            }

            return result;
        }

        private double SmoothAxis(
            double current,
            double target,
            ref double velocity,
            double deltaSeconds)
        {
            var omega = 2d / smoothTimeSeconds;
            var scaledDelta = omega * deltaSeconds;
            var decay = 1d /
                (1d + scaledDelta +
                 (0.48d * scaledDelta * scaledDelta) +
                 (0.235d * scaledDelta * scaledDelta * scaledDelta));
            var change = current - target;
            var temporary = (velocity + (omega * change)) * deltaSeconds;
            velocity = (velocity - (omega * temporary)) * decay;
            var output = target + ((change + temporary) * decay);

            var movingPositive = target > current;
            if ((movingPositive && output > target) ||
                (!movingPositive && output < target))
            {
                output = target;
                velocity = 0d;
            }

            return output;
        }

        private static int RoundAndClamp(
            double value,
            int current,
            int target)
        {
            var minimum = Math.Min(current, target);
            var maximum = Math.Max(current, target);
            var clamped = Math.Max(minimum, Math.Min(maximum, value));
            return (int)Math.Round(clamped, MidpointRounding.AwayFromZero);
        }

        private static double ClampDelta(float deltaSeconds)
        {
            if (float.IsNaN(deltaSeconds) || deltaSeconds <= 0f)
            {
                return 0d;
            }

            return float.IsPositiveInfinity(deltaSeconds)
                ? MaximumDeltaSeconds
                : Math.Min(deltaSeconds, MaximumDeltaSeconds);
        }

        private void ResetVelocity()
        {
            velocityX = 0d;
            velocityY = 0d;
        }
    }
}
