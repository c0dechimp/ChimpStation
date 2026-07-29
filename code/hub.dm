/world

	hub = "Exadv1.spacestation13"
	hub_password = "kMZy3U5jJHSiBQjr"
	name = "Space Station 13"
/* This is for any host that would like their server to appear on the main SS13 hub.
To use it, simply replace the password above, with the password found below, and it should work.
If not, let us know on the main tgstation IRC channel of irc.rizon.net #tgstation13 we can help you there.

	hub = "Exadv1.spacestation13"
	hub_password = "kMZy3U5jJHSiBQjr"
	name = "Space Station 13"
*/
/client/verb/check_hub_status()
    set name = "Check Hub Status"
    set category = "Debug"
    src << "Hub path: [world.hub]"
    src << "World name: [world.name]"
    src << "World visibility: [world.visibility]"
    src << "World port: [world.port]"
    src << "World status: [world.status]"