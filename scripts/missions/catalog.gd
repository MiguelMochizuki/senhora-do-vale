extends RefCounted
## The missions of the act, in one list. The game, the saved games and the
## reading of a file all ask here, so a new mission is one more row.
##
## Each row has the scene (extends mission.gd) and the story, which answers
## for the saved data without building anything:
##   valid(data)    whether its part of a save makes sense
##   summary(data)  the text about the journey
##   stage(data)    the short name in the list of games
## Paths, not preloads: the missions themselves use the files that ask here.

const HOME := "eyrie"
## In the order she lives them. The key is also the name of its part of a save.
const ALL := {
	"road": ["res://scripts/missions/road/road.gd", "res://scripts/missions/road/road_story.gd"],
	"winter": ["res://scripts/missions/winterfell/winter.gd", "res://scripts/missions/winterfell/winter_story.gd"],
	"wall": ["res://scripts/missions/wall/wall.gd", "res://scripts/missions/wall/wall_story.gd"],
	"castle": ["res://scripts/missions/castle_black/castle.gd", "res://scripts/missions/castle_black/castle_story.gd"],
}
const EYRIE_STORY := "res://scripts/missions/eyrie/eyrie_story.gd"


## The last mission that [param data] reached, or [constant HOME].
static func reached(data: Dictionary) -> String:
	var found := HOME
	for id: String in ALL:
		if data.get(id) is Dictionary:
			found = id
	return found


static func create(id: String) -> Node3D:
	return load(ALL[id][0]).new()


static func story(id: String) -> GDScript:
	return load(EYRIE_STORY if id == HOME else ALL[id][1])


## Whether every mission in a save makes sense.
static func valid(data: Dictionary) -> bool:
	for id: String in ALL:
		if data.has(id) and not story(id).valid(data):
			return false
	return true


static func summary(data: Dictionary) -> String:
	return story(reached(data)).summary(data)


static func stage(data: Dictionary) -> String:
	return story(reached(data)).stage(data)
