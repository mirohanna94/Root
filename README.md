# Root

A daily routine board for the morning, opened in place of scrolling. It looks like an old
monochrome terminal (green or amber) and runs as a Home Screen app.

- Morning and night habit tiles with looping pixel animations
- Countable habits: each tap is one set, hold the tile to undo a set
- Calendar: a day is green when more than half the list was done
- Quit counters with a two-tap reset
- One journal entry per day; text added later is stamped with the date it was added
- The day rolls over at 4 am

Hosted on GitHub Pages. Data is saved in Supabase, private to each signed-in account;
sign-in is a link sent by email. `supabase/schema.sql` holds the table definitions.
