# Last Light · Vesper Quay

A two-player Godot duel across a canal at sunset. Each shore has three buildings with nine windows each. Solo practice includes an AI opponent.

## Start playing

If you downloaded the standalone ZIP, extract it and import `project.godot` into Godot 4.8. Press F5. If you have the Playdeck repository, run `python3 tools/lastlight/standalone.py` at its root to make that ZIP. No asset downloads or editor plugins are needed.

1. Pick **Solo practice** for a match against the computer.
2. To play together, both players open the same build. One picks **Host a duel** and the other picks **Join by address**. Enter the host's reachable address without a port, then choose **Connect**.
3. Both players choose **Ready up**. Each round starts with three seconds to pick a window while hidden. First to three round wins takes the match. Both players can choose **Rematch** to play again.

Direct play uses UDP port 28176. On the same network, use the host's LAN address. Across networks, you can use the host's address on a shared private VPN that allows peer traffic. A local address alone won't work across the public internet. The standalone project has no relay, account service or public lobby. Use direct play with a friend you trust. The host controls scoring and receives the other player's input.

## How to read the skyline

- Scan for a silhouette or a reflection. Zooming reveals a glint after 0.8 seconds. Camping also gives you away. The final 12 seconds bring frequent glints, even with the scope lowered.
- Keep your scope on a real rival for 0.42 seconds to earn a sighting. The same stay only counts once. At 60 seconds, more sightings wins the round. Equal counts give both players a draw.
- A single clean hit wins immediately. A miss exposes you for 2.1 seconds and your rifle needs 2.15 seconds to cycle. Steady your aim in short bursts to save breath.
- Arm a decoy before moving. A false silhouette stays behind for six seconds, flashing like a scope. If your rival shoots it, they light up for 3.8 seconds. You get one decoy per round.
- Movement happens between fixed windows. You are hidden in transit, and crossing to another building takes longer. At the end of a round the camera reveals your rival's final visible position.

| Action | Mouse and keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Aim | Mouse or arrow keys | Right stick | Drag |
| Change window | W A S D | D-pad or left stick | Direction buttons |
| Scope | Hold right mouse or Z | Hold LT / L2 | Toggle Zoom |
| Fire while scoped | Left mouse or Space | RT / R2 | Fire |
| Steady | Hold Shift | Hold LB / L1 | Toggle Hold |
| Arm or cancel decoy | E | X / Square | Decoy |
| Guide or resume | Esc | Start or B / Circle | Pause icon |
| Leave from guide | Q | Y / Triangle | Leave |

Use Up / Down and Enter, D-pad and A / Cross, or a click or tap in menus. The guide pauses practice. Online matches keep running.

## Playdeck and tests

Playdeck loads the game through `Ring.tscn`. The standalone project template stays outside the module. A compatible Station launcher supplies its own online matchmaking, friend invitations and lobbies when it enables the game for online play. Both Station and direct play use the same match rules. This is a prototype for friendly play. It transmits character positions and does not provide competitive anti-cheat.

From the extracted ZIP run `godot --headless --path . -s res://tests/lastlight.gd`. The test binds the duel port locally. It checks sightlines, decoys, timeout scoring, solo practice, direct multiplayer, rematches, disconnects and a simulated Station room.
