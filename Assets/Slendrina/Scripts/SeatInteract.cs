using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// Sit and stand. Jumping is disabled in this place, so Space stands back up.
    /// </summary>
    public class SeatInteract : MonoBehaviour, IHouseInteractable
    {
        PlayerMotor seated;
        CharacterController body;
        Vector3 returnPoint;

        public string Prompt => seated != null ? "Stand" : "Sit";
        public float Range => 6f;
        public Vector3 Point => transform.position + Vector3.up;

        void OnEnable() => HouseInteractions.Add(this);
        void OnDisable() => HouseInteractions.Remove(this);

        public void Interact(PlayerMotor player)
        {
            if (seated != null)
            {
                Stand();
                return;
            }
            if (player == null)
                return;
            seated = player;
            body = player.GetComponent<CharacterController>();
            returnPoint = player.transform.position;
            if (body != null)
                body.enabled = false;
            player.Locked = true;
            player.transform.SetPositionAndRotation(transform.position + Vector3.up * 2.2f, transform.rotation);
        }

        void Update()
        {
            if (seated == null)
                return;
            var keyboard = UnityEngine.InputSystem.Keyboard.current;
            if (keyboard != null && keyboard.spaceKey.wasPressedThisFrame)
                Stand();
        }

        void Stand()
        {
            if (seated == null)
                return;
            seated.transform.position = returnPoint;
            seated.Locked = false;
            if (body != null)
                body.enabled = true;
            seated = null;
            body = null;
        }
    }
}
