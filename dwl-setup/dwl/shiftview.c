// "arg->i" stores the number of tags to shift right (positive value)
//          or left (negative value)
void
shiftview(const Arg *arg)
{
	Arg a;
	Client *c;
	int count, shift, nextseltags, curseltags;

	if (!selmon)
		return;

	curseltags = selmon->tagset[selmon->seltags];

	for (count = 1; count < TAGCOUNT; count++) {
		shift = ((arg->i * count) % TAGCOUNT + TAGCOUNT) % TAGCOUNT;
		if (shift == 0)
			continue;
		nextseltags = (curseltags << shift) | (curseltags >> (TAGCOUNT - shift));

		// Check if the tag is visible
		wl_list_for_each(c, &clients, link) {
			if (c->mon == selmon && nextseltags & c->tags) {
				a.i = nextseltags;
				view(&a);
				return;
			}
		}
	}
}
