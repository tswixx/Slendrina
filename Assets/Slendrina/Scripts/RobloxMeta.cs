using System.Collections.Generic;
using System.Globalization;
using UnityEngine;

namespace Slendrina
{
    /// <summary>
    /// Data carried over from a Roblox instance so gameplay scripts can read
    /// the original size, shape, and attributes.
    /// </summary>
    public class RobloxMeta : MonoBehaviour
    {
        public string className;
        public string assetId;
        public string shape;
        public Vector3 size = Vector3.one;
        public bool standIn;
        public List<string> attrKeys = new List<string>();
        public List<string> attrValues = new List<string>();

        public bool TryGet(string key, out string value)
        {
            for (int i = 0; i < attrKeys.Count; i++)
            {
                if (attrKeys[i] == key)
                {
                    value = attrValues[i];
                    return true;
                }
            }
            value = null;
            return false;
        }

        public bool TryGetFloat(string key, out float value)
        {
            value = 0f;
            return TryGet(key, out var raw) && float.TryParse(raw, NumberStyles.Float, CultureInfo.InvariantCulture, out value);
        }

        public bool TryGetVector(string key, out Vector3 value)
        {
            value = Vector3.zero;
            if (!TryGet(key, out var raw) || string.IsNullOrEmpty(raw))
                return false;
            raw = raw.Trim().Trim('[', ']');
            var bits = raw.Split(',');
            if (bits.Length < 3)
                return false;
            if (!float.TryParse(bits[0], NumberStyles.Float, CultureInfo.InvariantCulture, out var x)) return false;
            if (!float.TryParse(bits[1], NumberStyles.Float, CultureInfo.InvariantCulture, out var y)) return false;
            if (!float.TryParse(bits[2], NumberStyles.Float, CultureInfo.InvariantCulture, out var z)) return false;
            value = new Vector3(x, y, z);
            return true;
        }
    }
}
