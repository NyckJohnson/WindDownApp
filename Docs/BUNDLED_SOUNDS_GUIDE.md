# Adding Bundled Alarm Sounds

## Current Implementation
The app now supports three categories of sounds:
1. **System Sounds** - macOS built-in sounds (14 sounds)
2. **Ringtones** - macOS ringtones if available on user's system
3. **Custom Sounds** - User-imported sounds + bundled sounds

## How to Bundle Sounds with the App

### Option 1: Add Sounds to Xcode Project (Recommended)

1. **Create Sounds folder in project:**
   - Right-click `WindDownApp` folder in Xcode
   - New Group → Name it "Sounds"

2. **Add sound files:**
   - Drag MP3/M4A/WAV files into the Sounds folder
   - Check "Copy items if needed"
   - Check "Add to targets: WindDownApp"

3. **The app will automatically detect and load them**
   - They appear in "Custom Sounds" category
   - No code changes needed!

### Option 2: Include in App Bundle Resources

Add sounds to project and ensure they're in "Copy Bundle Resources" build phase.

## Where to Get Free/Open-Source Alarm Sounds

### 1. **Freesound.org**
- https://freesound.org
- Creative Commons licensed sounds
- Search for: "alarm", "bell", "chime", "morning"
- Download WAV or MP3 format
- Check license (most are CC0 or CC-BY)

### 2. **BBC Sound Effects**
- https://sound-effects.bbcrewind.co.uk
- 16,000+ free sound effects
- RemArc license (free for personal/educational)
- Search: "alarm clock", "bell", "chime"

### 3. **Zapsplat**
- https://www.zapsplat.com
- Free with attribution
- Great alarm clock sounds
- MP3 downloads

### 4. **YouTube Audio Library**
- https://www.youtube.com/audiolibrary
- No attribution required
- Search sound effects
- Download MP3

### 5. **Incompetech**
- https://incompetech.com/music/royalty-free/
- Kevin MacLeod's music library
- CC-BY license
- Great for gentle wake-up sounds

## Recommended Sounds to Include

### Gentle Wake-Up Sounds:
- Soft chimes
- Nature sounds (birds, waves, rain)
- Gentle piano notes
- Wind chimes
- Singing bowl

### Alert Sounds:
- Digital beeps
- Classic alarm clock
- Bell chimes
- Marimba tones

### Energetic Sounds:
- Upbeat music clips
- Rooster crow
- School bell
- Bugle call

## File Format Recommendations

**Best formats:**
- **M4A** - Good compression, high quality, native macOS support
- **MP3** - Universal compatibility
- **WAV** - Uncompressed, highest quality (but larger)

**Avoid:**
- FLAC (not natively supported on macOS)
- OGG (requires additional libraries)

## File Size Guidelines

- **Per sound:** Keep under 500KB for quick loading
- **Total bundled:** Keep under 5MB for reasonable app size
- **Tip:** Use 128kbps MP3 for 30-second alarms

## Legal Considerations

Always verify:
1. License allows redistribution
2. Attribution requirements (add to README or About section)
3. Commercial use allowed (if you plan to distribute)

**Safe options:**
- CC0 (Public Domain)
- CC-BY (Attribution required)
- Explicit "Free for commercial use"

## Attribution Template

If using CC-BY sounds, add to app's About section:

```
Sound Effects:
- "[Sound Name]" by [Artist] - freesound.org - CC-BY 4.0
- "[Sound Name]" by [Artist] - BBC Sound Effects - RemArc License
```

## Testing Your Sounds

1. Add files to Xcode project in Sounds folder
2. Build and run app
3. Open card editor → Alarm Sound
4. Your sounds should appear in "Custom Sounds"
5. Tap to preview - should play immediately

## Current macOS Ringtones

These ringtones exist on some macOS systems (detected automatically):
- Opening
- Sherwood Forest
- Spell
- Aurora, Bamboo, Chord, Circles, Complete
- Hello, Keys, Note, Popcorn, Pulse, Synth

If not on user's system, they won't appear in the list.

## Pro Tips

1. **Normalize volume** - Use Audacity to normalize all sounds to -3dB
2. **Fade in** - Add 1-2 second fade in for gentle wake-up
3. **Loop-friendly** - If sound is short, ensure it loops smoothly
4. **Test on device** - Some sounds that work in Xcode preview may not work on device
5. **Descriptive names** - Name files clearly: "GentleChimes.mp3" not "sound1.mp3"

## Recommended Starter Pack (All CC0)

Download these free sounds to get started:
1. "Tibetan Singing Bowl" - freesound.org
2. "Soft Piano Chord" - freesound.org  
3. "Morning Birds" - freesound.org
4. "Wind Chimes" - freesound.org
5. "Gentle Bell" - freesound.org

Total size: ~2MB
All public domain (CC0)
No attribution required
