# Quick Start Guide - Wind Down App

## Get Running in 5 Minutes

### Step 1: Open in Xcode
1. Download the `WindDownApp` folder
2. Double-click `WindDownApp.xcodeproj`
3. Wait for Xcode to open

### Step 2: Configure Signing
1. Click "WindDownApp" in left sidebar (the blue icon at top)
2. Select "WindDownApp" under TARGETS
3. Click "Signing & Capabilities" tab
4. Under "Team" dropdown, select your Apple ID
   - If you don't see your Apple ID, click "Add Account" and sign in
5. If there's a Bundle Identifier warning, change it to something like:
   - `com.yourname.WindDownApp` (replace "yourname" with anything)

### Step 3: Run It!
1. At the top of Xcode, make sure "My Mac" is selected as the destination
2. Click the ▶️ Play button (or press Cmd+R)
3. App will compile and launch
4. When prompted, click "Allow" for notifications

### Step 4: Create Your First Routine
1. The app creates a default "Bedtime Routine" for you
2. Click it to edit
3. Set the scheduled time (e.g., 8:00 PM)
4. Toggle "Enable Routine" on
5. Click "Done"

### Step 5: Add Cards to Your Routine
1. In the routine detail view, click "+ Add Card"
2. Name it (e.g., "Prepare for bed")
3. Set duration (e.g., 30 minutes)
4. Set snooze time (e.g., 5 minutes)
5. Choose an alarm sound (click "Preview Sound" to hear it)
6. Add to-dos:
   - Click "+ Add To-Do"
   - Type task name (e.g., "Brush teeth")
   - Click the green checkmark
   - Repeat for more tasks
7. Click "Done"

### Step 6: Add More Cards or Routines
**To add more cards to current routine:**
1. In routine detail, keep clicking "+ Add Card"
2. Examples:
   - "Wind down" → Reading, meditation
   - "Prep for tomorrow" → Pack bag, set alarm

**To add more routines:**
1. Back to main view, click "+ Add Routine"
2. Create "Morning Routine" at 7:00 AM
3. Add its own cards and to-dos

### That's It!

The app will now:
- Run each routine at its scheduled time
- Alert you when time's up for each card
- Let you snooze or mark complete
- Move to the next card
- Reset each routine at its scheduled time the next day
- Only run one routine at a time (others wait)

## Quick Tips

**Testing without waiting:**
- Click "Start Routine" to pick and test any routine immediately
- The routine will still reset at its scheduled time tomorrow

**Managing multiple routines:**
- Routines are sorted by next scheduled time (soonest first)
- Disable a routine by clearing its scheduled time
- Only one routine runs at a time

**Editing routines:**
- Tap a routine when inactive to edit it
- Click "Edit All Routines" when active to see wide view
- Drag cards between routines in wide view

**Wide editing mode:**
- Click "Edit All Routines" button
- See all routines side-by-side
- Drag cards within a routine to reorder
- Drag cards between routines to move them
- Edit routine settings by clicking routine header

**Snoozing:**
- When alarm goes off, click "Snooze" to postpone
- You can snooze unlimited times
- Only "Finished" stops the alarm (and you must complete all to-dos first)

**Stopping the app:**
- Click the menu bar icon
- Press Cmd+Q
- Or right-click icon → Quit

**Making it permanent:**
- Once it's working, use Xcode's Product → Archive
- Distribute → Copy App → Save to Applications folder
- Add to Login Items in System Settings (optional)

## Common Issues

**"No signing identity found"**
- Go to Xcode → Settings → Accounts
- Add your Apple ID
- Try again

**App crashes immediately**
- Check Console.app for errors
- Most likely Core Data issue - delete app data and try again:
  `rm -rf ~/Library/Containers/com.yourname.WindDownApp/`

**Notifications not showing**
- System Settings → Notifications → Wind Down App → Enable

**Can't find menu bar icon**
- It's at the very top right of your screen
- Look for a moon with stars icon
- If still missing, check Console.app for errors

## Need Help?

Check the full README.md for:
- Complete architecture details
- Troubleshooting guide
- Customization options
- Project structure explanation
