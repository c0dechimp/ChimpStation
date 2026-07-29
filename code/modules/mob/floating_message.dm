// ChimpStation floating chat.
// Backported for Baystation12 v0.1.19 / BYOND 508.
// Based on Baystation's later floating-message implementation.

#define FLOATING_CHAT_WIDTH 128
#define FLOATING_CHAT_HEIGHT 64
#define FLOATING_CHAT_LIFETIME 50
#define FLOATING_CHAT_FADE_TIME 7

/atom/movable/var/list/floating_chat_images

/atom/movable/proc/show_floating_message(var/message, var/datum/language/language, var/list/listeners, var/small = 0)
	if(!message || !listeners || !listeners.len)
		return

	// Prepare speech for safe use as maptext.
	var/clean_message = html_decode(message)
	clean_message = replacetext(clean_message, "://", ": //")
	if(length(clean_message) > 120)
		clean_message = "[copytext(clean_message, 1, 118)]..."
	clean_message = html_encode(clean_message)

	var/scrambled_message
	if(language)
		scrambled_message = language.scramble(html_decode(message))
	else
		scrambled_message = stars(html_decode(message))
	if(length(scrambled_message) > 120)
		scrambled_message = "[copytext(scrambled_message, 1, 118)]..."
	scrambled_message = html_encode(scrambled_message)

	var/list/understanding_clients = list()
	var/list/scrambled_clients = list()

	for(var/mob/M in listeners)
		if(!M.client)
			continue
		if(M.sleeping || M.stat == UNCONSCIOUS)
			continue
		if(M.sdisabilities & DEAF || M.ear_deaf)
			continue

		if((language && (language.flags & INNATE)) || M.say_understands(src, language))
			understanding_clients |= M.client
		else
			scrambled_clients |= M.client

	if(!understanding_clients.len && !scrambled_clients.len)
		return

	if(!floating_chat_images)
		floating_chat_images = list()
	var/list/message_stack = floating_chat_images

	// Push existing lines upward.
	for(var/image/old_message in message_stack)
		animate(old_message, pixel_y = old_message.pixel_y + 10, time = 2)

	var/font_size = small ? 6 : 7
	var/list/understood_images
	var/list/scrambled_images

	if(understanding_clients.len)
		understood_images = make_floating_chat_images(clean_message, font_size)
		message_stack += understood_images
		for(var/client/C in understanding_clients)
			C.images += understood_images

	if(scrambled_clients.len)
		scrambled_images = make_floating_chat_images(scrambled_message, font_size)
		message_stack += scrambled_images
		for(var/client/C in scrambled_clients)
			C.images += scrambled_images

	spawn(FLOATING_CHAT_LIFETIME)
		for(var/image/I in understood_images)
			animate(I, alpha = 0, pixel_y = I.pixel_y + 10, time = FLOATING_CHAT_FADE_TIME)
		for(var/image/I in scrambled_images)
			animate(I, alpha = 0, pixel_y = I.pixel_y + 10, time = FLOATING_CHAT_FADE_TIME)

		sleep(FLOATING_CHAT_FADE_TIME)

		if(understood_images)
			for(var/client/C in understanding_clients)
				C.images -= understood_images
			message_stack -= understood_images
			for(var/image/I in understood_images)
				qdel(I)

		if(scrambled_images)
			for(var/client/C in scrambled_clients)
				C.images -= scrambled_images
			message_stack -= scrambled_images
			for(var/image/I in scrambled_images)
				qdel(I)

/atom/movable/proc/make_floating_chat_images(var/message, var/font_size)
	var/list/result = list()
	var/list/outline_offsets = list(
		list(-49, 27),
		list(-47, 27),
		list(-49, 29),
		list(-47, 29)
	)

	// BYOND 508 predates built-in maptext outlines. Draw four black
	// copies behind the white copy to create an outline.
	for(var/list/offset in outline_offsets)
		var/image/outline = make_floating_chat_image(message, font_size, "#000000", offset[1], offset[2])
		result += outline

	result += make_floating_chat_image(message, font_size, "#FFFFFF", -48, 28)
	return result

/atom/movable/proc/make_floating_chat_image(var/message, var/font_size, var/color, var/x_offset, var/y_offset)
	var/image/I = image(null, src)
	I.layer = 20
	I.alpha = 0
	I.maptext_width = FLOATING_CHAT_WIDTH
	I.maptext_height = FLOATING_CHAT_HEIGHT
	I.pixel_x = x_offset
	I.pixel_y = y_offset - 6
	I.maptext = "<center><span style=\"font-family:'Small Fonts';font-size:[font_size]px;color:[color];\">[message]</span></center>"
	animate(I, alpha = 255, pixel_y = y_offset, time = 2)
	return I

#undef FLOATING_CHAT_WIDTH
#undef FLOATING_CHAT_HEIGHT
#undef FLOATING_CHAT_LIFETIME
#undef FLOATING_CHAT_FADE_TIME