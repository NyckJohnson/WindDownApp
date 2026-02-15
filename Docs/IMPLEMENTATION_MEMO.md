# Wind Down App - Implementation Memo

## Project Overview
A macOS menu bar application that manages multiple daily routines (e.g., bedtime, morning) with sequential cards containing to-do lists and persistent alarms. Built with SwiftUI, AppKit, and Core Data.

## Core Concept
Users create multiple routines, each containing a sequence of cards. Each card has:
- A set duration (e.g., 30 minutes)
- A list of to-dos that must be completed
- A customizable alarm sound
- A snooze interval

When a routine starts (automatically at scheduled time or manually), cards run sequentially. If a card's time expires before completion, an alarm sounds and can be snoozed indefinitely. The "Finished" button only works when all to-dos are checked off.

## Key Behaviors

### Routine Scheduling
- Each routine has a scheduled time (e.g., 8:00 PM for bedtime)
- Only ONE routine can be active at a time
- Routines cannot overlap
- If a routine runs late (keeps snoozing), the next scheduled routine waits
- When a routine completes, system checks if any other routines should have already started
  - If yes → Start the earliest overdue routine immediately
  - If no → Wait for next scheduled time
- Daily reset: Each routine resets at its scheduled time the next day

### Card Sequencing
- Cards within a routine run sequentially (one after another)
- Card N+1 only starts when Card N is marked "Finished"
- "Finished" button is disabled until all to-dos on current card are completed
- Current card cannot be skipped or bypassed

### Alarm System
- Alarm triggers when card duration expires
- Uses macOS system sounds (customizable per card)
- Alarm persists (keeps playing/notifying) until user takes action
- User can snooze unlimited times (snooze duration set per card)
- Each snooze resets the timer (like iPhone alarm behavior)
- Alarm only stops when user completes all to-dos and clicks "Finished"

### Live Editing (During Active Routine)
- Deleting the current active card → immediately skip to next card
- Adding cards → queue up at their position immediately
- Reordering cards → current card stays active, upcoming queue changes
- Editing to-dos on any card → updates take effect immediately
- Cannot prevent user from modifying active routine

## Data Model

### Core Data Entities

#### Routine
```
- id: UUID
- name: String (e.g., "Bedtime Routine")
- scheduledTime: Date (time component used for daily scheduling)
- isEnabled: Bool (if false or scheduledTime is nil, won't auto-start)
- orderIndex: Int16 (for UI ordering)
- cards: [Card] (one-to-many relationship)
```

#### Card
```
- id: UUID
- title: String
- durationMinutes: Int16 (how long user has to complete)
- snoozeMinutes: Int16 (how long each snooze lasts)
- orderIndex: Int16 (position within routine)
- alarmSoundName: String? (macOS system sound)
- routine: Routine (many-to-one relationship)
- todos: [TodoItem] (one-to-many relationship)
```

#### TodoItem
```
- id: UUID
- title: String
- isCompleted: Bool
- orderIndex: Int16
- card: Card (many-to-one relationship)
```

#### AppSettings
```
- id: UUID
- (any global app preferences - not routine-specific)
```

### Relationships
- Routine → Cards (one-to-many, cascade delete)
- Card → TodoItems (one-to-many, cascade delete)
- Card → Routine (many-to-one)
- TodoItem → Card (many-to-one)

## Architecture

### RoutineManager (Singleton)
Handles all business logic and state management.

**Published Properties:**
```swift
@Published var currentRoutine: Routine?
@Published var currentCardIndex: Int = 0
@Published var isRoutineActive: Bool = false
@Published var currentCardStartTime: Date?
@Published var isAlarmSounding: Bool = false
```

**Key Methods:**
```swift
// Scheduling
func scheduleDailyResets() // Schedule timers for all enabled routines
func getNextScheduledRoutine() -> Routine? // Find next routine by time
func checkForOverdueRoutines() // Check if any routines should have started

// Routine Control
func startRoutine(_ routine: Routine)
func startCurrentCard()
func completeCurrentCard()
func completeRoutine()
func moveToNextCard()

// Card Timing
func scheduleCardTimeout(for card: Card)
func cardTimeExpired(for card: Card)

// Alarm Management
func triggerAlarm(for card: Card)
func snoozeCurrentCard()
func cancelAlarm()

// Validation
func isCardComplete(_ card: Card) -> Bool

// Data Access
func fetchRoutines() -> [Routine]
func resetAllTodos(for routine: Routine)
```

**Timer Management:**
- One main timer per active card (tracks duration)
- Separate daily reset timers for each routine
- Snooze timer replaces card timer when snoozed

### AppDelegate
- Creates menu bar status item with moon/stars icon
- Hosts popover with SwiftUI content
- Handles notification permissions and delegate
- Processes notification actions (snooze, open app)

## User Interface

### Three UI Modes

#### 1. Inactive State - Routine List
When no routine is running.

**Layout:**
- Vertical list of all routines
- Sorted by next scheduled occurrence (soonest first)
- Each routine shows:
  - Name
  - Scheduled time
  - Number of cards
  - Enabled/disabled state
- Tap routine → Navigate to Routine Detail View
- "Add Routine" button at bottom
- "Start Now" button (opens picker to select routine)

**Routine Detail View:**
- Shows routine's cards as list
- Tap card → Edit card
- Add/delete/reorder cards
- Back to routine list

#### 2. Active State - Current Routine (Tall & Thin)
When a routine is running.

**Dimensions:** ~350px wide x 700px tall

**Layout:**
```
┌─────────────────────┐
│ Bedtime Routine     │ ← Routine name
│ ● ● ○ ○            │ ← Progress dots (filled = done)
│                     │
│ Prepare for bed     │ ← Current card name
│ ⏱️ 15:30           │ ← Time remaining
│                     │
│ ┌─────────────────┐ │
│ │ ☐ Brush teeth   │ │
│ │ ☑ Wash face     │ │ ← To-do list
│ │ ☐ Floss         │ │   (scrollable)
│ └─────────────────┘ │
│                     │
│ [Snooze (5 min)]   │ ← Only when alarm
│ [Finished]         │ ← Disabled until complete
│                     │
│ [Edit All Routines]│ ← Expand to wide mode
└─────────────────────┘
```

**Behavior:**
- Scrolls vertically through to-do list
- Can add/edit/delete to-dos on current card
- Can add new cards (queue up)
- Can reorder cards via drag-and-drop
- Cannot move cards to other routines (use wide mode)
- Previous cards shown collapsed above current
- Upcoming cards previewed below current

#### 3. Editing Mode - All Routines (Wide)
Full editing interface showing all routines.

**Dimensions:** ~900-1200px wide x 600-700px tall

**Layout:**
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                  │
│  Bedtime         Morning         Weekend                        │
│  8:00 PM         7:00 AM         10:00 AM                       │
│  [✓ Enabled]     [✓ Enabled]     [  Disabled]                  │
│                                                                  │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐                  │
│  │ Card 1   │    │ Card 1   │    │ Card 1   │                  │
│  │ 30 min   │    │ 15 min   │    │ 20 min   │                  │
│  │ 3 todos  │    │ 2 todos  │    │ 5 todos  │                  │
│  └──────────┘    └──────────┘    └──────────┘                  │
│                                                                  │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐                  │
│  │ Card 2   │    │ Card 2   │    │ Card 2   │                  │
│  └──────────┘    └──────────┘    └──────────┘                  │
│                                                                  │
│  [+ Add Card]    [+ Add Card]    [+ Add Card]                  │
│                                                                  │
│  [+ Add Routine]                              [Back to Current] │
└─────────────────────────────────────────────────────────────────┘
```

**Features:**
- Each routine displayed as a vertical column
- Horizontal scroll if too many routines
- Drag cards within column to reorder
- Drag cards between columns to move between routines
- Click card to edit (opens modal)
- Click routine header to edit routine settings (name, time, enabled)
- Can disable routine by clearing scheduled time
- "Back to Current" collapses to tall mode (if routine active)

### View Components

**ContentView** - Main container that switches between states:
- Inactive: RoutineListView
- Active: ActiveRoutineView or AllRoutinesEditView

**RoutineListView** - Shows all routines when inactive
- Sorted list
- Tap to view routine details
- Manual start button

**RoutineDetailView** - Single routine's cards when inactive
- Card list for one routine
- Edit/add/delete cards

**ActiveRoutineView** - Tall & thin, current routine running
- Current card with to-dos
- Progress indicator
- Snooze/Finished buttons
- Expand to editing mode button

**AllRoutinesEditView** - Wide mode, all routines as columns
- Drag & drop between routines
- Edit routine settings
- Full control over all cards

**CardEditorView** - Modal for editing individual card
- Title, duration, snooze, sound
- To-do list management

**SettingsView** - Global app settings
- Any app-wide preferences
- No longer contains routine scheduling (moved to per-routine)

## Technical Implementation Details

### Drag & Drop
- Use SwiftUI's `.onDrag()` and `.onDrop()` modifiers
- Transfer Card UUID as drag data
- On drop: Update card's routine relationship and orderIndex
- Reorder within same routine: Update orderIndex values

### Notification System
- Request authorization on app launch
- Create notification categories with snooze action
- Use `UNUserNotificationCenterDelegate` to handle responses
- Background notifications work when Mac is awake (not asleep)

### Sound Management
- System sounds located in `/System/Library/Sounds/`
- Available: Basso, Blow, Bottle, Frog, Funk, Glass, Hero, Morse, Ping, Pop, Purr, Sosumi, Submarine, Tink
- Use `NSSound` for playback with looping capability
- Stop all sounds when alarm cancelled

### Timer Management
- Use `Timer.scheduledTimer()` for card durations
- Invalidate and recreate timers for snooze
- Daily reset timers scheduled for each routine's time
- On app launch, check if any routines should already be running

### Data Persistence
- Core Data with NSPersistentContainer
- Automatic saves on context changes
- Relationships with cascade delete rules
- Fetch requests sorted by orderIndex

### Menu Bar Integration
- `NSStatusItem` with `NSStatusBar.system`
- Custom icon: SF Symbol "moon.stars.fill"
- `NSPopover` hosts SwiftUI content
- `.accessory` activation policy (no dock icon)

## Edge Cases & Considerations

### App Not Running
- If Mac is off/app not running at scheduled time, routine won't start
- On app relaunch, check for overdue routines and start if appropriate
- Consider: Add to Login Items for automatic launch

### Mac Sleep
- Alarms won't sound if Mac is asleep
- User must keep Mac awake or use Energy Saver settings
- Consider: Document this limitation clearly

### Routine Deletion
- If current routine is deleted mid-run, end routine gracefully
- Check for next overdue routine
- Cascade delete removes all cards and to-dos

### Card Deletion During Active Routine
- If current card deleted → immediately move to next card
- If last card deleted → end routine
- Update UI instantly

### Time Zone Changes
- Scheduled times are stored as Date objects
- Use Calendar for time calculations
- Handle DST transitions appropriately

### Empty Routines
- Routine with no cards can't be started
- Show helpful message in UI
- Prevent "Start Now" on empty routines

### Concurrent Edits
- Only one user (device) so no conflict resolution needed
- Changes take effect immediately

## Development Best Practices

### Code Organization
```
WindDownApp/
├── WindDownApp.swift          # App entry, menu bar setup
├── Models/
│   └── CoreDataModels.swift   # All Core Data entities
├── Managers/
│   └── RoutineManager.swift   # Business logic singleton
├── Views/
│   ├── ContentView.swift      # Main container
│   ├── RoutineListView.swift  # Inactive state
│   ├── RoutineDetailView.swift
│   ├── ActiveRoutineView.swift # Tall & thin
│   ├── AllRoutinesEditView.swift # Wide editing
│   ├── CardEditorView.swift
│   └── SettingsView.swift
└── Supporting Files/
    ├── Info.plist
    └── WindDownApp.entitlements
```

### SwiftUI Patterns
- Use `@StateObject` for RoutineManager (shared)
- Use `@ObservedObject` for Core Data entities
- Use `@FetchRequest` for reactive data queries
- Use `@Environment(\.managedObjectContext)` for saves

### Error Handling
- Wrap Core Data operations in try-catch
- Show user-friendly error messages
- Log errors for debugging
- Graceful degradation (continue with default values)

### Testing Recommendations
- Test routine transitions (one completes → next starts)
- Test overlapping scheduled times
- Test editing during active routine
- Test deletion of current card
- Test snooze behavior
- Test alarm sounds on various macOS versions
- Test with Mac going to sleep

## User Experience Considerations

### First Launch
- Create one example routine ("Bedtime Routine") with 2-3 cards
- Each card has 2-3 sample to-dos
- Scheduled for 8:00 PM by default
- User can edit or delete

### Onboarding
- Simple tooltip or modal explaining:
  - Routines run automatically at scheduled time
  - Complete all to-dos before clicking Finished
  - Snooze as many times as needed
  - Mac must be awake for alarms to work

### Visual Design
- Clean, Apple-like interface
- System fonts and spacing
- SF Symbols for icons
- Light/dark mode support
- Subtle animations for state transitions
- Color coding for routines (optional enhancement)

### Accessibility
- VoiceOver support
- Keyboard navigation
- High contrast mode support
- Sufficient touch targets (44pt minimum)

## Future Enhancements (Not in Initial Version)

### Nice to Have
- Statistics/history tracking
- Export/import routines
- iCloud sync across devices
- Apple Watch complications
- Siri integration ("Start my bedtime routine")
- Custom sound file support
- Routine templates library
- Time-of-day based themes
- Keyboard shortcuts
- Focus mode integration

### Advanced Features
- Conditional cards (only on weekdays)
- Card dependencies beyond sequential
- Integration with other apps (e.g., close apps, dim lights)
- Voice-guided routines
- Habit tracking integration
- Sleep tracking integration

## Common Issues & Solutions

### "Alarm didn't sound"
- Check notification permissions
- Ensure Mac wasn't asleep
- Verify sound output device
- Check sound volume

### "Routine didn't start"
- Check routine is enabled
- Verify scheduled time is set
- Ensure app was running
- Check if previous routine was still active

### "Can't move cards between routines"
- Must be in wide editing mode (not tall active mode)
- Ensure dragging to valid drop target

### "Finished button disabled"
- Must complete ALL to-dos on current card
- Check for unchecked items

## Key Differences from Original Implementation

The original implementation (in the provided files) had:
- Single routine with cards
- One scheduled time in AppSettings
- Simpler UI (no multi-routine view)

This implementation adds:
- Multiple independent routines
- Per-routine scheduling
- Queue-based routine execution
- Wide editing mode with drag-and-drop
- More sophisticated UI state management

## Development Checklist

### Phase 1: Data Model
- [ ] Add Routine entity to Core Data
- [ ] Update Card entity with routine relationship
- [ ] Migration strategy for existing data
- [ ] Create/test fetch requests

### Phase 2: Business Logic
- [ ] Refactor RoutineManager for multi-routine
- [ ] Implement routine scheduling algorithm
- [ ] Add overdue routine detection
- [ ] Update timer management for routine context
- [ ] Test edge cases (deletion, reordering during active)

### Phase 3: UI - Inactive State
- [ ] Create RoutineListView
- [ ] Implement routine sorting by next occurrence
- [ ] Add RoutineDetailView
- [ ] Hook up navigation

### Phase 4: UI - Active State
- [ ] Create ActiveRoutineView (tall & thin)
- [ ] Add progress indicator
- [ ] Implement live editing (add/delete/reorder)
- [ ] Test with running routine

### Phase 5: UI - Editing Mode
- [ ] Create AllRoutinesEditView (wide)
- [ ] Implement column layout
- [ ] Add drag & drop within columns
- [ ] Add drag & drop between columns
- [ ] Add routine enable/disable UI
- [ ] Add transition between modes

### Phase 6: Polish
- [ ] Animations and transitions
- [ ] Error handling and edge cases
- [ ] Documentation in code
- [ ] README updates
- [ ] Testing checklist

### Phase 7: Testing
- [ ] Test all routine scenarios
- [ ] Test alarm functionality
- [ ] Test drag & drop
- [ ] Test live editing
- [ ] Test daily resets
- [ ] Test with multiple routines

## Getting Started (for New Claude Instance)

If starting fresh with this memo:

1. Read this entire memo first
2. Review the existing codebase in WindDownApp/ folder
3. Start with Phase 1 (Data Model) changes
4. Test each phase before moving to next
5. Keep original code backed up
6. Make incremental commits/saves

The architecture is designed to be built incrementally, with each phase building on the previous one.

## Questions to Ask User

Before implementing:
- Routine colors/icons for visual distinction?
- Default routines on first launch?
- Maximum number of routines (for UI constraints)?
- Should disabled routines be hidden or grayed out?
- Import/export functionality needed initially?

---

**End of Implementation Memo**

This document should provide all necessary context for rebuilding or continuing development of the Wind Down App.
