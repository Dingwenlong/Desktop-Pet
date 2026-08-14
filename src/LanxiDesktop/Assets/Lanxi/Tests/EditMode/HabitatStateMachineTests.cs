using Lanxi.Desktop.Habitat;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class HabitatStateMachineTests
    {
        [Test]
        public void MissingTargetImmediatelyStartsDetaching()
        {
            var machine = new HabitatStateMachine();

            var mode = machine.Update(false, 0f);

            Assert.That(mode, Is.EqualTo(HabitatMode.Detaching));
        }

        [Test]
        public void DetachingWaitsForConfiguredDurationAndClampsLongFrames()
        {
            var machine = new HabitatStateMachine(detachDurationSeconds: 0.35f);
            machine.Update(false, 0f);

            Assert.That(machine.Update(false, 0.5f),
                Is.EqualTo(HabitatMode.Detaching),
                "A 500ms frame must contribute only the clamped 50ms step.");
            Advance(machine, false, 0.29f);
            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.Detaching));

            Advance(machine, false, 0.01f);
            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.DesktopFree));
        }

        [Test]
        public void ReappearingTargetUsesNoticeReturningDockedInOrder()
        {
            var machine = new HabitatStateMachine(
                detachDurationSeconds: 0.10f,
                noticeDurationSeconds: 0.10f,
                returnDurationSeconds: 0.15f);
            machine.Update(false, 0f);
            Advance(machine, false, 0.10f);
            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.DesktopFree));

            Assert.That(machine.Update(true, 0f), Is.EqualTo(HabitatMode.Notice));
            Advance(machine, true, 0.10f);
            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.Returning));
            Advance(machine, true, 0.15f);
            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.Docked));
        }

        [Test]
        public void RapidTargetFlickerDoesNotRepeatedlySwitchAnchors()
        {
            var machine = new HabitatStateMachine(
                detachDurationSeconds: 0.05f,
                targetLossGuardSeconds: 0.20f,
                noticeDurationSeconds: 0.30f);
            machine.Update(false, 0f);
            Advance(machine, false, 0.05f);
            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.DesktopFree));

            Assert.That(machine.Update(true, 0f), Is.EqualTo(HabitatMode.Notice));
            Advance(machine, false, 0.05f);
            Advance(machine, true, 0.05f);
            Advance(machine, false, 0.05f);

            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.Notice));
        }

        [Test]
        public void SeparatedShortLossesDoNotAccumulateIntoDesktopFree()
        {
            var machine = new HabitatStateMachine(
                detachDurationSeconds: 0.35f,
                targetRecoveryGuardSeconds: 0.20f);
            machine.Update(false, 0f);
            Advance(machine, false, 0.20f);
            Advance(machine, true, 0.10f);
            Advance(machine, false, 0.20f);

            Assert.That(machine.Mode, Is.EqualTo(HabitatMode.Detaching));
        }

        private static void Advance(
            HabitatStateMachine machine,
            bool targetAvailable,
            float totalSeconds)
        {
            var remaining = totalSeconds;
            while (remaining > 0f)
            {
                var step = remaining > 0.05f ? 0.05f : remaining;
                machine.Update(targetAvailable, step);
                remaining -= step;
            }
        }
    }
}
