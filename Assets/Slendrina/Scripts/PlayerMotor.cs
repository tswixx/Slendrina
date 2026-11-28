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

        public bool Locked
        {
            get => locked;
            set
            {
                locked = value;
                if (locked)
                    yVelocity = 0f;
            }
        }

        public bool Playing
        {
            get => playing;
            set => playing = value;
        }

        public bool Crouching => crouched;

        public Vector3 EyePosition => transform.position + Vector3.up * (eyeHeight + crouchOffset);

        void Awake()
        {
            body = GetComponent<CharacterController>();
        }

        void Start()
        {
            eyeHeight = 5.8f;
            Cursor.lockState = CursorLockMode.Locked;
            Cursor.visible = false;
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
            if (mouse == null || keyboard == null)
                return;

            if (playing && !locked && (keyboard.cKey.wasPressedThisFrame || keyboard.leftCtrlKey.wasPressedThisFrame) && Time.unscaledTime >= nextCrouch)
            {
                nextCrouch = Time.unscaledTime + 0.15f;
                crouched = !crouched;
            }
            var crouchGoal = crouched ? -crouchDrop : 0f;
            crouchOffset = Mathf.Lerp(crouchOffset, crouchGoal, 1f - Mathf.Exp(-10f * Time.deltaTime));

            if (keyboard.escapeKey.wasPressedThisFrame)
            {
                Cursor.lockState = Cursor.lockState == CursorLockMode.Locked ? CursorLockMode.None : CursorLockMode.Locked;
                Cursor.visible = Cursor.lockState != CursorLockMode.Locked;
            }

            if (Cursor.lockState == CursorLockMode.Locked && !locked)
            {
                var delta = mouse.delta.ReadValue();
                transform.Rotate(0f, delta.x * lookSensitivity, 0f);
                pitch = Mathf.Clamp(pitch - delta.y * lookSensitivity, -85f, 85f);
                if (Camera.main != null)
                {
                    Camera.main.transform.localRotation = Quaternion.Euler(pitch, 0f, 0f);
                    Camera.main.transform.localPosition = new Vector3(0f, eyeHeight + crouchOffset, 0f);
                }
            }

            if (locked)
                return;

            var move = Vector2.zero;
            if (keyboard.wKey.isPressed) move.y += 1f;
            if (keyboard.sKey.isPressed) move.y -= 1f;
            if (keyboard.dKey.isPressed) move.x += 1f;
            if (keyboard.aKey.isPressed) move.x -= 1f;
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
