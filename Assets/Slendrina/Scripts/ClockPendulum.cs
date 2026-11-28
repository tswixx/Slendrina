using System.Collections.Generic;
using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// Port of GrandpaClock2.PendulumSwing. The pendulum, gears, and hands keep the clock moving.
    /// </summary>
    public class ClockPendulum : MonoBehaviour
    {
        class Spin
        {
            public Transform part;
            public Quaternion baseRot;
            public Vector3 basePos;
            public float angle;
            public float speed;
        }

        Transform pendulum;
        Quaternion pendulumBaseRot = Quaternion.identity;
        Vector3 pendulumPivot;
        Vector3 pendulumOffset;
        readonly List<Spin> gears = new List<Spin>();
        readonly List<Spin> hands = new List<Spin>();
        float elapsed;
        float secondAccumulator;
        int secondsElapsed;
        static readonly float[] GearDegrees = { 7f, -9f, 9f, -7f };

        void Start()
        {
            pendulum = transform.Find("Pendulum");
            if (pendulum != null)
            {
                pendulumBaseRot = pendulum.rotation;
                var size = SizeOf(pendulum);
                var top = pendulum.TransformPoint(new Vector3(0f, size.y * 0.5f, 0f));
                pendulumPivot = top;
                pendulumOffset = pendulum.position - top;
            }

            AddGears();
            AddHand("Hours", -1f / 120f);
            AddHand("Minutes", -0.1f);
            AddHand("Seconds", -6f);
        }

        void Update()
        {
            var dt = Time.deltaTime;
            if (pendulum != null)
            {
                elapsed += dt;
                var angle = Mathf.Sin(elapsed * 2f) * 5f * Mathf.Deg2Rad;
                var swing = Quaternion.AngleAxis(angle * Mathf.Rad2Deg, pendulum.right);
                pendulum.SetPositionAndRotation(pendulumPivot + swing * pendulumOffset, swing * pendulumBaseRot);
            }

            foreach (var gear in gears)
            {
                gear.angle += gear.speed * dt;
                gear.part.SetPositionAndRotation(gear.basePos, gear.baseRot * Quaternion.AngleAxis(gear.angle * Mathf.Rad2Deg, Vector3.right));
            }

            secondAccumulator += dt;
            while (secondAccumulator >= 1f)
            {
                secondAccumulator -= 1f;
                secondsElapsed++;
                foreach (var hand in hands)
                {
                    hand.angle += hand.speed;
                    var yaw = Quaternion.AngleAxis(hand.angle * Mathf.Rad2Deg, transform.right);
                    var offset = hand.basePos - AverageHandPivot();
                    hand.part.SetPositionAndRotation(AverageHandPivot() + yaw * offset, yaw * hand.baseRot);
                }
            }
        }

        Vector3 handPivot;
        bool handPivotReady;

        Vector3 AverageHandPivot()
        {
            if (handPivotReady)
                return handPivot;
            var sum = Vector3.zero;
            foreach (var hand in hands)
            {
                var size = SizeOf(hand.part);
                sum += hand.part.TransformPoint(new Vector3(0f, 0f, size.z * 0.5f));
            }
            handPivot = hands.Count > 0 ? sum / hands.Count : transform.position;
            handPivotReady = true;
            return handPivot;
        }

        void AddGears()
        {
            for (int i = 1; i <= 4; i++)
            {
                var gear = transform.Find("Gear" + i);
                if (gear == null)
                    continue;
                gears.Add(new Spin
                {
                    part = gear,
                    baseRot = gear.rotation,
                    basePos = gear.position,
                    speed = GearDegrees[i - 1] * Mathf.Deg2Rad
                });
            }
        }

        void AddHand(string name, float degreesPerSecond)
        {
            var hand = transform.Find(name);
            if (hand == null)
                return;
            hands.Add(new Spin
            {
                part = hand,
                baseRot = hand.rotation,
                basePos = hand.position,
                speed = degreesPerSecond * Mathf.Deg2Rad
            });
        }

        static Vector3 SizeOf(Transform part)
        {
            var meta = part.GetComponent<RobloxMeta>();
            if (meta != null)
                return meta.size;
            return Vector3.one;
        }
    }
}
