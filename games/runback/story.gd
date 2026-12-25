extends RefCounted
# What is said, and what there is to know.
const Cass := "CASS"
# line, who, seconds, camera from, to, looks at from, to, fov, what she does
const OPEN := [
	["3:07 A.M.  BEHIND GOLDTOOTH RECORDS", "", 4.2, Vector3(9.5, 4.6, 15.9), Vector3(7.0, 3.6, 15.7), Vector3(-2, 1.4, 11.6), Vector3(-2.6, 1.4, 12.2), 52.0, "phone"],
	["Three years on that tape. I sang it, I played it, I paid for the electricity.", "CASS", 4.8, Vector3(1.9, 1.62, 14.6), Vector3(1.6, 1.62, 14.3), Vector3(0.4, 1.38, 12.6), Vector3(0.4, 1.42, 12.6), 34.0, "talk"],
	["Then Goldtooth put their name on it and lost my number.", "CASS", 4.2, Vector3(-1.5, 0.9, 13.0), Vector3(-1.2, 1.0, 12.4), Vector3(0.2, 2.9, 10.0), Vector3(0.0, 2.9, 10.0), 46.0, "talk"],
	["One guard. Lasers. A vault with two wheels that have to turn on the same beat.", "CASS", 5.4, Vector3(3.5, 22.0, 16.0), Vector3(-2.5, 17.0, 11.0), Vector3(0, 0, 4.0), Vector3(0, 0, -3.0), 50.0, "idle"],
	["Everybody says it is a four person job.", "CASS", 3.4, Vector3(0.95, 1.42, 13.9), Vector3(0.75, 1.42, 13.55), Vector3(0.4, 1.28, 12.6), Vector3(0.4, 1.28, 12.6), 40.0, "idle"],
	["Good thing I brought four tracks.", "CASS", 3.0, Vector3(1.35, 1.56, 11.5), Vector3(1.2, 1.56, 11.3), Vector3(0.4, 1.46, 12.6), Vector3(0.4, 1.46, 12.6), 30.0, "idle"],
]
const NEEDS := {
	power = ["Somebody has to hold the power down, or the lasers never go off.", "The lever is in the room west of the lobby."],
	wheels = ["Two wheels in the back corridor. Same beat, or the vault stays shut.", "One of me on each side."],
	other = ["One wheel is on tape. Turn the other one on the same beat.", "A ring closes when it is time."],
	tape = ["The vault opens. Now somebody has to go in and carry the tape to the van.", "The door stays open for four bars."],
	won = ["That's the one. The tape is in the van.", "Master it, or go again for the gold records."],
}
const CARDS := [
	["RECORD", "The job lasts sixteen bars, 43 seconds. Do one part of it. Everything you do goes on tape."],
	["RUN IT BACK", "The night starts again from the first beat, and your last take does its part beside you, for real."],
	["FILL FOUR TRACKS", "Hold the power, turn both wheels, carry the tape. Record over any track you don't like."],
	["PLAY IN TIME", "Do things on the beat and your hands are quicker. Every take is a layer of the song: keep moving and it plays."],
]
