using UnityEngine;
using UnityEngine.InputSystem;

namespace Slendrina
{
    /// <summary>
    /// Single-player stand-in for the Roblox first-person character.
    /// Walk speed is 16 studs/second and jumping is disabled, matching the place.
    /// </summary>
    [RequireComponent(typeof(CharacterController))]
    public class PlayerMotor : MonoBehaviour
    {
        public float walkSpeed = 16f;
        public float lookSensitivity = 0.12f;
        public float touchLookSensitivity = 0.16f;
        public float eyeHeight = 5.8f;
        public float crouchDrop = 1.9f;
        public float crouchSpeed = 0.5f;

        const float RobloxGravity = -196.2f;

        CharacterController body;
        float pitch;
        float yVelocity;
        bool locked;
        bool crouched;
        bool playing;
        float crouchOffset;
        float nextCrouch;
        Vector2 mobileMove;
        Vector2 pendingTouchLook;

        public Vector2 MobileMoveInput
        {
            get => mobileMove;
            set => mobileMove = Vector2.ClampMagnitude(value, 1f);
        }

        public bool Locked
        {
            get => locked;
            set
            {
                locked = value;
                if (locked)
                {
                    yVelocity = 0f;
                    pendingTouchLook = Vector2.zero;
                }
            }
        }

        public bool Playing
        {
            get => playing;
            set
            {
                playing = value;
                if (!playing)
                {
                    crouched = false;
                    mobileMove = Vector2.zero;
                    pendingTouchLook = Vector2.zero;
                }
            }
        }

        public bool Crouching => crouched;

        public Vector3 EyePosition => transform.position + Vector3.up * (eyeHeight + crouchOffset);

        public void ToggleCrouch()
        {
            if (!playing || locked || Time.unscaledTime < nextCrouch)
                return;
            nextCrouch = Time.unscaledTime + 0.15f;
            crouched = !crouched;
        }

        public void SetCrouch(bool value)
        {
            if (value && (!playing || locked))
                return;
            crouched = value;
        }

        public void AddLookDelta(Vector2 delta)
        {
            if (!playing || locked)
                return;
            pendingTouchLook += delta;
        }

        void Awake()
        {
            body = GetComponent<CharacterController>();
        }

        void Start()
        {
            eyeHeight = 5.8f;
            if (!MobileControls.IsMobileActive)
            {
                Cursor.lockState = CursorLockMode.Locked;
                Cursor.visible = false;
            }
            else
            {
                Cursor.lockState = CursorLockMode.None;
                Cursor.visible = true;
            }
            var cam = Camera.main;
            if (cam != null)
            {
                if (cam.GetComponent<PlayfieldCamera>() == null)
                    cam.gameObject.AddComponent<PlayfieldCamera>();
                cam.transform.SetParent(transform, false);
                cam.transform.localPosition = new Vector3(0f, eyeHeight, 0f);
                cam.transform.localRotation = Quaternion.identity;
            }
            if (body != null)
            {
                body.height = 6.6f;
                body.radius = 0.9f;
                body.center = new Vector3(0f, body.height * 0.5f, 0f);
            }
        }

        void Update()
        {
            var mouse = Mouse.current;
            var keyboard = Keyboard.current;

            if (playing && !locked && keyboard != null && (keyboard.cKey.wasPressedThisFrame || keyboard.leftCtrlKey.wasPressedThisFrame))
                ToggleCrouch();
            if (locked && crouched)
                crouched = false;

            var crouchGoal = crouched ? -crouchDrop : 0f;
            crouchOffset = Mathf.Lerp(crouchOffset, crouchGoal, 1f - Mathf.Exp(-10f * Time.deltaTime));

            if (keyboard != null && keyboard.escapeKey.wasPressedThisFrame && !MobileControls.IsMobileActive)
            {
                Cursor.lockState = Cursor.lockState == CursorLockMode.Locked ? CursorLockMode.None : CursorLockMode.Locked;
                Cursor.visible = Cursor.lockState != CursorLockMode.Locked;
            }

            var lookDelta = Vector2.zero;
            if (!locked)
            {
                if (mouse != null && Cursor.lockState == CursorLockMode.Locked && !MobileControls.IsMobileActive)
                    lookDelta += mouse.delta.ReadValue() * lookSensitivity;
                if (pendingTouchLook.sqrMagnitude > 0f)
                {
                    float dpiScale = Screen.dpi > 20f ? (160f / Screen.dpi) : (1080f / Mathf.Max(480f, Screen.height));
                    lookDelta += pendingTouchLook * (touchLookSensitivity * Mathf.Clamp(dpiScale, 0.35f, 1.5f));
                }
            }
            pendingTouchLook = Vector2.zero;

            if (!locked && lookDelta.sqrMagnitude > 0f)
            {
                transform.Rotate(0f, lookDelta.x, 0f);
                pitch = Mathf.Clamp(pitch - lookDelta.y, -85f, 85f);
            }

            var cam = Camera.main;
            if (cam != null && cam.transform.parent == transform)
            {
                if (!locked)
                    cam.transform.localRotation = Quaternion.Euler(pitch, 0f, 0f);
                cam.transform.localPosition = new Vector3(0f, eyeHeight + crouchOffset, 0f);
            }

            if (locked || body == null || !body.enabled)
                return;

            var move = mobileMove;
            if (keyboard != null)
            {
                if (keyboard.wKey.isPressed) move.y += 1f;
                if (keyboard.sKey.isPressed) move.y -= 1f;
                if (keyboard.dKey.isPressed) move.x += 1f;
                if (keyboard.aKey.isPressed) move.x -= 1f;
            }
            if (move.sqrMagnitude > 1f)
                move.Normalize();

            var speed = crouched ? walkSpeed * crouchSpeed : walkSpeed;
            var planar = (transform.right * move.x + transform.forward * move.y) * speed;
            if (body.isGrounded && yVelocity < 0f)
                yVelocity = -2f;
            yVelocity += RobloxGravity * Time.deltaTime;
            body.Move(new Vector3(planar.x, yVelocity, planar.z) * Time.deltaTime);
        }
    }
}
