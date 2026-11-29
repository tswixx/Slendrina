using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Slendrina
{
    /// <summary>
    /// Replaces ProximityPrompt. Press E on the nearest door, drawer, or seat.
    /// </summary>
    public class HouseInteractor : MonoBehaviour
    {
        public PlayerMotor motor;
        Text label;
        HouseDoor outlined;
        HouseDoor outlinedPartner;
        IHouseInteractable currentBest;

        public bool CanInteract =>
            SeatInteract.ActiveSeat != null || (currentBest != null && motor != null && motor.Playing && !motor.Locked);

        public string CurrentPrompt =>
            SeatInteract.ActiveSeat != null ? "Stand" : (currentBest != null && motor != null && motor.Playing && !motor.Locked ? currentBest.Prompt : null);

        public void Bind(Text promptLabel)
        {
            label = promptLabel;
        }

        public void TriggerInteract()
        {
            if (SeatInteract.ActiveSeat != null)
            {
                SeatInteract.ActiveSeat.StandUp();
                return;
            }
            if (currentBest != null && motor != null && motor.Playing && !motor.Locked)
                currentBest.Interact(motor);
        }

        void Update()
        {
            if (motor == null)
                motor = GetComponent<PlayerMotor>();
            IHouseInteractable best = null;
            var bestDist = float.MaxValue;
            var origin = motor != null ? motor.EyePosition : transform.position;
            if (motor == null || motor.Playing)
            {
                for (int i = 0; i < HouseInteractions.All.Count; i++)
                {
                    var interact = HouseInteractions.All[i];
                    if (interact == null)
                        continue;
                    var dist = Vector3.Distance(origin, interact.Point);
                    if (dist <= interact.Range && dist < bestDist)
                    {
                        best = interact;
                        bestDist = dist;
                    }
                }
            }
            currentBest = best;

            if (label != null)
            {
                label.text = !MobileControls.IsMobileActive && best != null && (motor == null || !motor.Locked)
                    ? "E  " + best.Prompt
                    : "";
            }
            Outline(best as HouseDoor);

            var keyboard = Keyboard.current;
            if (best != null && keyboard != null && keyboard.eKey.wasPressedThisFrame && motor != null && !motor.Locked)
                best.Interact(motor);
        }

        void Outline(HouseDoor door)
        {
            HouseDoor partner = null;
            if (door != null)
            {
                var best = 4f;
                for (int i = 0; i < HouseInteractions.All.Count; i++)
                {
                    if (HouseInteractions.All[i] is not HouseDoor other || other == door)
                        continue;
                    var dist = Vector3.Distance(door.Point, other.Point);
                    if (dist < best)
                    {
                        best = dist;
                        partner = other;
                    }
                }
            }
            if (outlined != null && outlined != door && outlined != partner)
                outlined.SetHighlighted(false);
            if (outlinedPartner != null && outlinedPartner != door && outlinedPartner != partner)
                outlinedPartner.SetHighlighted(false);
            if (door != null)
                door.SetHighlighted(true);
            if (partner != null)
                partner.SetHighlighted(true);
            outlined = door;
            outlinedPartner = partner;
        }
    }
}
