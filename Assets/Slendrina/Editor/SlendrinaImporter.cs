using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using Newtonsoft.Json.Linq;
using Slendrina;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.UI;

namespace Slendrina.EditorTools
{
    public static class SlendrinaImporter
    {
        const string SceneJson = @"C:\Users\tswix\slendrina-mcp\export\scene.json";
        const string MeshDir = @"C:\Users\tswix\slendrina-mcp\export\meshes";
        const string RobloxMeshDir = @"C:\Users\tswix\slendrina-mcp\export\roblox_meshes";
        const string RobloxTexDir = "Assets/Slendrina/RobloxTextures";
        const string AssetMeshDir = "Assets/Slendrina/Generated/Meshes";
        const string AssetMatDir = "Assets/Slendrina/Generated/Materials";

        static readonly Dictionary<string, Material> Materials = new Dictionary<string, Material>();
        static readonly Dictionary<string, Mesh> Meshes = new Dictionary<string, Mesh>();
        static Mesh wedgeMesh;
        static Mesh cornerMesh;
        static Vector3 spawn;
        static bool hasSpawn;
        static int created;

        public static void Build()
        {
            Directory.CreateDirectory(AssetMeshDir);
            Directory.CreateDirectory(AssetMatDir);
            Directory.CreateDirectory("Assets/Slendrina/Scenes");
            AssetDatabase.Refresh();
            Materials.Clear();
            Meshes.Clear();
            created = 0;
            hasSpawn = false;

            var root = JObject.Parse(File.ReadAllText(SceneJson));
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            ApplyLighting(root["lighting"] as JObject);

            var world = new GameObject("ImportedPlace");
            foreach (var service in root["roots"])
            {
                var node = (JObject)service;
                var go = CreateNode(node, world.transform);
                if (go != null && node.Value<string>("name") != "Workspace")
                    go.SetActive(false);
            }

            WireGameplay(world.transform);
            CreatePlayerAndUi();

            Physics.gravity = new Vector3(0f, -196.2f, 0f);
            EditorSceneManager.MarkSceneDirty(scene);
            EditorSceneManager.SaveScene(scene, "Assets/Slendrina/Scenes/Slendrina.unity");
            AssetDatabase.SaveAssets();
            Debug.Log("Slendrina import created " + created + " objects.");
        }

        static void ApplyLighting(JObject lighting)
        {
            var sun = new GameObject("Sun");
            var light = sun.AddComponent<Light>();
            light.type = LightType.Directional;
            light.intensity = 1.1f;
            light.shadows = LightShadows.Soft;
            var clock = lighting != null ? lighting.Value<float?>("ClockTime") ?? 14f : 14f;
            sun.transform.rotation = Quaternion.Euler((clock - 6f) * 15f, 35f, 0f);
            if (lighting?["OutdoorAmbient"] is JArray ambient && ambient.Count >= 3)
                RenderSettings.ambientLight = new Color(ambient[0].Value<float>(), ambient[1].Value<float>(), ambient[2].Value<float>());
            if (lighting?["FogColor"] is JArray fog && fog.Count >= 3)
            {
                RenderSettings.fog = true;
                RenderSettings.fogColor = new Color(fog[0].Value<float>(), fog[1].Value<float>(), fog[2].Value<float>());
                RenderSettings.fogMode = FogMode.Linear;
                RenderSettings.fogStartDistance = lighting.Value<float?>("FogStart") ?? 0f;
                RenderSettings.fogEndDistance = lighting.Value<float?>("FogEnd") ?? 500f;
            }
        }

        static GameObject CreateNode(JObject node, Transform parent)
        {
            var name = node.Value<string>("name");
            if (string.IsNullOrEmpty(name))
                name = "Object";
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            created++;

            var meta = go.AddComponent<RobloxMeta>();
            meta.className = node.Value<string>("className");
            CopyAttributes(node["attributes"] as JObject, meta);

            var part = node["part"] as JObject;
            var meshId = node.Value<string>("mesh");
            if (part != null || !string.IsNullOrEmpty(meshId))
                BuildVisual(go, part, meshId, meta);

            // Lighting is intentionally not imported.
            if (node["decal"] is JObject decal)
                AddDecal(go, decal);
            if (node["surface"] is JObject surface && parent != null)
                ApplySurface(parent.gameObject, surface);

            if (node["children"] is JArray children)
            {
                foreach (var child in children)
                    CreateNode((JObject)child, go.transform);
            }
            return go;
        }

        static void BuildVisual(GameObject go, JObject part, string meshId, RobloxMeta meta)
        {
            var shape = part != null ? part.Value<string>("shape") : "Mesh";
            var size = ReadVec(part?["size"], Vector3.one);
            var assetId = part?.Value<string>("assetId");
            var downloaded = LoadRobloxObj(assetId);
            var cf = ReadFloats(part?["cf"]);
            var color = ReadColor(part?["color"], new Color(0.6f, 0.6f, 0.6f));
            var transparency = part?.Value<float?>("transparency") ?? 0f;
            var materialName = part?.Value<string>("material") ?? "Plastic";
            var canCollide = part?.Value<bool?>("canCollide") ?? true;
            var anchored = part?.Value<bool?>("anchored") ?? true;
            var castShadow = part?.Value<bool?>("castShadow") ?? true;
            meta.shape = shape;
            meta.size = size;
            meta.assetId = assetId;
            meta.standIn = downloaded == null && (part?.Value<bool?>("standIn") ?? false);
            if (part?.Value<bool?>("spawn") == true)
            {
                hasSpawn = true;
                spawn = new Vector3(cf[0], cf[1], -cf[2]);
            }

            Mesh mesh = downloaded;
            PrimitiveType? primitive = null;
            if (mesh != null)
                shape = "AssetMesh";
            else if (!string.IsNullOrEmpty(meshId))
                mesh = LoadUnionMesh(meshId);
            if (mesh == null && (shape == "Wedge" || shape == "CornerWedge"))
                mesh = shape == "Wedge" ? Wedge() : Corner();
            else if (mesh == null && shape == "Ball")
                primitive = PrimitiveType.Sphere;
            else if (mesh == null && shape == "Cylinder")
                primitive = PrimitiveType.Cylinder;
            else if (mesh == null)
                primitive = PrimitiveType.Cube;

            if (mesh != null)
            {
                go.AddComponent<MeshFilter>().sharedMesh = mesh;
                var renderer = go.AddComponent<MeshRenderer>();
                var textureId = part?.Value<string>("textureId");
                renderer.sharedMaterial = GetMaterial(color, materialName, transparency, textureId, shape == "AssetMesh");
                renderer.shadowCastingMode = castShadow ? UnityEngine.Rendering.ShadowCastingMode.On : UnityEngine.Rendering.ShadowCastingMode.Off;
                if (anchored && mesh.vertexCount > 0 && mesh.bounds.size.magnitude < 400f)
                {
                    var col = go.AddComponent<MeshCollider>();
                    col.sharedMesh = mesh;
                    col.convex = false;
                    col.enabled = canCollide;
                }
                else
                {
                    var box = go.AddComponent<BoxCollider>();
                    box.size = shape == "AssetMesh" ? mesh.bounds.size : Vector3.one;
                    box.enabled = canCollide;
                }
            }
            else if (primitive.HasValue)
            {
                var temp = GameObject.CreatePrimitive(primitive.Value);
                var filter = temp.GetComponent<MeshFilter>();
                var renderer = go.AddComponent<MeshRenderer>();
                go.AddComponent<MeshFilter>().sharedMesh = filter.sharedMesh;
                renderer.sharedMaterial = GetMaterial(color, materialName, transparency);
                renderer.shadowCastingMode = castShadow ? UnityEngine.Rendering.ShadowCastingMode.On : UnityEngine.Rendering.ShadowCastingMode.Off;
                var source = temp.GetComponent<Collider>();
                var col = (Collider)go.AddComponent(source.GetType());
                if (col is BoxCollider box && source is BoxCollider srcBox)
                {
                    box.center = srcBox.center;
                    box.size = srcBox.size;
                }
                else if (col is SphereCollider sphere && source is SphereCollider srcSphere)
                {
                    sphere.center = srcSphere.center;
                    sphere.radius = srcSphere.radius;
                }
                else if (col is CapsuleCollider cap && source is CapsuleCollider srcCap)
                {
                    cap.center = srcCap.center;
                    cap.radius = srcCap.radius;
                    cap.height = srcCap.height;
                    cap.direction = srcCap.direction;
                }
                col.enabled = canCollide;
                UnityEngine.Object.DestroyImmediate(temp);
            }

            if (transparency >= 0.98f)
            {
                var renderer = go.GetComponent<Renderer>();
                if (renderer != null)
                    renderer.enabled = false;
            }
            if (!anchored && canCollide)
                go.AddComponent<Rigidbody>();
            if (part?.Value<bool?>("seat") == true || meta.className == "Seat")
                go.AddComponent<SeatInteract>();

            if (cf != null && cf.Length >= 12)
            {
                var meshSize = mesh != null ? mesh.bounds.size : Vector3.one;
                ApplyTransform(go.transform, cf, mesh != null && shape != "AssetMesh" ? "Mesh" : shape, size, meshSize);
            }
        }

        static void ApplyTransform(Transform t, float[] cf, string shape, Vector3 size, Vector3 meshSize)
        {
            var pos = new Vector3(cf[0], cf[1], -cf[2]);
            // Flip world Z, then flip the local Z axis so the result is a real rotation.
            // A mirrored basis cannot be stored in a quaternion, and Unity was turning
            // each chair piece and each door a different way.
            var right = new Vector3(cf[3], cf[6], -cf[9]);
            var up = new Vector3(cf[4], cf[7], -cf[10]);
            var forward = new Vector3(-cf[5], -cf[8], cf[11]);
            var matrix = new Matrix4x4();
            matrix.SetColumn(0, new Vector4(right.x, right.y, right.z, 0f));
            matrix.SetColumn(1, new Vector4(up.x, up.y, up.z, 0f));
            matrix.SetColumn(2, new Vector4(forward.x, forward.y, forward.z, 0f));
            matrix.SetColumn(3, new Vector4(0f, 0f, 0f, 1f));
            var rot = matrix.rotation;
            Vector3 scale;
            if (shape == "Cylinder")
            {
                rot = rot * Quaternion.Euler(0f, 0f, -90f);
                scale = new Vector3(size.y, Mathf.Max(Mathf.Abs(size.x), 0.001f) / 2f, -Mathf.Max(Mathf.Abs(size.z), 0.001f));
            }
            else
            {
                float Fit(float part, float bounds)
                {
                    var mag = Mathf.Max(Mathf.Abs(part), 0.001f);
                    return mag / Mathf.Max(Mathf.Abs(bounds), 0.0001f);
                }
                var bx = meshSize.x > 0.0001f ? meshSize.x : 1f;
                var by = meshSize.y > 0.0001f ? meshSize.y : 1f;
                var bz = meshSize.z > 0.0001f ? meshSize.z : 1f;
                if (shape == "Ball" || shape == "Block" || shape == "Wedge" || shape == "CornerWedge")
                {
                    bx = 1f;
                    by = 1f;
                    bz = 1f;
                }
                scale = new Vector3(Fit(size.x, bx), Fit(size.y, by), -Fit(size.z, bz));
            }
            t.SetPositionAndRotation(pos, rot);
            t.localScale = scale;
        }

        static void AddLight(GameObject go, JObject light)
        {
            var kind = light.Value<string>("kind");
            var comp = go.AddComponent<Light>();
            comp.type = kind == "SpotLight" ? LightType.Spot : LightType.Point;
            comp.color = ReadColor(light["color"], Color.white);
            comp.range = light.Value<float?>("range") ?? 8f;
            comp.intensity = (light.Value<float?>("brightness") ?? 1f) * 2f;
            comp.spotAngle = light.Value<float?>("angle") ?? 90f;
            // Point and spot lights in this house would overflow the shadow atlas.
            comp.shadows = LightShadows.None;
            comp.enabled = light.Value<bool?>("enabled") != false;
        }

        static void WireGameplay(Transform world)
        {
            foreach (var meta in world.GetComponentsInChildren<RobloxMeta>(true))
            {
                if (meta.className != "Model")
                    continue;
                Transform handle = null;
                Transform basePart = null;
                foreach (Transform child in meta.transform)
                {
                    var n = child.name.ToLowerInvariant();
                    if (n == "handle") handle = child;
                    else if (n == "base") basePart = child;
                }
                if (handle != null && basePart != null)
                    meta.gameObject.AddComponent<HouseDoor>();
                if (meta.name == "GrandpaClock2")
                    meta.gameObject.AddComponent<ClockPendulum>();
            }

            foreach (var prompt in world.GetComponentsInChildren<Transform>(true))
            {
                if (prompt.name != "DrawerPrompt")
                    continue;
                var model = prompt;
                while (model.parent != null)
                {
                    var modelMeta = model.GetComponent<RobloxMeta>();
                    if (modelMeta != null && modelMeta.className == "Model")
                        break;
                    model = model.parent;
                }
                if (model.GetComponent<HouseDrawer>() == null)
                {
                    var drawer = model.gameObject.AddComponent<HouseDrawer>();
                    drawer.drawerRoot = model;
                }
            }

            var slendrina = GameObject.Find("Slendrina");
            var head = slendrina != null ? slendrina.transform.Find("Head") : null;
            if (head == null && slendrina != null)
            {
                foreach (var t in slendrina.GetComponentsInChildren<Transform>(true))
                {
                    if (t.name == "Head")
                    {
                        head = t;
                        break;
                    }
                }
            }
            if (head != null)
            {
                var gaze = new GameObject("SlendrinaGaze").AddComponent<SlendrinaGaze>();
                gaze.head = head;
            }
        }

        static void CreatePlayerAndUi()
        {
            var camGo = new GameObject("Main Camera");
            camGo.tag = "MainCamera";
            camGo.AddComponent<Camera>();
            camGo.AddComponent<AudioListener>();

            var player = new GameObject("Player");
            var body = player.AddComponent<CharacterController>();
            body.height = 5f;
            body.radius = 1.2f;
            body.center = new Vector3(0f, 2.5f, 0f);
            var feet = hasSpawn ? spawn + Vector3.up * 3f : new Vector3(0f, 5f, 0f);
            player.transform.position = feet;
            var motor = player.AddComponent<PlayerMotor>();
            var interactor = player.AddComponent<HouseInteractor>();
            var gaze = UnityEngine.Object.FindAnyObjectByType<SlendrinaGaze>();
            if (gaze != null)
                gaze.player = motor;

            var canvasGo = new GameObject("PromptCanvas");
            var canvas = canvasGo.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvasGo.AddComponent<CanvasScaler>();
            var textGo = new GameObject("Prompt");
            textGo.transform.SetParent(canvasGo.transform, false);
            var text = textGo.AddComponent<Text>();
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.alignment = TextAnchor.MiddleCenter;
            text.fontSize = 28;
            text.color = Color.white;
            var rect = text.rectTransform;
            rect.anchorMin = new Vector2(0.5f, 0f);
            rect.anchorMax = new Vector2(0.5f, 0f);
            rect.pivot = new Vector2(0.5f, 0f);
            rect.anchoredPosition = new Vector2(0f, 72f);
            rect.sizeDelta = new Vector2(700f, 48f);
            interactor.Bind(text);
        }

        static Mesh LoadUnionMesh(string id)
        {
            if (Meshes.TryGetValue(id, out var cached))
                return cached;
            var path = Path.Combine(MeshDir, id + ".obj");
            if (!File.Exists(path))
                path = Path.Combine(Application.dataPath, "Slendrina", "Meshes", id + ".obj");
            if (!File.Exists(path))
                return null;
            var raw = new List<Vector3>();
            var verts = new List<Vector3>();
            var normals = new List<Vector3>();
            var tris = new List<int>();
            foreach (var line in File.ReadLines(path))
            {
                if (line.StartsWith("v "))
                {
                    var p = line.Split(' ');
                    raw.Add(new Vector3(
                        float.Parse(p[1], CultureInfo.InvariantCulture),
                        float.Parse(p[2], CultureInfo.InvariantCulture),
                        float.Parse(p[3], CultureInfo.InvariantCulture)));
                }
                else if (line.StartsWith("f "))
                {
                    var p = line.Split(' ');
                    int a = int.Parse(p[1]) - 1;
                    int b = int.Parse(p[2]) - 1;
                    int c = int.Parse(p[3]) - 1;
                    var p0 = raw[a];
                    var p1 = raw[c];
                    var p2 = raw[b];
                    var n = Vector3.Cross(p1 - p0, p2 - p0);
                    if (n.sqrMagnitude < 1e-10f)
                        continue;
                    n.Normalize();
                    var i = verts.Count;
                    verts.Add(p0);
                    verts.Add(p1);
                    verts.Add(p2);
                    normals.Add(n);
                    normals.Add(n);
                    normals.Add(n);
                    tris.Add(i);
                    tris.Add(i + 1);
                    tris.Add(i + 2);
                }
            }
            if (tris.Count == 0)
                return null;
            var mesh = new Mesh();
            mesh.name = id;
            mesh.indexFormat = verts.Count > 65000 ? UnityEngine.Rendering.IndexFormat.UInt32 : UnityEngine.Rendering.IndexFormat.UInt16;
            mesh.SetVertices(verts);
            mesh.SetNormals(normals);
            mesh.SetTriangles(tris, 0);
            mesh.RecalculateBounds();
            var assetPath = AssetMeshDir + "/" + id + ".asset";
            mesh = SaveAsset(mesh, assetPath);
            Meshes[id] = mesh;
            return mesh;
        }

        static Material GetMaterial(Color color, string materialName, float transparency, string textureId = null, bool textureIsAlbedo = false)
        {
            var tex = LoadTexture(textureId);
            if (tex != null && textureIsAlbedo)
                color = new Color(1f, 1f, 1f, 1f - Mathf.Clamp01(transparency));
            else
                color.a = 1f - Mathf.Clamp01(transparency);
            var key = materialName + ":" + (textureId ?? "") + ":" + color.r.ToString("0.###") + ":" + color.g.ToString("0.###") + ":" + color.b.ToString("0.###") + ":" + color.a.ToString("0.###");
            if (Materials.TryGetValue(key, out var existing))
                return existing;
            var shader = Shader.Find("Universal Render Pipeline/Lit");
            var mat = new Material(shader);
            mat.name = key.Replace(":", "_");
            mat.SetColor("_BaseColor", color);
            if (tex != null)
                mat.SetTexture("_BaseMap", tex);
            var metal = materialName is "Metal" or "DiamondPlate" or "CorrodedMetal" or "Foil";
            mat.SetFloat("_Metallic", metal ? 0.8f : 0f);
            mat.SetFloat("_Smoothness", materialName is "Glass" or "Metal" or "Ice" or "Neon" ? 0.7f : 0.15f);
            if (materialName == "Neon")
            {
                mat.EnableKeyword("_EMISSION");
                mat.SetColor("_EmissionColor", color * 2f);
            }
            if (color.a < 0.99f)
            {
                mat.SetFloat("_Surface", 1f);
                mat.SetOverrideTag("RenderType", "Transparent");
                mat.SetInt("_SrcBlend", (int)UnityEngine.Rendering.BlendMode.SrcAlpha);
                mat.SetInt("_DstBlend", (int)UnityEngine.Rendering.BlendMode.OneMinusSrcAlpha);
                mat.SetInt("_ZWrite", 0);
                mat.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
                mat.renderQueue = 3000;
            }
            var safe = key.Replace(":", "_").Replace(".", "p");
            if (safe.Length > 40)
                safe = safe.Substring(0, 40);
            var path = AssetMatDir + "/m_" + Materials.Count.ToString("0000") + ".mat";
            mat = SaveAsset(mat, path);
            Materials[key] = mat;
            return mat;
        }

        static Mesh Wedge()
        {
            if (wedgeMesh != null)
                return wedgeMesh;
            wedgeMesh = BuildPoly("Wedge", new[]
            {
                new Vector3(-0.5f, -0.5f, -0.5f), new Vector3(0.5f, -0.5f, -0.5f),
                new Vector3(-0.5f, -0.5f, 0.5f), new Vector3(0.5f, -0.5f, 0.5f),
                new Vector3(-0.5f, 0.5f, -0.5f), new Vector3(0.5f, 0.5f, -0.5f)
            }, new[] { 0, 2, 1, 1, 2, 3, 0, 5, 1, 0, 4, 5, 0, 2, 4, 1, 5, 3, 4, 3, 5, 4, 2, 3 });
            return wedgeMesh;
        }

        static Mesh Corner()
        {
            if (cornerMesh != null)
                return cornerMesh;
            cornerMesh = BuildPoly("CornerWedge", new[]
            {
                new Vector3(-0.5f, -0.5f, -0.5f), new Vector3(0.5f, -0.5f, -0.5f),
                new Vector3(-0.5f, -0.5f, 0.5f), new Vector3(-0.5f, 0.5f, -0.5f)
            }, new[] { 0, 2, 1, 0, 1, 3, 0, 3, 2, 1, 2, 3 });
            return cornerMesh;
        }

        static Mesh BuildPoly(string meshName, Vector3[] verts, int[] tris)
        {
            var mesh = new Mesh { name = meshName };
            var outVerts = new List<Vector3>();
            var outNorms = new List<Vector3>();
            var outTris = new List<int>();
            for (int i = 0; i < tris.Length; i += 3)
            {
                var a = verts[tris[i]];
                var b = verts[tris[i + 1]];
                var c = verts[tris[i + 2]];
                var n = Vector3.Cross(b - a, c - a).normalized;
                var k = outVerts.Count;
                outVerts.Add(a); outVerts.Add(b); outVerts.Add(c);
                outNorms.Add(n); outNorms.Add(n); outNorms.Add(n);
                outTris.Add(k); outTris.Add(k + 1); outTris.Add(k + 2);
            }
            mesh.SetVertices(outVerts);
            mesh.SetNormals(outNorms);
            mesh.SetTriangles(outTris, 0);
            mesh.RecalculateBounds();
            mesh = SaveAsset(mesh, AssetMeshDir + "/" + meshName + ".asset");
            return mesh;
        }

        static Mesh LoadRobloxObj(string assetId)
        {
            if (string.IsNullOrEmpty(assetId))
                return null;
            if (Meshes.TryGetValue("rbx" + assetId, out var cached))
                return cached;
            var path = Path.Combine(RobloxMeshDir, assetId + ".obj");
            if (!File.Exists(path))
                return null;
            try
            {
            var rawV = new List<Vector3>();
            var rawT = new List<Vector2>();
            var rawN = new List<Vector3>();
            var verts = new List<Vector3>();
            var uvs = new List<Vector2>();
            var normals = new List<Vector3>();
            var tris = new List<int>();
            foreach (var line in File.ReadLines(path))
            {
                var p = line.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
                if (p.Length < 2)
                    continue;
                if (p[0] == "v" && p.Length >= 4 && TryNum(p[1], out var vx) && TryNum(p[2], out var vy) && TryNum(p[3], out var vz)
                    && Mathf.Abs(vx) < 2000f && Mathf.Abs(vy) < 2000f && Mathf.Abs(vz) < 2000f)
                    rawV.Add(new Vector3(vx, vy, vz));
                else if (p[0] == "vt" && p.Length >= 3 && TryNum(p[1], out var tu) && TryNum(p[2], out var tv))
                    rawT.Add(new Vector2(tu, tv));
                else if (p[0] == "vn" && p.Length >= 4 && TryNum(p[1], out var nx) && TryNum(p[2], out var ny) && TryNum(p[3], out var nz))
                    rawN.Add(new Vector3(nx, ny, nz));
                else if (p[0] == "f" && p.Length >= 4)
                {
                    var corners = new int[3];
                    var valid = true;
                    for (int k = 0; k < 3; k++)
                    {
                        var bits = p[k + 1].Split('/');
                        if (!int.TryParse(bits[0], out var idx))
                        {
                            valid = false;
                            break;
                        }
                        corners[k] = idx - 1;
                        if (corners[k] < 0 || corners[k] >= rawV.Count)
                            valid = false;
                    }
                    if (!valid)
                        continue;
                    for (int k = 0; k < 3; k++)
                    {
                        var bits = p[k + 1].Split('/');
                        verts.Add(rawV[corners[k]]);
                        if (bits.Length > 1 && bits[1].Length > 0 && int.TryParse(bits[1], out var ti) && ti > 0 && ti <= rawT.Count)
                            uvs.Add(rawT[ti - 1]);
                        if (bits.Length > 2 && bits[2].Length > 0 && int.TryParse(bits[2], out var ni) && ni > 0 && ni <= rawN.Count)
                            normals.Add(rawN[ni - 1]);
                        tris.Add(verts.Count - 1);
                    }
                }
            }
            if (verts.Count == 0)
                return null;
            var mesh = new Mesh { name = "rbx" + assetId };
            mesh.indexFormat = verts.Count > 65000 ? UnityEngine.Rendering.IndexFormat.UInt32 : UnityEngine.Rendering.IndexFormat.UInt16;
            mesh.SetVertices(verts);
            if (uvs.Count == verts.Count)
                mesh.SetUVs(0, uvs);
            if (tris.Count == 0 || tris.Count % 3 != 0)
                return null;
            mesh.SetTriangles(tris, 0);
            if (normals.Count == verts.Count)
                mesh.SetNormals(normals);
            else
                mesh.RecalculateNormals();
            mesh.RecalculateBounds();
            if (mesh.vertexCount == 0 || mesh.bounds.size.magnitude > 400f || !float.IsFinite(mesh.bounds.size.x))
                return null;
            var assetPath = AssetMeshDir + "/rbx" + assetId + ".asset";
            mesh = SaveAsset(mesh, assetPath);
            Meshes["rbx" + assetId] = mesh;
            return mesh;
            }
            catch (Exception)
            {
                return null;
            }
        }

        static bool TryNum(string text, out float value)
        {
            value = 0f;
            if (string.IsNullOrEmpty(text))
                return false;
            if (text.Equals("nan", StringComparison.OrdinalIgnoreCase) || text.IndexOf("inf", StringComparison.OrdinalIgnoreCase) >= 0)
                return true;
            return float.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out value);
        }

        static float Parse(string text)
        {
            if (string.Equals(text, "nan", StringComparison.OrdinalIgnoreCase))
                return 0f;
            if (string.Equals(text, "inf", StringComparison.OrdinalIgnoreCase) || string.Equals(text, "infinity", StringComparison.OrdinalIgnoreCase))
                return 0f;
            if (string.Equals(text, "-inf", StringComparison.OrdinalIgnoreCase) || string.Equals(text, "-infinity", StringComparison.OrdinalIgnoreCase))
                return 0f;
            return float.Parse(text, NumberStyles.Float, CultureInfo.InvariantCulture);
        }

        static Texture2D LoadTexture(string assetId)
        {
            if (string.IsNullOrEmpty(assetId))
                return null;
            var folder = Path.Combine(Application.dataPath, "Slendrina", "RobloxTextures");
            string assetPath = null;
            if (File.Exists(Path.Combine(folder, assetId + ".png")))
                assetPath = RobloxTexDir + "/" + assetId + ".png";
            else if (File.Exists(Path.Combine(folder, assetId + ".jpg")))
                assetPath = RobloxTexDir + "/" + assetId + ".jpg";
            return assetPath == null ? null : AssetDatabase.LoadAssetAtPath<Texture2D>(assetPath);
        }

        static void AddDecal(GameObject go, JObject decal, Material material = null)
        {
            var parent = go.transform.parent;
            var filter = parent != null ? parent.GetComponent<MeshFilter>() : null;
            var bounds = filter != null && filter.sharedMesh != null
                ? filter.sharedMesh.bounds
                : new Bounds(Vector3.zero, Vector3.one);
            var size = bounds.size;
            var center = bounds.center;
            var face = decal.Value<string>("face") ?? "Front";
            var quad = GameObject.CreatePrimitive(PrimitiveType.Quad);
            var quadMesh = quad.GetComponent<MeshFilter>().sharedMesh;
            UnityEngine.Object.DestroyImmediate(quad);
            go.AddComponent<MeshFilter>().sharedMesh = quadMesh;
            var renderer = go.AddComponent<MeshRenderer>();
            var color = ReadColor(decal["color"], Color.white);
            color.a = 1f - Mathf.Clamp01(decal.Value<float?>("transparency") ?? 0f);
            renderer.sharedMaterial = material != null
                ? material
                : GetMaterial(color, "Plastic", 1f - color.a, decal.Value<string>("textureId"), true);
            renderer.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            Vector3 localPos;
            Vector3 localScale;
            Quaternion localRot;
            switch (face)
            {
                case "Back":
                    localPos = center + new Vector3(0f, 0f, size.z * 0.5f + 0.02f);
                    localScale = new Vector3(size.x, size.y, 1f);
                    localRot = Quaternion.identity;
                    break;
                case "Top":
                    localPos = center + new Vector3(0f, size.y * 0.5f + 0.02f, 0f);
                    localScale = new Vector3(size.x, size.z, 1f);
                    localRot = Quaternion.Euler(-90f, 0f, 0f);
                    break;
                case "Bottom":
                    localPos = center + new Vector3(0f, -size.y * 0.5f - 0.02f, 0f);
                    localScale = new Vector3(size.x, size.z, 1f);
                    localRot = Quaternion.Euler(90f, 0f, 0f);
                    break;
                case "Right":
                    localPos = center + new Vector3(size.x * 0.5f + 0.02f, 0f, 0f);
                    localScale = new Vector3(size.z, size.y, 1f);
                    localRot = Quaternion.Euler(0f, 90f, 0f);
                    break;
                case "Left":
                    localPos = center + new Vector3(-size.x * 0.5f - 0.02f, 0f, 0f);
                    localScale = new Vector3(size.z, size.y, 1f);
                    localRot = Quaternion.Euler(0f, -90f, 0f);
                    break;
                default:
                    localPos = center + new Vector3(0f, 0f, -size.z * 0.5f - 0.02f);
                    localScale = new Vector3(size.x, size.y, 1f);
                    localRot = Quaternion.Euler(0f, 180f, 0f);
                    break;
            }
            go.transform.localPosition = localPos;
            go.transform.localRotation = localRot;
            go.transform.localScale = localScale;
        }

        static void ApplySurface(GameObject part, JObject surface)
        {
            var renderer = part.GetComponent<MeshRenderer>();
            if (renderer == null)
                return;
            var mat = new Material(renderer.sharedMaterial);
            var albedo = LoadTexture(surface.Value<string>("colorMap"));
            var normal = LoadTexture(surface.Value<string>("normalMap"));
            if (albedo != null)
            {
                mat.SetTexture("_BaseMap", albedo);
                mat.SetColor("_BaseColor", Color.white);
            }
            if (normal != null)
            {
                mat.EnableKeyword("_NORMALMAP");
                mat.SetTexture("_BumpMap", normal);
            }
            var path = AssetMatDir + "/surf_" + Materials.Count.ToString("0000") + ".mat";
            mat = SaveAsset(mat, path);
            renderer.sharedMaterial = mat;
            Materials["surf" + Materials.Count] = mat;
        }

        public static void ApplyRealContent()
        {
            var rows = File.ReadAllLines(@"C:\Users\tswix\slendrina-mcp\export\assign.txt");
            var ws = GameObject.Find("ImportedPlace").transform.Find("Workspace");
            var renderers = new List<Renderer>();
            foreach (var rend in ws.GetComponentsInChildren<Renderer>(true))
            {
                var meta = rend.GetComponent<RobloxMeta>();
                if (meta == null)
                    continue;
                var cn = meta.className;
                if (cn == "Part" || cn == "MeshPart" || cn == "UnionOperation" || cn == "SpawnLocation" || cn == "Seat" || cn == "WedgePart" || cn == "CornerWedgePart" || cn == "TrussPart")
                    renderers.Add(rend);
            }
            int meshes = 0, decals = 0;
            int n = Mathf.Min(rows.Length, renderers.Count);
            for (int i = 0; i < n; i++)
            {
                var bits = rows[i].Split('|');
                var target = renderers[i];
                if (bits.Length > 0 && bits[0].Length > 0)
                {
                    var mesh = LoadRobloxObj(bits[0]);
                    if (mesh != null && bits.Length > 2)
                    {
                        var sizeBits = bits[1].Split(',');
                        var cfBits = bits[2].Split(',');
                        var size = new Vector3(Parse(sizeBits[0]), Parse(sizeBits[1]), Parse(sizeBits[2]));
                        var cf = new float[12];
                        for (int k = 0; k < 12; k++)
                            cf[k] = Parse(cfBits[k]);
                        var filter = target.GetComponent<MeshFilter>();
                        if (filter == null)
                            filter = target.gameObject.AddComponent<MeshFilter>();
                        filter.sharedMesh = mesh;
                        var meta = target.GetComponent<RobloxMeta>();
                        if (meta != null)
                        {
                            meta.assetId = bits[0];
                            meta.shape = "AssetMesh";
                            meta.size = size;
                            meta.standIn = false;
                        }
                        ApplyTransform(target.transform, cf, "AssetMesh", size, mesh.bounds.size);
                        var oldCol = target.GetComponent<MeshCollider>();
                        if (oldCol != null)
                            UnityEngine.Object.DestroyImmediate(oldCol);
                        var box = target.GetComponent<BoxCollider>();
                        if (box == null)
                            box = target.gameObject.AddComponent<BoxCollider>();
                        box.center = mesh.bounds.center;
                        box.size = mesh.bounds.size;
                        meshes++;
                    }
                }
                if (bits.Length > 3 && bits[3].Length > 0)
                {
                    foreach (var item in bits[3].Split(','))
                    {
                        var pair = item.Split(':');
                        if (pair.Length < 2)
                            continue;
                        var decalName = "Decal_" + pair[1];
                        if (target.transform.Find(decalName) != null)
                            continue;
                        var go = new GameObject(decalName);
                        go.transform.SetParent(target.transform, false);
                        var decal = new JObject
                        {
                            ["face"] = pair[0],
                            ["textureId"] = pair[1],
                            ["transparency"] = 0
                        };
                        AddDecal(go, decal);
                        decals++;
                    }
                }
            }
            Debug.Log("real meshes " + meshes + " decals " + decals);
        }

        static readonly Dictionary<string, string> BaseColorMaps = new Dictionary<string, string>
        {
            { "Basalt", "9920482056" }, { "Brick", "9920482813" }, { "Carpet", "14108662587" },
            { "Cobblestone", "9919718991" }, { "Concrete", "9920484153" }, { "CorrodedMetal", "9920589327" },
            { "DiamondPlate", "10237720195" }, { "Fabric", "9920517696" }, { "Glacier", "9920518732" },
            { "Glass", "9438868521" }, { "Grass", "9920551868" }, { "Ice", "9920555943" },
            { "Limestone", "9920561437" }, { "Marble", "9439430596" }, { "Metal", "9920574687" },
            { "Mud", "9920578473" }, { "Rock", "9920587470" }, { "RoofShingles", "119722544879522" },
            { "Salt", "9920590225" }, { "Sand", "9920591683" }, { "Slate", "9920599782" },
            { "Wood", "9920625290" }, { "WoodPlanks", "9920626778" }
        };

        static string Collapse(string text)
        {
            if (string.IsNullOrEmpty(text))
                return "";
            return System.Text.RegularExpressions.Regex.Replace(text, "\\s+", " ").Trim();
        }

        static Dictionary<string, (string tex, float studs)> LoadVariants()
        {
            var variants = new Dictionary<string, (string tex, float studs)>();
            var path = @"C:\Users\tswix\slendrina-mcp\export\materials.json";
            if (!File.Exists(path))
                return variants;
            foreach (var token in JArray.Parse(File.ReadAllText(path)))
            {
                if (token is not JObject obj)
                    continue;
                var name = Collapse(obj.Value<string>("name"));
                if (name.Length == 0)
                    continue;
                variants[name] = (obj.Value<string>("colorMap"), obj.Value<float?>("studs") ?? 10f);
            }
            return variants;
        }

        static Material SurfaceMaterial(bool transparent, bool doubleSided)
        {
            var name = "Surface_" + (transparent ? "T" : "O") + (doubleSided ? "D" : "");
            var path = AssetMatDir + "/" + name + ".mat";
            var mat = AssetDatabase.LoadAssetAtPath<Material>(path);
            if (mat == null)
            {
                mat = new Material(Shader.Find("Universal Render Pipeline/Lit")) { name = name };
                SaveAsset(mat, path);
                mat = AssetDatabase.LoadAssetAtPath<Material>(path);
            }
            mat.SetColor("_BaseColor", Color.white);
            mat.SetColor("_EmissionColor", Color.black);
            mat.EnableKeyword("_EMISSION");
            mat.SetFloat("_Cull", doubleSided ? 0f : 2f);
            if (transparent)
            {
                mat.SetFloat("_Surface", 1f);
                mat.SetOverrideTag("RenderType", "Transparent");
                mat.SetInt("_SrcBlend", (int)UnityEngine.Rendering.BlendMode.SrcAlpha);
                mat.SetInt("_DstBlend", (int)UnityEngine.Rendering.BlendMode.OneMinusSrcAlpha);
                mat.SetInt("_ZWrite", 0);
                mat.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
                mat.renderQueue = 3000;
            }
            else
            {
                mat.SetFloat("_Surface", 0f);
                mat.SetOverrideTag("RenderType", "Opaque");
                mat.SetInt("_SrcBlend", (int)UnityEngine.Rendering.BlendMode.One);
                mat.SetInt("_DstBlend", (int)UnityEngine.Rendering.BlendMode.Zero);
                mat.SetInt("_ZWrite", 1);
                mat.DisableKeyword("_SURFACE_TYPE_TRANSPARENT");
                mat.renderQueue = 2000;
            }
            EditorUtility.SetDirty(mat);
            return mat;
        }

        public static int AssignUnionMeshesByPlace()
        {
            var root = GameObject.Find("ImportedPlace");
            if (root == null)
                return 0;
            var candidates = new List<Transform>();
            foreach (var meta in root.GetComponentsInChildren<RobloxMeta>(true))
            {
                if (meta.className == "UnionOperation")
                    candidates.Add(meta.transform);
            }
            var used = new HashSet<Transform>();
            int count = 0;
            foreach (var line in File.ReadAllLines(@"C:\Users\tswix\slendrina-mcp\export\union_places.txt"))
            {
                if (line.Length == 0)
                    continue;
                var bits = line.Split('|');
                if (bits.Length < 4)
                    continue;
                var pos = new Vector3(Parse(bits[1]), Parse(bits[2]), Parse(bits[3]));
                Transform best = null;
                var bestDistance = 0.4f;
                foreach (var candidate in candidates)
                {
                    if (used.Contains(candidate))
                        continue;
                    var distance = Vector3.Distance(candidate.position, pos);
                    if (distance < bestDistance)
                    {
                        bestDistance = distance;
                        best = candidate;
                    }
                }
                if (best == null)
                    continue;
                used.Add(best);
                Meshes.Remove(bits[0]);
                var mesh = LoadUnionMesh(bits[0]);
                var filter = best.GetComponent<MeshFilter>();
                if (filter == null || mesh == null)
                    continue;
                filter.sharedMesh = mesh;
                var meta = best.GetComponent<RobloxMeta>();
                if (meta != null)
                    meta.shape = "Mesh";
                count++;
            }
            return count;
        }

        public static int AssignUnionMeshesInOrder()
        {
            var root = GameObject.Find("ImportedPlace");
            if (root == null)
                return 0;
            var filters = new List<MeshFilter>();
            foreach (var meta in root.GetComponentsInChildren<RobloxMeta>(true))
            {
                if (meta.className != "UnionOperation" || meta.shape != "Mesh")
                    continue;
                var filter = meta.GetComponent<MeshFilter>();
                if (filter != null)
                    filters.Add(filter);
            }
            if (filters.Count != 299)
            {
                Debug.LogWarning("union mesh count " + filters.Count + " expected 299");
                return filters.Count;
            }
            int count = 0;
            for (int i = 0; i < filters.Count; i++)
            {
                var id = "u" + (i + 1).ToString("0000");
                Meshes.Remove(id);
                var mesh = LoadUnionMesh(id);
                if (mesh == null)
                    continue;
                filters[i].sharedMesh = mesh;
                count++;
            }
            return count;
        }

        public static int ReloadUnionMeshes()
        {
            var ws = GameObject.Find("ImportedPlace").transform.Find("Workspace");
            if (ws == null)
                return 0;
            var pending = new List<(MeshFilter filter, string name)>();
            foreach (var filter in ws.GetComponentsInChildren<MeshFilter>(true))
            {
                var current = filter.sharedMesh;
                if (current == null)
                    continue;
                var name = current.name;
                if (name.Length < 2 || name[0] != 'u' || !char.IsDigit(name[1]))
                    continue;
                pending.Add((filter, name));
            }
            var loaded = new Dictionary<string, Mesh>();
            int count = 0;
            foreach (var entry in pending)
            {
                if (!loaded.TryGetValue(entry.name, out var mesh))
                {
                    Meshes.Remove(entry.name);
                    mesh = LoadUnionMesh(entry.name);
                    loaded[entry.name] = mesh;
                }
                if (mesh == null)
                    continue;
                entry.filter.sharedMesh = mesh;
                count++;
            }
            return count;
        }

        public static void ReapplyOrientations()
        {
            var rows = JArray.Parse(File.ReadAllText(@"C:\Users\tswix\slendrina-mcp\export\part_materials.json"));
            var ws = GameObject.Find("ImportedPlace").transform.Find("Workspace");
            var renderers = new List<Renderer>();
            foreach (var rend in ws.GetComponentsInChildren<Renderer>(true))
            {
                var meta = rend.GetComponent<RobloxMeta>();
                if (meta == null)
                    continue;
                var cn = meta.className;
                if (cn == "Part" || cn == "MeshPart" || cn == "UnionOperation" || cn == "SpawnLocation" || cn == "Seat" || cn == "WedgePart" || cn == "CornerWedgePart" || cn == "TrussPart")
                    renderers.Add(rend);
            }
            int n = Mathf.Min(rows.Count, renderers.Count);
            int turned = 0;
            var centered = new HashSet<Mesh>();
            for (int i = 0; i < n; i++)
            {
                if (rows[i] is not JObject row || row["cf"] is not JArray cfToken || cfToken.Count < 12)
                    continue;
                var cf = new float[12];
                for (int k = 0; k < 12; k++)
                    cf[k] = cfToken[k].Value<float>();
                var rend = renderers[i];
                var meta = rend.GetComponent<RobloxMeta>();
                var filter = rend.GetComponent<MeshFilter>();
                var mesh = filter != null ? filter.sharedMesh : null;
                if (mesh != null && centered.Add(mesh))
                    CenterMesh(mesh);
                var shape = meta != null ? meta.shape : "Block";
                if (mesh != null && mesh.name == "Cylinder")
                    shape = "Cylinder";
                var size = meta != null ? meta.size : ReadVec(row["size"], Vector3.one);
                var meshSize = mesh != null ? mesh.bounds.size : Vector3.one;
                ApplyTransform(rend.transform, cf, shape, size, meshSize);
                turned++;
            }
            Debug.Log("orientations " + turned);
        }

        public static void PaintSurfaces()
        {
            var variants = LoadVariants();
            var rows = File.ReadAllLines(@"C:\Users\tswix\slendrina-mcp\export\appearance.txt");
            var ws = GameObject.Find("ImportedPlace").transform.Find("Workspace");
            var renderers = new List<Renderer>();
            foreach (var rend in ws.GetComponentsInChildren<Renderer>(true))
            {
                var meta = rend.GetComponent<RobloxMeta>();
                if (meta == null)
                    continue;
                var cn = meta.className;
                if (cn == "Part" || cn == "MeshPart" || cn == "UnionOperation" || cn == "SpawnLocation" || cn == "Seat" || cn == "WedgePart" || cn == "CornerWedgePart" || cn == "TrussPart")
                    renderers.Add(rend);
            }

            var opaque = SurfaceMaterial(false, false);
            var opaqueDouble = SurfaceMaterial(false, true);
            var clear = SurfaceMaterial(true, false);
            var clearDouble = SurfaceMaterial(true, true);
            var textures = new Dictionary<string, Texture2D>();
            var projected = new HashSet<Mesh>();
            Mesh sphere = null;
            int painted = 0, hidden = 0, decals = 0, mismatch = 0, fitted = 0;
            int n = Mathf.Min(rows.Length, renderers.Count);
            for (int i = 0; i < n; i++)
            {
                var bits = rows[i].Split('|');
                if (bits.Length < 12)
                    continue;
                var rend = renderers[i];
                var meta = rend.GetComponent<RobloxMeta>();
                if (meta != null && meta.className != bits[0])
                    mismatch++;
                var materialName = bits[1];
                var transparency = Parse(bits[6]);
                var reflectance = Parse(bits[7]);
                if (transparency >= 0.98f)
                {
                    rend.enabled = false;
                    hidden++;
                    continue;
                }
                rend.enabled = true;

                string texId = null;
                var studs = 10f;
                var authoredUv = false;
                if (!string.IsNullOrEmpty(bits[9]))
                {
                    texId = bits[9];
                    authoredUv = true;
                }
                else if (!string.IsNullOrEmpty(bits[2]) && variants.TryGetValue(bits[2], out var named))
                {
                    texId = named.tex;
                    studs = named.studs;
                }
                else if ((materialName == "Plastic" || materialName == "SmoothPlastic") && !string.IsNullOrEmpty(bits[8]))
                {
                    texId = bits[8];
                    authoredUv = true;
                }
                else if (BaseColorMaps.TryGetValue(materialName, out var baseMap))
                    texId = baseMap;

                var filter = rend.GetComponent<MeshFilter>();
                if (bits[10] == "Head" && filter != null)
                {
                    if (sphere == null)
                    {
                        var temp = GameObject.CreatePrimitive(PrimitiveType.Sphere);
                        sphere = temp.GetComponent<MeshFilter>().sharedMesh;
                        UnityEngine.Object.DestroyImmediate(temp);
                    }
                    filter.sharedMesh = sphere;
                }
                else if (filter != null && filter.sharedMesh != null && projected.Add(filter.sharedMesh))
                    ProjectUvsIfMissing(filter.sharedMesh);

                // Roblox draws the mesh scaled so its bounds match the part's Size.
                // Union meshes were left at scale 1, so walls were the wrong size and
                // sat through the doors.
                var mesh = filter != null ? filter.sharedMesh : null;
                var unityCylinder = mesh != null && mesh.name == "Cylinder";
                if (!unityCylinder && mesh != null && meta != null)
                {
                    var bounds = mesh.bounds.size;
                    var partSize = meta.size;
                    float Axis(float size, float boundsAxis)
                    {
                        var mag = Mathf.Abs(size);
                        if (mag < 0.001f)
                            mag = 0.001f;
                        return (size < 0f ? -1f : 1f) * mag / Mathf.Max(boundsAxis, 0.0001f);
                    }
                    rend.transform.localScale = new Vector3(
                        Axis(partSize.x, bounds.x),
                        Axis(partSize.y, bounds.y),
                        -Axis(partSize.z, bounds.z));
                    fitted++;
                    var box = rend.GetComponent<BoxCollider>();
                    if (box != null)
                    {
                        box.center = mesh.bounds.center;
                        box.size = mesh.bounds.size;
                    }
                }
                var scale = rend.transform.localScale;

                var seeThrough = transparency > 0.02f;
                var doubleSided = bits[11] == "1";
                rend.sharedMaterial = seeThrough
                    ? (doubleSided ? clearDouble : clear)
                    : (doubleSided ? opaqueDouble : opaque);
                var albedo = CachedTexture(textures, texId, true);
                var surf = rend.GetComponent<RobloxSurface>();
                if (surf == null)
                    surf = rend.gameObject.AddComponent<RobloxSurface>();
                surf.albedo = albedo;
                surf.color = new Color(Parse(bits[3]), Parse(bits[4]), Parse(bits[5]), 1f - transparency);
                surf.offset = Vector2.zero;
                surf.tiling = authoredUv
                    ? Vector2.one
                    : new Vector2(Mathf.Abs(scale.x) / studs, Mathf.Abs(scale.y) / studs);
                surf.metallic = materialName is "Metal" or "DiamondPlate" or "CorrodedMetal" or "Foil" ? 0.75f : 0f;
                var baseSmooth = materialName is "Glass" or "Ice" or "Glacier" or "Marble" ? 0.55f : materialName is "Metal" or "DiamondPlate" or "Foil" ? 0.45f : 0.12f;
                surf.smoothness = reflectance > 0.01f ? Mathf.Lerp(0.35f, 0.95f, reflectance) : baseSmooth;
                surf.emission = materialName == "Neon" ? surf.color * 2f : Color.black;
                surf.Apply();
                painted++;

                for (int c = rend.transform.childCount - 1; c >= 0; c--)
                {
                    var child = rend.transform.GetChild(c);
                    if (child.name.StartsWith("Decal_"))
                        UnityEngine.Object.DestroyImmediate(child.gameObject);
                }
                if (bits.Length > 12 && bits[12].Length > 0)
                {
                    foreach (var item in bits[12].Split(','))
                    {
                        var part = item.Split(':');
                        if (part.Length < 7)
                            continue;
                        var go = new GameObject("Decal_" + part[2]);
                        go.transform.SetParent(rend.transform, false);
                        var color = new Color(Parse(part[4]), Parse(part[5]), Parse(part[6]), 1f);
                        var decalTr = Parse(part[3]);
                        AddDecal(go, new JObject
                        {
                            ["face"] = part[1],
                            ["textureId"] = part[2],
                            ["transparency"] = decalTr,
                            ["color"] = new JArray(color.r, color.g, color.b)
                        }, clear);
                        var decalRend = go.GetComponent<Renderer>();
                        if (decalRend == null)
                            continue;
                        decalRend.sharedMaterial = clear;
                        var face = go.AddComponent<RobloxSurface>();
                        face.albedo = CachedTexture(textures, part[2], part[0] == "T");
                        face.color = new Color(color.r, color.g, color.b, 1f - decalTr);
                        face.emission = Color.black;
                        face.metallic = 0f;
                        face.smoothness = 0.05f;
                        var faceScale = go.transform.localScale;
                        if (part[0] == "T" && part.Length >= 11)
                        {
                            var su = Mathf.Max(Parse(part[7]), 0.001f);
                            var sv = Mathf.Max(Parse(part[8]), 0.001f);
                            face.tiling = new Vector2(Mathf.Abs(faceScale.x) / su, Mathf.Abs(faceScale.y) / sv);
                            face.offset = new Vector2(Parse(part[9]) / su, Parse(part[10]) / sv);
                        }
                        else
                        {
                            face.tiling = Vector2.one;
                            face.offset = Vector2.zero;
                        }
                        face.Apply();
                        decals++;
                    }
                }
            }
            Debug.Log("properties painted " + painted + " hidden " + hidden + " decals " + decals + " fitted " + fitted + " mismatch " + mismatch + " of " + renderers.Count);
        }

        static Texture2D CachedTexture(Dictionary<string, Texture2D> textures, string texId, bool repeat)
        {
            if (string.IsNullOrEmpty(texId))
                return null;
            if (!textures.TryGetValue(texId, out var albedo))
            {
                albedo = LoadTexture(texId);
                if (albedo != null)
                    albedo.wrapMode = repeat ? TextureWrapMode.Repeat : TextureWrapMode.Clamp;
                textures[texId] = albedo;
            }
            else if (albedo != null)
                albedo.wrapMode = repeat ? TextureWrapMode.Repeat : TextureWrapMode.Clamp;
            return albedo;
        }

        static void CenterMesh(Mesh mesh)
        {
            if (mesh == null)
                return;
            var center = mesh.bounds.center;
            if (center.sqrMagnitude < 1e-8f)
                return;
            Vector3[] verts;
            try
            {
                verts = mesh.vertices;
            }
            catch (Exception)
            {
                return;
            }
            for (int i = 0; i < verts.Length; i++)
                verts[i] -= center;
            mesh.vertices = verts;
            mesh.RecalculateBounds();
            EditorUtility.SetDirty(mesh);
        }

        static void ProjectUvsIfMissing(Mesh mesh)
        {
            if (mesh == null || mesh.uv != null && mesh.uv.Length == mesh.vertexCount)
                return;
            Vector3[] verts;
            Vector3[] normals;
            try
            {
                verts = mesh.vertices;
                normals = mesh.normals;
            }
            catch (Exception)
            {
                return;
            }
            if (verts == null || verts.Length == 0 || normals == null || normals.Length != verts.Length)
                return;
            var uvs = new Vector2[verts.Length];
            for (int i = 0; i < verts.Length; i++)
            {
                var n = normals[i];
                var p = verts[i];
                var ax = Mathf.Abs(n.x);
                var ay = Mathf.Abs(n.y);
                var az = Mathf.Abs(n.z);
                if (ay >= ax && ay >= az)
                    uvs[i] = new Vector2(p.x, p.z);
                else if (ax >= az)
                    uvs[i] = new Vector2(p.z, p.y);
                else
                    uvs[i] = new Vector2(p.x, p.y);
            }
            mesh.uv = uvs;
            EditorUtility.SetDirty(mesh);
        }

        static T SaveAsset<T>(T asset, string path) where T : UnityEngine.Object
        {
            var existing = AssetDatabase.LoadAssetAtPath<T>(path);
            if (existing != null)
            {
                var name = existing.name;
                EditorUtility.CopySerialized(asset, existing);
                existing.name = string.IsNullOrEmpty(asset.name) ? name : asset.name;
                EditorUtility.SetDirty(existing);
                UnityEngine.Object.DestroyImmediate(asset);
                return existing;
            }
            AssetDatabase.CreateAsset(asset, path);
            return asset;
        }

        static void CopyAttributes(JObject attrs, RobloxMeta meta)
        {
            if (attrs == null)
                return;
            foreach (var prop in attrs.Properties())
            {
                meta.attrKeys.Add(prop.Name);
                meta.attrValues.Add(prop.Value.Type == JTokenType.Array ? prop.Value.ToString(Newtonsoft.Json.Formatting.None) : prop.Value.ToString());
            }
        }

        static Vector3 ReadVec(JToken token, Vector3 fallback)
        {
            if (token is not JArray arr || arr.Count < 3)
                return fallback;
            return new Vector3(arr[0].Value<float>(), arr[1].Value<float>(), arr[2].Value<float>());
        }

        static float[] ReadFloats(JToken token)
        {
            if (token is not JArray arr)
                return null;
            var values = new float[arr.Count];
            for (int i = 0; i < arr.Count; i++)
                values[i] = arr[i].Value<float>();
            return values;
        }

        static Color ReadColor(JToken token, Color fallback)
        {
            if (token is not JArray arr || arr.Count < 3)
                return fallback;
            return new Color(arr[0].Value<float>(), arr[1].Value<float>(), arr[2].Value<float>(), 1f);
        }
    }
}
