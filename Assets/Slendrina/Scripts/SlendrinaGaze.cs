using UnityEngine;
using UnityEngine.InputSystem;

namespace Slendrina
{
    /// <summary>
    /// Single-player port of the stare grab. Looking at Slendrina's head from within
    /// 22 studs locks you. Staring for StareSeconds (default 3) knocks you down.
    /// A sideways mouse pull breaks the grab, using the same resistance numbers as DragResistance.
    /// </summary>
    public class SlendrinaGaze : MonoBehaviour
    {
        public Transform head;
        public PlayerMotor player;
        public float stareSeconds = 3f;
        public float gazeRange = 22f;

        const float RequiredDrag = 36f * 0.04f * 0.9f;

        bool locked;
        float exposure;
        float drag;
        Vector3 savedPosition;
        Quaternion savedRotation;

        public bool IsLocked => locked;

        public void AddStruggleDelta(Vector2 delta)
        {
            if (!locked)
                return;
            if (Mathf.Abs(delta.x) >= 0.08f && Mathf.Abs(delta.y) <= Mathf.Abs(delta.x) * 1.6f + 0.5f)
                drag += Mathf.Abs(delta.x);
        }

        void Update()
        {
            if (player == null || head == null || !player.Playing)
                return;

            if (!locked)
            {
                if (!player.Locked && LookingAtHead())
                    BeginLock();
                return;
            }

            exposure += Mathf.Min(Time.deltaTime, 0.1f);
            var mouse = Mouse.current;
            if (mouse != null && !MobileControls.IsMobileActive)
                AddStruggleDelta(mouse.delta.ReadValue());

            var touch = Touchscreen.current;
            if (touch != null)
            {
                var touches = touch.touches;
                for (int i = 0; i < touches.Count; i++)
                {
                    if (touches[i].press.isPressed)
                        AddStruggleDelta(touches[i].delta.ReadValue());
                }
            }

            player.transform.SetPositionAndRotation(savedPosition, savedRotation);
            if (drag >= RequiredDrag)
            {
                EndLock();
                return;
            }

            if (exposure >= stareSeconds)
            {
                EndLock();
                var spawn = GameObject.Find("SpawnLocation");
                if (spawn != null)
                    player.transform.position = spawn.transform.position + Vector3.up * 4f;
            }
        }

        bool LookingAtHead()
        {
            var cam = Camera.main;
            if (cam == null)
                return false;
            var toHead = head.position - cam.transform.position;
            if (toHead.magnitude > gazeRange)
                return false;
            return Vector3.Dot(cam.transform.forward, toHead.normalized) > 0.82f;
        }

        void BeginLock()
        {
            locked = true;
            exposure = 0f;
            drag = 0f;
            savedPosition = player.transform.position;
            savedRotation = player.transform.rotation;
            player.Locked = true;
        }

        void EndLock()
        {
            locked = false;
            exposure = 0f;
            drag = 0f;
            player.Locked = false;
        }
    }
}
