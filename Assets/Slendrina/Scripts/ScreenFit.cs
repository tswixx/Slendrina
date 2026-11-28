using UnityEngine;
using UnityEngine.UI;

namespace Slendrina
{
    /// <summary>
    /// Fits the 1920x1080 UI into the rectangle the game is actually given.
    /// That covers phones, monitors, and the Game view when an editor tab opens or closes.
    /// </summary>
    public static class ScreenFit
    {
        public const float Width = 1920f;
        public const float Height = 1080f;

        public static void Apply(GameObject root)
        {
            var scaler = root.GetComponent<CanvasScaler>();
            if (scaler == null)
                scaler = root.AddComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ConstantPixelSize;
            scaler.scaleFactor = 1f;
            var rect = root.GetComponent<RectTransform>();
            rect.anchorMin = Vector2.zero;
            rect.anchorMax = Vector2.one;
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
            if (root.GetComponent<ScreenFitDriver>() == null)
                root.AddComponent<ScreenFitDriver>();
        }

        public static RectTransform SafeArea(Transform parent)
        {
            var go = new GameObject("Safe", typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = Vector2.zero;
            rect.anchorMax = Vector2.one;
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
            return rect;
        }

        public static RectTransform Stage(Transform parent)
        {
            var go = new GameObject("Stage", typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(0.5f, 0.5f);
            rect.anchorMax = new Vector2(0.5f, 0.5f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.sizeDelta = new Vector2(Width, Height);
            rect.anchoredPosition = Vector2.zero;
            return rect;
        }

        public static float ScaleFor(float screenWidth, float screenHeight)
        {
            if (screenWidth < 1f || screenHeight < 1f)
                return 1f;
            return Mathf.Max(0.05f, Mathf.Min(screenWidth / Width, screenHeight / Height));
        }

        public static void Refresh(GameObject root)
        {
            var driver = root.GetComponent<ScreenFitDriver>();
            if (driver != null)
                driver.ApplyNow();
        }
    }

    public class ScreenFitDriver : MonoBehaviour
    {
        Canvas canvas;
        CanvasScaler scaler;
        Vector2 pixel;
        Rect safeArea;
        bool applying;

        void OnEnable()
        {
            canvas = GetComponent<Canvas>();
            scaler = GetComponent<CanvasScaler>();
            ApplyNow();
        }

        void LateUpdate()
        {
            if (canvas == null)
                return;
            if (ViewSize() != pixel || Screen.safeArea != safeArea)
                ApplyNow();
        }

        void OnRectTransformDimensionsChange()
        {
            if (canvas != null && (ViewSize() != pixel || Screen.safeArea != safeArea))
                ApplyNow();
        }

        Vector2 ViewSize()
        {
            var size = canvas.pixelRect.size;
            if (size.x < 1f || size.y < 1f)
                size = new Vector2(Screen.width, Screen.height);
            return size;
        }

        public void ApplyNow()
        {
            if (applying || canvas == null)
                return;
            var view = ViewSize();
            float pixelWidth = view.x;
            float pixelHeight = view.y;
            if (pixelWidth < 1f || pixelHeight < 1f)
                return;
            applying = true;
            if (scaler != null)
            {
                scaler.uiScaleMode = CanvasScaler.ScaleMode.ConstantPixelSize;
                scaler.scaleFactor = ScreenFit.ScaleFor(pixelWidth, pixelHeight);
            }
            var area = transform.Find("Safe") as RectTransform;
            if (area != null)
                Fit(area, canvas, scaler != null ? scaler.scaleFactor : 1f, view);
            pixel = view;
            safeArea = Screen.safeArea;
            applying = false;
        }

        public static void Fit(RectTransform area, Canvas canvas, float scale, Vector2 view)
        {
            var pixel = canvas.pixelRect;
            if (pixel.width < 1f || pixel.height < 1f)
                pixel = new Rect(0f, 0f, view.x, view.y);
            var inset = Screen.safeArea;
            float unit = 1f / Mathf.Max(0.05f, scale);
            float left = Mathf.Max(0f, inset.xMin - pixel.xMin) * unit;
            float bottom = Mathf.Max(0f, inset.yMin - pixel.yMin) * unit;
            float right = Mathf.Max(0f, pixel.xMax - inset.xMax) * unit;
            float top = Mathf.Max(0f, pixel.yMax - inset.yMax) * unit;
            area.anchorMin = Vector2.zero;
            area.anchorMax = Vector2.one;
            area.offsetMin = new Vector2(left, bottom);
            area.offsetMax = new Vector2(-right, -top);
            Canvas.ForceUpdateCanvases();
            var stage = area.Find("Stage") as RectTransform;
            if (stage == null)
                return;
            float w = area.rect.width;
            float h = area.rect.height;
            float fit = w < 1f || h < 1f ? 1f : Mathf.Min(1f, w / ScreenFit.Width, h / ScreenFit.Height);
            stage.localScale = new Vector3(fit, fit, 1f);
        }
    }
}
