# Requirements.md for buddy player  
  
  
  
Below is a complete Markdown requirements document you can save as:  
  
```text  
REQUIREMENTS.md  
```  
  
```markdown  
# Accessible Cocomelon Player Requirements  
  
**Project name:** Accessible Cocomelon Player    
**Version:** 0.1    
**Date:** 2026-09-09    
**Status:** Draft    
**Platform:** iOS / iPadOS    
**Primary user:** 8-year-old child with cerebral palsy    
**Secondary users:** Caregivers / parents    
**Development level:** Personal-use prototype first    
  
---  
  
## 1. Product vision  
  
The goal is to create an iOS/iPadOS app that allows a child with cerebral palsy to watch approved Cocomelon videos and communicate simple choices without relying only on crying.  
  
The first major milestone is:  
  
> Swipe to move to the next video.  
  
The app should be calming, predictable, ad-free where possible, privacy-respecting, and accessible for a child who uses touch/swipe as his primary interaction method.  
  
Future phases may include caregiver voice control, cry detection prompts, and high-level synthesized narration using a local LLM.  
  
---  
  
## 2. Primary user profile  
  
### Child  
  
- Age: 8 years old  
- Diagnosis: Cerebral palsy  
- Communication: currently uses crying and swiping  
- Touch ability: can touch the screen  
- Switch/button use: not currently trained, but instinctively swipes  
- Primary desired action: move to next video  
- Primary interaction method: swipe  
- Needs:  
  - Large touch targets  
  - No precise motor requirements  
  - No time pressure  
  - Calm transitions  
  - Predictable behavior  
  - Accessible yes/no choices  
  - Reduced accidental activation  
  
### Caregiver  
  
- Controls the app when needed  
- Manages approved videos  
- Adjusts accessibility settings  
- Responds to prompts  
- Receives alerts if crying continues  
- Reviews narration content  
  
---  
  
## 3. Core problems to solve  
  
1. The child may become bored or upset while watching videos.  
2. He may not be able to verbally request a change.  
3. Crying is currently one of the main communication signals.  
4. Standard video apps are not optimized for his motor and communication needs.  
5. The caregiver needs a way to control content and respond to distress.  
6. Narration should be simple, calming, and high-level, not overwhelming.  
  
---  
  
## 4. Product principles  
  
1. **Communication before entertainment**    
   The app should give the child a simple way to request next, stop, yes, no, and help.  
  
2. **Swipe-first access**    
   Because the child already swipes instinctively, swipe is the primary child control method.  
  
3. **Crying is not the only control path**    
   The app should reduce reliance on crying by offering accessible choices.  
  
4. **Calm and predictable**    
   No flashing, sudden sounds, abrupt transitions, or unexpected pop-ups.  
  
5. **CP-safe touch design**    
   Large targets, forgiving gestures, accidental touch protection, and no precision requirements.  
  
6. **Caregiver in the loop**    
   Caregiver can override, adjust settings, review content, and receive alerts.  
  
7. **Privacy by default**    
   Child audio, video, and interaction data should remain on-device by default.  
  
8. **Ad-free experience where possible**    
   The child-facing experience should be ad-free. If embedded YouTube cannot meet this, the app should support local approved media.  
  
9. **Personal use first**    
   The initial version is for private family use, not public distribution.  
  
10. **Do no harm**    
   The app is not a medical device and must not be treated as an emergency responder.  
  
---  
  
## 5. Scope  
  
### 5.1 In scope for initial versions  
  
- iPad child-facing video player  
- Curated Cocomelon playlist  
- Swipe-to-next interaction  
- Large accessible UI  
- Caregiver settings  
- Parent gate  
- Local event logging  
- Simple yes/no prompt  
- Online YouTube playback if compliant and acceptable  
- Offline local media playback where legally available  
- High-level narration in later phase  
- Cry detection prompt in later phase  
- Caregiver voice or remote control in later phase  
  
### 5.2 Out of scope initially  
  
- Publishing to the App Store  
- Social features  
- Comments  
- Search  
- YouTube recommendation browsing  
- Live streaming beyond approved videos  
- Medical monitoring  
- Emergency detection  
- Automatic diagnosis of pain, distress, or illness  
- Complex shot-by-shot narration  
- Full hand gesture recognition in early MVP  
- Cloud upload of child audio/video by default  
  
---  
  
## 6. Phased delivery plan  
  
Priority order:  
  
1. **Phase 0:** Validation and technical de-risking  
2. **Phase 1:** Swipe-to-next player  
3. **Phase 2:** Deprecated / skipped for current prototype  
4. **Phase 3:** Voice control or caregiver remote  
5. **Phase 4:** Cry detection prompt and alert  
6. **Phase 5:** High-level narration using local LLM and synthesized voice  
  
---  
  
## 7. Assumptions  
  
These assumptions are used unless corrected:  
  
- ASSUME-01: The initial app is for personal family use only.  
- ASSUME-02: Child interaction data should stay on-device by default.  
- ASSUME-03: Crying should not automatically change the video in early versions.  
- ASSUME-04: If crying continues, the app should alert a caregiver.  
- ASSUME-05: Swipe is the primary child interaction method.  
- ASSUME-06: Narration should be high-level, not shot-by-shot.  
- ASSUME-07: Narration should use a synthesized voice.  
- ASSUME-08: Local LLM narration will be pre-processed and reviewed before use.  
- ASSUME-09: YouTube Premium does not automatically guarantee ad-free embedded playback in a custom app.  
- ASSUME-10: True offline playback requires local approved video files.  
- ASSUME-11: The child should always have a caregiver-available escalation path.  
  
---  
  
## 8. Constraints  
  
- CON-01: iOS apps cannot reliably control the official YouTube app.  
- CON-02: Embedded YouTube playback is subject to YouTube API Services Terms.  
- CON-03: YouTube Premium may not remove ads in embedded playback.  
- CON-04: YouTube Premium offline downloads are generally not accessible to third-party apps.  
- CON-05: Copyrighted Cocomelon content may not be downloaded or processed unless permitted.  
- CON-06: Continuous microphone/camera use may cause battery drain and heat.  
- CON-07: Cry detection is difficult while video audio is playing.  
- CON-08: Real-time video understanding on-device may be slow, hot, and unreliable.  
- CON-09: The app must not collect child data unnecessarily.  
- CON-10: The child interface must not depend on reading, small icons, or precise touch.  
  
---  
  
# 9. Functional requirements  
  
Priority labels:  
  
- **Must**: required for the relevant phase  
- **Should**: strongly recommended  
- **Could**: optional or future enhancement  
  
---  
  
## 9.1 Content source and playback  
  
### CONTENT-001 — Curated content only — Must  
  
The system shall play only caregiver-approved videos.  
  
The system shall not allow:  
  
- Search  
- Comments  
- Recommended videos  
- Channel browsing  
- Related-video browsing  
- External links  
- User-generated content browsing  
  
---  
  
### CONTENT-002 — Approved playlist — Must  
  
The system shall support a caregiver-managed playlist of approved video IDs or local media files.  
  
Playlist metadata may include:  
  
- Video ID  
- Title  
- Category  
- Favorite flag  
- Avoid flag  
- Duration  
- Source type: YouTube or local file  
- Narration availability  
  
---  
  
### CONTENT-003 — No child-visible search or recommendations — Must  
  
The child-facing interface shall not display search, comments, recommendations, or related video panels.  
  
---  
  
### CONTENT-004 — Full-screen playback — Must  
  
The child-facing player shall display approved video in full-screen mode with minimal UI.  
  
---  
  
### CONTENT-005 — Calm error handling — Must  
  
If a video cannot play, the system shall:  
  
- Show a calm caregiver-facing error  
- Not show technical errors to the child  
- Skip to the next approved video or stop, depending on configuration  
  
---  
  
### CONTENT-006 — Ad-free child experience — Must  
  
The child-facing playback experience shall be ad-free.  
  
If embedded YouTube playback cannot provide an ad-free experience, the system shall support an alternate approved content source, such as local licensed media.  
  
---  
  
### CONTENT-007 — YouTube Premium validation — Must  
  
Before relying on YouTube Premium, the project shall validate whether embedded YouTube playback is ad-free and acceptable in the target environment.  
  
Validation shall include:  
  
- Ads before video  
- Ads during video  
- End screens  
- Related videos  
- Sign-in requirements  
- Autoplay behavior  
- Player state events  
- Volume control  
- Full-screen behavior  
  
---  
  
### CONTENT-008 — Online and offline support — Should  
  
The system should support:  
  
- Online playback from approved YouTube content  
- Offline playback from approved local media files  
  
Offline playback shall only use media that the user has the right to store and play.  
  
---  
  
### CONTENT-009 — Content source abstraction — Should  
  
The system should use a content-source abstraction so that the player can support:  
  
- YouTube streaming  
- Local video files  
- Future licensed sources  
  
---  
  
### CONTENT-010 — No scraping or unauthorized downloads — Must  
  
The system shall not scrape, download, or extract YouTube media unless explicitly permitted by applicable rights and terms.  
  
---  
  
### CONTENT-011 — Categories — Could  
  
The system could support categories such as:  
  
- Favorites  
- Calm  
- Bedtime  
- Fun  
- Music  
- Learning  
  
---  
  
### CONTENT-012 — Avoid list — Should  
  
The system should allow caregivers to mark videos as avoided or unsuitable.  
  
---  
  
### CONTENT-013 — Recently played handling — Could  
  
The system could avoid repeating recently played videos unless repeat mode is enabled.  
  
---  
  
## 9.2 Playback behavior  
  
### PLAY-001 — Next video action — Must  
  
When a valid “next” action occurs, the system shall move to the next approved video in the active playlist.  
  
Valid “next” actions may include:  
  
- Child swipe  
- Child button  
- Caregiver voice command  
- Caregiver remote command  
- System prompt response  
  
---  
  
### PLAY-002 — Previous video — Should  
  
A caregiver-accessible action shall allow returning to the previous video.  
  
This action should not be exposed as a small child-facing control unless intentionally designed.  
  
---  
  
### PLAY-003 — Replay current video — Could  
  
The system could support replaying the current video.  
  
---  
  
### PLAY-004 — Stop / all done — Should  
  
The system shall provide a caregiver-accessible stop action.  
  
A child-accessible stop action should be added in Phase 2 if appropriate.  
  
---  
  
### PLAY-005 — End-of-video behavior — Must  
  
At the end of a video, the system shall use one of the following configurable behaviors:  
  
- Automatically play next video  
- Ask: “Do you want another video?”  
- Stop and show calm end screen  
- Replay current video  
- Wait for caregiver input  
  
Default recommendation:  
  
- Auto-next initially for continuous watching  
- Optional prompt after communication features are added  
  
---  
  
### PLAY-006 — Transition style — Should  
  
The system should support calm transitions, including:  
  
- Audio fade-out  
- Audio fade-in  
- Visual fade  
- Optional short “Next” indicator  
- Optional countdown  
  
---  
  
### PLAY-007 — No abrupt surprises — Must  
  
The system shall avoid abrupt visual or audio changes where possible.  
  
---  
  
### PLAY-008 — Volume safety — Must  
  
The system shall support volume limiting or caregiver-configurable maximum volume.  
  
---  
  
### PLAY-009 — Volume ramp — Should  
  
Volume changes should be gradual rather than abrupt.  
  
---  
  
### PLAY-010 — Prevent accidental scrubbing — Must  
  
The child shall not be able to accidentally scrub, seek, or open small player controls.  
  
---  
  
### PLAY-011 — Screen awake — Should  
  
The app should keep the screen awake during active playback.  
  
---  
  
### PLAY-012 — Orientation lock — Should  
  
The app should support orientation lock, defaulting to the orientation most suitable for the child’s setup.  
  
---  
  
## 9.3 Swipe / touch accessibility  
  
### SWIPE-001 — Primary child control — Must  
  
The primary child control in Phase 1 shall be swipe.  
  
Default behavior:  
  
> Swipe on the video area moves to the next approved video.  
  
---  
  
### SWIPE-002 — Swipe area — Must  
  
The default swipe area shall be large and forgiving.  
  
Recommended default:  
  
- Full video area  
- Or bottom 70% of screen  
- Configurable by caregiver  
  
---  
  
### SWIPE-003 — Swipe direction — Must  
  
The system shall support configurable swipe direction.  
  
Default:  
  
- Swipe up, down, left, or right = next  
  
Optional later:  
  
- Swipe up = next  
- Swipe down = stop  
- Direction-specific choices  
  
---  
  
### SWIPE-004 — Minimum swipe distance — Must  
  
The system shall support configurable minimum swipe distance.  
  
Default:  
  
```text  
Minimum swipe distance: 80 points  
Range: 40–300 points  
```  
  
---  
  
### SWIPE-005 — Swipe duration — Must  
  
The system shall support slow swipes.  
  
Default:  
  
```text  
Maximum swipe duration: 4 seconds  
Range: 1–6 seconds  
```  
  
---  
  
### SWIPE-006 — Velocity tolerance — Should  
  
The system should not require high swipe velocity.  
  
Distance and duration should be primary validation factors.  
  
---  
  
### SWIPE-007 — Accidental touch protection — Must  
  
The system shall reduce accidental activation caused by:  
  
- Resting hand  
- Palm touch  
- Multi-touch  
- Jitter  
- Small unintended movements  
- Repeated involuntary swipes  
  
---  
  
### SWIPE-008 — Cooldown — Must  
  
The system shall support a cooldown after a successful swipe.  
  
Default:  
  
```text  
Cooldown: 2 seconds  
Range: 0–10 seconds  
```  
  
---  
  
### SWIPE-009 — Multi-touch handling — Must  
  
The system shall handle multi-touch safely.  
  
Default:  
  
- Track first relevant touch  
- Ignore additional touches  
- Ignore palm-like multi-touch  
- Optional setting to require single-finger swipe  
  
---  
  
### SWIPE-010 — Whole-hand swipe support — Should  
  
The system should accept swipes made with:  
  
- One finger  
- Multiple fingers  
- Whole hand  
- Side of hand  
- Fist-like movement  
  
if the movement displacement meets the configured threshold.  
  
---  
  
### SWIPE-011 — No precision targeting — Must  
  
Swipe activation shall not require precise targeting, small buttons, or exact gesture paths.  
  
---  
  
### SWIPE-012 — Visual swipe feedback — Should  
  
The system should provide optional gentle visual feedback when a swipe is recognized.  
  
Examples:  
  
- Arrow  
- “Next” label  
- Soft highlight  
- Brief progress indicator  
  
---  
  
### SWIPE-013 — Audio swipe feedback — Could  
  
The system could provide optional audio feedback.  
  
Examples:  
  
- Soft chime  
- “Next”  
- “Changing video”  
  
Audio feedback shall be disableable.  
  
---  
  
### SWIPE-014 — Swipe during prompts — Should  
  
During yes/no prompts, swipe behavior shall be configurable.  
  
Possible modes:  
  
1. Any swipe = yes  
2. Swipe right = yes, swipe left = no  
3. Swipe toward selected zone  
4. Swipe disabled during prompt; touch only  
5. Caregiver answers only  
  
Default recommendation:  
  
- For simple “Do you want another video?” prompt:  
  - Any swipe within timeout = yes  
  - No swipe = no or resume depending on setting  
  
---  
  
### SWIPE-015 — Swipe logging — Must  
  
The system shall log swipe events locally for tuning.  
  
Logged data may include:  
  
- Timestamp  
- Direction  
- Distance  
- Duration  
- Accepted or ignored  
- Resulting action  
  
No audio or video recordings shall be stored.  
  
---  
  
### SWIPE-016 — Swipe calibration mode — Should  
  
The system should provide a caregiver-facing debug/calibration screen showing:  
  
- Last swipe direction  
- Distance  
- Duration  
- Accepted/rejected reason  
- Cooldown state  
- Current swipe settings  
  
---  
  
## 9.4 Cerebral palsy accessibility requirements  
  
### ACCESS-001 — Large touch targets — Must  
  
Any child-facing button shall be very large.  
  
Recommended minimum:  
  
- Height: 120–200 points  
- Full-width where possible  
- No small icons or tiny controls  
  
---  
  
### ACCESS-002 — Fixed UI positions — Must  
  
Child-facing controls shall remain in fixed, predictable positions.  
  
The system shall not use moving buttons or controls that unexpectedly appear/disappear.  
  
---  
  
### ACCESS-003 — No time pressure — Must  
  
The child shall not be required to respond within a short, stressful time window.  
  
Prompts may timeout, but timeout behavior shall be calm and configurable.  
  
---  
  
### ACCESS-004 — Optional hold-to-activate — Could  
  
If buttons are used, the system could support tap-and-hold activation with configurable duration.  
  
Default hold duration recommendation:  
  
```text  
0.3–1.0 seconds  
```  
  
---  
  
### ACCESS-005 — Palm rejection — Should  
  
The system should ignore resting hands or large accidental contact when appropriate.  
  
---  
  
### ACCESS-006 — One-hand use — Must  
  
The interface shall be usable with one hand or one side of the screen.  
  
---  
  
### ACCESS-007 — Preferred side placement — Should  
  
Caregiver should be able to place major controls on:  
  
- Left  
- Right  
- Center  
- Bottom  
  
---  
  
### ACCESS-008 — No flashing — Must  
  
The UI shall avoid flashing, strobing, or rapidly blinking elements.  
  
---  
  
### ACCESS-009 — Reduced motion — Should  
  
The app should respect reduced-motion preferences where possible.  
  
---  
  
### ACCESS-010 — Simple visual design — Must  
  
The child UI shall use:  
  
- High contrast  
- Simple icons or thumbnails  
- Minimal text  
- Calm colors  
- Large symbols  
- Clear cause-effect feedback  
  
---  
  
### ACCESS-011 — No text-only reliance — Must  
  
The child interface shall not require reading.  
  
---  
  
### ACCESS-012 — Switch compatibility future — Could  
  
The architecture should allow future support for:  
  
- Single switch  
- Two-switch scanning  
- Bluetooth switch  
- iOS Switch Control compatibility  
  
---  
  
## 9.5 Communication and choice  
  
### COMM-001 — Basic choice board — Should  
  
The system shall support a simple choice interface with large options.  
  
Initial options:  
  
- Yes  
- No  
  
Later options:  
  
- Next  
- Stay  
- Stop  
- Again  
- Help  
  
---  
  
### COMM-002 — Yes/No prompt — Should  
  
The system shall be able to ask:  
  
> “Do you want another video?”  
  
The prompt may be presented:  
  
- At the end of a video  
- After possible crying  
- When caregiver initiates it  
- After a period of inactivity, if configured  
  
---  
  
### COMM-003 — Prompt display — Should  
  
The yes/no prompt shall use large visual targets.  
  
Example:  
  
```text  
----------------------------------------  
|                                      |  
|                YES                   |  
|                                      |  
----------------------------------------  
|                                      |  
|                NO                    |  
|                                      |  
----------------------------------------  
```  
  
Each target should include:  
  
- Symbol or icon  
- Word label  
- Audio support  
  
---  
  
### COMM-004 — Response methods — Should  
  
The system should support one or more response methods:  
  
- Touch  
- Swipe  
- Caregiver voice  
- Caregiver remote  
- Switch access, future  
  
---  
  
### COMM-005 — Timeout behavior — Must  
  
If no response is received within the configured timeout, the system shall use a calm default behavior.  
  
Options:  
  
- Resume video  
- Stop  
- Ask caregiver  
- Repeat prompt once  
- Wait  
  
Default recommendation:  
  
```text  
Resume video gently and continue monitoring.  
```  
  
---  
  
### COMM-006 — Stop / all done — Should  
  
The system shall provide an accessible way to stop playback.  
  
Possible implementations:  
  
- Large Stop button  
- Swipe down  
- Caregiver remote  
- Caregiver voice  
  
---  
  
### COMM-007 — Help / caregiver alert — Could  
  
The system could provide a Help option that alerts a caregiver.  
  
This is especially important if the app is used while the caregiver is nearby but not directly facing the screen.  
  
---  
  
### COMM-008 — Do not require crying — Must  
  
The system shall not require crying as the only way to request a change.  
  
---  
  
## 9.6 Caregiver controls  
  
### CARE-001 — Parent gate — Must  
  
Settings and exit functions shall be hidden behind a parent gate.  
  
Examples:  
  
- Long press  
- PIN  
- Math question  
- Face ID / Touch ID  
  
---  
  
### CARE-002 — Playlist management — Must  
  
The caregiver shall be able to manage approved videos.  
  
Actions:  
  
- Add video  
- Remove video  
- Reorder videos  
- Mark favorite  
- Mark avoided  
- Assign category  
- Enable/disable narration  
  
---  
  
### CARE-003 — Sensitivity settings — Must  
  
The caregiver shall be able to adjust:  
  
- Swipe distance  
- Swipe duration  
- Swipe cooldown  
- Swipe direction mode  
- Visual feedback  
- Audio feedback  
- Prompt timeout  
- End-of-video behavior  
  
---  
  
### CARE-004 — Remote control — Could  
  
The system could provide a caregiver remote control app on iPhone or another device.  
  
Remote functions may include:  
  
- Next  
- Previous  
- Pause  
- Play  
- Stop  
- Replay  
- Volume  
- Prompt yes/no  
- Change playlist  
- Alert response  
  
---  
  
### CARE-005 — Local logs — Must  
  
The system shall maintain local logs for troubleshooting and tuning.  
  
Logs shall not include:  
  
- Child audio recordings  
- Camera recordings  
- Personal identifiers  
- Cloud-uploaded behavioral profiles  
  
---  
  
### CARE-006 — Export logs — Could  
  
The system could allow caregivers to export anonymized local logs for personal review or therapy consultation.  
  
---  
  
## 9.7 Voice control  
  
Voice control is intended primarily for the caregiver in early versions.  
  
### VOICE-001 — Optional feature — Should  
  
Voice control shall be optional and disabled by default until configured.  
  
---  
  
### VOICE-002 — Caregiver voice commands — Should  

The system should support one caregiver command:  

```text  
“Next video”  
```  
  
---  
  
### VOICE-003 — Recommended default phrase — Should  
  
Required Phase 3 phrase:  

```text  
“Next video”  
```  
  
---  
  
### VOICE-004 — Wake word — Could  
  
The system could require a wake word to reduce false triggers.  
  
Future example:  
  
```text  
“Hey Buddy, next”  
```  
  
---  
  
### VOICE-005 — Duck video audio — Should  
  
When listening for voice commands, the system should reduce video volume temporarily.  
  
---  
  
### VOICE-006 — Confidence threshold — Must  
  
The system shall only act on voice commands above a configurable confidence threshold.  
  
---  
  
### VOICE-007 — Voice cooldown — Should  
  
The system should enforce a cooldown after a recognized voice command.  
  
Default recommendation:  
  
```text  
3 seconds  
```  
  
---  
  
### VOICE-008 — On-device preference — Should  
  
The system should prefer on-device speech recognition where practical.  
  
Cloud speech recognition shall require explicit caregiver opt-in.  
  
---  
  
### VOICE-009 — No child speech requirement — Must  
  
The system shall not require the child to speak.  

All other voice commands, including Stop, Pause, Play, Yes, No, Again, All done, and Help, are deferred beyond Phase 3.
  
---  
  
## 9.8 Cry detection  
  
Cry detection is a later phase and should not automatically change the video by default.  
  
### CRY-001 — Optional and disabled by default — Must  
  
Cry detection shall be optional and disabled by default until calibrated and enabled by a caregiver.  
  
---  
  
### CRY-002 — On-device processing — Must  
  
Cry detection shall process audio locally on-device.  
  
Child crying audio shall not be uploaded by default.  
  
---  
  
### CRY-003 — Sustained cry threshold — Must  
  
The system should require cry-like audio for a configurable minimum duration before triggering.  
  
Default recommendation:  
  
```text  
Minimum cry duration: 3 seconds  
Range: 2–10 seconds  
```  
  
---  
  
### CRY-004 — No automatic video change by default — Must  
  
When possible crying is detected, the system shall not automatically change the video unless explicitly configured by the caregiver.  
  
Default behavior:  
  
```text  
Pause or duck video and ask:  
“Do you want another video?”  
```  
  
---  
  
### CRY-005 — Prompt after cry detection — Should  
  
When cry detection triggers, the system should:  
  
1. Pause or reduce video volume  
2. Show calm visual prompt  
3. Ask: “Do you want another video?”  
4. Wait for response  
5. Use configured default if no response  
  
---  
  
### CRY-006 — Response options — Should  
  
Responses may include:  
  
- Swipe  
- Touch Yes/No  
- Caregiver voice  
- Caregiver remote  
- Switch access, future  
  
---  
  
### CRY-007 — Persistent crying alert — Should  
  
If crying continues after the prompt, or if no response is received, the system should alert a caregiver.  
  
Recommended default:  
  
```text  
Alert if crying continues for 20–30 seconds after prompt.  
```  
  
---  
  
### CRY-008 — Alert methods — Could  
  
Possible alert methods:  
  
- Visual indicator on iPad  
- Sound  
- Local network notification  
- iPhone notification  
- Apple Watch notification  
- Caregiver remote alert  
  
---  
  
### CRY-009 — Not an emergency system — Must  
  
The app shall not claim to detect medical emergencies, pain, seizures, or distress with clinical accuracy.  
  
It shall be described as an assistive prompt only.  
  
---  
  
### CRY-010 — Calibration mode — Could  
  
The system could allow caregivers to label events:  
  
- True cry  
- False trigger  
- Video audio  
- Speech  
- Laughter  
- Other  
  
This may help tune thresholds.  
  
---  
  
## 9.9 Narration  
  
Narration should be high-level, calm, and simple.  
  
Target style:  
  
> “Dog went up the hill.”  
  
Not:  
  
> Long shot-by-shot explanation.  
  
---  
  
### NARR-001 — Narration modes — Should  
  
The system should support narration modes:  
  
- Off  
- Intro only  
- Major events only  
- Storytelling mode  
- Bedtime mode  
  
Default:  
  
```text  
Off  
```  
  
---  
  
### NARR-002 — High-level narration — Must  
  
Narration shall describe major events only.  
  
It shall not provide rapid shot-by-shot commentary unless explicitly enabled later.  
  
---  
  
### NARR-003 — Cue frequency — Should  
  
Recommended cue frequency:  
  
```text  
Maximum 1–2 cues per minute  
Minimum gap between cues: 10 seconds  
```  
  
For bedtime:  
  
```text  
Maximum 0.5–1 cue per minute  
Longer pauses  
Slower speech  
```  
  
---  
  
### NARR-004 — Maximum cue length — Must  
  
Each narration cue should be short.  
  
Default:  
  
```text  
Maximum words per cue: 8  
Maximum sentence count: 1  
```  
  
---  
  
### NARR-005 — Simple language — Must  
  
Narration shall use:  
  
- Simple vocabulary  
- Present tense  
- Concrete nouns  
- Simple verbs  
- Calm tone  
  
Good example:  
  
```text  
“The dog goes up.”  
```  
  
Avoid:  
  
```text  
“The excited dog quickly ascends the hill because he sees something interesting.”  
```  
  
---  
  
### NARR-006 — No song lyrics — Should  
  
Narration should avoid reproducing song lyrics.  
  
It should describe scenes instead.  
  
---  
  
### NARR-007 — No unanswered questions — Should  
  
Narration should avoid asking questions unless the child has an accessible way to answer.  
  
Avoid:  
  
```text  
“Can you see the dog?”  
```  
  
Prefer:  
  
```text  
“Look, a dog.”  
```  
  
---  
  
### NARR-008 — Timestamped cues — Must  
  
Narration shall be stored as timestamped cues.  
  
Example:  
  
```json  
{  
  "videoId": "abc123",  
  "cues": [  
    {  
      "start": 4.0,  
      "end": 10.0,  
      "text": "Look, a yellow bus.",  
      "audioFile": "abc123/cue_001.m4a",  
      "approved": true  
    }  
  ]  
}  
```  
  
---  
  
### NARR-009 — Audio ducking — Must  
  
When narration plays, the system shall reduce video volume.  
  
Recommended behavior:  
  
```text  
Video volume during narration: 15–25%  
Narration volume: configurable  
Restore video volume smoothly after narration  
```  
  
---  
  
### NARR-010 — Pre-generated narration audio — Should  
  
The system should use pre-generated narration audio files instead of real-time speech synthesis where possible.  
  
---  
  
### NARR-011 — Synthesized voice — Must  
  
Narration may use a synthesized voice.  
  
Voice options:  
  
- Built-in iOS voice  
- Local TTS  
- Cloud neural TTS  
- Hybrid recorded + synthesized voice  
  
If cloud TTS is used, it shall require explicit caregiver consent.  
  
---  
  
### NARR-012 — Voice style — Should  
  
The narration voice should be:  
  
- Calm  
- Warm  
- Slightly slower than normal speech  
- Child-friendly  
- Age-respectful  
  
---  
  
### NARR-013 — Caregiver review — Must  
  
AI-generated narration shall be reviewed by a caregiver before being used in the child-facing experience, at least during initial versions.  
  
---  
  
### NARR-014 — Narration editing — Should  
  
Caregivers should be able to:  
  
- Approve cue  
- Edit cue text  
- Delete cue  
- Change cue timing  
- Re-generate audio  
- Mark cue as unsuitable  
  
---  
  
### NARR-015 — Local LLM preprocessing — Should  
  
Narration generation should be performed as an offline or local preprocessing step, not as a live process during child viewing.  
  
---  
  
### NARR-016 — No live narration in MVP — Must  
  
The MVP shall not require live local LLM narration.  
  
Live narration may be explored later if performance and reliability are acceptable.  
  
---  
  
## 9.10 Local LLM narration pipeline  
  
### LLM-001 — Local processing preferred — Should  
  
The local LLM should process videos locally or on a trusted local machine.  
  
---  
  
### LLM-002 — Approved media only — Must  
  
The LLM pipeline shall only process media that the user has the right to use.  
  
---  
  
### LLM-003 — Frame or scene extraction — Should  
  
The pipeline should extract:  
  
- Fixed-interval frames  
- Scene-change frames  
- Shot-change frames  
- Keyframes near major motion or visual changes  
  
The pipeline does not need every frame.  
  
---  
  
### LLM-004 — Major event selection — Must  
  
The LLM pipeline shall identify major events rather than every visual change.  
  
---  
  
### LLM-005 — Structured output — Must  
  
The LLM pipeline shall output structured JSON.  
  
Required fields:  
  
```json  
{  
  "start": 0.0,  
  "end": 0.0,  
  "text": "",  
  "confidence": 0.0,  
  "needsReview": false  
}  
```  
  
---  
  
### LLM-006 — Uncertainty flag — Should  
  
If the LLM is unsure, it should mark the cue as:  
  
```json  
"needsReview": true  
```  
  
---  
  
### LLM-007 — Content safety filter — Should  
  
The pipeline should filter or flag:  
  
- Scary language  
- Violence  
- Medical terms  
- Distress themes  
- Inappropriate content  
- Hallucinated events  
- Copyrighted lyric repetition  
  
---  
  
### LLM-008 — Human review workflow — Must  
  
The system shall provide a way for caregivers to review generated narration before use.  
  
---  
  
### LLM-009 — Import narration package — Should  
  
The iPad app should import narration packages containing:  
  
- JSON cue file  
- Pre-generated audio files  
- Video identifier  
- Optional metadata  
  
---  
  
### LLM-010 — No automatic unreviewed playback — Must  
  
Unreviewed AI-generated narration shall not be played automatically in the child-facing experience during initial versions.  
  
---  
  
# 10. Non-functional requirements  
  
## 10.1 Privacy  
  
### PRIV-001 — Child data on-device — Must  
  
Child interaction data shall remain on-device by default.  
  
---  
  
### PRIV-002 — No child audio upload — Must  
  
The system shall not upload child crying, voice, or ambient audio by default.  
  
---  
  
### PRIV-003 — No camera recording — Must  
  
The system shall not record or store camera video by default.  
  
---  
  
### PRIV-004 — No biometric storage by default — Must  
  
The system shall not store biometric profiles unless explicitly required, consented to, and securely protected.  
  
---  
  
### PRIV-005 — No third-party analytics — Must  
  
The app shall not include third-party analytics or advertising SDKs.  
  
---  
  
### PRIV-006 — Adult voice consent — Must  
  
If caregiver voice samples are used for synthesized voice creation, the system shall obtain explicit consent from the adult voice owner.  
  
---  
  
### PRIV-007 — Cloud services opt-in — Must  
  
Cloud services shall be opt-in and limited to explicitly approved functions.  
  
Examples:  
  
- Cloud TTS for adult voice  
- Cloud speech recognition for caregiver commands  
  
Child data shall not be sent to cloud services by default.  
  
---  
  
### PRIV-008 — Local logs only — Must  
  
Logs shall be stored locally by default.  
  
---  
  
## 10.2 Safety  
  
### SAFETY-001 — Not a medical device — Must  
  
The app shall not claim to diagnose, treat, monitor, or prevent medical conditions.  
  
---  
  
### SAFETY-002 — Caregiver escalation — Should  
  
If persistent distress is detected, the system should alert a caregiver.  
  
---  
  
### SAFETY-003 — No sole responder — Must  
  
The app shall not be the only responder to crying or distress.  
  
---  
  
### SAFETY-004 — Safe volume — Must  
  
The app shall support safe volume limits.  
  
---  
  
### SAFETY-005 — No startling feedback — Must  
  
The app shall avoid sudden loud sounds or startling animations.  
  
---  
  
### SAFETY-006 — Supervision recommendation — Should  
  
Documentation should recommend appropriate caregiver supervision, especially for children with complex medical or communication needs.  
  
---  
  
## 10.3 Accessibility  
  
### A11Y-001 — Large targets — Must  
  
All child-facing controls shall be large and forgiving.  
  
---  
  
### A11Y-002 — No precision gestures — Must  
  
The child interface shall not require pinch, precise tap, double-tap, or small-target gestures.  
  
---  
  
### A11Y-003 — Audio plus visual support — Should  
  
Important choices should support both audio and visual presentation.  
  
---  
  
### A11Y-004 — High contrast — Should  
  
The UI should support high-contrast visuals.  
  
---  
  
### A11Y-005 — Reduced motion — Should  
  
The UI should minimize unnecessary motion.  
  
---  
  
### A11Y-006 — Parent settings accessibility — Should  
  
Parent settings should support standard iOS accessibility features, including VoiceOver and Dynamic Type where practical.  
  
---  
  
## 10.4 Performance  
  
### PERF-001 — Swipe response latency — Should  
  
Swipe-to-next response should occur within:  
  
```text  
Target: 1 second  
Maximum acceptable: 2 seconds  
```  
  
---  
  
### PERF-002 — Stable UI — Must  
  
The child-facing UI shall remain responsive during normal playback.  
  
---  
  
### PERF-003 — Battery and heat — Must  
  
The app shall avoid excessive battery drain and heat.  
  
Continuous camera or microphone use shall be disabled unless specifically enabled.  
  
---  
  
### PERF-004 — Graceful degradation — Should  
  
If performance becomes poor, the app should disable optional features such as:  
  
- Voice listening  
- Cry detection  
- Gesture detection  
- Live narration  
  
---  
  
## 10.5 Reliability  
  
### REL-001 — Recover from video failure — Must  
  
If a video fails, the app shall recover calmly and continue with approved content.  
  
---  
  
### REL-002 — Resume state — Could  
  
The app could remember:  
  
- Last playlist  
- Last volume  
- Last playback position, where appropriate  
- Preferred settings  
  
---  
  
### REL-003 — Offline settings — Must  
  
Settings shall be stored locally and remain available offline.  
  
---  
  
## 10.6 Legal and distribution  
  
### LEGAL-001 — YouTube API compliance — Must  
  
If YouTube is used, the system shall comply with YouTube API Services Terms.  
  
---  
  
### LEGAL-002 — Copyright compliance — Must  
  
The system shall not download, store, process, or distribute copyrighted content unless permitted.  
  
---  
  
### LEGAL-003 — Personal use first — Must  
  
The initial version is intended for private personal use.  
  
---  
  
### LEGAL-004 — Future publishing requirements — Should  
  
If the app is later published, the project should address:  
  
- COPPA  
- GDPR-K  
- App Store Kids Category rules  
- Privacy labels  
- Biometric privacy laws  
- Voice cloning consent  
- Copyright/trademark concerns  
- Accessibility requirements  
  
---  
  
# 11. Technical requirements  
  
## 11.1 App platform  
  
### TECH-001 — Native iOS app — Must  
  
The app shall be built as a native iOS/iPadOS app.  
  
Recommended stack:  
  
- Swift  
- SwiftUI or UIKit  
- AVFoundation  
- WKWebView for YouTube embedded playback  
- Core ML / SoundAnalysis later  
- Speech framework later  
- Vision framework later, if gesture is added  
  
---  
  
### TECH-002 — iPad-first — Must  
  
The initial target device is iPad.  
  
---  
  
### TECH-003 — Guided Access compatibility — Should  
  
The app should work well with iOS Guided Access or single-app modes.  
  
---  
  
## 11.2 Player architecture  
  
### TECH-004 — YouTube IFrame Player API — Should  
  
If YouTube is used, the app should use the YouTube IFrame Player API inside a controlled WKWebView.  
  
---  
  
### TECH-005 — Native swipe overlay — Must  
  
A native overlay shall capture swipe gestures for the child-facing experience.  
  
---  
  
### TECH-006 — JavaScript bridge — Should  
  
The native layer should communicate with the embedded player through a JavaScript bridge.  
  
Required player events/messages may include:  
  
- Ready  
- Playing  
- Paused  
- Ended  
- Error  
- Current time  
- Playlist index  
- Next video  
- Previous video  
- Set volume  
  
---  
  
### TECH-007 — Disable unwanted web gestures — Must  
  
The WKWebView should disable unwanted scrolling, zooming, and text selection.  
  
---  
  
### TECH-008 — Audio session management — Must  
  
The app shall manage iOS audio sessions for:  
  
- Video playback  
- Prompt audio  
- Narration audio  
- Voice listening, if enabled  
- Cry detection, if enabled  
  
---  
  
### TECH-009 — Interruption handling — Must  
  
The app shall handle interruptions gracefully, including:  
  
- Incoming calls  
- System alerts  
- Audio route changes  
- Low power conditions  
  
---  
  
## 11.3 Content source architecture  
  
### TECH-010 — Content source protocol — Should  
  
The app should support a content-source protocol.  
  
Example:  
  
```swift  
protocol VideoSource {  
    func loadPlaylist(_ playlist: Playlist) async throws  
    func play()  
    func pause()  
    func next()  
    func previous()  
    func seek(to seconds: Double)  
    func setVolume(_ volume: Double)  
}  
```  
  
Implementations:  
  
- YouTubeVideoSource  
- LocalVideoSource  
  
---  
  
## 11.4 Settings and data  
  
### TECH-011 — Local persistence — Must  
  
Settings, playlists, logs, and narration metadata shall be stored locally.  
  
Recommended options:  
  
- SwiftData  
- Core Data  
- JSON files for simple configurations  
  
---  
  
### TECH-012 — No cloud account required — Must  
  
The child-facing app shall not require a child account.  
  
---  
  
### TECH-013 — Secure credentials — Must  
  
Any API keys or service credentials shall be stored securely.  
  
---  
  
# 12. Data model  
  
## 12.1 Video item  
  
```json  
{  
  "id": "video_id",  
  "title": "Bus Song",  
  "source": "youtube",  
  "localFile": null,  
  "category": "fun",  
  "favorite": true,  
  "avoid": false,  
  "durationSeconds": 150,  
  "narrationAvailable": false  
}  
```  
  
## 12.2 Playlist  
  
```json  
{  
  "id": "playlist_default",  
  "name": "Favorites",  
  "videoIds": [  
    "video_id_1",  
    "video_id_2",  
    "video_id_3"  
  ]  
}  
```  
  
## 12.3 Swipe settings  
  
```json  
{  
  "enabled": true,  
  "directionMode": "horizontalAny",  
  "minimumDistancePoints": 80,  
  "maximumDurationSeconds": 4,  
  "cooldownSeconds": 2,  
  "ignoreMultitouch": true,  
  "visualFeedback": true,  
  "audioFeedback": false  
}  
```  
  
## 12.4 Narration cue  
  
```json  
{  
  "videoId": "abc123",  
  "start": 12.0,  
  "end": 18.0,  
  "text": "The dog goes up.",  
  "audioFile": "abc123/cue_001.m4a",  
  "approved": true,  
  "priority": 1  
}  
```  
  
## 12.5 Event log  
  
```json  
{  
  "timestamp": "2026-09-09T18:00:00Z",  
  "type": "swipe_recognized",  
  "direction": "right",  
  "distancePoints": 132,  
  "durationMs": 840,  
  "accepted": true,  
  "action": "next"  
}  
```  
  
---  
  
# 13. Default configuration  
  
Unless changed, the system should use these defaults.  
  
```text  
Primary child control:  
Swipe anywhere horizontal = next  
  
Swipe direction:  
Left or right both count  
  
Minimum swipe distance:  
80 points  
  
Maximum swipe duration:  
4 seconds  
  
Swipe cooldown:  
2 seconds  
  
Multi-touch:  
Ignore extra touches  
  
Visual feedback:  
Enabled  
  
Audio feedback:  
Disabled by default  
  
End of video:  
Auto-next initially  
  
Cry detection:  
Disabled  
  
Voice control:  
Disabled  
  
Narration:  
Disabled until approved content is available  
  
Privacy:  
On-device child data only  
```  
  
---  
  
# 14. Screens  
  
## 14.1 Child player screen  
  
Required elements:  
  
- Full-screen video  
- Optional large Next indicator  
- Optional large Stop button  
- No small controls  
- No settings  
- No external links  
  
Optional:  
  
- Gentle transition overlay  
- Swipe feedback  
- Calm loading indicator  
  
---  
  
## 14.2 Prompt screen  
  
Used for:  
  
- End of video  
- Cry detection  
- Caregiver-initiated choice  
  
Required elements:  
  
- Large Yes target  
- Large No target  
- Audio prompt support  
- Timeout behavior  
  
Optional:  
  
- Swipe-to-answer  
- Caregiver answer mode  
  
---  
  
## 14.3 Parent settings screen  
  
Required sections:  
  
- Playlist management  
- Swipe settings  
- Playback behavior  
- Prompt settings  
- Volume settings  
- Narration settings  
- Cry detection settings  
- Voice control settings  
- Logs/debug  
- Privacy information  
  
---  
  
## 14.4 Narration review screen  
  
Required elements:  
  
- List of narration cues  
- Play cue audio  
- Edit cue text  
- Approve cue  
- Delete cue  
- Mark cue for review  
- Save narration package  
  
---  
  
## 14.5 Debug/calibration screen  
  
Required elements:  
  
- Last swipe direction  
- Swipe distance  
- Swipe duration  
- Accepted/rejected reason  
- Cooldown state  
- Player state  
- Current video index  
- Feature toggles  
  
---  
  
# 15. Acceptance criteria  
  
## 15.1 Phase 0 acceptance  
  
Phase 0 is complete when:  
  
1. Embedded YouTube playback has been tested on the target iPad.  
2. Ad behavior is understood.  
3. Next video control works programmatically.  
4. Swipe behavior has been observed with the child.  
5. A shortlist of approved Cocomelon videos exists.  
6. The team knows whether local media is required for ad-free/offline use.  
  
---  
  
## 15.2 Phase 1 acceptance  
  
Given the child is watching an approved video    
When he performs an intentional swipe    
Then the app moves to the next approved video    
And the transition is calm    
And the action happens within approximately 1–2 seconds.  
  
Given the child accidentally rests a hand on the screen    
When the movement does not meet the configured swipe threshold    
Then the app does not change the video.  
  
Given a video fails to load    
When the error occurs    
Then the app shows a calm state    
And moves to the next approved video or stops according to configuration.  
  
---  
  
## 15.3 Phase 2 acceptance  
  
Given a prompt is displayed    
When the child or caregiver selects Yes    
Then the app moves to the next approved video.  
  
Given a prompt is displayed    
When the child or caregiver selects No    
Then the app resumes or stops according to configuration.  
  
Given no response is received    
When the timeout expires    
Then the app uses the configured calm default behavior.  
  
---  
  
## 15.4 Phase 3 acceptance  
  
Given caregiver voice or remote control is enabled    
When the caregiver issues a Next command    
Then the app moves to the next approved video.  
  
Given video audio is playing    
When the caregiver uses voice control    
Then the app reduces video volume enough to recognize the command.  
  
Given a false trigger occurs    
When confidence is below threshold    
Then the app does not change the video.  
  
---  
  
## 15.5 Phase 4 acceptance  
  
Given cry detection is enabled    
When cry-like audio is detected for the configured duration    
Then the app pauses or ducks video    
And asks: “Do you want another video?”  
  
Given crying continues after the prompt    
When the configured escalation time is reached    
Then the app alerts the caregiver.  
  
Given cry detection is disabled    
When the app is running    
Then microphone-based cry detection does not run.  
  
---  
  
## 15.6 Phase 5 acceptance  
  
Given a video has approved narration cues    
When playback reaches a cue start time    
Then the app reduces video volume    
And plays the narration audio    
And restores video volume afterward.  
  
Given an unapproved narration cue exists    
When the caregiver has not approved it    
Then the app does not play it in the child-facing experience.  
  
Given narration is enabled    
When a cue plays    
Then the narration is short, calm, and simple.  
  
---  
  
# 16. Test plan  
  
## 16.1 Swipe tests  
  
- Left swipe  
- Right swipe  
- Slow swipe  
- Fast swipe  
- Short swipe  
- Long swipe  
- Whole-hand swipe  
- Multi-touch swipe  
- Resting hand  
- Accidental jitter  
- Repeated swipes  
- Swipe during video loading  
- Swipe during transition  
- Swipe during prompt  
  
---  
  
## 16.2 Playback tests  
  
- First video plays  
- Next video plays  
- Previous video plays  
- Replay works  
- End-of-video behavior works  
- Unavailable video handled  
- Network loss handled  
- Volume changes work  
- Audio ducking works  
- Full-screen remains stable  
  
---  
  
## 16.3 Accessibility tests  
  
- Large targets usable  
- No precision required  
- No time pressure  
- One-hand use works  
- Preferred side placement works  
- Feedback is not overstimulating  
- UI remains predictable  
  
---  
  
## 16.4 Privacy tests  
  
- No child audio uploaded  
- No camera recording  
- No third-party analytics  
- Logs remain local  
- Cloud features require opt-in  
- Voice samples only used with consent  
  
---  
  
## 16.5 Narration tests  
  
- Cue starts at correct time  
- Cue ends correctly  
- Audio ducking works  
- Narration volume is comfortable  
- No overlapping cues  
- Unapproved cues are blocked  
- Bedtime mode is slower/calmer  
  
---  
  
# 17. Risks and mitigations  
  
| Risk | Mitigation |  
|---|---|  
| Embedded YouTube shows ads despite Premium | Validate early; use local licensed media if required |  
| YouTube terms limit custom UI | Keep required attribution; avoid prohibited modifications |  
| Swipe false triggers | Configurable distance, duration, cooldown, multi-touch filtering |  
| Swipe missed due to CP motor differences | Calibration mode; forgiving thresholds; large swipe area |  
| Child cannot answer prompts | Use caregiver response, simple touch zones, switch support later |  
| Cry detection false positives | Disabled by default; sustained threshold; caregiver labeling |  
| Cry detection misses real distress | Always provide caregiver escalation; do not rely solely on app |  
| Narration overwhelms child | High-level cues, low frequency, caregiver review, volume control |  
| Local LLM hallucinates | Human review; confidence flags; simple prompts; safety filters |  
| Cloud TTS privacy concerns | Use local/built-in TTS or pre-recorded audio; opt-in cloud |  
| Offline requirement conflicts with YouTube | Use local approved media for offline playlists |  
| App Store Kids Category issues | Keep personal-use first; legal review before publishing |  
  
---  
  
# 18. Open questions  
  
These need confirmation before final implementation.  
  
## Device and environment  
  
1. What iPad model and iOS version will be used?  
2. Will the iPad be mounted, on a tray, or handheld?  
3. Will the child use headphones?  
4. Is the viewing environment usually quiet or noisy?  
  
## Swipe behavior  
  
5. Which swipe direction does he naturally use?  
6. Is his swipe fast, slow, forceful, or hesitant?  
7. Does he use one finger, whole hand, fist, or side of hand?  
8. Does he often swipe accidentally?  
9. Should any swipe during a prompt mean yes?  
10. Should swipe down be used for stop?  
  
## Content  
  
11. Do you have legally obtained local Cocomelon files?  
12. If embedded YouTube is not ad-free, should the project use local media?  
13. How many videos should be in the first playlist?  
14. Are there any videos or sounds to avoid?  
  
## Communication  
  
15. Should the app include a child-facing Stop button immediately?  
16. Should Stop be caregiver-only initially?  
17. Should the app teach “more,” “next,” “stop,” and “all done” as core words?  
18. Does he respond to icons, thumbnails, or both?  
  
## Voice and privacy  
  
19. What voice command phrase do you prefer?  
20. Is cloud TTS acceptable for your synthesized voice?  
21. Is cloud speech recognition acceptable for caregiver commands?  
22. Should all child-related processing remain strictly on-device?  
  
## Narration  
  
23. Where does the local LLM run?  
24. Can it process local video files?  
25. Can it output timestamps?  
26. How often should narration occur?  
27. Should narration be reviewed before every use?  
  
## Publishing  
  
28. Will this remain personal-use-only?  
29. Might it later be shared with other families?  
30. If published, will it target the App Store Kids Category?  
  
---  
  
# 19. Recommended next milestone  
  
The next milestone should be a Phase 1 swipe-to-next prototype.  
  
## Phase 1 deliverables  
  
1. iPad app with curated playlist.  
2. Full-screen video playback.  
3. Swipe anywhere horizontal to move to next video.  
4. Optional large Next button.  
5. Parent gate.  
6. Swipe sensitivity settings.  
7. Local logs.  
8. Calm transitions.  
9. Error handling.  
10. Validation of embedded YouTube ad behavior.  
  
## Phase 1 success statement  
  
The prototype is successful if:  
  
> The child can intentionally swipe to move to the next approved Cocomelon video in a calm, reliable, and ad-free-as-possible way.  
```  
