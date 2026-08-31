import bpy
from pathlib import Path


obj = bpy.data.objects["Board"]
mesh = obj.data
asset_directory = Path(
    "/Volumes/RecordBoxNVMe/ReturnToTheSource/Bluefruit-Playground/MODEL"
)
top_path = asset_directory / "Feather nRF52840 Sense Board Top.png"
bottom_path = asset_directory / "Feather nRF52840 Sense Board Bottom.png"

# The board is modelled flat in its local XY plane. Use its exact geometry
# bounds, which makes the board artwork occupy the same rectangular extent.
x_values = [vertex.co.x for vertex in mesh.vertices]
y_values = [vertex.co.y for vertex in mesh.vertices]
x_min, x_max = min(x_values), max(x_values)
y_min, y_max = min(y_values), max(y_values)
x_span, y_span = x_max - x_min, y_max - y_min


def load_image(path):
    image = bpy.data.images.get(path.name)
    if image is None:
        image = bpy.data.images.load(str(path), check_existing=True)
    image.colorspace_settings.name = "sRGB"
    return image


def image_material(name, image):
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    nodes.clear()

    output = nodes.new("ShaderNodeOutputMaterial")
    shader = nodes.new("ShaderNodeBsdfPrincipled")
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    shader.inputs["Roughness"].default_value = 0.42
    links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    return material


def edge_material():
    material = bpy.data.materials.get("PCB_Edge") or bpy.data.materials.new(
        "PCB_Edge"
    )
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (0.012, 0.18, 0.62, 1.0)
    shader.inputs["Roughness"].default_value = 0.38
    return material


top_image = load_image(top_path)
bottom_image = load_image(bottom_path)
top_material = image_material("PCB_Top", top_image)
bottom_material = image_material("PCB_Bottom", bottom_image)
edge = edge_material()

mesh.materials.clear()
mesh.materials.append(top_material)
mesh.materials.append(bottom_material)
mesh.materials.append(edge)

uv_layer = mesh.uv_layers.get("PCB_Artwork_UV") or mesh.uv_layers.new(
    name="PCB_Artwork_UV"
)
mesh.uv_layers.active = uv_layer

for polygon in mesh.polygons:
    if polygon.normal.z > 0.5:
        polygon.material_index = 0
        for loop_index in polygon.loop_indices:
            coordinate = mesh.vertices[mesh.loops[loop_index].vertex_index].co
            uv_layer.data[loop_index].uv = (
                (coordinate.x - x_min) / x_span,
                (coordinate.y - y_min) / y_span,
            )
    elif polygon.normal.z < -0.5:
        polygon.material_index = 1
        for loop_index in polygon.loop_indices:
            coordinate = mesh.vertices[mesh.loops[loop_index].vertex_index].co
            # Mirror across X so bottom-side text reads correctly from below.
            uv_layer.data[loop_index].uv = (
                1.0 - (coordinate.x - x_min) / x_span,
                (coordinate.y - y_min) / y_span,
            )
    else:
        polygon.material_index = 2

top_image.pack()
bottom_image.pack()
mesh.update()
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)

print(
    {
        "status": "mapped",
        "board_bounds": (x_min, x_max, y_min, y_max),
        "top_faces": sum(p.material_index == 0 for p in mesh.polygons),
        "bottom_faces": sum(p.material_index == 1 for p in mesh.polygons),
        "edge_faces": sum(p.material_index == 2 for p in mesh.polygons),
        "materials": [material.name for material in mesh.materials],
    }
)
