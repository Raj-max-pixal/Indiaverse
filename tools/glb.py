"""Tiny GLB writer: enough for skinned, vertex-coloured, textured meshes."""
import json, struct
import numpy as np

class Glb:
    def __init__(self):
        self.bin = bytearray(); self.views = []; self.acc = []; self.images = []
        self.textures = []; self.materials = []; self.nodes = []; self.meshes = []; self.skins = []

    def _view(self, data, target=None):
        while len(self.bin) % 4: self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)}
        if target: v["target"] = target
        self.bin += data; self.views.append(v); return len(self.views) - 1

    def accessor(self, a, kind, target=None, minmax=False):
        a = np.ascontiguousarray(a)
        ct = {"float32": 5126, "uint32": 5125, "uint16": 5123, "uint8": 5121}[a.dtype.name]
        d = {"bufferView": self._view(a.tobytes(), target), "componentType": ct, "count": len(a), "type": kind}
        if minmax: d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
        self.acc.append(d); return len(self.acc) - 1

    def texture(self, data, mime="image/jpeg", name="tex"):
        self.images.append({"bufferView": self._view(data), "mimeType": mime, "name": name})
        self.textures.append({"source": len(self.images) - 1}); return len(self.textures) - 1

    def material(self, name, color=(1, 1, 1, 1), tex=None, rough=.8, metal=0., double=False, normal=None, cut=0.):
        pbr = {"baseColorFactor": list(color), "roughnessFactor": rough, "metallicFactor": metal}
        if tex is not None: pbr["baseColorTexture"] = {"index": tex}
        self.materials.append({"name": name, "pbrMetallicRoughness": pbr, "doubleSided": double})
        if normal is not None: self.materials[-1]["normalTexture"] = {"index": normal, "scale": 1.0}
        if cut: self.materials[-1].update(alphaMode="MASK", alphaCutoff=cut)
        return len(self.materials) - 1

    def primitive(self, pos, nrm, uv, col, idx, mat, joints=None, weights=None):
        at = {"POSITION": self.accessor(pos.astype("f4"), "VEC3", 34962, True),
              "NORMAL": self.accessor(nrm.astype("f4"), "VEC3", 34962),
              "TEXCOORD_0": self.accessor(uv.astype("f4"), "VEC2", 34962),
              "COLOR_0": self.accessor(col.astype("f4"), "VEC4", 34962)}
        if joints is not None:
            at["JOINTS_0"] = self.accessor(joints.astype("u2"), "VEC4", 34962)
            at["WEIGHTS_0"] = self.accessor(weights.astype("f4"), "VEC4", 34962)
        return {"attributes": at, "indices": self.accessor(idx.astype("u4").ravel(), "SCALAR", 34963), "material": mat}

    def save(self, path, scene_nodes):
        while len(self.bin) % 4: self.bin.append(0)
        j = {"asset": {"version": "2.0", "generator": "indiaverse-tools"}, "scene": 0, "scenes": [{"nodes": scene_nodes}],
             "nodes": self.nodes, "meshes": self.meshes, "accessors": self.acc, "bufferViews": self.views,
             "buffers": [{"byteLength": len(self.bin)}]}
        for k in ("materials", "skins", "textures", "images"):
            if getattr(self, k): j[k] = getattr(self, k)
        s = json.dumps(j).encode(); s += b" " * (-len(s) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(self.bin)))
            f.write(struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))
