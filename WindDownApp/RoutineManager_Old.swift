import Foundation
import CoreData
import UserNotifications
import AppKit

class RoutineManager: ObservableObject {
    static let shared = RoutineManager()
    
    @Published var currentRoutine: Routine?
    @Published var currentCardIndex: Int = 0
    @Published var isRoutineActive: Bool = false
    @Published var currentCardStartTime: Date?
    @Published var isAlarmSounding: Bool = false
    
    private var timer: Timer?
    private var dailyResetTimers: [UUID: Timer] = [:]
    private var currentSound: NSSound?
    private let context = PersistenceController.shared.container.viewContext
    
    init() {
        scheduleDailyResets()
        checkForOverdueRoutines()
    }
    
    // MARK: - Daily Reset & Scheduling
    func scheduleDailyResets() {
        // Cancel all existing timers
        dailyResetTimers.values.forEach { $0.invalidate() }
        dailyResetTimers.removeAll()
        
        let routines = fetchRoutines()
        let calendar = Calendar.current
        let now = Date()
        
        for routine in routines {
            guard routine.isScheduled, let scheduledTime = routine.scheduledTime else { continue }
            
            // Get today's scheduled time for this routine
            var components = calendar.dateComponents([.hour, .minute], from: scheduledTime)
            components.year = calendar.component(.year, from: now)
            components.month = calendar.component(.month, from: now)
            components.day = calendar.component(.day, from: now)
            
            guard var nextScheduledDate = calendar.date(from: components) else { continue }
            
            // If we've passed today's scheduled time, schedule for tomorrow
            if nextScheduledDate <= now {
                nextScheduledDate = calendar.date(byAdding: .day, value: 1, to: nextScheduledDate) ?? nextScheduledDate
            }
            
            let timeInterval = nextScheduledDate.timeIntervalSinceNow
            
            let timer = Timer.scheduledTimer(withTimeInterval: timeInterval, repeats: false) { [weak self] _ in
                self?.handleScheduledRoutine(routine)
            }
            
            dailyResetTimers[routine.id] = timer
        }
    }
    
    func handleScheduledRoutine(_ routine: Routine) {
        // If another routine is active, this will wait
        if !isRoutineActive {
            startRoutine(routine)
        }
        // Reschedule for next day
        scheduleDailyResets()
    }
    
    func checkForOverdueRoutines() {
        guard !isRoutineActive else { return }
        
        let calendar = Calendar.current
        let now = Date()
        let routines = fetchRoutines()
        
        var overdueRoutines: [(Routine, Date)] = []
        
        for routine in routines {
            guard routine.isScheduled, let scheduledTime = routine.scheduledTime else { continue }
            
            // Get today's scheduled time
            var components = calendar.dateComponents([.hour, .minute], from: scheduledTime)
            components.year = calendar.component(.year, from: now)
            components.month = calendar.component(.month, from: now)
            components.day = calendar.component(.day, from: now)
            
            guard let todayScheduledDate = calendar.date(from: components) else { continue }
            
            // If we've passed this routine's scheduled time today
            if now >= todayScheduledDate {
                overdueRoutines.append((routine, todayScheduledDate))
            }
        }
        
        // Start the earliest overdue routine
        if let earliest = overdueRoutines.min(by: { $0.1 < $1.1 }) {
            startRoutine(earliest.0)
        }
    }
    
    func getNextScheduledRoutine() -> Routine? {
        let calendar = Calendar.current
        let now = Date()
        let routines = fetchRoutines()
        
        var nextRoutines: [(Routine, Date)] = []
        
        for routine in routines {
            guard routine.isScheduled, let scheduledTime = routine.scheduledTime else { continue }
            
            // Get next occurrence (today or tomorrow)
            var components = calendar.dateComponents([.hour, .minute], from: scheduledTime)
            components.year = calendar.component(.year, from: now)
            components.month = calendar.component(.month, from: now)
            components.day = calendar.component(.day, from: now)
            
            guard var nextDate = calendar.date(from: components) else { continue }
            
            if nextDate <= now {
                nextDate = calendar.date(byAdding: .day, value: 1, to: nextDate) ?? nextDate
            }
            
            nextRoutines.append((routine, nextDate))
        }
        
        return nextRoutines.min(by: { $0.1 < $1.1 })?.0
    }
    
    // MARK: - Routine Control
    func startRoutine(_ routine: Routine) {
        guard !isRoutineActive else { return }
        guard !routine.cardsArray.isEmpty else { return }
        
        currentRoutine = routine
        isRoutineActive = true
        currentCardIndex = 0
        resetAllTodos(for: routine)
        startCurrentCard()
    }
    
    func startCurrentCard() {
        guard let routine = currentRoutine else { return }
        let cards = routine.cardsArray
        
        guard currentCardIndex < cards.count else {
            completeRoutine()
            return
        }
        
        currentCardStartTime = Date()
        isAlarmSounding = false
        
        let card = cards[currentCardIndex]
        scheduleCardTimeout(for: card)
    }
    
    func scheduleCardTimeout(for card: Card) {
        timer?.invalidate()
        
        let timeInterval = TimeInterval(card.durationMinutes * 60)
        
        timer = Timer.scheduledTimer(withTimeInterval: timeInterval, repeats: false) { [weak self] _ in
            self?.cardTimeExpired(for: card)
        }
    }
    
    func cardTimeExpired(for card: Card) {
        guard !isCardComplete(card) else {
            moveToNextCard()
            return
        }
        
        isAlarmSounding = true
        triggerAlarm(for: card)
    }
    
    func isCardComplete(_ card: Card) -> Bool {
        let todos = card.todosArray
        return todos.isEmpty || todos.allSatisfy { $0.isCompleted }
    }
    
    func completeCurrentCard() {
        guard let routine = currentRoutine else { return }
        let cards = routine.cardsArray
        guard currentCardIndex < cards.count else { return }
        
        let card = cards[currentCardIndex]
        
        guard isCardComplete(card) else { return }
        
        isAlarmSounding = false
        cancelAlarm()
        moveToNextCard()
    }
    
    func moveToNextCard() {
        guard let routine = currentRoutine else { return }
        currentCardIndex += 1
        
        let cards = routine.cardsArray
        if currentCardIndex < cards.count {
            startCurrentCard()
        } else {
            completeRoutine()
        }
    }
    
    func completeRoutine() {
        currentRoutine = nil
        isRoutineActive = false
        currentCardIndex = 0
        currentCardStartTime = nil
        isAlarmSounding = false
        timer?.invalidate()
        cancelAlarm()
        
        // Check if any other routines should have started
        checkForOverdueRoutines()
    }
    
    // MARK: - Alarm Management
    func triggerAlarm(for card: Card) {
        let content = UNMutableNotificationContent()
        content.title = currentRoutine?.name ?? "Wind Down Time"
        content.body = card.title
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: (card.alarmSoundName ?? "Sosumi") + ".aiff"))
        content.categoryIdentifier = "WIND_DOWN_ALARM"
        
        // Add snooze action
        let snoozeAction = UNNotificationAction(identifier: "SNOOZE_ACTION",
                                               title: "Snooze",
                                               options: [])
        let category = UNNotificationCategory(identifier: "WIND_DOWN_ALARM",
                                             actions: [snoozeAction],
                                             intentIdentifiers: [],
                                             options: .customDismissAction)
        
        UNUserNotificationCenter.current().setNotificationCategories([category])
        
        let request = UNNotificationRequest(identifier: "windDownAlarm",
                                          content: content,
                                          trigger: nil)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error showing notification: \(error)")
            }
        }
        
        // Play sound using NSSound for more control
        if let soundName = card.alarmSoundName {
            playSystemSound(soundName)
        }
    }
    
    func playSystemSound(_ soundName: String) {
        currentSound?.stop()
        currentSound = NSSound(named: soundName)
        currentSound?.loops = true
        currentSound?.play()
    }
    
    func cancelAlarm() {
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["windDownAlarm"])
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["windDownAlarm"])
        currentSound?.stop()
        currentSound = nil
    }
    
    func snoozeCurrentCard() {
        guard let routine = currentRoutine else { return }
        let cards = routine.cardsArray
        guard currentCardIndex < cards.count else { return }
        
        let card = cards[currentCardIndex]
        isAlarmSounding = false
        cancelAlarm()
        
        // Schedule next alarm after snooze duration
        let snoozeInterval = TimeInterval(card.snoozeMinutes * 60)
        
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: snoozeInterval, repeats: false) { [weak self] _ in
            self?.cardTimeExpired(for: card)
        }
    }
    
    // MARK: - Data Access
    func fetchRoutines() -> [Routine] {
        let request: NSFetchRequest<Routine> = Routine.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Routine.orderIndex, ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Error fetching routines: \(error)")
            return []
        }
    }
    
    func fetchRoutinesSortedByNextOccurrence() -> [Routine] {
        let routines = fetchRoutines()
        let calendar = Calendar.current
        let now = Date()
        
        // Create array of routines with their next occurrence time
        var routinesWithTime: [(Routine, Date?)] = routines.map { routine in
            guard routine.isScheduled, let scheduledTime = routine.scheduledTime else {
                return (routine, nil)
            }
            
            var components = calendar.dateComponents([.hour, .minute], from: scheduledTime)
            components.year = calendar.component(.year, from: now)
            components.month = calendar.component(.month, from: now)
            components.day = calendar.component(.day, from: now)
            
            guard var nextDate = calendar.date(from: components) else {
                return (routine, nil)
            }
            
            if nextDate <= now {
                nextDate = calendar.date(byAdding: .day, value: 1, to: nextDate) ?? nextDate
            }
            
            return (routine, nextDate)
        }
        
        // Sort: scheduled routines by time, then unscheduled routines
        return routinesWithTime.sorted { lhs, rhs in
            switch (lhs.1, rhs.1) {
            case (let lTime?, let rTime?):
                return lTime < rTime
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            case (nil, nil):
                return lhs.0.orderIndex < rhs.0.orderIndex
            }
        }.map { $0.0 }
    }
    
    func fetchSettings() -> AppSettings? {
        let request: NSFetchRequest<AppSettings> = AppSettings.fetchRequest()
        
        do {
            let results = try context.fetch(request)
            if let settings = results.first {
                return settings
            } else {
                return createDefaultSettings()
            }
        } catch {
            print("Error fetching settings: \(error)")
            return nil
        }
    }
    
    func createDefaultSettings() -> AppSettings {
        let settings = AppSettings(context: context)
        settings.id = UUID()
        
        try? context.save()
        return settings
    }
    
    func createDefaultRoutine() -> Routine {
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.name = "Bedtime Routine"
        routine.isEnabled = true
        routine.orderIndex = 0
        
        // Set default time to 8:00 PM
        let calendar = Calendar.current
        var components = DateComponents()
        components.hour = 20
        components.minute = 0
        routine.scheduledTime = calendar.date(from: components)
        
        // Add sample cards
        let card1 = Card(context: context)
        card1.id = UUID()
        card1.title = "Prepare for bed"
        card1.durationMinutes = 30
        card1.snoozeMinutes = 5
        card1.orderIndex = 0
        card1.alarmSoundName = "Sosumi"
        card1.routine = routine
        
        let todo1 = TodoItem(context: context)
        todo1.id = UUID()
        todo1.title = "Brush teeth"
        todo1.isCompleted = false
        todo1.orderIndex = 0
        todo1.card = card1
        
        let todo2 = TodoItem(context: context)
        todo2.id = UUID()
        todo2.title = "Wash face"
        todo2.isCompleted = false
        todo2.orderIndex = 1
        todo2.card = card1
        
        let card2 = Card(context: context)
        card2.id = UUID()
        card2.title = "Wind down"
        card2.durationMinutes = 20
        card2.snoozeMinutes = 5
        card2.orderIndex = 1
        card2.alarmSoundName = "Glass"
        card2.routine = routine
        
        let todo3 = TodoItem(context: context)
        todo3.id = UUID()
        todo3.title = "Read"
        todo3.isCompleted = false
        todo3.orderIndex = 0
        todo3.card = card2
        
        try? context.save()
        return routine
    }
    
    func resetAllTodos(for routine: Routine) {
        let cards = routine.cardsArray
        for card in cards {
            for todo in card.todosArray {
                todo.isCompleted = false
            }
        }
        try? context.save()
    }
}
