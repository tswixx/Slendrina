using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// Roblox material variant painted onto a part. The block is reapplied in
    /// the editor so the texture survives reloading the scene.
    /// </summary>
    [ExecuteAlways]
    public class RobloxSurface : MonoBehaviour
    {
        public Texture2D albedo;
        public Color color = Color.white;
        public Color emission = Color.black;
        public Vector2 tiling = Vector2.one;
        public Vector2 offset;
        public float metallic;
        public float smoothness = 0.15f;

        void OnEnable()
        {
            Apply();
        }

        public void Apply()
        {
            var renderer = GetComponent<Renderer>();
            if (renderer == null)
                return;
            var block = new MaterialPropertyBlock();
            renderer.GetPropertyBlock(block);
            block.SetTexture("_BaseMap", albedo != null ? albedo : Texture2D.whiteTexture);
            block.SetColor("_BaseColor", color);
            block.SetColor("_EmissionColor", emission);
            block.SetVector("_BaseMap_ST", new Vector4(tiling.x, tiling.y, offset.x, offset.y));
            block.SetFloat("_Metallic", metallic);
            block.SetFloat("_Smoothness", smoothness);
            renderer.SetPropertyBlock(block);
        }
    }
}
