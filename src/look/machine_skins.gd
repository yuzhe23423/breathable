class_name MachineSkins
extends RefCounted
## What baked machines are made of: the skins (chipped paint, rusty, rolled, brushed and cast steel, firebrick, canvas,
## chequer plate, rubber, wire braid, concrete, garden soil, printed marks), their pictures as two texture arrays with one slice per skin, and the
## material that draws them. The pictures come from `tools/look-textures/skins.c`.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   body.material_override = MachineSkins.material(load("res://assets/models/machines/smelter_mask.png"))

## What a part can be made of; spatial_machine.gdshader carries the same numbers. Each has a slice of the texture arrays, but for
## BRUSHED, which is SHEET that rusts and rubs like other steel instead of taking heat colours, SEAM, a mark sewn into canvas, and
## SLATS, a flat face drawn as a row of slats, for further off than the slats themselves can be told apart, COATED, which is PAINT
## that is whole but for its chipped edges, SPECKLED, which is COATED with rust coming through it in fine specks, GRID, which is
## SLATS with bars running across them too, and MARKED, which is CONCRETE painted in the part's colour.
enum Stuff { PAINT, RUSTED, STEEL, SHEET, CAST, BRICK, CANVAS, CHEQUER, RUBBER, BRAID, MARKS, BRUSHED, SEAM, WELD, MARKS_B, CONCRETE, SOIL, SLATS, COATED, SPECKLED, GRID, MARKED }

const SHADER := preload("res://src/look/spatial_machine.gdshader")
const COLOUR := "res://assets/textures/machine/machine_colour_wear.png"
const RELIEF := "res://assets/textures/machine/machine_normal_finish.png"
## Metres one repeat of each skin covers; spatial_machine.gdshader carries the same numbers.
const TILE: Array[float] = [0.8, 0.8, 0.8, 0.8, 0.4, 0.5, 0.48, 0.60, 0.3, 0.04, 1.0, 0.8, 1.0, 0.08, 1.0, 1.0, 0.4, 1.0, 0.8, 0.8, 1.0, 1.0]
## The strongest glow a part can carry; the shader multiplies by the same number.
const GLOW_MOST := 8.0

static var _made: Dictionary[Texture2D, ShaderMaterial] = {}


## The material of a machine whose mask is `mask`, shared by every machine of that kind.
static func material(mask: Texture2D) -> ShaderMaterial:
	if not _made.has(mask):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter("skin_colour", LookTextures.get_texture(COLOUR))
		made.set_shader_parameter("skin_relief", LookTextures.get_texture(RELIEF))
		made.set_shader_parameter("noise_map", LookTextures.get_texture(LookTextures.NOISE))
		made.set_shader_parameter("mask_map", mask)
		_made[mask] = made
	return _made[mask]
