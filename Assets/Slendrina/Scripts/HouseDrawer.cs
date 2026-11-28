using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// Port of DrawerInteractionServer. Slides the drawer by DrawerOpenOffset, default (0, 0, -3).
    /// </summary>
    public class HouseDrawer : MonoBehaviour, IHouseInteractable
    {
        public Transform drawerRoot;
        public Vector3 openOffset = new Vector3(0f, 0f, -3f);
        public float duration = 0.65f;

        Vector3 closedPos;
        Quaternion closedRot;
        bool open;
        bool moving;
        float started;
        Vector3 fromPos;
        Vector3 toPos;

        public string Prompt => open ? "Close" : "Open";
        public float Range => 8f;
        public Vector3 Point => transform.position;

        void OnEnable() => HouseInteractions.Add(this);
        void OnDisable() => HouseInteractions.Remove(this);

        void Start()
        {
            if (drawerRoot == null)
                drawerRoot = transform;
            closedPos = drawerRoot.position;
            closedRot = drawerRoot.rotation;
            var meta = drawerRoot.GetComponent<RobloxMeta>();
            if (meta != null && meta.TryGetVector("DrawerOpenOffset", out var offset))
                openOffset = offset;
        }

        public void Interact(PlayerMotor player)
        {
            if (moving || player != null && player.Locked)
                return;
            open = !open;
            fromPos = drawerRoot.position;
            // Offset is in the drawer's local space at the closed pose.
            var worldOffset = closedRot * new Vector3(openOffset.x, openOffset.y, -openOffset.z);
            toPos = open ? closedPos + worldOffset : closedPos;
            started = Time.time;
            moving = true;
        }

        void Update()
        {
            if (!moving)
                return;
            var a = Mathf.Clamp01((Time.time - started) / duration);
            var eased = a * a * (3f - 2f * a);
            drawerRoot.position = Vector3.Lerp(fromPos, toPos, eased);
            if (a >= 1f)
                moving = false;
        }
    }
}
