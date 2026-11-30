# Game setup and game menu rework (October 25, 2026)

Mikey’s list after the October 18 game, done in one session.

## Game setup

- The fielders screens draw each fielder’s name at their spot (`FieldDrawing.fieldersAsNames`), with no numbered circles; an empty position shows its short name in a dashed outline. The catcher’s name used to fall off the bottom of the drawing.
- Tapping a position opens a full-height grid of every player (`PlayerGrid` in DesignSystem), so a pick needs no scrolling. The defense check during the game uses the same grid and drawing.
- Their lineup has no “names and numbers or numbers only” choice: it starts from every name on their saved roster (numbers typed in batting order only for a team with no saved names). Their rows have the non-runner switch. Both batting orders have New player.
- Their fielders get the same screen as ours (`FieldingStep(ours: false)`), starting from where they played against us last; the pitchers step is gone, since our pitcher is whoever is at pitcher on our fielders screen. An unknown throwing hand is set on the fielders screen.
- Skip, top right on every step but the review, starts the game with what is set so far.
- An announcer step follows our fielders when a hitter has no recorded name; Record opens the app’s name recorder (`PregameFlow(recordedNames:onRecordName:)`, wired in `PregameCover`). A player typed in on setup is saved to the team first.
- The “a late first pitch…” footer is gone. The defense check’s button says “Everyone’s in place” in the first inning.

## The game menu

Full screen, in five groups: Game details (and the time limit), Rosters, Manual adjustment (fix a play or a pitch, set outs and the rest, error with nobody moving), Music and PA (warm-up songs; every player’s walk-up song, warm-up songs and recorded name, the song length and switches), Exit game (pause and go home, end game, delete this game with “Do you really want to delete this game? All the data will be lost.”).

- Rosters (`LineupEditorPage`) opens the setup screens for both teams’ starting lineups. `GameSession.editStartingLineup` applies them: every batting and running reference in the recorded events follows the batting spot (`remappingBatters`), fielders follow by position, and the order’s length can change only before it comes around. Lineups was taken out of the Subs menu.
- The Box score button’s play-by-play no longer opens “Fix a play”; Manual adjustment opens it on the Plays tab with fixing on (`GameOverview(canFix:)`).

## Finished games

A finished game’s box score (Games list) has Resume, which takes back the end of the game and makes it the game in progress again (`AppModel.reopenGame`). For the Riptide game of October 18, called after three and a half innings with Riptide ahead 2–1: it counts in the season until resumed.

## Not done

- More than one game left unfinished at once: a resumed game must be ended before a new one starts.
- The in-game Rosters page edits the lineups at the first pitch; changes made during the game stay in Subs.

## Tests

All game-logic tests (`swift test`, with two new ones in `StartingLineupEditTests`), all screen tests and all ten whole-app simulator tests pass. The setup walkthrough now has eight screens.

## October 26 additions

- Names in both batting orders open a page to fix name, number and batting side (`PlayerEditSheet`), at setup and from Rosters. The old Rosters page (installed October 25) did nothing when a name was tapped.
- The soundboard: a speaker button beside the song button opens `SoundboardSheet`, a grid of the sounds listed in `team/soundboard.csv` (`SongLibrary.soundboard`, filled by the team loader). `StadiumAudioPlayer.playSound` plays one once from its start point, the way a warm-up song plays, so the next pitch fades it.
- The El Cajones game of October 25 was corrected from Mikey’s account: Chris and Darin declared non-runners; Aidan’s first-inning run for Chris recorded as a non-runner’s runner (the pinch runner and the two substitutions that undid it removed); Monroy (#28) pitching from the 4th with the starter (Mendoza) to catcher; Tyler pitching from two out in the 7th; the second Erick the app made on his re-entry merged with the first. Yered’s pinch run for Erick and Erick’s re-entry stay as substitutions. The game as scored is in `~/Dropbox/baseball/phone-backups/2026-10-26-101839/el-cajones-as-scored.json`.

## November 29 additions

From Mikey’s notes on the November 15 game against the Clairemont Swingers.

- Blaize, new that day, was added on the Rosters page in the 7th and put at pitcher there, which made him the starting pitcher in place of Gaven, so the app credited him with the first three innings and had nobody pitching in the 7th. Now, once the starter has thrown, someone else put at pitcher on Rosters comes in now: the starter keeps his innings and a pitching change goes at the end of the game (`GameSession.startingPitcherSwap`, `editStartingLineup(_:on:pitcherTakesOverNow:)`). Naming a starter who was unknown is a name and number edit on the same player, so it still covers the whole game.
- A new pitcher of ours brought in during an inning: the song button offers his warm-up song until his first pitch. It plays only when tapped.
- The pinch-hitter list includes fielders who have not batted, such as a pitcher who does not hit, marked with their position. Every player list (pinch hitter, pinch runner, runner for a non-runner, pitching change, add a hitter) shows everyone at once; the “Someone else” button that opened the rest is gone.
- On both batting order screens, players who are not batting open their name and number to fix, as hitters do. Our screen’s bench is now “Not batting” and lists fielders who do not bat with their position.
- The November 15 game was corrected: Gaven started at pitcher; Blaize took over from Erick to start the 7th (the “Erick leaves” change and Blaize’s second entry in the 8th removed); Gaven ran for Chris as the non-runner’s runner in the 8th; Yomono’s 3rd-inning out, called for batting out of turn, is a putout by the catcher; the Swingers’ “Jaimes #4” and “Hovey #17” merged with Diego Jaimes and Zack Hovey, in the game and the saved team, with their numbers also in `team/opponents.csv`. The game as scored is in `~/Dropbox/baseball/phone-backups/2026-11-29-160024-before-riptide-edits/clairemont-as-scored.json`.
- Box scores (app and website) no longer indent a hitter added to the bottom of the order as if he were a substitute: Jon, added 12th in the 5th, has his own line. `BoxScoreBuilder` treats an added spot’s first hitter as its starter.
