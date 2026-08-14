using System;

namespace Lanxi.Desktop.Habitat
{
    public sealed class HabitatStateMachine
    {
        private const float MaximumDeltaSeconds = 0.05f;
        private const float TimeEpsilon = 0.000001f;

        private readonly float detachDurationSeconds;
        private readonly float targetLossGuardSeconds;
        private readonly float targetRecoveryGuardSeconds;
        private readonly float noticeDurationSeconds;
        private readonly float returnDurationSeconds;

        private float stateElapsedSeconds;
        private float targetLossElapsedSeconds;
        private float targetRecoveryElapsedSeconds;

        public HabitatStateMachine(
            float detachDurationSeconds = 0.35f,
            float targetLossGuardSeconds = 0.20f,
            float targetRecoveryGuardSeconds = 0.20f,
            float noticeDurationSeconds = 0.25f,
            float returnDurationSeconds = 0.50f)
        {
            this.detachDurationSeconds = ValidateDuration(
                detachDurationSeconds,
                nameof(detachDurationSeconds));
            this.targetLossGuardSeconds = ValidateDuration(
                targetLossGuardSeconds,
                nameof(targetLossGuardSeconds));
            this.targetRecoveryGuardSeconds = ValidateDuration(
                targetRecoveryGuardSeconds,
                nameof(targetRecoveryGuardSeconds));
            this.noticeDurationSeconds = ValidateDuration(
                noticeDurationSeconds,
                nameof(noticeDurationSeconds));
            this.returnDurationSeconds = ValidateDuration(
                returnDurationSeconds,
                nameof(returnDurationSeconds));
            Mode = HabitatMode.Docked;
        }

        public HabitatMode Mode { get; private set; }

        public HabitatMode Update(bool targetAvailable, float deltaSeconds)
        {
            var delta = ClampDelta(deltaSeconds);

            switch (Mode)
            {
                case HabitatMode.Docked:
                    if (!targetAvailable)
                    {
                        TransitionTo(HabitatMode.Detaching);
                    }
                    break;

                case HabitatMode.Detaching:
                    UpdateDetaching(targetAvailable, delta);
                    break;

                case HabitatMode.DesktopFree:
                    if (targetAvailable)
                    {
                        TransitionTo(HabitatMode.Notice);
                    }
                    break;

                case HabitatMode.Notice:
                    UpdateNotice(targetAvailable, delta);
                    break;

                case HabitatMode.Returning:
                    UpdateReturning(targetAvailable, delta);
                    break;

                default:
                    throw new ArgumentOutOfRangeException();
            }

            return Mode;
        }

        private void UpdateDetaching(bool targetAvailable, float delta)
        {
            if (targetAvailable)
            {
                stateElapsedSeconds = 0f;
                targetRecoveryElapsedSeconds += delta;
                if (HasElapsed(
                        targetRecoveryElapsedSeconds,
                        targetRecoveryGuardSeconds))
                {
                    TransitionTo(HabitatMode.Returning);
                }
                return;
            }

            targetRecoveryElapsedSeconds = 0f;
            stateElapsedSeconds += delta;
            if (HasElapsed(stateElapsedSeconds, detachDurationSeconds))
            {
                TransitionTo(HabitatMode.DesktopFree);
            }
        }

        private void UpdateNotice(bool targetAvailable, float delta)
        {
            if (!targetAvailable)
            {
                stateElapsedSeconds = 0f;
                targetLossElapsedSeconds += delta;
                if (HasElapsed(targetLossElapsedSeconds, targetLossGuardSeconds))
                {
                    TransitionTo(HabitatMode.DesktopFree);
                }
                return;
            }

            targetLossElapsedSeconds = 0f;
            stateElapsedSeconds += delta;
            if (HasElapsed(stateElapsedSeconds, noticeDurationSeconds))
            {
                TransitionTo(HabitatMode.Returning);
            }
        }

        private void UpdateReturning(bool targetAvailable, float delta)
        {
            if (!targetAvailable)
            {
                stateElapsedSeconds = 0f;
                targetLossElapsedSeconds += delta;
                if (HasElapsed(targetLossElapsedSeconds, targetLossGuardSeconds))
                {
                    TransitionTo(HabitatMode.Detaching);
                }
                return;
            }

            targetLossElapsedSeconds = 0f;
            stateElapsedSeconds += delta;
            if (HasElapsed(stateElapsedSeconds, returnDurationSeconds))
            {
                TransitionTo(HabitatMode.Docked);
            }
        }

        private void TransitionTo(HabitatMode mode)
        {
            Mode = mode;
            stateElapsedSeconds = 0f;
            targetLossElapsedSeconds = 0f;
            targetRecoveryElapsedSeconds = 0f;
        }

        private static float ClampDelta(float deltaSeconds)
        {
            if (float.IsNaN(deltaSeconds) || deltaSeconds <= 0f)
            {
                return 0f;
            }

            return float.IsPositiveInfinity(deltaSeconds)
                ? MaximumDeltaSeconds
                : Math.Min(deltaSeconds, MaximumDeltaSeconds);
        }

        private static bool HasElapsed(float elapsed, float duration)
        {
            return elapsed + TimeEpsilon >= duration;
        }

        private static float ValidateDuration(float value, string parameterName)
        {
            if (float.IsNaN(value) || float.IsInfinity(value) || value < 0f)
            {
                throw new ArgumentOutOfRangeException(parameterName);
            }

            return value;
        }
    }
}
