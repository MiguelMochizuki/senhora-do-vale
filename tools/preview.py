"""Joins the pictures of tests/motion.gd into build/Vale.mp4, at 30 fps.

Run: blender --background --factory-startup --python-exit-code 1 --python tools/preview.py"""
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[1]/"build"
files = sorted((root/"motion").glob("????.jpg"))
assert len(files) == 360
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
editor = scene.sequence_editor_create()
strip = editor.strips.new_image("Vale", str(files[0]), channel=1, frame_start=1)
for image in files[1:]:
    strip.elements.append(image.name)
strip.frame_final_duration = len(files)
scene.frame_start = 1
scene.frame_end = len(files)
render = scene.render
render.resolution_x = strip.elements[0].orig_width
render.resolution_y = strip.elements[0].orig_height
render.resolution_percentage = 100
render.fps = 30
render.use_sequencer = True
scene.view_settings.view_transform = 'Standard'
render.filepath = str(root/"Vale.mp4")
if hasattr(render, "image_settings") and hasattr(render.image_settings, "media_type"):
    render.image_settings.media_type = 'VIDEO'
else:
    render.image_settings.file_format = 'FFMPEG'
render.ffmpeg.format = 'MPEG4'
render.ffmpeg.codec = 'H264'
render.ffmpeg.constant_rate_factor = 'HIGH'
bpy.ops.render.render(animation=True)
