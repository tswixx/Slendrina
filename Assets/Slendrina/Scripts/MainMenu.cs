using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace Slendrina
{
    /// <summary>
    /// The real Slendrina menu art and layout from MainMenuClient, Config, and Words.
    /// Positions are the same 1920x1080 offsets the Roblox menu uses.
    /// </summary>
    public class MainMenu : MonoBehaviour
    {
        const float DesignWidth = 1920f;
        const float DesignHeight = 1080f;

        static readonly Dictionary<string, Rect> Words = new Dictionary<string, Rect>
        {
            { "main menu", new Rect(707, 0, 304, 79) },
            { "chapters", new Rect(0, 0, 242, 79) },
            { "server tab", new Rect(242, 0, 293, 79) },
            { "house — prologue", new Rect(0, 79, 501, 79) },
            { "story mode", new Rect(0, 158, 311, 79) },
            { "online", new Rect(311, 158, 185, 79) },
            { "credits", new Rect(496, 158, 198, 79) },
            { "play", new Rect(167, 316, 123, 79) },
            { "select", new Rect(0, 316, 167, 79) },
            { "back", new Rect(248, 395, 140, 79) },
        };

        PlayerMotor motor;
        GameObject root;
        RectTransform page;
        Texture2D wordAtlas;

        void Start()
        {
            motor = FindAnyObjectByType<PlayerMotor>();
            if (motor != null)
                motor.Locked = true;
            Cursor.lockState = CursorLockMode.None;
            Cursor.visible = true;
            wordAtlas = Resources.Load<Texture2D>("Menu/Words");
            if (FindAnyObjectByType<UnityEngine.EventSystems.EventSystem>() == null)
            {
                var events = new GameObject("EventSystem");
                events.AddComponent<UnityEngine.EventSystems.EventSystem>();
                events.AddComponent<UnityEngine.InputSystem.UI.InputSystemUIInputModule>();
            }
            Build();
        }

        void Build()
        {
            root = new GameObject("SlendrinaMainMenu");
            var canvasComponent = root.AddComponent<Canvas>();
            canvasComponent.renderMode = RenderMode.ScreenSpaceOverlay;
            canvasComponent.sortingOrder = 2000;
            ScreenFit.Apply(root);
            root.AddComponent<GraphicRaycaster>();

            var backdrop = FullBleed(root.transform, "Backdrop", "Menu/OverlayMask");
            backdrop.color = new Color(10f / 255f, 10f / 255f, 13f / 255f, 1f);
            var mask = FullBleed(root.transform, "Mask", "Menu/OverlayMask");
            if (mask != null)
                mask.color = new Color(1f, 1f, 1f, 0.35f);

            var safe = ScreenFit.SafeArea(root.transform);
            page = ScreenFit.Stage(safe);
            ShowWelcome();
            ScreenFit.Refresh(root);
        }

        void ShowWelcome()
        {
            ClearPage();
            // On the welcome page the logo is centered, 34px from the top.
            Picture(page, "Logo", "Menu/Logo", (DesignWidth - 820f) * 0.5f, 34f, 820f, 118f);
            Word(page, "main menu", 110f, 499f, 40f);
            // Panel sits at y=470. Cards sit inside that panel at the script's slot offsets.
            const float panelY = 470f + 17f + 58f;
            const float panelX = 118f;
            Card(page, "Menu/ModeStory", "story mode", panelX + 10f, panelY + 14f, 570f, 330f, () => ShowChapters());
            Card(page, "Menu/ModeOnline", "online", panelX + 600f, panelY + 14f, 570f, 330f, null);
            Card(page, "Menu/CardFrame", "shop", panelX + 1190f, panelY + 14f, 460f, 157f, ShowShop);
            Card(page, "Menu/CardFrame", "credits", panelX + 1190f, panelY + 187f, 460f, 157f, ShowCredits);
            var selectPrompt = Prompt(page, "Menu/KeyE", "select", 1500f);
            selectPrompt.GetComponent<Button>().onClick.AddListener(ShowChapters);
        }

        void ShowChapters()
        {
            ClearPage();
            Picture(page, "Logo", "Menu/Logo", 40f, 176f, 820f, 118f);
            Word(page, "chapters", 110f, 629f, 40f);
            Word(page, "house — prologue", 760f, 629f, 24f);
            const float rowY = 600f + 17f + 58f + 14f;
            Card(page, "Menu/CardHouse", null, 128f, rowY, 285f, 205f, StartHouse);
            Card(page, "Menu/CardLocked", null, 433f, rowY, 285f, 205f, null);
            Card(page, "Menu/CardLocked", null, 738f, rowY, 285f, 205f, null);
            var playPrompt = Prompt(page, "Menu/KeyE", "play", 1500f);
            playPrompt.GetComponent<Button>().onClick.AddListener(StartHouse);
            var back = Prompt(page, "Menu/KeyBack", "back", 1120f);
            back.GetComponent<Button>().onClick.AddListener(ShowWelcome);
        }

        void ShowCredits()
        {
            ClearPage();
            Picture(page, "Logo", "Menu/Logo", 40f, 176f, 820f, 118f);
            TextLine(page, "Developers", 118f, 560f, 38, Color.white);
            TextLine(page, "@milkmilk_lemonda22    Owner, Secondary Artist", 118f, 620f, 26, Color.white);
            TextLine(page, "@MaharshiUltraLegend    Game Director, Main Artist", 118f, 670f, 26, Color.white);
            TextLine(page, "@fogtswixx    Development Overseer, Scripter", 118f, 720f, 26, Color.white);
            TextLine(page, "@DoodleBug20126    Animator", 118f, 770f, 26, Color.white);
            TextLine(page, "@0MrOOF    Concept Artist", 118f, 820f, 26, Color.white);
            var back = Prompt(page, "Menu/KeyBack", "back", 1500f);
            back.GetComponent<Button>().onClick.AddListener(ShowWelcome);
        }

        void ClearPage()
        {
            if (page == null)
                return;
            for (int i = page.childCount - 1; i >= 0; i--)
                Destroy(page.GetChild(i).gameObject);
        }

        void ShowShop()
        {
            ClearPage();
            Picture(page, "Logo", "Menu/Logo", 40f, 176f, 820f, 118f);
            TextLine(page, "Shop", 118f, 520f, 38, Color.white);
            TextLine(page, "Coins", 118f, 590f, 26, Color.white);
            TextLine(page, "Clothing", 118f, 640f, 26, Color.white);
            TextLine(page, "Gamepasses", 118f, 690f, 26, Color.white);
            TextLine(page, "Unlock Chapters", 118f, 740f, 26, Color.white);
            var back = Prompt(page, "Menu/KeyBack", "back", 1500f);
            back.GetComponent<Button>().onClick.AddListener(ShowWelcome);
        }

        public void ReturnToMenu()
        {
            var round = FindAnyObjectByType<HouseRound>();
            if (round != null)
                round.Stop();
            if (motor != null)
            {
                motor.Locked = true;
                motor.Playing = false;
            }
            if (root != null)
            {
                root.SetActive(true);
                ShowWelcome();
            }
            Cursor.lockState = CursorLockMode.None;
            Cursor.visible = true;
        }

        void StartHouse()
        {
            if (root != null)
                root.SetActive(false);
            if (motor != null)
            {
                motor.Locked = false;
                motor.Playing = true;
            }
            var round = FindAnyObjectByType<HouseRound>();
            if (round == null && motor != null)
                round = motor.gameObject.AddComponent<HouseRound>();
            if (round != null)
                round.Begin(motor);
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
        }

        RawImage FullBleed(Transform parent, string name, string resource)
        {
            var texture = Resources.Load<Texture2D>(resource);
            var go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<RawImage>();
            image.texture = texture;
            image.color = Color.white;
            var rect = image.rectTransform;
            rect.anchorMin = Vector2.zero;
            rect.anchorMax = Vector2.one;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
            return image;
        }

        void Card(Transform parent, string resource, string word, float x, float y, float w, float h, UnityEngine.Events.UnityAction click)
        {
            var picture = Picture(parent, resource, resource, x, y, w, h);
            if (picture == null)
                return;
            var button = picture.gameObject.AddComponent<Button>();
            button.targetGraphic = picture;
            if (click != null)
                button.onClick.AddListener(click);
            if (!string.IsNullOrEmpty(word))
                Word(picture.transform, word, 22f, h - 58f, 34f);
        }

        RawImage Picture(Transform parent, string name, string resource, float x, float y, float w, float h)
        {
            var texture = Resources.Load<Texture2D>(resource);
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<RawImage>();
            image.texture = texture;
            image.color = texture != null ? Color.white : new Color(15f / 255f, 15f / 255f, 19f / 255f, 1f);
            Place(image.rectTransform, x, y, w, h);
            return image;
        }

        void Word(Transform parent, string key, float x, float y, float textSize)
        {
            if (wordAtlas == null || !Words.TryGetValue(key, out var rect))
            {
                TextLine(parent, key, x, y, Mathf.RoundToInt(textSize), Color.white);
                return;
            }
            var go = new GameObject(key);
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<RawImage>();
            image.texture = wordAtlas;
            image.uvRect = new Rect(
                rect.x / wordAtlas.width,
                1f - (rect.y + rect.height) / wordAtlas.height,
                rect.width / wordAtlas.width,
                rect.height / wordAtlas.height);
            float height = textSize * 1.243519f;
            float width = height * rect.width / rect.height;
            Place(image.rectTransform, x, y, width, height);
        }

        GameObject Prompt(Transform parent, string iconResource, string word, float x)
        {
            var go = new GameObject(word, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var hit = go.AddComponent<Image>();
            hit.color = new Color(0f, 0f, 0f, 0f);
            var button = go.AddComponent<Button>();
            button.targetGraphic = hit;
            Place((RectTransform)go.transform, x, 1000f, 360f, 52f);
            Picture(go.transform, "Key", iconResource, 0f, 4f, 44f, 44f);
            Word(go.transform, word, 52f, 0f, 36f);
            return go;
        }

        void TextLine(Transform parent, string text, float x, float y, int size, Color color)
        {
            var go = new GameObject(text);
            go.transform.SetParent(parent, false);
            var label = go.AddComponent<Text>();
            label.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            label.text = text;
            label.fontSize = size;
            label.color = color;
            label.alignment = TextAnchor.MiddleLeft;
            Place(label.rectTransform, x, y, 900f, size + 16f);
        }

        static void Place(RectTransform rect, float x, float y, float w, float h)
        {
            rect.anchorMin = new Vector2(0f, 1f);
            rect.anchorMax = new Vector2(0f, 1f);
            rect.pivot = new Vector2(0f, 1f);
            rect.anchoredPosition = new Vector2(x, -y);
            rect.sizeDelta = new Vector2(w, h);
        }
    }
}
