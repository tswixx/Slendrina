using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.InputSystem;
using TMPro;

namespace Slendrina
{
    /// <summary>
    /// Mobile touch HUD for Android / iOS APK builds:
    /// left virtual thumbstick, right-side touch-look pad (with Slendrina stare-break swipe support),
    /// and dynamic Interact, Crouch, and Torch action buttons styled in Slendrina's dark-chalk palette.
    /// </summary>
    public class MobileControls : MonoBehaviour
    {
        // Shared Slendrina dark-ink & chalk palette
        static readonly Color PanelDark = new Color(8f / 255f, 8f / 255f, 11f / 255f, 0.78f);
        static readonly Color PanelActive = new Color(26f / 255f, 18f / 255f, 22f / 255f, 0.90f);
        static readonly Color Cream = new Color(236f / 255f, 231f / 255f, 217f / 255f, 1f);
        static readonly Color CreamMuted = new Color(236f / 255f, 231f / 255f, 217f / 255f, 0.56f);
        static readonly Color Crimson = new Color(185f / 255f, 58f / 255f, 66f / 255f, 0.96f);
        static readonly Color TorchCyan = new Color(18f / 255f, 226f / 255f, 219f / 255f, 0.96f);

        public static MobileControls Instance { get; private set; }

        static bool detectedTouchInput;
        static Sprite circleSprite;
        static Sprite ringSprite;
        static Sprite handSprite;
        static Sprite crouchSprite;
        static Sprite torchGlyphSprite;

        [SerializeField] bool forceShowInEditor;
        [SerializeField] AudioSource uiAudioSource;
        [SerializeField] AudioClip buttonTapClip;

        HouseRound round;
        PlayerMotor motor;
        HouseInteractor interactor;
        SlendrinaGaze gaze;

        GameObject canvasRoot;
        RectTransform safeArea;
        MobileTouchJoystick joystick;
        MobileTouchLookZone lookZone;

        UnityEngine.UI.Button interactButton;
        UnityEngine.UI.Image interactHit;
        UnityEngine.UI.Image interactDisc;
        UnityEngine.UI.Image interactRing;
        UnityEngine.UI.Image interactIcon;
        TextMeshProUGUI interactLabel;
        CanvasGroup interactGroup;

        UnityEngine.UI.Button crouchButton;
        UnityEngine.UI.Image crouchDisc;
        UnityEngine.UI.Image crouchRing;
        UnityEngine.UI.Image crouchIcon;
        TextMeshProUGUI crouchLabel;

        UnityEngine.UI.Button torchButton;
        UnityEngine.UI.Image torchDisc;
        UnityEngine.UI.Image torchRing;
        UnityEngine.UI.Image torchIcon;
        TextMeshProUGUI torchLabel;

        public static bool IsMobileActive
        {
            get
            {
                if (Application.isMobilePlatform || SystemInfo.deviceType == DeviceType.Handheld)
                    return true;
                if (Instance != null && Instance.forceShowInEditor)
                    return true;
                return detectedTouchInput;
            }
        }

        public bool ForceShowInEditor
        {
            get => forceShowInEditor;
            set
            {
                forceShowInEditor = value;
                RefreshVisibility();
            }
        }

        public RectTransform JoystickRect => joystick != null ? joystick.GetComponent<RectTransform>() : null;
        public RectTransform LookZoneRect => lookZone != null ? lookZone.GetComponent<RectTransform>() : null;
        public RectTransform InteractRect => interactButton != null ? interactButton.GetComponent<RectTransform>() : null;
        public RectTransform CrouchRect => crouchButton != null ? crouchButton.GetComponent<RectTransform>() : null;
        public RectTransform TorchRect => torchButton != null ? torchButton.GetComponent<RectTransform>() : null;

        public static MobileControls EnsureAndBind(HouseRound houseRound, PlayerMotor player)
        {
            if (Instance == null)
            {
                var found = FindAnyObjectByType<MobileControls>();
                if (found != null)
                    Instance = found;
                else
                    Instance = new GameObject("MobileControls").AddComponent<MobileControls>();
            }
            Instance.Bind(houseRound, player);
            return Instance;
        }

        void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }
            Instance = this;
        }

        void OnDestroy()
        {
            if (Instance == this)
                Instance = null;
        }

        public void Bind(HouseRound houseRound, PlayerMotor player)
        {
            round = houseRound;
            motor = player;
            if (motor != null && interactor == null)
                interactor = motor.GetComponent<HouseInteractor>();
            if (interactor == null)
                interactor = FindAnyObjectByType<HouseInteractor>();
            if (gaze == null)
                gaze = FindAnyObjectByType<SlendrinaGaze>();
            EnsureBuilt();
            RefreshVisibility();
            RefreshVisualState();
        }

        public void SetForceShowInEditor(bool show)
        {
            forceShowInEditor = show;
            if (show)
            {
                Cursor.lockState = CursorLockMode.None;
                Cursor.visible = true;
            }
            EnsureBuilt();
            RefreshVisibility();
            RefreshVisualState();
        }

        public void EnsureBuilt()
        {
            if (canvasRoot != null)
                return;

            EnsureSprites();

            var existingChild = transform.Find("MobileControlsCanvas");
            if (existingChild != null)
                Destroy(existingChild.gameObject);

            canvasRoot = new GameObject("MobileControlsCanvas");
            canvasRoot.transform.SetParent(transform, false);
            var canvas = canvasRoot.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 35;
            ScreenFit.Apply(canvasRoot);
            canvasRoot.AddComponent<UnityEngine.UI.GraphicRaycaster>();
            safeArea = ScreenFit.SafeArea(canvasRoot.transform);

            BuildLookZone();
            BuildJoystick();
            BuildInteractButton();
            BuildCrouchButton();
            BuildTorchButton();

            ScreenFit.Refresh(canvasRoot);
        }

        void BuildLookZone()
        {
            var go = new GameObject("LookTouchZone", typeof(RectTransform));
            go.transform.SetParent(safeArea, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(0.36f, 0f);
            rect.anchorMax = new Vector2(1f, 1f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;

            var hit = go.AddComponent<UnityEngine.UI.Image>();
            hit.color = new Color(0f, 0f, 0f, 0f);
            hit.raycastTarget = true;

            lookZone = go.AddComponent<MobileTouchLookZone>();
            lookZone.OnLookDelta = HandleLookDelta;
        }

        void BuildJoystick()
        {
            var holder = new GameObject("MoveJoystick", typeof(RectTransform));
            holder.transform.SetParent(safeArea, false);
            var rect = (RectTransform)holder.transform;
            rect.anchorMin = new Vector2(0f, 0f);
            rect.anchorMax = new Vector2(0f, 0f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = new Vector2(196f, 190f);
            rect.sizeDelta = new Vector2(244f, 244f);

            var hit = holder.AddComponent<UnityEngine.UI.Image>();
            hit.sprite = circleSprite;
            hit.color = new Color(0f, 0f, 0f, 0.01f);
            hit.raycastTarget = true;

            var bgGo = new GameObject("Disc", typeof(RectTransform));
            bgGo.transform.SetParent(holder.transform, false);
            var bgRect = (RectTransform)bgGo.transform;
            bgRect.anchorMin = new Vector2(0.5f, 0.5f);
            bgRect.anchorMax = new Vector2(0.5f, 0.5f);
            bgRect.pivot = new Vector2(0.5f, 0.5f);
            bgRect.sizeDelta = new Vector2(212f, 212f);
            var bgImg = bgGo.AddComponent<UnityEngine.UI.Image>();
            bgImg.sprite = circleSprite;
            bgImg.color = PanelDark;
            bgImg.raycastTarget = false;

            var ringGo = new GameObject("OuterRing", typeof(RectTransform));
            ringGo.transform.SetParent(holder.transform, false);
            var ringRect = (RectTransform)ringGo.transform;
            ringRect.anchorMin = new Vector2(0.5f, 0.5f);
            ringRect.anchorMax = new Vector2(0.5f, 0.5f);
            ringRect.pivot = new Vector2(0.5f, 0.5f);
            ringRect.sizeDelta = new Vector2(212f, 212f);
            var ringImg = ringGo.AddComponent<UnityEngine.UI.Image>();
            ringImg.sprite = ringSprite;
            ringImg.color = CreamMuted;
            ringImg.raycastTarget = false;

            var knobGo = new GameObject("ThumbKnob", typeof(RectTransform));
            knobGo.transform.SetParent(holder.transform, false);
            var knobRect = (RectTransform)knobGo.transform;
            knobRect.anchorMin = new Vector2(0.5f, 0.5f);
            knobRect.anchorMax = new Vector2(0.5f, 0.5f);
            knobRect.pivot = new Vector2(0.5f, 0.5f);
            knobRect.sizeDelta = new Vector2(86f, 86f);
            var knobImg = knobGo.AddComponent<UnityEngine.UI.Image>();
            knobImg.sprite = circleSprite;
            knobImg.color = new Color(Cream.r, Cream.g, Cream.b, 0.78f);
            knobImg.raycastTarget = false;

            var knobRingGo = new GameObject("KnobRing", typeof(RectTransform));
            knobRingGo.transform.SetParent(knobGo.transform, false);
            var knobRingRect = (RectTransform)knobRingGo.transform;
            knobRingRect.anchorMin = Vector2.zero;
            knobRingRect.anchorMax = Vector2.one;
            knobRingRect.offsetMin = Vector2.zero;
            knobRingRect.offsetMax = Vector2.zero;
            var knobRingImg = knobRingGo.AddComponent<UnityEngine.UI.Image>();
            knobRingImg.sprite = ringSprite;
            knobRingImg.color = Cream;
            knobRingImg.raycastTarget = false;

            joystick = holder.AddComponent<MobileTouchJoystick>();
            joystick.Configure(rect, knobRect, ringImg, knobImg, 74f, CreamMuted, Cream);
        }

        void BuildInteractButton()
        {
            var go = new GameObject("InteractButton", typeof(RectTransform));
            go.transform.SetParent(safeArea, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(1f, 0f);
            rect.anchorMax = new Vector2(1f, 0f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = new Vector2(-160f, 160f);
            rect.sizeDelta = new Vector2(146f, 146f);

            interactGroup = go.AddComponent<CanvasGroup>();

            interactHit = go.AddComponent<UnityEngine.UI.Image>();
            interactHit.sprite = circleSprite;
            interactHit.color = new Color(0f, 0f, 0f, 0.01f);
            interactHit.raycastTarget = true;

            interactDisc = CreateChildImage(go.transform, "Disc", circleSprite, PanelDark, new Vector2(138f, 138f), Vector2.zero);
            interactRing = CreateChildImage(go.transform, "Ring", ringSprite, Cream, new Vector2(138f, 138f), Vector2.zero);
            interactIcon = CreateChildImage(go.transform, "HandIcon", handSprite, Cream, new Vector2(58f, 58f), new Vector2(0f, 14f));
            interactLabel = CreateLabel(go.transform, "ActionLabel", "USE", 20f, new Vector2(0f, -34f), new Vector2(130f, 28f));

            interactButton = go.AddComponent<UnityEngine.UI.Button>();
            interactButton.targetGraphic = interactDisc;
            ApplyButtonTint(interactButton);
            interactButton.onClick.AddListener(() =>
            {
                if (interactor == null && motor != null)
                    interactor = motor.GetComponent<HouseInteractor>();
                if (interactor != null && interactor.CanInteract)
                {
                    PlayTapSound();
                    interactor.TriggerInteract();
                }
            });
        }

        void BuildCrouchButton()
        {
            var go = new GameObject("CrouchButton", typeof(RectTransform));
            go.transform.SetParent(safeArea, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(1f, 0f);
            rect.anchorMax = new Vector2(1f, 0f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = new Vector2(-334f, 108f);
            rect.sizeDelta = new Vector2(108f, 108f);

            var hit = go.AddComponent<UnityEngine.UI.Image>();
            hit.sprite = circleSprite;
            hit.color = new Color(0f, 0f, 0f, 0.01f);
            hit.raycastTarget = true;

            crouchDisc = CreateChildImage(go.transform, "Disc", circleSprite, PanelDark, new Vector2(102f, 102f), Vector2.zero);
            crouchRing = CreateChildImage(go.transform, "Ring", ringSprite, CreamMuted, new Vector2(102f, 102f), Vector2.zero);
            crouchIcon = CreateChildImage(go.transform, "StanceIcon", crouchSprite, Cream, new Vector2(42f, 42f), new Vector2(0f, 11f));
            crouchLabel = CreateLabel(go.transform, "CrouchLabel", "CROUCH", 14f, new Vector2(0f, -24f), new Vector2(96f, 22f));

            crouchButton = go.AddComponent<UnityEngine.UI.Button>();
            crouchButton.targetGraphic = crouchDisc;
            ApplyButtonTint(crouchButton);
            crouchButton.onClick.AddListener(() =>
            {
                if (motor != null)
                {
                    PlayTapSound();
                    motor.ToggleCrouch();
                    RefreshVisualState();
                }
            });
        }

        void BuildTorchButton()
        {
            var go = new GameObject("TorchButton", typeof(RectTransform));
            go.transform.SetParent(safeArea, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(1f, 0f);
            rect.anchorMax = new Vector2(1f, 0f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = new Vector2(-118f, 326f);
            rect.sizeDelta = new Vector2(108f, 108f);

            var hit = go.AddComponent<UnityEngine.UI.Image>();
            hit.sprite = circleSprite;
            hit.color = new Color(0f, 0f, 0f, 0.01f);
            hit.raycastTarget = true;

            torchDisc = CreateChildImage(go.transform, "Disc", circleSprite, PanelDark, new Vector2(102f, 102f), Vector2.zero);
            torchRing = CreateChildImage(go.transform, "Ring", ringSprite, CreamMuted, new Vector2(102f, 102f), Vector2.zero);
            torchIcon = CreateChildImage(go.transform, "TorchIcon", torchGlyphSprite, Cream, new Vector2(44f, 44f), new Vector2(0f, 11f));
            torchLabel = CreateLabel(go.transform, "TorchLabel", "TORCH", 14f, new Vector2(0f, -24f), new Vector2(96f, 22f));

            torchButton = go.AddComponent<UnityEngine.UI.Button>();
            torchButton.targetGraphic = torchDisc;
            ApplyButtonTint(torchButton);
            torchButton.onClick.AddListener(() =>
            {
                if (round != null)
                {
                    PlayTapSound();
                    round.ToggleTorch();
                    RefreshVisualState();
                }
            });
        }

        void Update()
        {
            if (!detectedTouchInput && Touchscreen.current != null)
            {
                var touches = Touchscreen.current.touches;
                for (int i = 0; i < touches.Count; i++)
                {
                    if (touches[i].press.isPressed)
                    {
                        detectedTouchInput = true;
                        Cursor.lockState = CursorLockMode.None;
                        Cursor.visible = true;
                        break;
                    }
                }
            }

            if (round == null)
                round = FindAnyObjectByType<HouseRound>();
            if (motor == null)
                motor = FindAnyObjectByType<PlayerMotor>();
            if (interactor == null && motor != null)
                interactor = motor.GetComponent<HouseInteractor>();
            if (gaze == null)
                gaze = FindAnyObjectByType<SlendrinaGaze>();

            if (IsMobileActive && canvasRoot == null)
                EnsureBuilt();

            RefreshVisibility();

            if (canvasRoot == null || !canvasRoot.activeSelf)
            {
                if (motor != null)
                    motor.MobileMoveInput = Vector2.zero;
                return;
            }

            if (motor != null && joystick != null)
                motor.MobileMoveInput = joystick.Value;

            RefreshVisualState();
        }

        public void RefreshVisibility()
        {
            bool shouldShow = IsMobileActive
                && round != null
                && round.IsPlaying
                && !round.HasEnded
                && !round.IsSettingsOpen;

            if (canvasRoot != null && canvasRoot.activeSelf != shouldShow)
            {
                canvasRoot.SetActive(shouldShow);
                if (!shouldShow && joystick != null)
                    joystick.ResetStick();
                if (!shouldShow && motor != null)
                    motor.MobileMoveInput = Vector2.zero;
            }
        }

        public void RefreshVisualState()
        {
            if (canvasRoot == null)
                return;

            // Interact button state
            bool canUse = interactor != null && interactor.CanInteract;
            string prompt = interactor != null ? interactor.CurrentPrompt : null;
            if (interactGroup != null)
                interactGroup.alpha = canUse ? 1f : 0.28f;
            if (interactHit != null)
                interactHit.raycastTarget = canUse;
            if (interactButton != null)
            {
                interactButton.interactable = canUse;
                float pulse = canUse ? 1f + 0.035f * Mathf.Sin(Time.unscaledTime * 4.5f) : 1f;
                interactButton.transform.localScale = new Vector3(pulse, pulse, 1f);
            }
            if (interactRing != null)
                interactRing.color = canUse ? Crimson : CreamMuted;
            if (interactDisc != null)
                interactDisc.color = canUse ? PanelActive : PanelDark;
            if (interactLabel != null)
                interactLabel.text = !string.IsNullOrEmpty(prompt) ? prompt.ToUpperInvariant() : "USE";

            // Crouch button state
            bool crouched = motor != null && motor.Crouching;
            if (crouchRing != null)
                crouchRing.color = crouched ? Crimson : CreamMuted;
            if (crouchDisc != null)
                crouchDisc.color = crouched ? new Color(Crimson.r * 0.45f, Crimson.g * 0.35f, Crimson.b * 0.38f, 0.88f) : PanelDark;
            if (crouchLabel != null)
                crouchLabel.text = crouched ? "STAND" : "CROUCH";

            // Torch button state
            bool torchOn = round != null && round.TorchIsOn;
            bool hasPower = round == null || round.PowerRatio > 0.001f;
            if (torchRing != null)
                torchRing.color = torchOn ? TorchCyan : CreamMuted;
            if (torchDisc != null)
                torchDisc.color = torchOn ? new Color(0.06f, 0.24f, 0.25f, 0.86f) : PanelDark;
            if (torchIcon != null)
                torchIcon.color = torchOn ? TorchCyan : (hasPower ? Cream : CreamMuted);
            if (torchLabel != null)
                torchLabel.color = hasPower ? Cream : CreamMuted;
        }

        void HandleLookDelta(Vector2 delta)
        {
            if (gaze != null && gaze.IsLocked)
            {
                gaze.AddStruggleDelta(delta);
                return;
            }
            if (motor != null)
                motor.AddLookDelta(delta);
        }

        void PlayTapSound()
        {
            if (uiAudioSource != null && buttonTapClip != null)
                uiAudioSource.PlayOneShot(buttonTapClip);
        }

        static void ApplyButtonTint(UnityEngine.UI.Button button)
        {
            var colors = button.colors;
            colors.normalColor = Color.white;
            colors.highlightedColor = new Color(1f, 1f, 1f, 1f);
            colors.pressedColor = new Color(0.78f, 0.75f, 0.72f, 1f);
            colors.selectedColor = Color.white;
            colors.disabledColor = new Color(1f, 1f, 1f, 0.55f);
            colors.fadeDuration = 0.1f;
            button.colors = colors;
        }

        static UnityEngine.UI.Image CreateChildImage(Transform parent, string name, Sprite sprite, Color color, Vector2 size, Vector2 pos)
        {
            var go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(0.5f, 0.5f);
            rect.anchorMax = new Vector2(0.5f, 0.5f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = pos;
            rect.sizeDelta = size;
            var img = go.AddComponent<UnityEngine.UI.Image>();
            img.sprite = sprite;
            img.color = color;
            img.raycastTarget = false;
            return img;
        }

        static TextMeshProUGUI CreateLabel(Transform parent, string name, string caption, float fontSize, Vector2 pos, Vector2 size)
        {
            var go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            var rect = (RectTransform)go.transform;
            rect.anchorMin = new Vector2(0.5f, 0.5f);
            rect.anchorMax = new Vector2(0.5f, 0.5f);
            rect.pivot = new Vector2(0.5f, 0.5f);
            rect.anchoredPosition = pos;
            rect.sizeDelta = size;

            var tmp = go.AddComponent<TextMeshProUGUI>();
            var defaultFont = TMP_Settings.defaultFontAsset ?? Resources.Load<TMP_FontAsset>("Fonts & Materials/LiberationSans SDF");
            if (defaultFont != null)
                tmp.font = defaultFont;
            tmp.text = caption;
            tmp.fontSize = fontSize;
            tmp.fontStyle = FontStyles.Bold;
            tmp.characterSpacing = 4f;
            tmp.color = Cream;
            tmp.alignment = TextAlignmentOptions.Center;
            tmp.textWrappingMode = TextWrappingModes.NoWrap;
            tmp.raycastTarget = false;
            var shadow = go.AddComponent<UnityEngine.UI.Shadow>();
            shadow.effectColor = new Color(0f, 0f, 0f, 0.85f);
            shadow.effectDistance = new Vector2(1.5f, -1.5f);
            return tmp;
        }

        static void EnsureSprites()
        {
            if (circleSprite == null)
                circleSprite = BuildDiscSprite(128, false);
            if (ringSprite == null)
                ringSprite = BuildDiscSprite(128, true);
            if (handSprite == null)
                handSprite = BuildHandSprite(64);
            if (crouchSprite == null)
                crouchSprite = BuildCrouchSprite(64);
            if (torchGlyphSprite == null)
                torchGlyphSprite = BuildTorchSprite(64);
        }

        static float EdgeStep(float edge0, float edge1, float x)
        {
            float t = Mathf.Clamp01((x - edge0) / Mathf.Max(1e-5f, edge1 - edge0));
            return t * t * (3f - 2f * t);
        }

        static Sprite BuildDiscSprite(int size, bool medallionRing)
        {
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false)
            {
                name = medallionRing ? "MedallionRingSprite" : "CircleSprite",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear
            };
            var pixels = new Color32[size * size];
            float half = (size - 1) * 0.5f;
            float aa = 1.4f / size;
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = (x - half) / size;
                    float dy = (y - half) / size;
                    float r = Mathf.Sqrt(dx * dx + dy * dy);
                    float alpha;
                    if (!medallionRing)
                    {
                        alpha = 1f - EdgeStep(0.475f - aa, 0.475f + aa, r);
                    }
                    else
                    {
                        // Double concentric medallion ring matching Slendrina's HUD icons
                        float outerBand = EdgeStep(0.445f - aa, 0.445f + aa, r) * (1f - EdgeStep(0.482f - aa, 0.482f + aa, r));
                        float innerBand = EdgeStep(0.398f - aa, 0.398f + aa, r) * (1f - EdgeStep(0.418f - aa, 0.418f + aa, r)) * 0.65f;
                        alpha = Mathf.Max(outerBand, innerBand);
                    }
                    byte a = (byte)Mathf.RoundToInt(Mathf.Clamp01(alpha) * 255f);
                    pixels[y * size + x] = new Color32(255, 255, 255, a);
                }
            }
            tex.SetPixels32(pixels);
            tex.Apply(false, false);
            return Sprite.Create(tex, new Rect(0, 0, size, size), new Vector2(0.5f, 0.5f), 100f);
        }

        static Sprite BuildHandSprite(int size)
        {
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false)
            {
                name = "HandSprite",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear
            };
            var pixels = new Color[size * size];
            DrawCapsule(pixels, size, new Vector2(21, 26), new Vector2(20, 47), 2.6f);
            DrawCapsule(pixels, size, new Vector2(28, 24), new Vector2(28, 54), 2.7f);
            DrawCapsule(pixels, size, new Vector2(35, 24), new Vector2(35, 56), 2.7f);
            DrawCapsule(pixels, size, new Vector2(42, 26), new Vector2(43, 50), 2.6f);
            DrawCapsule(pixels, size, new Vector2(13, 32), new Vector2(22, 20), 2.8f);
            DrawCapsule(pixels, size, new Vector2(23, 17), new Vector2(40, 17), 7.2f);
            DrawCapsule(pixels, size, new Vector2(23, 24), new Vector2(40, 24), 7.2f);
            tex.SetPixels(pixels);
            tex.Apply(false, false);
            return Sprite.Create(tex, new Rect(0, 0, size, size), new Vector2(0.5f, 0.5f), 100f);
        }

        static Sprite BuildCrouchSprite(int size)
        {
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false)
            {
                name = "CrouchSprite",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear
            };
            var pixels = new Color[size * size];
            DrawCapsule(pixels, size, new Vector2(35, 49), new Vector2(35, 49), 5.6f); // Head
            DrawCapsule(pixels, size, new Vector2(32, 40), new Vector2(24, 27), 3.9f); // Torso leaned
            DrawCapsule(pixels, size, new Vector2(24, 26), new Vector2(38, 22), 3.2f); // Thigh
            DrawCapsule(pixels, size, new Vector2(38, 22), new Vector2(35, 10), 3.0f); // Shin
            DrawCapsule(pixels, size, new Vector2(24, 26), new Vector2(17, 11), 3.0f); // Back leg
            DrawCapsule(pixels, size, new Vector2(30, 38), new Vector2(43, 32), 2.6f); // Arm
            tex.SetPixels(pixels);
            tex.Apply(false, false);
            return Sprite.Create(tex, new Rect(0, 0, size, size), new Vector2(0.5f, 0.5f), 100f);
        }

        static Sprite BuildTorchSprite(int size)
        {
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false)
            {
                name = "TorchGlyphSprite",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear
            };
            var pixels = new Color[size * size];
            // Diagonal flashlight body + flared head + 3 light rays
            DrawCapsule(pixels, size, new Vector2(14, 14), new Vector2(32, 32), 4.6f); // Handle
            DrawCapsule(pixels, size, new Vector2(31, 31), new Vector2(39, 39), 7.2f); // Flared head
            DrawCapsule(pixels, size, new Vector2(45, 45), new Vector2(54, 54), 2.3f); // Center ray
            DrawCapsule(pixels, size, new Vector2(39, 48), new Vector2(44, 56), 2.2f); // Upper ray
            DrawCapsule(pixels, size, new Vector2(48, 39), new Vector2(56, 44), 2.2f); // Lower ray
            tex.SetPixels(pixels);
            tex.Apply(false, false);
            return Sprite.Create(tex, new Rect(0, 0, size, size), new Vector2(0.5f, 0.5f), 100f);
        }

        static void DrawCapsule(Color[] pixels, int size, Vector2 a, Vector2 b, float radius)
        {
            int minX = Mathf.Max(0, Mathf.FloorToInt(Mathf.Min(a.x, b.x) - radius - 2f));
            int maxX = Mathf.Min(size - 1, Mathf.CeilToInt(Mathf.Max(a.x, b.x) + radius + 2f));
            int minY = Mathf.Max(0, Mathf.FloorToInt(Mathf.Min(a.y, b.y) - radius - 2f));
            int maxY = Mathf.Min(size - 1, Mathf.CeilToInt(Mathf.Max(a.y, b.y) + radius + 2f));
            Vector2 ab = b - a;
            float abLenSq = ab.sqrMagnitude;
            for (int y = minY; y <= maxY; y++)
            {
                for (int x = minX; x <= maxX; x++)
                {
                    Vector2 p = new Vector2(x, y);
                    float t = abLenSq > 1e-4f ? Mathf.Clamp01(Vector2.Dot(p - a, ab) / abLenSq) : 0f;
                    float dist = Vector2.Distance(p, a + ab * t);
                    float alpha = 1f - EdgeStep(radius - 1.0f, radius + 1.0f, dist);
                    if (alpha > pixels[y * size + x].a)
                        pixels[y * size + x] = new Color(1f, 1f, 1f, alpha);
                }
            }
        }
    }

    public class MobileTouchJoystick : MonoBehaviour, IPointerDownHandler, IDragHandler, IPointerUpHandler
    {
        RectTransform container;
        RectTransform knob;
        UnityEngine.UI.Image ring;
        UnityEngine.UI.Image knobImage;
        float maxRadius = 74f;
        Color idleColor;
        Color activeColor;
        int activePointerId = int.MinValue;

        public Vector2 Value { get; private set; }

        public void Configure(
            RectTransform containerRect,
            RectTransform knobRect,
            UnityEngine.UI.Image outerRing,
            UnityEngine.UI.Image thumbImage,
            float radius,
            Color idle,
            Color active)
        {
            container = containerRect;
            knob = knobRect;
            ring = outerRing;
            knobImage = thumbImage;
            maxRadius = radius;
            idleColor = idle;
            activeColor = active;
        }

        public void OnPointerDown(PointerEventData eventData)
        {
            if (activePointerId != int.MinValue)
                return;
            activePointerId = eventData.pointerId;
            if (ring != null)
                ring.color = activeColor;
            if (knobImage != null)
                knobImage.color = activeColor;
            UpdateStick(eventData);
        }

        public void OnDrag(PointerEventData eventData)
        {
            if (eventData.pointerId != activePointerId)
                return;
            UpdateStick(eventData);
        }

        public void OnPointerUp(PointerEventData eventData)
        {
            if (eventData.pointerId != activePointerId)
                return;
            ResetStick();
        }

        void OnDisable()
        {
            ResetStick();
        }

        public void ResetStick()
        {
            activePointerId = int.MinValue;
            Value = Vector2.zero;
            if (knob != null)
                knob.anchoredPosition = Vector2.zero;
            if (ring != null)
                ring.color = idleColor;
            if (knobImage != null)
                knobImage.color = new Color(activeColor.r, activeColor.g, activeColor.b, 0.78f);
        }

        void UpdateStick(PointerEventData eventData)
        {
            if (container == null)
                return;
            if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(
                container, eventData.position, eventData.pressEventCamera, out var local))
                return;
            var clamped = Vector2.ClampMagnitude(local, maxRadius);
            if (knob != null)
                knob.anchoredPosition = clamped;
            var raw = clamped / Mathf.Max(1f, maxRadius);
            Value = raw.magnitude < 0.08f ? Vector2.zero : raw;
        }
    }

    public class MobileTouchLookZone : MonoBehaviour, IPointerDownHandler, IDragHandler, IPointerUpHandler
    {
        public System.Action<Vector2> OnLookDelta;
        int activePointerId = int.MinValue;

        public void OnPointerDown(PointerEventData eventData)
        {
            if (activePointerId == int.MinValue)
                activePointerId = eventData.pointerId;
        }

        public void OnDrag(PointerEventData eventData)
        {
            if (eventData.pointerId != activePointerId)
                return;
            OnLookDelta?.Invoke(eventData.delta);
        }

        public void OnPointerUp(PointerEventData eventData)
        {
            if (eventData.pointerId == activePointerId)
                activePointerId = int.MinValue;
        }

        void OnDisable()
        {
            activePointerId = int.MinValue;
        }
    }
}
