using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Slendrina
{
    /// <summary>
    /// The in-game settings panel from GameSettingsClient. P opens it.
    /// Sound and music sliders, resume, and return to the main menu.
    /// </summary>
    public class GameSettings : MonoBehaviour
    {
        static readonly Color Cream = new Color(231f / 255f, 223f / 255f, 209f / 255f, 1f);
        static readonly Color Red = new Color(155f / 255f, 51f / 255f, 57f / 255f, 1f);
        static readonly Color Navy = new Color(15f / 255f, 15f / 255f, 19f / 255f, 1f);

        HouseRound round;
        PlayerMotor motor;
        GameObject root;
        GameObject panel;
        Slider soundSlider;
        Slider musicSlider;
        bool open;

        public bool IsOpen => open;
        public float MusicVolume { get; private set; } = 1f;

        public void Bind(HouseRound houseRound, PlayerMotor player)
        {
            round = houseRound;
            motor = player;
            Ensure();
            if (root != null)
                root.SetActive(true);
        }

        public void Hide()
        {
            SetOpen(false);
            if (root != null)
                root.SetActive(false);
        }

        void Ensure()
        {
            if (root != null)
                return;
            root = new GameObject("GameSettings");
            var canvas = root.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 80;
            ScreenFit.Apply(root);
            root.AddComponent<GraphicRaycaster>();
            var safe = ScreenFit.SafeArea(root.transform);

            var gear = MakeButton(safe, "Gear", "II", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(44f, -44f), new Vector2(56f, 56f));
            Picture(gear.transform, "Badge", "Menu/CardBorder", Vector2.zero, Vector2.one, Vector2.zero, Vector2.zero, Red);
            gear.onClick.AddListener(() => SetOpen(!open));

            panel = new GameObject("Panel", typeof(RectTransform));
            panel.transform.SetParent(root.transform, false);
            var dim = panel.AddComponent<Image>();
            dim.color = new Color(10f / 255f, 10f / 255f, 13f / 255f, 0.72f);
            var dimRect = dim.rectTransform;
            dimRect.anchorMin = Vector2.zero;
            dimRect.anchorMax = Vector2.one;
            dimRect.offsetMin = Vector2.zero;
            dimRect.offsetMax = Vector2.zero;
            var mask = Picture(panel.transform, "Mask", "Menu/OverlayMask", Vector2.zero, Vector2.one, Vector2.zero, Vector2.zero, new Color(1f, 1f, 1f, 0.55f));
            if (mask != null)
                mask.raycastTarget = false;
            var scratch = Picture(panel.transform, "Scratches", "Menu/Scratch", Vector2.zero, Vector2.one, Vector2.zero, Vector2.zero, new Color(205f / 255f, 208f / 255f, 220f / 255f, 0.18f));
            if (scratch != null && scratch.texture != null)
            {
                scratch.texture.wrapMode = TextureWrapMode.Repeat;
                scratch.uvRect = new Rect(0f, 0f, 2f, 2f);
                scratch.raycastTarget = false;
            }
            var blocker = panel.AddComponent<Button>();
            blocker.targetGraphic = dim;
            blocker.onClick.AddListener(() => { });

            var card = new GameObject("Card", typeof(RectTransform));
            card.transform.SetParent(panel.transform, false);
            var cardImage = card.AddComponent<Image>();
            cardImage.color = new Color(Navy.r, Navy.g, Navy.b, 0.92f);
            var cardRect = cardImage.rectTransform;
            cardRect.anchorMin = new Vector2(0.5f, 0.5f);
            cardRect.anchorMax = new Vector2(0.5f, 0.5f);
            cardRect.sizeDelta = new Vector2(470f, 460f);
            var logo = Picture(card.transform, "Logo", "Menu/Logo", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-24f, -24f), new Vector2(210f, 32f), Color.white);
            if (logo != null)
                logo.raycastTarget = false;
            Rule(card.transform, 72f);
            Rule(card.transform, 168f);
            Rule(card.transform, 330f);

            AddLabel(card.transform, "Settings", 24f, 18f, 220f, 42f, 32);
            AddLabel(card.transform, "Sound effects", 24f, 90f, 300f, 24f, 16);
            soundSlider = AddSlider(card.transform, 24f, 120f, AudioListener.volume);
            soundSlider.onValueChanged.AddListener(value => AudioListener.volume = value);
            AddLabel(card.transform, "Music", 24f, 186f, 300f, 24f, 16);
            musicSlider = AddSlider(card.transform, 24f, 216f, MusicVolume);
            musicSlider.onValueChanged.AddListener(value => MusicVolume = value);

            var resume = MakeButton(card.transform, "Resume", "RESUME", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(129f, -360f), new Vector2(205f, 44f));
            Border(resume.transform);
            resume.onClick.AddListener(() => SetOpen(false));
            var menu = MakeButton(card.transform, "Menu", "MAIN MENU", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(346f, -360f), new Vector2(205f, 44f));
            Border(menu.transform);
            menu.onClick.AddListener(Return);
            AddLabel(card.transform, "Hint", 24f, 420f, 420f, 24f, 14, "P   Settings");
            panel.SetActive(false);
            ScreenFit.Refresh(root);
        }

        void Update()
        {
            if (round == null || !round.IsPlaying)
                return;
            var keyboard = Keyboard.current;
            if (keyboard != null && keyboard.pKey.wasPressedThisFrame)
                SetOpen(!open);
        }

        void SetOpen(bool value)
        {
            if (root == null)
                return;
            open = value;
            if (panel != null)
                panel.SetActive(value);
            if (round != null)
                round.SetPaused(value);
            if (value)
            {
                Cursor.lockState = CursorLockMode.None;
                Cursor.visible = true;
            }
            else if (round != null && round.IsPlaying && motor != null && motor.Playing && !MobileControls.IsMobileActive)
            {
                Cursor.lockState = CursorLockMode.Locked;
                Cursor.visible = false;
            }
            if (MobileControls.Instance != null)
                MobileControls.Instance.RefreshVisibility();
        }

        void Return()
        {
            SetOpen(false);
            var menu = FindAnyObjectByType<MainMenu>();
            if (menu != null)
                menu.ReturnToMenu();
        }

        static void AddLabel(Transform parent, string name, float x, float y, float w, float h, int size, string caption = null)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            var text = go.AddComponent<Text>();
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.text = caption ?? name;
            text.fontSize = size;
            text.color = Cream;
            text.alignment = TextAnchor.MiddleLeft;
            var rect = text.rectTransform;
            rect.anchorMin = new Vector2(0f, 1f);
            rect.anchorMax = new Vector2(0f, 1f);
            rect.pivot = new Vector2(0f, 1f);
            rect.anchoredPosition = new Vector2(x, -y);
            rect.sizeDelta = new Vector2(w, h);
        }

        static Slider AddSlider(Transform parent, float x, float y, float value)
        {
            var go = new GameObject("Slider");
            go.transform.SetParent(parent, false);
            var rect = go.AddComponent<RectTransform>();
            rect.anchorMin = new Vector2(0f, 1f);
            rect.anchorMax = new Vector2(0f, 1f);
            rect.pivot = new Vector2(0f, 1f);
            rect.anchoredPosition = new Vector2(x, -y);
            rect.sizeDelta = new Vector2(422f, 28f);
            var slider = go.AddComponent<Slider>();
            var bg = new GameObject("Background");
            bg.transform.SetParent(go.transform, false);
            var bgImage = bg.AddComponent<Image>();
            bgImage.color = new Color(55f / 255f, 50f / 255f, 55f / 255f, 1f);
            var bgRect = bgImage.rectTransform;
            bgRect.anchorMin = new Vector2(0f, 0.35f);
            bgRect.anchorMax = new Vector2(1f, 0.65f);
            bgRect.offsetMin = Vector2.zero;
            bgRect.offsetMax = Vector2.zero;
            var fillArea = new GameObject("Fill");
            fillArea.transform.SetParent(go.transform, false);
            var fill = fillArea.AddComponent<Image>();
            fill.color = Red;
            var fillRect = fill.rectTransform;
            fillRect.anchorMin = new Vector2(0f, 0.35f);
            fillRect.anchorMax = new Vector2(0f, 0.65f);
            fillRect.pivot = new Vector2(0f, 0.5f);
            fillRect.sizeDelta = new Vector2(0f, 0f);
            var handle = new GameObject("Handle");
            handle.transform.SetParent(go.transform, false);
            var handleImage = handle.AddComponent<Image>();
            handleImage.color = Cream;
            var handleRect = handleImage.rectTransform;
            handleRect.sizeDelta = new Vector2(16f, 22f);
            slider.fillRect = fillRect;
            slider.handleRect = handleRect;
            slider.targetGraphic = handleImage;
            slider.minValue = 0f;
            slider.maxValue = 1f;
            slider.value = value;
            return slider;
        }

        static Button MakeButton(Transform parent, string name, string caption, Vector2 anchorMin, Vector2 anchorMax, Vector2 pos, Vector2 size)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<Image>();
            image.color = new Color(29f / 255f, 27f / 255f, 32f / 255f, 1f);
            var button = go.AddComponent<Button>();
            button.targetGraphic = image;
            var rect = image.rectTransform;
            rect.anchorMin = anchorMin;
            rect.anchorMax = anchorMax;
            rect.pivot = anchorMin.y > 0.5f ? new Vector2(0.5f, 0.5f) : new Vector2(0.5f, 1f);
            if (anchorMin.y > 0.5f)
                rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = pos;
            rect.sizeDelta = size;
            var textGo = new GameObject("Caption");
            textGo.transform.SetParent(go.transform, false);
            var text = textGo.AddComponent<Text>();
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.text = caption;
            text.fontSize = 18;
            text.color = Cream;
            text.alignment = TextAnchor.MiddleCenter;
            var textRect = text.rectTransform;
            textRect.anchorMin = Vector2.zero;
            textRect.anchorMax = Vector2.one;
            textRect.offsetMin = Vector2.zero;
            textRect.offsetMax = Vector2.zero;
            return button;
        }

        static RawImage Picture(Transform parent, string name, string resource, Vector2 anchorMin, Vector2 anchorMax, Vector2 pos, Vector2 size, Color color)
        {
            var texture = Resources.Load<Texture2D>(resource);
            if (texture == null)
                return null;
            var go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<RawImage>();
            image.texture = texture;
            image.color = color;
            image.raycastTarget = false;
            var rect = image.rectTransform;
            rect.anchorMin = anchorMin;
            rect.anchorMax = anchorMax;
            rect.pivot = new Vector2(0.5f, 0.5f);
            if (anchorMin == anchorMax)
            {
                rect.pivot = anchorMin;
                rect.anchoredPosition = pos;
                rect.sizeDelta = size;
            }
            else
            {
                rect.offsetMin = Vector2.zero;
                rect.offsetMax = Vector2.zero;
            }
            return image;
        }

        static void Rule(Transform parent, float y)
        {
            var image = Picture(parent, "ChalkRule", "Menu/PanelLines", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -y), new Vector2(422f, 5f), Cream);
            if (image == null || image.texture == null)
                return;
            var height = image.texture.height;
            image.uvRect = new Rect(0f, 1f - 7f / height, 1f, 7f / height);
        }

        static void Border(Transform parent)
        {
            var image = Picture(parent, "SelectBorder", "Menu/CardBorder", Vector2.zero, Vector2.one, Vector2.zero, Vector2.zero, Red);
            if (image == null)
                return;
            image.rectTransform.offsetMin = new Vector2(-6f, -6f);
            image.rectTransform.offsetMax = new Vector2(6f, 6f);
        }
    }
}
