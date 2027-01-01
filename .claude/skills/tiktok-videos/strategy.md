# What works on TikTok

The goal is to get past about 200 views without changing what the videos are: Benjie, Hazel, the Dock, the dry humour and the theme stay. What changes is how each one opens, when the joke lands, and whether anyone would send it to a friend.

The user makes these for fun. Bring the evidence, then let them choose.

## What the numbers say

From `data/`, read on 31 December 2026. It covers 33 organic posts of the Dock videos, up to 17 December 2026.

| | Normal post | Best 2: `crt`, `knock` | Target |
|---|---|---|---|
| Views | 221 | 251, 243 | past 300 |
| Still watching at 3 s | 41% | 62%, 61% | 55% |
| Still watching at 8 s | 24% | 44%, 42% | 35% |
| Watched to the end | 12% | 29%, 28% | 20% |
| Shares for each 1,000 views | 3 | 0, 0 | 10 |

- **The first 2 seconds lose half the viewers.** 52% are left at 2 s. After that the losses are slow.
- **The drop is too late for the only joke.** At 14 s, 19% are left. At 8 s it is 24%.
- **Holding viewers has not been enough on its own.** The third of posts that held the most at 3 s had a median of 225 views. The third that held the least had 214. The best 2 held half as many viewers again and still got about 250.
- **Almost nobody shares them.** 19 of the 33 posts had no shares, and that includes the best 2. So no video has yet both held viewers and been sent on. That is the gap to aim at. It is a guess that closing it brings views, but it is the largest thing not tried.
- **Posting more often is not the lever.** 3 a day got the same views each.

TikTok says watching to the end and sharing are among the things it looks at. It does not publish how much each one counts, or any view limit. Treat blog posts that give exact weights as guesses.

## The 3 tests

Every video passes these before it is built. They are in the order that saves the most work.

### 1. The send test

Finish this sentence: "Someone would send this to ___, and say ___."

- A good answer names a person and quotes them: "their partner, and say 'this is literally Milo'".
- "Cat people, because it's funny" is a fail. So is any answer that needs the viewer to know the account, the app or how it was made.
- The way in is something the viewer's own cat does. Keep the Mac as where it happens, not as what it is about.
- When an idea fails, look for the real cat habit inside it before you drop it. `knock` is a cat knocking things off a surface, and it happens to be a Dock.

### 2. The opening test

Judge the first 3 seconds as pictures, with no sound, before the rest is made. The steps are in the skill's 'Test the opening'.

What the best and worst openings had in common, from looking at the first 3 seconds of 10 videos:

| Held viewers | Lost them |
|---|---|
| One situation, clear at a glance: a cat and the thing he is doing | A picture to work out: an eye filling the screen (`catman`, 26%), a tilted close-up in a flash-forward (`timber`, 36%) |
| A line that leaves something open: "mate..." (`knock`, 61%), "his best friend lives on *another Mac*" (`typing`, 54%), "day 8 of *200 view jail*" (`blowup`, 51%) | A pun that is finished once you read it: "merry *catmas*" (33%), "having a *ball*" (33%), "a *ragdoll* now" (37%) |
| The same place for 2 seconds, with movement in it | 3 cuts in 2 seconds |

This is a pattern seen after the fact in a few videos, and there are exceptions: "my cat is going through a *phase*" is a pun and held 44%. Use it as the best guess so far.

- Frame 0 is mid-action and reads as a still, as TikTok uses it as the cover.
- His face is visible and large. The Dock is in the picture.
- One line, readable in half a second. Write for cat people, not developers.
- Do not open on a flash-forward, a title card or a picture nobody can name, unless it is the experiment.
- Hiding something is fine when the line says what is hidden. `wannasee` opens on a dark silhouette with "my cat got a *makeover*" and "wanna *see?*", and has the longest average watch of the 25 posts in Buffer: 12.7 s of 17.6 s.
- Puns can go in the post caption or later in the video.

### 3. The 8-second test

Someone who leaves at 8 seconds has seen a complete joke.

- The first payoff lands by 8 s, which is the start of bar 5 in the theme. The drop at 14 s tops it or turns it round.
- If the joke needs 14 seconds of setup, cut the setup, or start later in the story.
- Make the video as long as the joke. 12 to 16 seconds is fine. Cut the theme at a bar line and ask the user to listen to the join.
- The story can need longer. For `dinner`, 42.65 seconds, the user said "This video can be as long as it needs to be". Its best line comes at about 9.5 seconds and its chase after 12.5, so its stats will show what that costs. Until they are in, get to the first big laugh sooner.
- A long film, such as `planet`, is a choice the user can make for fun. Say what it costs: about 1 in 5 are left after 14 seconds.

## Run it as an experiment

One post is mostly luck: on 220 views, 2 posts must differ by about 2 seconds of average watch, or 9 points at 3 seconds, before it means anything. The 2 seconds is a cautious estimate for a 20-second video, as Buffer does not say how much viewers vary.

- **Test openings in pairs.** Make one video with 2 openings, and post them at least 2 days apart at the same time of day. Everything after the opening stays the same, so the opening explains the difference. Change the post caption too, as the user never re-uploads a video unedited.
- **Judge everything else in batches of 5.** Change one thing for the whole batch.
- **Write the guess down first**, in [experiments.md](experiments.md): what changes, what should happen, and what result would prove it wrong.
- **Read it after 3 days** with `tools/stats/report.py`. Then write down the result, and change this file if it settles something.
- Do not change a rule here because of one post.

## Reading the stats

- **Update them first.** Follow 'Update the Buffer stats' in `SCRAPING.md`, then run `tools/stats/report.py`. It compares each post with the account's normal.
- Buffer is the source for anything since 14 December 2026: views, likes, comments, shares and average watch time. It cannot say when viewers left.
- TikTok Studio's numbers, in `data/stats.csv` and `data/retention.csv`, can, but they stop on 18 December 2026. When a test needs the share still watching at 3 seconds, ask the user to read it from TikTok's analytics on their phone.
- Do not estimate numbers from a photo of a retention graph. That went wrong twice.
- Confirm which video the user means before comparing. "The first video" once meant the plain-background one, not the first Dock video.
- Under 100 views, a few people move every percentage a lot. Say so, and trust a change only when every measure moves the same way.
- A posted video cannot be replaced, but it can be reposted with a change. Each post gets about 200 views, mostly from the For You feed, so a repost reaches new viewers and is a fair retry.
- Never re-upload a video unedited. The user wants at least a slight change, such as a new hook, new first 2 seconds or a new post caption.
- Change one thing in a repost, so the stats can show whether it helped. Compare average watch time. Views do not show the difference.
- Buffer's average watch time reads lower than TikTok Studio's for the same post: 57% to 80% of it, on the 6 posts in both. It puts them in nearly the same order, so compare Buffer with Buffer and never with Studio.
- Divide the average watch by the video's length before comparing videos of different lengths. A shorter video gets a higher share more easily, so look at the seconds too.
- Views keep creeping up: 6 posts gained 4% to 15% between 18 and 31 December. Compare posts of about the same age.
- Remake a video whose opening lost viewers. Repost a video whose opening held them with a smaller change, such as a new post caption.

## Pace and sound

- In the first 2 seconds, put a sound on every movement and every line that appears. The user's view: the Dock video did better because it was "more flashy, more sound effects that are timed to the music".
- Movement does not mean cuts. In the first 2 seconds, keep the camera in one place and let him move.
- After the opening, cuts can carry the drama. For `dinner` the user said "The drama comes from the cuts", and asked for close-ups, a run, near misses and "almost getting there". For `broccoli` they disliked quick cuts between scenes, so cut within one burst of action and not to jump around the story.
- Play everything bigger than it is. The user: "everything needs to be presented as bigger and more spectacular than it is". Get that from size, light, cuts and sound, with 1 big thing in each shot, as crowded drawings went too far. Save the quiet for a punchline that follows something huge.
- The user chooses hooks. They found plain hooks boring, such as "I made a cat that lives on my Mac", and turned down "my desktop cat learned *yarn*" as a nerdy pun. Offer 3 that leave something open, and make at least one of them silly.

## On-screen text

Text that pops in and out fast is unreadable, and the user calls it inaccessible: "like a jump scare". A first cut of the `glowup` video had labels changing every half-beat and 3 labels in 1.5 seconds, on top of the on-screen line, and the user asked to cut it hard.

The problem was the text, not the pacing. The busy picture and sound under it, with a hit on most beats, were fine. Do not slow the whole video down to fix text.

- One on-screen line at a time, a few words, held 2 seconds or more.
- No small second line under an on-screen line unless it is the joke.
- No labels on the cat while an on-screen line is up. Show it with pictures instead, such as an arrow or the art itself.
- When in doubt, cut words rather than slow them down.

## Safe areas

TikTok draws its own buttons and text over every video. It publishes safe areas only for ads, and estimates for ordinary posts disagree, so `tools/video/sheet.sh` shows 2 limits on a 1080 by 1920 frame:

- red bands: covered on every post. The top 250px has the search bar, or the Following and For You tabs, the bottom 320px the username, post caption and sound, and the right 170px the like, comment and share buttons
- yellow outline: the clear area of TikTok's In-Feed ad layout. It leaves 240px at the top, which we draw at 260px to clear the search bar, 660px at the bottom and 120px on the left. Beside the buttons, below 840px, it leaves 300px on the right

**No on-screen line starts above 260px, whatever the shot.** In `dinner`, "don't do *the face*" was placed at 170px to clear his head, and the search bar covered it. The user saw it on the posted video on 1 January 2027. When a close-up leaves no room, make the cat smaller, move him down, or put the line under his face. Never move the line up.

The 250px and 170px were measured that day from the user's screenshot of a post on their phone. The app had also scaled the video to fill the screen, which cut about 50px off each side, so keep words at least 60px from the left edge.

Keep on-screen lines, the cat's face and the payoff inside the yellow outline. The Dock and the cat's feet can sit between the outline and the red, which a long post caption can cover. Nothing that matters goes under the red. When something important sits outside the outline, ask the user to check a draft in the TikTok app before posting.

## Loops

A video ends by leading into its own frame 0, in the picture and in the music. A viewer who lets it run into a second loop counts as a rewatch. The user likes the loops, so keep them unless the user drops the loop for a better ending. They have done that for several.

## Framing

- The voice is a maker showing what they made: "I made a cat that lives on my Mac". It is never an advert. No GitHub link, no "download it".
- The user will not appear on camera or speak in a video. They can be in the story: the cursor is their body, and the on-screen lines are their voice, dry and a bit tired, as in "mate, I can still see you". The cat never answers in words.
- End on a question that invites a comment, such as "which cat should be next?" or "what should it learn next?".
- When a viewer asks for something, make it and tag them in the post caption. A video reply pins their comment over the video as a sticker, which spoils a reveal, so post the video normally.

## The post caption and tags

The post caption goes out under the user's name, so load the `my-voice` skill before drafting it, if it is there, and show every draft.

- Dry and self-aware works, for example "My Dock has more cats than apps now."
- Deadpan beats a joke with a setup. For the dangle video the user turned down 3 rounds of self-deprecating one-liners as lame, then chose "35 frames and a double pendulum. For a desktop pet.": a plain fact about the work, then a flat line on how much it is for what it is.
- Write as someone whose cat really did this and now has to deal with it, such as "he bit the stylist but you can't argue with the results", rather than joking about the video.
- Do not claim the user composed the music, and do not credit anyone else either. The music video's on-screen lines say how the theme is built and leave out who made it. "Even the music's made in code" is true.
- In a reveal video, keep the answer out of the post caption and the tags.
- Start from these tags: `#cattok #orangecat #macos #indiedev`. Swap in `#8bit`, `#desktoppet`, `#chiptune` or a breed tag when they fit better.
- Use 5 tags at most, so adding one to a full set means dropping one. Consider `#8bit` for every video: the user asked for it when it was missing from the duel video's tags.
- Never use `#buildinpublic`. The user says it is not a tag people use.
- Use `#cattok` for cat videos. The user says `#catsoftiktok` is not the tag people use.
- Never use `#pixelart`. The user feels that tag belongs to artists, and art drawn by scripts can get a hostile reception there.
- The user writes "colour". Meme spellings, such as "orange cat behavior", stay as the meme spells them.

## Music on TikTok

Every video uses the same theme, so post with the original audio. All the videos then link to one sound page, which the user can rename to something like "Critters theme".

## Ideas not made yet

- A new behaviour as a "my desktop cat learned something" series. The ball of yarn is the first, made as the `yarn` video. Build the feature in the app first, then film it, and keep to what the app does: the yarn video's bats stay inside the app's limits, and its ball moves with the app's own physics.
- A Siamese that develops like a photo. Siamese kittens are born white, and the points darken from the coldest parts first. It can end on a loud yowl, the first meow in any video.
- "POV: you got a Siamese", or any breed: owners send these to friends.
- "3 weird things about" a breed, acted out, with the best one last.
- The art being drawn by the scripts, stage by stage, on the beat.
- Fake patch notes for each new cat: "known issue: will not stop meowing. won't fix".
- A tier list, such as "ranking my cats by chaos". People argue with rankings in the comments.
- Left or right: 2 coats side by side, and the comments vote for the next one.
- Real cat against pixel cat. The user's own cats are the models for the coats, but filming matching actions is hard. Make the pixel cat match whatever the real cat does on film.

Do not make 2 guessing games in a row. Copying a format straight away is what made the first Sphynx video feel like a clone.
