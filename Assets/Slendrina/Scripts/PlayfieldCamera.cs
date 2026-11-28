using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// The house view fills the current game rectangle and updates when that
    /// rectangle changes, including after an editor tab opens or closes.
    /// </summary>
    public class PlayfieldCamera : MonoBehaviour
    {
        Camera cam;

        void Awake()
        {
            cam = GetComponent<Camera>();
        }

        void LateUpdate()
        {
            if (cam == null)
                return;
            cam.usePhysicalProperties = false;
            cam.rect = new Rect(0f, 0f, 1f, 1f);
            cam.ResetAspect();
        }
    }
}
