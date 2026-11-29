using System.Collections.Generic;
using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// Port of DoorInteractionServer. A door model has a "base" and a "handle".
    /// The leaf swings about a vertical hinge in world space.
    /// </summary>
    public class HouseDoor : MonoBehaviour, IHouseInteractable
    {
        const float OpenAngle = 85f;
        const float OpenTime = 0.55f;
        const float CloseTime = 0.45f;
        const float Reach = 9f;
        const float Split = 1.5f;

        class Panel
        {
            public Transform part;
            public Vector3 startPos;
            public Quaternion startRot;
            public float lo, hi, thru;
            public bool solid;
        }

        class Leaf
        {
            public Vector3 hinge;
            public float target;
            public float armSign;
            public Vector3 armDir;
            public List<Panel> panels = new List<Panel>();
        }

        readonly List<Leaf> leaves = new List<Leaf>();
        float t;
        float fromT;
        float toT;
        float duration;
        float started;
        bool moving;
        bool open;
        bool built;
        Vector3 origin;
        Vector3 wall;
        Vector3 thru;
        Transform handle;

        public string Prompt => open ? "Close" : "Open";
        public float Range => Reach;
        public Vector3 Point => handle != null ? handle.position : transform.position;

        void OnEnable() => HouseInteractions.Add(this);
        void OnDisable() => HouseInteractions.Remove(this);

        void Start()
        {
            Build();
        }

        public void SetHighlighted(bool on)
        {
            foreach (var rend in GetComponentsInChildren<Renderer>())
            {
                var block = new MaterialPropertyBlock();
                rend.GetPropertyBlock(block);
                block.SetColor("_EmissionColor", on ? Color.white * 0.25f : Color.black);
                rend.SetPropertyBlock(block);
            }
        }

        public void Interact(PlayerMotor player)
        {
            if (!built)
                return;
            if (!open && player != null)
            {
                var side = Vector3.Dot(player.transform.position - origin, thru);
                var want = thru * (side >= 0f ? -1f : 1f);
                foreach (var leaf in leaves)
                    leaf.target = OpenAngle * SwingSign(leaf, want);
            }
            moving = true;
            fromT = t;
            toT = open ? 0f : 1f;
            duration = open ? CloseTime : OpenTime;
            started = Time.time;
            open = !open;
            SetSolid(!open);
        }

        void Update()
        {
            if (!moving)
                return;
            var a = duration <= 0f ? 1f : Mathf.Clamp01((Time.time - started) / duration);
            var eased = 1f - Mathf.Pow(1f - a, 3f);
            t = Mathf.Lerp(fromT, toT, eased);
            Apply();
            if (a >= 1f)
            {
                moving = false;
                if (!open)
                    SetSolid(true);
            }
        }

        void Build()
        {
            Transform basePart = null;
            foreach (Transform child in transform)
            {
                var n = child.name.ToLowerInvariant();
                if (n == "handle") handle = child;
                else if (n == "base") basePart = child;
            }
            if (handle == null || basePart == null)
                return;

            if (!WallAxis(basePart, out wall))
                return;
            thru = Vector3.Cross(Vector3.up, wall).normalized;
            origin = basePart.position;
            var frameHalf = ReachAlong(basePart, wall);

            var panels = new List<Panel>();
            foreach (Transform child in transform)
            {
                var along = Vector3.Dot(child.position - origin, wall);
                var half = ReachAlong(child, wall);
                panels.Add(new Panel
                {
                    part = child,
                    startPos = child.position,
                    startRot = child.rotation,
                    lo = along - half,
                    hi = along + half,
                    thru = Vector3.Dot(child.position - origin, thru),
                    solid = HasCollider(child)
                });
            }
            panels.Sort((a, b) => a.lo.CompareTo(b.lo));

            var groups = new List<List<Panel>>();
            foreach (var p in panels)
            {
                if (groups.Count > 0)
                {
                    var g = groups[groups.Count - 1];
                    var hi = float.MinValue;
                    foreach (var item in g)
                        hi = Mathf.Max(hi, item.hi);
                    if (p.lo <= hi + Split)
                    {
                        g.Add(p);
                        continue;
                    }
                }
                groups.Add(new List<Panel> { p });
            }

            var hx = Vector3.Dot(handle.position - origin, wall);
            foreach (var g in groups)
            {
                var lo = float.MaxValue;
                var hi = float.MinValue;
                var thruSum = 0f;
                foreach (var p in g)
                {
                    lo = Mathf.Min(lo, p.lo);
                    hi = Mathf.Max(hi, p.hi);
                    thruSum += p.thru;
                }
                float hingeAlong;
                if (hx >= lo - Split && hx <= hi + Split)
                    hingeAlong = Mathf.Abs(hx - lo) > Mathf.Abs(hx - hi) ? lo : hi;
                else
                    hingeAlong = Mathf.Abs(hi - frameHalf) < Mathf.Abs(lo + frameHalf) ? hi : lo;
                var leafDir = hingeAlong == lo ? 1f : -1f;
                var pivot = origin + wall * hingeAlong + thru * (thruSum / g.Count);
                pivot.y = origin.y;
                leaves.Add(new Leaf
                {
                    hinge = pivot,
                    armSign = leafDir,
                    armDir = wall * leafDir,
                    panels = g
                });
            }
            built = leaves.Count > 0;
        }

        static int SwingSign(Leaf leaf, Vector3 wantDir)
        {
            var swing = Vector3.Cross(Vector3.up, leaf.armDir);
            return Vector3.Dot(swing, wantDir) >= 0f ? 1 : -1;
        }

        void Apply()
        {
            foreach (var leaf in leaves)
            {
                var yaw = Quaternion.Euler(0f, leaf.target * t, 0f);
                foreach (var panel in leaf.panels)
                {
                    var offset = panel.startPos - leaf.hinge;
                    panel.part.SetPositionAndRotation(leaf.hinge + yaw * offset, yaw * panel.startRot);
                }
            }
        }

        void SetSolid(bool solid)
        {
            foreach (var leaf in leaves)
            {
                foreach (var panel in leaf.panels)
                {
                    SetPartColliders(panel.part, solid && panel.solid);
                }
            }
        }

        static void SetPartColliders(Transform part, bool enabled)
        {
            foreach (var col in part.GetComponents<Collider>())
                col.enabled = enabled;
            var carrier = part.Find("_Collider");
            if (carrier != null)
            {
                foreach (var col in carrier.GetComponents<Collider>())
                    col.enabled = enabled;
            }
        }

        static bool HasCollider(Transform part)
        {
            var col = part.GetComponent<Collider>();
            if (col != null && col.enabled)
                return true;
            var carrier = part.Find("_Collider");
            if (carrier != null)
            {
                var childCol = carrier.GetComponent<Collider>();
                return childCol != null && childCol.enabled;
            }
            return false;
        }

        static bool WallAxis(Transform part, out Vector3 axis)
        {
            var size = SizeOf(part);
            var candidates = new[]
            {
                (part.right, size.x),
                (part.up, size.y),
                (-part.forward, size.z)
            };
            axis = Vector3.forward;
            var best = 0f;
            var found = false;
            foreach (var (dir, length) in candidates)
            {
                var flat = new Vector3(dir.x, 0f, dir.z);
                if (flat.magnitude > 0.7f && (!found || length > best))
                {
                    axis = flat.normalized;
                    best = length;
                    found = true;
                }
            }
            return found;
        }

        static float ReachAlong(Transform part, Vector3 axis)
        {
            var size = SizeOf(part);
            // Unity forward is the opposite of Roblox LookVector, so the Z contribution uses -forward.
            return (Mathf.Abs(Vector3.Dot(axis, part.right)) * size.x
                + Mathf.Abs(Vector3.Dot(axis, part.up)) * size.y
                + Mathf.Abs(Vector3.Dot(axis, -part.forward)) * size.z) * 0.5f;
        }

        static Vector3 SizeOf(Transform part)
        {
            var meta = part.GetComponent<RobloxMeta>();
            if (meta != null && meta.size.sqrMagnitude > 0.0001f)
                return meta.size;
            var rend = part.GetComponent<Renderer>();
            if (rend != null)
                return rend.bounds.size;
            return Vector3.one;
        }
    }
}
