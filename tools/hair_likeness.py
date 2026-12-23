"""How near Eleonora's hair is to her own sheet of expressions.

Run: uv run --with onnxruntime --with onnx --with numpy --with pillow python tools/hair_likeness.py PICTURE.png...

Each picture has the sheet's neutral on the left and hers on the right, with
the eyes in the same place. Face, dress and background are painted out, so
only the hair counts. Three networks that know pictures in general compare
what is left; the mean weighs each by its number of parameters. "contorno" is
how much of the two outlines is common to both. docs/arte/LIKENESS.md says where
the .onnx files come from."""
import hashlib
import os
import pathlib
import sys

import numpy as np
import onnx
import onnxruntime
from PIL import Image, ImageFilter

ROOT = pathlib.Path(__file__).parent.parent
MODELS = pathlib.Path(os.environ.get("FACE_MODELS", ROOT/"build/modelos"))
SHEET = ROOT/"assets/concept/eleonora_expressoes.png"
IMAGENET = (0.485, 0.456, 0.406), (0.229, 0.224, 0.225)
# File, SHA-256, colours it was trained with and the output that is compared.
NETS = {
    "DINOv2": ("dinov2.onnx", "de9c675d214f0171285f90f1d1d7716bce1c5e280e93826d071d57f7b9314d98", IMAGENET, "last_hidden_state"),
    "CLIP": ("clip.onnx", "fd6e1402a588279d1723c7534d4bcba5bc0b14b47dfab0e46f8c47b8270d7d40",
             ((0.48145466, 0.4578275, 0.40821073), (0.26862954, 0.26130258, 0.27577711)), "image_embeds"),
    "ResNet50": ("resnet50.onnx", "79102261eb6e5fd7af5d27f41316293e388c5cb691e5d25bfb035c4f64fefe31", IMAGENET, None)}
PAPER = (200, 192, 182)
# Near frontal faces of the sheet: corner and side of the square, in its own
# points, that puts their eyes where the neutral's are.
OTHERS = {"surpresa": (1072, 0, 250), "medo": (29, 743, 270)}


def _load(name):
    """Opens a network after checking its file: session, output and size in millions."""
    file, digest, _, output = NETS[name]
    path = MODELS/file
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        sys.exit("arquivo incompleto ou trocado: %s" % path)
    model = onnx.load(path)
    size = sum(int(np.prod(w.dims)) for w in model.graph.initializer)/1e6
    if output is None:
        # What the last layer sees, before it names a class.
        output = next(node.output[0] for node in model.graph.node if node.op_type == "GlobalAveragePool")
        model.graph.output.append(onnx.helper.make_tensor_value_info(output, onnx.TensorProto.FLOAT, None))
    options = onnxruntime.SessionOptions()
    options.intra_op_num_threads = 4
    options.log_severity_level = 3
    return onnxruntime.InferenceSession(model.SerializeToString(), options, providers=["CPUExecutionProvider"]), output, size


def only_hair(picture):
    """The picture with everything but the hair painted out, and the mask."""
    pixels = np.asarray(picture.convert("RGB").resize((960, 1040), Image.LANCZOS), float)
    red, green, blue = pixels[..., 0], pixels[..., 1], pixels[..., 2]
    light = pixels.mean(2)
    mask = ((red > 1.62*green) & (red > blue*1.35) & (light < 118)) | ((light < 60) & (red > blue))
    y, x = np.mgrid[:1040, :960]
    # Brows, eyes and lips share the colours of the hair.
    mask &= ~((abs(x-480) < 250) & (y > 425) & (y < 590))
    mask &= ~((abs(x-480) < 200) & (y > 590) & (y < 900))
    clean = Image.fromarray((mask*255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    mask = np.asarray(clean) > 127
    return Image.composite(picture.convert("RGB").resize((960, 1040), Image.LANCZOS), Image.new("RGB", (960, 1040), PAPER), clean), mask


nets = {name: _load(name) for name in NETS}


def measure(picture):
    """Embeddings of the hair alone, and its mask."""
    hair, mask = only_hair(picture)
    small = np.asarray(hair.resize((224, 224), Image.LANCZOS), np.float32)/255
    found = {}
    for name, (net, output, _) in nets.items():
        mean, spread = NETS[name][2]
        given = ((small-np.array(mean, np.float32))/np.array(spread, np.float32)).transpose(2, 0, 1)[None]
        got = net.run([output], {net.get_inputs()[0].name: given})[0][0]
        found[name] = (got[0] if name == "DINOv2" else got).ravel()
    return found, mask


def alike(a, b):
    """Cosine for each network, their weighed mean and the common outline."""
    each = {n: float(a[0][n].dot(b[0][n])/np.linalg.norm(a[0][n])/np.linalg.norm(b[0][n])) for n in nets}
    mean = sum(each[n]*nets[n][2] for n in nets)/sum(nets[n][2] for n in nets)
    return each, mean, (a[1] & b[1]).sum()/(a[1] | b[1]).sum()


def _say(name, result):
    each, mean, common = result
    print("%-24s" % name, "  ".join("%s %.1f%%" % (n, 100*v) for n, v in each.items()), " média %.1f%%  contorno %.1f%%" % (100*mean, 100*common))


if __name__ == "__main__":
    print("milhões de parâmetros:", ", ".join("%s %.1f" % (n, net[2]) for n, net in nets.items()))
    drawn = None
    for path in sys.argv[1:]:
        both = Image.open(path)
        half = both.width//2
        drawn = drawn or measure(both.crop((0, 0, half, both.height)))
        _say(pathlib.Path(path).stem, alike(drawn, measure(both.crop((half, 0, both.width, both.height)))))
    sheet = Image.open(SHEET)
    scale = sheet.width/1312
    for name, (left, top, wide) in OTHERS.items():
        _say("folha, "+name, alike(drawn, measure(sheet.crop([int(v*scale) for v in (left, top, left+wide, top+wide*1040/960)]))))
