using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// The imported chandeliers were unanchored parts with no weld, so they fell
    /// as soon as the round started. They stay where they were hung.
    /// </summary>
    static class AnchorChandeliers
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Anchor()
        {
            var bodies = Object.FindObjectsByType<Rigidbody>(FindObjectsInactive.Exclude);
            foreach (var body in bodies)
            {
                if (!IsChandelier(body.transform))
                    continue;
                body.isKinematic = true;
                body.useGravity = false;
            }
        }

        static bool IsChandelier(Transform part)
        {
            for (var node = part; node != null; node = node.parent)
            {
                if (node.name.IndexOf("chandel", System.StringComparison.OrdinalIgnoreCase) >= 0)
                    return true;
            }
            return false;
        }
    }
}
