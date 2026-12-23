"""How near Eleonora is to her own sheet of expressions.

Run: uv run --with dlib-bin --with face_recognition_models --with onnxruntime \\
    --with onnx --with numpy --with pillow python tools/likeness.py build/lado.png

Compares a picture of build/lado.png's kind, the sheet's neutral on the left
and hers on the right, with three face embeddings of different families and
with 68 points of the face. The mean of the three weighs each by its number of
parameters. Only drawn, fictional faces: never photographs of people.
Everything runs on this computer. docs/arte/LIKENESS.md says where the two .onnx
files come from; they go to build/modelos or to the folder in FACE_MODELS.

The other expressions of the sheet are measured too. They are the same drawn
woman, so they show what the number is worth."""
import hashlib
import importlib.util
import os
import pathlib
import sys

import dlib
import numpy as np
import onnx
import onnxruntime
from PIL import Image

ROOT = pathlib.Path(__file__).parent.parent
MODELS = pathlib.Path(importlib.util.find_spec("face_recognition_models").submodule_search_locations[0])/"models"
MORE = pathlib.Path(os.environ.get("FACE_MODELS", ROOT/"build/modelos"))
SHEET = ROOT/"assets/concept/eleonora_expressoes.png"
DLIB = str(MODELS/"dlib_face_recognition_resnet_model_v1.dat")
# File and SHA-256 as published by the ONNX Model Zoo and the OpenCV Zoo.
FILES = {
    "ArcFace": ("arcface.onnx", "f3a6bc281e72f88862f5748b53be3d76b3b48f8f1ab1f4a537941bdc4e1b01da"),
    "SFace": ("sface.onnx", "0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79")}
# Where both networks expect the eyes, the nose and the corners of the mouth.
PLACES = np.array([[38.2946, 51.6963], [73.5318, 51.5014], [56.0252, 71.7366], [41.5493, 92.3655], [70.7299, 92.2041]])
# The faces of the sheet, in parts of its 1280 by 1169 points.
FACES = {
    "alegre": (490, 10, 745, 335), "sorridente": (775, 10, 1020, 335), "surpresa": (1045, 10, 1280, 335),
    "tristeza": (500, 375, 745, 700), "irritada": (775, 375, 1020, 700), "nojo": (1045, 375, 1280, 700),
    "medo": (20, 740, 265, 1085), "determinada": (290, 740, 530, 1085), "ternura": (545, 740, 785, 1085),
    "desconfiada": (810, 740, 1045, 1085), "decepcionada": (1055, 740, 1275, 1085)}
PARTS = {"contorno": range(0, 17), "sobrancelhas": range(17, 27), "nariz": range(27, 36), "olhos": range(36, 48),
         "boca": range(48, 68)}

detect = dlib.get_frontal_face_detector()
points = dlib.shape_predictor(str(MODELS/"shape_predictor_68_face_landmarks.dat"))
embed = dlib.face_recognition_model_v1(DLIB)


def _session(name):
    path = MORE/FILES[name][0]
    if hashlib.sha256(path.read_bytes()).hexdigest() != FILES[name][1]:
        sys.exit("arquivo incompleto ou trocado: %s" % path)
    options = onnxruntime.SessionOptions()
    options.intra_op_num_threads = 1
    options.log_severity_level = 3
    return onnxruntime.InferenceSession(str(path), options, providers=["CPUExecutionProvider"])


nets = {name: _session(name) for name in FILES}


def weights():
    """Millions of parameters of each network. dlib's file is little but them."""
    count = {name: sum(int(np.prod(w.dims)) for w in onnx.load(MORE/file).graph.initializer)/1e6 for name, (file, _) in FILES.items()}
    return count | {"dlib": os.path.getsize(DLIB)/4e6}


def _align(picture, marks):
    """The face as both networks were taught it: 112 points, turned upright."""
    here = np.array([marks[36:42].mean(0), marks[42:48].mean(0), marks[30], marks[48], marks[54]])
    a, b = here-here.mean(0), PLACES-PLACES.mean(0)
    # Turn and size that best take one group of points to the other.
    c, d = (a*b).sum()/(a*a).sum(), (a[:, 0]*b[:, 1]-a[:, 1]*b[:, 0]).sum()/(a*a).sum()
    turn = np.array([[c, -d], [d, c]])*4
    back = np.linalg.inv(turn)
    shift = here.mean(0)-back.dot(PLACES.mean(0)*4)
    face = picture.transform((448, 448), Image.AFFINE, (*back[0], shift[0], *back[1], shift[1]), Image.BICUBIC)
    return np.asarray(face.resize((112, 112), Image.LANCZOS), np.float32).transpose(2, 0, 1)[None]


def measure(picture):
    """The embeddings and the points of the largest face, or None."""
    picture = picture.convert("RGB")
    if picture.height < 600:
        picture = picture.resize((picture.width*700//picture.height, 700), Image.LANCZOS)
    pixels = np.ascontiguousarray(picture)
    found = detect(pixels, 0) or detect(pixels, 1)
    if not found:
        return None
    shape = points(pixels, max(found, key=lambda box: box.area()))
    marks = np.array([(p.x, p.y) for p in shape.parts()], float)
    face = _align(picture, marks)
    found = {name: net.run(None, {net.get_inputs()[0].name: face})[0][0] for name, net in nets.items()}
    return found | {"dlib": np.array(embed.compute_face_descriptor(pixels, shape, 0))}, marks


def alike(a, b, weight):
    """Cosine for each network, and their mean by [weight]."""
    each = {n: float(a[n].dot(b[n])/np.linalg.norm(a[n])/np.linalg.norm(b[n])) for n in weight}
    return each, sum(each[n]*weight[n] for n in weight)/sum(weight.values())


def level(marks):
    """Points with the eyes as measure: their middle is 0 and they lie 100 apart."""
    left, right = marks[36:42].mean(0), marks[42:48].mean(0)
    x = right-left
    size = np.linalg.norm(x)
    x /= size
    return (marks-(left+right)/2).dot(np.array([[x[0], -x[1]], [x[1], x[0]]]))*100/size


if __name__ == "__main__":
    both = Image.open(sys.argv[1])
    half = both.width//2
    drawn = measure(both.crop((0, 0, half, both.height)))
    hers = measure(both.crop((half, 0, both.width, both.height)))
    if not drawn or not hers:
        sys.exit("rosto não encontrado: folha %s, jogo %s" % (bool(drawn), bool(hers)))
    weight = weights()
    print("%-22s" % "milhões de parâmetros", "  ".join("%s %.1f" % one for one in weight.items()))

    def say(name, other):
        each, mean = alike(drawn[0], other[0], weight)
        print("%-22s" % name, "  ".join("%s %.1f%%" % (n, 100*v) for n, v in each.items()), " média %.1f%%" % (100*mean))
    say("jogo", hers)
    if "--curto" not in sys.argv:
        sheet = Image.open(SHEET)
        scale = sheet.width/1280
        for name, box in FACES.items():
            other = measure(sheet.crop([int(v*scale) for v in box]))
            if other:
                say("folha, "+name, other)
    away = level(hers[1])-level(drawn[1])
    for name, some in PARTS.items():
        print("%-13s fora %4.1f%%  " % (name, np.linalg.norm(away[list(some)], axis=1).mean())
              + " ".join("%d(%+.0f,%+.0f)" % (i, *away[i]) for i in some))
