using System.Collections.Generic;
using UnityEngine;

namespace Slendrina
{
    public interface IHouseInteractable
    {
        string Prompt { get; }
        float Range { get; }
        Vector3 Point { get; }
        void Interact(PlayerMotor player);
    }

    public static class HouseInteractions
    {
        public static readonly List<IHouseInteractable> All = new List<IHouseInteractable>();

        public static void Add(IHouseInteractable item)
        {
            if (!All.Contains(item))
                All.Add(item);
        }

        public static void Remove(IHouseInteractable item)
        {
            All.Remove(item);
        }
    }
}
