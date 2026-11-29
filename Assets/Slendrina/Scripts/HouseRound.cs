using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Slendrina
{
    /// <summary>
    /// Survival round and the Roblox survival HUD: clock, health, keys, torch, and bag.
    /// </summary>
    public class HouseRound : MonoBehaviour
    {
        public float duration = 600f;
        public float torchDrainPerSecond = 0.5f;

        static readonly Color Cream = new Color(236f / 255f, 231f / 255f, 217f / 255f, 1f);
        static readonly Color HealthColor = new Color(228f / 255f, 37f / 255f, 119f / 255f, 1f);
        static readonly Color KeyColor = new Color(1f, 183f / 255f, 35f / 255f, 1f);
        static readonly Color TorchColor = new Color(18f / 255f, 226f / 255f, 219f / 255f, 1f);

        PlayerMotor motor;
        float remaining;
        float power = 100f;
        float health = 1f;
        int keys;
        bool playing;
        bool torchOn;
        bool bagOpen;
        bool ended;
        float nextToggle;
        Light torch;
        GameObject hud;
        RectTransform clockHand;
        Image healthFill;
        Image keyFill;
        Image torchFill;
        Text inventoryText;
        GameObject inventoryPanel;
        GameObject endPanel;
        Text endTitle;
        GameSettings settings;

        public bool IsPlaying => playing;
        public bool TorchIsOn => torchOn;
        public bool HasEnded => ended;
        public bool IsSettingsOpen => settings != null && settings.IsOpen;
        public float PowerRatio => Mathf.Clamp01(power / 100f);

        public void Begin(PlayerMotor player)
        {
            motor = player;
            remaining = duration;
            power = 100f;
            health = 1f;
            keys = 0;
            torchOn = false;
            bagOpen = false;
            ended = false;
            playing = true;
            EnsureHud();
            EnsureTorch();
            if (torch != null)
                torch.enabled = false;
            if (hud != null)
                hud.SetActive(true);
            if (endPanel != null)
                endPanel.SetActive(false);
            if (inventoryPanel != null)
                inventoryPanel.SetActive(false);
            if (settings == null)
                settings = gameObject.GetComponent<GameSettings>() ?? gameObject.AddComponent<GameSettings>();
            settings.Bind(this, motor);
            MobileControls.EnsureAndBind(this, motor);
            RefreshMeters();
        }

        public void Stop()
        {
            playing = false;
            torchOn = false;
            if (torch != null)
                torch.enabled = false;
            if (hud != null)
                hud.SetActive(false);
            if (settings != null)
                settings.Hide();
            if (MobileControls.Instance != null)
                MobileControls.Instance.RefreshVisibility();
        }

        public void SetPaused(bool paused)
        {
            if (motor != null && playing && !ended)
                motor.Locked = paused;
        }

        void EnsureTorch()
        {
            if (torch != null)
                return;
            var cam = Camera.main;
            if (cam == null)
                return;
            torch = cam.GetComponent<Light>();
            if (torch == null)
                torch = cam.gameObject.AddComponent<Light>();
            torch.type = LightType.Spot;
            torch.range = 55f;
            torch.spotAngle = 68f;
            torch.intensity = 3.5f;
            torch.color = new Color(238f / 255f, 241f / 255f, 221f / 255f);
            torch.shadows = LightShadows.None;
            torch.enabled = false;
        }

        void EnsureHud()
        {
            if (hud != null)
                return;
            hud = new GameObject("SurvivalHUD");
            var canvas = hud.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 40;
            ScreenFit.Apply(hud);
            hud.AddComponent<GraphicRaycaster>();
            var safe = ScreenFit.SafeArea(hud.transform);

            var cluster = new GameObject("Status");
            cluster.transform.SetParent(safe, false);
            var clusterRect = cluster.AddComponent<RectTransform>();
            clusterRect.anchorMin = new Vector2(1f, 1f);
            clusterRect.anchorMax = new Vector2(1f, 1f);
            clusterRect.pivot = new Vector2(1f, 1f);
            clusterRect.anchoredPosition = new Vector2(-16f, -12f);
            clusterRect.sizeDelta = new Vector2(320f, 350f);

            var clock = Art(cluster.transform, "Clock", "Hud/Clock", 98f, 0f, 214f, 214f);
            clockHand = ClockHand(clock.transform);

            healthFill = Meter(cluster.transform, "Health", "Hud/Health", 4f, 137f, HealthColor);
            keyFill = Meter(cluster.transform, "Keys", "Hud/Keys", 113f, 210f, KeyColor);
            torchFill = Meter(cluster.transform, "Torch", "Hud/Torch", 226f, 219f, TorchColor);
            var torchButton = torchFill.transform.parent.gameObject.AddComponent<Button>();
            torchButton.targetGraphic = torchFill.transform.parent.GetComponent<Image>();
            torchButton.onClick.AddListener(ToggleTorch);

            var bag = Art(safe, "Bag", "Hud/Bag", 0f, 0f, 74f, 74f);
            var bagRect = bag.rectTransform;
            bagRect.anchorMin = new Vector2(0.5f, 0f);
            bagRect.anchorMax = new Vector2(0.5f, 0f);
            bagRect.pivot = new Vector2(0.5f, 0f);
            bagRect.anchoredPosition = new Vector2(0f, 12f);
            var bagButton = bag.gameObject.AddComponent<Button>();
            bagButton.targetGraphic = bag;
            bagButton.onClick.AddListener(ToggleBag);

            inventoryPanel = Panel(safe, "Inventory", new Vector2(0.5f, 0f), new Vector2(0f, 96f), new Vector2(350f, 220f));
            Label(inventoryPanel.transform, "Title", "INVENTORY", 16f, 12f, 300f, 28f, 20, Cream, TextAnchor.MiddleLeft);
            inventoryText = Label(inventoryPanel.transform, "Items", "", 16f, 48f, 310f, 150f, 16, Cream, TextAnchor.UpperLeft);
            inventoryPanel.SetActive(false);

            endPanel = new GameObject("RoundEnd");
            endPanel.transform.SetParent(hud.transform, false);
            var endRect = endPanel.AddComponent<RectTransform>();
            endRect.anchorMin = Vector2.zero;
            endRect.anchorMax = Vector2.one;
            endRect.offsetMin = Vector2.zero;
            endRect.offsetMax = Vector2.zero;
            var dim = endPanel.AddComponent<Image>();
            dim.color = new Color(0f, 0f, 0f, 0.72f);
            endTitle = Label(endPanel.transform, "Title", "THE HOUSE CLAIMED YOU", 0f, 0f, 800f, 60f, 36, Cream, TextAnchor.MiddleCenter);
            endTitle.rectTransform.anchorMin = new Vector2(0.5f, 0.5f);
            endTitle.rectTransform.anchorMax = new Vector2(0.5f, 0.5f);
            endTitle.rectTransform.anchoredPosition = new Vector2(0f, 40f);
            var back = ButtonBox(endPanel.transform, "Return", "RETURN TO MENU", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, -40f), new Vector2(280f, 50f));
            back.onClick.AddListener(() =>
            {
                var menu = FindAnyObjectByType<MainMenu>();
                if (menu != null)
                    menu.ReturnToMenu();
            });
            endPanel.SetActive(false);
            ScreenFit.Refresh(hud);
        }

        void Update()
        {
            if (!playing || motor == null || ended)
                return;
            if (settings != null && settings.IsOpen)
                return;

            var keyboard = Keyboard.current;
            if (keyboard != null && Time.unscaledTime >= nextToggle)
            {
                if (keyboard.fKey.wasPressedThisFrame || keyboard.tKey.wasPressedThisFrame)
                {
                    nextToggle = Time.unscaledTime + 0.2f;
                    ToggleTorch();
                }
                else if (keyboard.bKey.wasPressedThisFrame)
                {
                    nextToggle = Time.unscaledTime + 0.2f;
                    ToggleBag();
                }
            }

            remaining = Mathf.Max(0f, remaining - Time.deltaTime);
            if (torchOn)
            {
                power = Mathf.Max(0f, power - torchDrainPerSecond * Time.deltaTime);
                if (power <= 0f)
                    torchOn = false;
            }
            if (torch != null)
                torch.enabled = torchOn && playing;
            RefreshMeters();

            if (remaining <= 0f)
                Finish("TIME IS UP");
        }

        public void ToggleTorch()
        {
            if (!playing || ended)
                return;
            torchOn = !torchOn && power > 0f;
        }

        public void ToggleBag()
        {
            if (!playing || ended)
                return;
            bagOpen = !bagOpen;
            if (inventoryPanel != null)
                inventoryPanel.SetActive(bagOpen);
            RefreshMeters();
        }

        void Finish(string title)
        {
            ended = true;
            playing = false;
            torchOn = false;
            if (torch != null)
                torch.enabled = false;
            if (motor != null)
                motor.Locked = true;
            if (endTitle != null)
                endTitle.text = title;
            if (endPanel != null)
                endPanel.SetActive(true);
            if (MobileControls.Instance != null)
                MobileControls.Instance.RefreshVisibility();
            Cursor.lockState = CursorLockMode.None;
            Cursor.visible = true;
        }

        void RefreshMeters()
        {
            if (healthFill != null)
                healthFill.fillAmount = health;
            if (keyFill != null)
                keyFill.fillAmount = keys > 0 ? 1f : 0f;
            if (torchFill != null)
                torchFill.fillAmount = power / 100f;
            if (clockHand != null)
                clockHand.localEulerAngles = new Vector3(0f, 0f, -360f * (1f - remaining / Mathf.Max(1f, duration)));
            if (inventoryText != null)
            {
                var controlsLine = MobileControls.IsMobileActive
                    ? "\n\nTap Torch, Bag, or Crouch buttons"
                    : "\n\nT / F   Torch      B   Bag      C   Crouch";
                inventoryText.text = "Torch   " + Mathf.CeilToInt(power) + "%\n\n"
                    + (keys > 0 ? "Keys stored in your bag." : "No keys collected.")
                    + controlsLine
                    + (motor != null && motor.Crouching ? "\nCrouching" : "");
            }
        }

        static Image Meter(Transform parent, string name, string resource, float x, float y, Color color)
        {
            var holder = new GameObject(name, typeof(RectTransform));
            holder.transform.SetParent(parent, false);
            var rect = (RectTransform)holder.transform;
            rect.anchorMin = new Vector2(0f, 1f);
            rect.anchorMax = new Vector2(0f, 1f);
            rect.pivot = new Vector2(0f, 1f);
            rect.anchoredPosition = new Vector2(x, -y);
            rect.sizeDelta = new Vector2(78f, 78f);
            var hit = holder.AddComponent<Image>();
            hit.color = new Color(0f, 0f, 0f, 0f);
            hit.raycastTarget = true;

            var dim = Art(holder.transform, "Dim", resource, 0f, 0f, 78f, 78f);
            dim.color = new Color(1f, 1f, 1f, 0.28f);
            dim.raycastTarget = false;

            var maskGo = new GameObject("Fill", typeof(RectTransform));
            maskGo.transform.SetParent(holder.transform, false);
            var fill = maskGo.AddComponent<Image>();
            fill.color = color;
            fill.type = Image.Type.Filled;
            fill.fillMethod = Image.FillMethod.Radial360;
            fill.fillOrigin = (int)Image.Origin360.Top;
            fill.fillClockwise = true;
            fill.fillAmount = 1f;
            fill.raycastTarget = false;
            var fillRect = fill.rectTransform;
            fillRect.anchorMin = Vector2.zero;
            fillRect.anchorMax = Vector2.one;
            fillRect.offsetMin = Vector2.zero;
            fillRect.offsetMax = Vector2.zero;
            var mask = maskGo.AddComponent<Mask>();
            mask.showMaskGraphic = false;
            var icon = Art(maskGo.transform, "Icon", resource, 0f, 0f, 78f, 78f);
            icon.raycastTarget = false;
            return fill;
        }

        static RectTransform ClockHand(Transform clock)
        {
            var pivot = new GameObject("Hand", typeof(RectTransform));
            pivot.transform.SetParent(clock, false);
            var pivotRect = (RectTransform)pivot.transform;
            pivotRect.anchorMin = Vector2.zero;
            pivotRect.anchorMax = Vector2.one;
            pivotRect.offsetMin = Vector2.zero;
            pivotRect.offsetMax = Vector2.zero;
            var hand = Art(pivot.transform, "Blade", "Hud/Hand", 0f, 0f, 17f, 90f);
            var handRect = hand.rectTransform;
            handRect.anchorMin = new Vector2(0.5f, 0.5f);
            handRect.anchorMax = new Vector2(0.5f, 0.5f);
            handRect.pivot = new Vector2(0.5f, (512f - 438f) / 512f);
            handRect.anchoredPosition = Vector2.zero;
            hand.raycastTarget = false;
            return pivotRect;
        }

        static RawImage Art(Transform parent, string name, string resource, float x, float y, float w, float h)
        {
            var texture = Resources.Load<Texture2D>(resource);
            var go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<RawImage>();
            image.texture = texture;
            image.color = Color.white;
            var rect = image.rectTransform;
            rect.anchorMin = new Vector2(0f, 1f);
            rect.anchorMax = new Vector2(0f, 1f);
            rect.pivot = new Vector2(0f, 1f);
            rect.anchoredPosition = new Vector2(x, -y);
            rect.sizeDelta = new Vector2(w, h);
            return image;
        }

        static Text Label(Transform parent, string name, string value, float x, float y, float w, float h, int size, Color color, TextAnchor align)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            var text = go.AddComponent<Text>();
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.text = value;
            text.fontSize = size;
            text.color = color;
            text.alignment = align;
            var rect = text.rectTransform;
            rect.anchorMin = new Vector2(0f, 1f);
            rect.anchorMax = new Vector2(0f, 1f);
            rect.pivot = new Vector2(0f, 1f);
            rect.anchoredPosition = new Vector2(x, -y);
            rect.sizeDelta = new Vector2(w, h);
            return text;
        }

        static Button ButtonBox(Transform parent, string name, string caption, Vector2 anchorMin, Vector2 anchorMax, Vector2 pos, Vector2 size)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<Image>();
            image.color = new Color(15f / 255f, 15f / 255f, 19f / 255f, 0.92f);
            var button = go.AddComponent<Button>();
            button.targetGraphic = image;
            var rect = image.rectTransform;
            rect.anchorMin = anchorMin;
            rect.anchorMax = anchorMax;
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = pos;
            rect.sizeDelta = size;
            var text = Label(go.transform, "Caption", caption, 0f, 0f, size.x, size.y, 18, Cream, TextAnchor.MiddleCenter);
            text.rectTransform.anchorMin = Vector2.zero;
            text.rectTransform.anchorMax = Vector2.one;
            text.rectTransform.offsetMin = Vector2.zero;
            text.rectTransform.offsetMax = Vector2.zero;
            text.rectTransform.anchoredPosition = Vector2.zero;
            return button;
        }

        static GameObject Panel(Transform parent, string name, Vector2 anchor, Vector2 pos, Vector2 size)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            var image = go.AddComponent<Image>();
            image.color = new Color(9f / 255f, 10f / 255f, 12f / 255f, 0.92f);
            var rect = image.rectTransform;
            rect.anchorMin = anchor;
            rect.anchorMax = anchor;
            rect.pivot = new Vector2(0.5f, 0f);
            rect.anchoredPosition = pos;
            rect.sizeDelta = size;
            return go;
        }
    }
}
