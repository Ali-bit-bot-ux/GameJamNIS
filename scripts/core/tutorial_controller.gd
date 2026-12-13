class_name TutorialController
extends ChapterController

## Interactive 6-station training course teaching controls, all 9 physics laws,
## and previews of advanced chapter mechanics (optional & replayable).

const STATION_COUNT: int = 6


## Returns the total number of training stations in the tutorial course.
func get_station_count() -> int:
	return STATION_COUNT


## Returns the zero-based index of the current training station.
func get_station_index() -> int:
	return maxi(0, _active_note_index)

