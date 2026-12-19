# Changelog

Every TestFlight build of Mneme, newest first, in the
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format. The marketing version is 1.0;
builds are numbered, and each one is tagged `v1.0-build.N` when it ships. Builds 1 to 9 were
the Jellyfin app this one replaces. Each entry lists what a viewer would notice, not every
commit.

## [Unreleased]

## [1.0 build 21] - 2026-12-19

### Added
- Lasting watch parties on Apple TV: a Watch Parties row on Home for the account's parties, and
  the Together panel can start a named party, open one or join one. In a party, the host's
  next-episode countdown is shared, and a short note says when someone else plays, pauses,
  seeks or moves on.
- Watch Together on iPhone and iPad, from a button in the player's top bar.
- Skip Filler: a switch on a series with filler data, and one for a lasting party, so the next
  episode passes over filler.
- Recaps follow the Recaps setting in Settings: off, a Skip button, or skipped automatically.
  A recap that runs into the intro is skipped in one go.
- Admins can cancel an approved request from its page; it then shows as Cancelled.
- Subtitles Melete's local AI made are labelled "Machine-made".

### Changed
- The player's info shows the episode's name, with its filler mark, instead of only its number.
- Opening a result from AI search tells Melete, so it remembers what was useful.

## [1.0 build 20] - 2026-12-02

### Added
- Collections: a film that belongs to one shows a row for it on its page, ending in a card that
  opens the whole collection. Movies has a Collections row, and All Collections lists every one.
  A collection's page says how many of its titles are in the library, and the rest can be
  requested from it.
- Filler marks on long anime: episodes Melete's filler data marks show "Filler", "Part Filler"
  or "Anime Canon" beside their length and date, with the data's credit under the season.
- Watch Together on Apple TV: start a party or join one with its code from Together in the
  player. Everyone in it plays, pauses and seeks together, and the party waits for anyone
  still loading.
- Away From Home, in Settings when Melete's tunnel is on: Mneme sets up its own VPN to Melete,
  used only for Melete and only when away from the home network, so no other VPN app is needed.
- Requests that no one is sharing say so.

### Changed
- Automatic skipping leaves a new intro alone and offers its Skip button instead.
- The heroes on Movies, Shows and Anime hold 12 picks, as Home's does.

### Fixed
- Subtitles turned on during an episode stay on for the next one.

## [1.0 build 19] - 2026-11-09

### Added
- Subtitles can be turned on and off from the Remote in an iPhone's Control Center while
  something plays.

### Fixed
- With Melete converting surround sound, the audio list shows every soundtrack the file has, and
  choosing another plays it from the same moment. It had shown only the one playing.
- The Remote on an iPhone answers while Melete converts a file, as it does for the file itself.
- Reopening a film to show a picture subtitle keeps the soundtrack that was playing.

## [1.0 build 18] - 2026-11-09

### Added
- The rows on Home, Movies, Shows and Anime go round: after the last title the first ones
  follow, for as far as you go. A row that fits on one screen stays as it is.
- On Apple TV, the dots under the hero can be entered: Select on them, then Left and Right
  step through the picks, and Back leaves. Right from the dots steps on, as Left from Play
  steps back.
- Left alone on Home, the full-screen trailers play to their end before the next title.

### Changed
- Play is no longer white until it is selected: grey like the buttons beside it on iPhone and
  iPad, and a shade lighter than them on Apple TV.

### Fixed
- The hero's trailer no longer plays on under the full-screen one when Home is left alone.
- A trailer that ends early goes back to its picture instead of holding its last frame.

## [1.0 build 17] - 2026-11-09

### Fixed
- Search's Not in the Library list and Trending show series and anime, not only movies.

## [1.0 build 16] - 2026-11-08

### Added
- The iPhone and iPad app, now on Melete: the Apple TV app's home, title pages, My List, search,
  requests, profiles and player, laid out for touch, with Picture in Picture, AirPlay and sound
  carrying on in the background.
- Downloads on iPhone and iPad, from servers with offline copies turned on: Download on a movie,
  an episode or a whole season, at a size chosen each time. Copies are HEVC, keeping HDR, with
  the film's own surround sound up to 7.1. A Downloads tab appears while anything is
  downloaded or on its way, plays without a connection, with Skip Intro and the next
  downloaded episode, and is where the app opens when the server can't be reached. The
  server's copy is deleted once the device has it.
- Change Picture on Who's Watching: a new profile picture from the server's gallery, or none.
- The Remote on an iPhone, and the Apple TV's own Control Center, show what is playing with its
  name and poster, and their play, pause, skip and scrub controls work the film.
- Downloads keep their seek-bar previews, so scrubbing a downloaded episode or film shows where
  it lands, with or without a connection (Melete 0.8 or later).
- Languages of their own for movies, shows and anime, under Settings → Languages: anime with
  Japanese audio and English subtitles, say, while everything else keeps yours (Melete 0.7 or
  later).

### Changed
- Skip intros, recaps and previews is kept by Melete for each person, as Play the next episode
  is, so it follows them to every device and the web. A device that had it on turns it on for
  each profile once.

### Fixed
- Search no longer lists requests for music, which Mneme doesn't play.
- Changing the order or genre of All Movies, All Shows or All Anime while titles are loading no
  longer mixes in titles from the old choice.
- Choosing Audio, Subtitles or Speed in the player moves focus into the list straight away, onto
  the choice in use; before, Menu had to be pressed to reach it.

## [1.0 build 15] - 2026-11-06

### Added
- Holding Select on a tile in Continue Watching, Next Up or New Episodes offers Go to Show (or
  Go to Movie), which opens the title instead of playing. A line under the title says so while
  such a tile has focus.

## [1.0 build 14] - 2026-11-05

### Added
- Styled subtitles, as anime releases carry, drawn as they were made: signs where they were put,
  in the video's own fonts, with karaoke, when the server serves them.
- Settings lists the libraries built into Mneme, with their licences.
- Trailers Melete downloads play in the hero, as trailers in a title's folder do.
- A film whose copy plays at 48 fps or more says so under About the File, and when the extra
  frames were most likely made up, that it may stutter.

### Changed
- Posters, backdrops, episode pictures, logos and people's pictures are sharp on a 4K television:
  each is fetched at the size it is drawn at, and the Top Shelf's pictures are drawn again.
- The hero's clip of a title starts where Melete chooses, without asking the server first.
- No clips or trailers play while the Apple TV is set to reduce motion.

### Fixed
- Going on to the next episode at the credits no longer skips straight past it to the one after.
- The seek bar keeps its size while scrubbing, instead of swelling into a large white bar over
  the controls.
- Swiping down on the remote moves to the buttons under the seek bar without scrubbing the film.

## [1.0 build 13] - 2026-11-03

### Fixed
- Subtitles drawn as pictures, as on most Blu-ray copies, show with "Melete converts surround
  sound" on: the film plays as it is for them, and switching to one mid-film carries on from the
  same place.
- Clips in the hero fill it, without black bars at the sides.

## [1.0 build 12] - 2026-11-02

Build 11 was never uploaded, so its changes are listed here too.

### Changed
- Mneme is now under the GNU General Public License, version 3 or later, as Melete is.
- Mneme is now the app for Melete. It signs in to a Melete server (Quick Connect, or a
  password) instead of Jellyfin, and everyone signs in again once.
- Artwork, AI search and requests come from Melete: nothing to set up on the Apple TV.
- Requests are Melete's own, from Search, and show how each is getting on as it downloads.
- The tabs run Home, Movies, Shows, Anime, My List, Requests, Search.
- The playback engine is AetherEngine 7.54.0.

### Added
- A Requests tab: every film and series you've asked for, by where it has got to, each opening
  its progress.
- Shows, Anime and Movies have their own rows from Melete, Because You Watched included, and
  Home gains New Episodes, Next in the Collection, Highly Rated and Watch Again, when the server
  has them.
- Your Melete profile picture on the profile button and on Who's Watching, when the server has
  profile pictures.
- Play says what it will do: "Resume S2:E4 · 23m left", "Play S3:E1", "Play Again", and From
  the Start beside Resume.
- A click on the remote's edge jumps ten seconds; a swipe scrubs over seek-bar previews; a tap
  brings up the controls.
- Skip Intro and Next Episode are buttons that take focus when they appear.
- A quality limit, chapters, playback speed, subtitle size, and resuming a few seconds early.
- Cast and crew with a page per person, extras, collections and file details on a title's page.
- Because You Watched on Home, sorting and genres on Shows, Anime and Movies, and a clip of the
  title in the hero and the spotlight on the home network, at full quality and with its sound.
- Find by Description on Search, when the server has AI on.
- Audio and subtitle languages kept by Melete, approving another device's Quick Connect code, and
  Who's Watching at launch.
- Home and My List follow changes made elsewhere as they happen, and the home is drawn at once
  from the copy kept on the device.
- An intro when the app opens, skipped by any press.
- Opening a title grows its tile into the page, title pages drift slowly, playback fades up from
  black, and loading shows Mneme's own mark.
- Pictures of the Muses in neon line on the sign-in screen, an empty My List, a failed load, a file
  that can't be played and a search with no matches, and in the Top Shelf.
- Drifting light behind "Who's Watching?".
- Pages sit on a night sky, with now and then a shooting star. It moves gently against the focus,
  and its colour follows the time of day.
- The screen takes the colour of the title you're on.
- Left alone on Home, Mneme shows the hero's titles full screen with their trailers.
- A title's page plays its trailer behind the header when it's sharp enough for the film (1080p,
  or as sharp as the film itself), otherwise a clip of the film, and the hero and spotlight drift
  slowly.
- The Top Shelf shows the hero's titles as a full-width carousel with muted trailer previews, each
  picture carrying the title's logo, details and overview.
- The hero plays the title's trailer when its folder has one, as Melete's hero trailers setting says.
- Tabs crossfade, and the home comes up out of the intro.
- Two-factor sign-in: an account with it on is asked for the authenticator's code.
- Featured for You and Melete's Because You Watched rows on Home, and More Like This on a title's page.
- "Melete converts surround sound" in Settings, for TrueHD and DTS soundtracks.
- Playing the next episode, and its countdown, follow your choice in Melete on every device.
- A request being copied home shows how far it has got.
- Each request has its own page: who decided, every step it has been through, Melete's latest word,
  and a series season by season. A waiting request can be taken back or changed, and a series can be
  asked for one season.

### Not yet back
- The iPhone and iPad app.

[Unreleased]: https://github.com/Virel0/Mneme/compare/v1.0-build.19...main
[1.0 build 19]: https://github.com/Virel0/Mneme/commits/v1.0-build.19
[1.0 build 18]: https://github.com/Virel0/Mneme/commits/v1.0-build.18
[1.0 build 17]: https://github.com/Virel0/Mneme/commits/v1.0-build.17
[1.0 build 16]: https://github.com/Virel0/Mneme/commits/v1.0-build.16
[1.0 build 15]: https://github.com/Virel0/Mneme/commits/v1.0-build.15
[1.0 build 14]: https://github.com/Virel0/Mneme/commits/v1.0-build.14
[1.0 build 13]: https://github.com/Virel0/Mneme/commits/v1.0-build.13
[1.0 build 12]: https://github.com/Virel0/Mneme/commits/v1.0-build.12
