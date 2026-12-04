# Creator-uploaded asset curation — 2026-12-04 (INTERNAL PREVIEW)
Do not describe this as commercial-release approval. This source revision supports `game_media/` alongside the project or exported standalone EXE.

## Eight voice cues ready for sidecar placement
The optional player calls `_sidecar_audio()` for the exact file names:
- `customer_hi_a.ogg` = Alba MacKenna Casual Voice Lines, “Hi”
- `customer_hi_b.ogg` = Alba MacKenna Casual Voice Lines, “Hey there”
- `customer_hi_c.ogg` = Alba MacKenna Merchant, “Hi there”
- `customer_thanks_a.ogg` = Casual Voice Lines, “Thanks”
- `customer_thanks_b.ogg` = Casual Voice Lines, “Much appreciated”
- `customer_thanks_c.ogg` = Merchant, “Thank you”
- `customer_later.ogg` = Casual Voice Lines, “Maybe later”
- `customer_bye.ogg` = Merchant, “Take care, alright”

All clips were physically extracted from the uploaded archives, transcoded into mono Ogg Vorbis and placed in a downloadable, separate internal-playtest media ZIP. The chat-download ZIP is NOT itself committed to this GitHub repo, and this GitHub commit by itself does NOT add the recordings to the EXE. Source code now avoids playing female-performed recordings for male-appearance shopper models. English speaker-matched subtitle QA is still required.

## Fonts
- Atkinson Hyperlegible Next regular, actual OTF, installed as `game_media/fonts/atkinson_regular.otf`
- Inter regular TTF as `game_media/fonts/inter_regular.ttf`
- Each shipped with its original SIL OFL 1.1 license.
- An accessible font is not a substitute for UI-scale/contrast and actual screen-reader testing.

## Other uploaded assets reviewed
- `kenney_mini-characters.zip`: GLB models, CC0. Includes characters and some mobility-aid props. Selected candidate models were kept in the private preview package as references; not automatically spawned. Do not use a mobility-aid prop without correct character animation, consent-sensitive representation and clipping/collision QA.
- `kenney_voiceover-pack.zip`: CC0; arcade announcer cues do not fit normal store conversation. Three samples were set aside for future UX assessment rather than indiscriminately applied.
- `merchant_female.wav`: 48.35 seconds, first four utterances “Looking to buy something?”, “How can I help you?”, “Let's trade”, “Take a look around”, with repeated takes. Four short Ogg samples were cut and kept in development-only reference pending original license/ownership confirmation. NOT activated in player runtime or approved for public shipping.
- `legit_audio_-_the_shop_free_sfx_wav.zip`: exactly two continuous refrigerator drone recordings; they are not a pack of checkout/sale effects. Not enabled by default. Terms need checking before redistribution.
- Inter and Atkinson font ZIPs: reviewed and used for an optional sidecar font choice.

## Copyright and attribution
Alba MacKenna — Merchant and Casual Voice Lines, Creative Commons Attribution 4.0 (CC BY 4.0); https://freesound.org/people/Alba_Mac/ and https://opengameart.org/users/albamac . Edits: individual clips selected and transcoded to mono Ogg.
Kenney — Mini Characters and Voiceover Pack, CC0.
Inter Project Authors; Atkinson Hyperlegible Next Project Authors — SIL Open Font License 1.1.
The private media ZIP includes the original package notices. Proper end-user credits and installation packaging must be rechecked before any public release.

## Installation for an internal Windows playtest
1. Extract the private media ZIP next to the EXE so the paths are `Old Things, New Days.exe` and `game_media/audio/*.ogg` and `game_media/fonts/*.otf|*.ttf` (or use `game_media/` at Godot project root).
2. Keep the license text files with the media. Do not copy `development_reference/` into the player build.
3. Test female and male model voice matching, captions, missing-file fallback, voice slider/mute, optional OS read-aloud and save reload.
4. This is optional media: absent ZIP, game still works with existing defaults.

## Outstanding acceptance gates
No actual on-screen player observation has yet verified audio/character sync. Automated test passing is not a proof of accessibility or enjoyment. Test separately at 720p and 1080p with a first-time player, including listening and subtitles with no sound.
