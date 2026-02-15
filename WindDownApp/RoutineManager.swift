import Foundation
import CoreData
import UserNotifications
import AppKit
import os.log

@MainActor
class RoutineManager: ObservableObject {
    static let shared = RoutineManager()
    
    // MARK: - Published Properties
    @Published var currentRoutine: Routine?
    @Published var currentCardIndex: Int = 0
    @Published var isRoutineActive: Bool = false
    @Published var currentCardStartTime: Date?
    @Published var isAlarmSounding: Bool = false
    
    // MARK: - Private Properties
    private var timer: Timer?
    private var dailyResetTimers: [UUID: Timer] = [:]
    private var currentSound: NSSound?
    private let context: NSManagedObjectContext
    private let logger = Logger(subsystem: "com.yourname.WindDownApp", category: "RoutineManager")
    
    // MARK: - Initialization
    private init() {
        self.context = PersistenceController.shared.container.viewContext
        Task { @MainActor in
            scheduleDailyResets()
            checkForOverdueRoutines()
        }
    }
    
    deinit {
        // Cleanup must be synchronous in deinit
        timer?.invalidate()
        timer = nil
        
        dailyResetTimers.values.forEach { $0.invalidate() }
        dailyResetTimers.removeAll()
        
        currentSound?.stop()
        currentSound = nil
    }
    
    // MARK: - Cleanup
    nonisolated func cleanup() {
        Task { @MainActor [weak self] in
            self?.timer?.invalidate()
            self?.timer = nil
            
            self?.dailyResetTimers.values.forEach { $0.invalidate() }
            self?.dailyResetTimers.removeAll()
            
            self?.currentSound?.stop()
            self?.currentSound = nil
        }
    }
    
    // MARK: - Daily Reset & Scheduling
    func scheduleDailyResets() {
        // Cancel all existing timers
        dailyResetTimers.values.forEach { $0.invalidate() }
        dailyResetTimers.removeAll()
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let routines = self.fetchRoutines()
            let calendar = Calendar.current
            let now = Date()
            
            for routine in routines {
                guard routine.isScheduled, let scheduledTime = routine.scheduledTime else { continue }
                
                guard let nextScheduledDate = self.calculateNextOccurrence(for: scheduledTime, from: now, using: calendar) else {
                    continue
                }
                
                let timeInterval = nextScheduledDate.timeIntervalSinceNow
                let routineID = routine.id
                
                // Capture only the ID, not the entire routine object
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    let timer = Timer.scheduledTimer(withTimeInterval: timeInterval, repeats: false) { [weak self] _ in
                        Task { @MainActor [weak self] in
                            self?.handleScheduledRoutine(routineID: routineID)
                        }
                    }
                    self.dailyResetTimers[routineID] = timer
                }
            }
        }
    }
    
    private func calculateNextOccurrence(for scheduledTime: Date, from now: Date, using calendar: Calendar) -> Date? {
        var components = calendar.dateComponents([.hour, .minute], from: scheduledTime)
        components.year = calendar.component(.year, from: now)
        components.month = calendar.component(.month, from: now)
        components.day = calendar.component(.day, from: now)
        
        guard var nextScheduledDate = calendar.date(from: components) else { return nil }
        
        if nextScheduledDate <= now {
            nextScheduledDate = calendar.date(byAdding: .day, value: 1, to: nextScheduledDate) ?? nextScheduledDate
        }
        
        return nextScheduledDate
    }
    
    private func handleScheduledRoutine(routineID: UUID) {
        guard !isRoutineActive else { return }
        
        // Fetch routine by ID instead of holding reference
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let request: NSFetchRequest<Routine> = Routine.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", routineID as CVarArg)
            request.fetchLimit = 1
            
            if let routine = try? self.context.fetch(request).first {
                Task { @MainActor [weak self] in
                    self?.startRoutine(routine)
                }
            }
        }
        
        // Reschedule for next day
        scheduleDailyResets()
    }
    
    func checkForOverdueRoutines() {
        guard !isRoutineActive else { return }
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let calendar = Calendar.current
            let now = Date()
            let routines = self.fetchRoutines()
            
            var overdueRoutines: [(Routine, Date)] = []
            
            for routine in routines {
                guard routine.isScheduled, let scheduledTime = routine.scheduledTime else { continue }
                
                guard let todayScheduledDate = self.calculateTodayOccurrence(for: scheduledTime, using: calendar) else {
                    continue
                }
                
                if now >= todayScheduledDate {
                    overdueRoutines.append((routine, todayScheduledDate))
                }
            }
            
            // Start the earliest overdue routine
            if let earliest = overdueRoutines.min(by: { $0.1 < $1.1 }) {
                Task { @MainActor [weak self] in
                    self?.startRoutine(earliest.0)
                }
            }
        }
    }
    
    private func calculateTodayOccurrence(for scheduledTime: Date, using calendar: Calendar) -> Date? {
        let now = Date()
        var components = calendar.dateComponents([.hour, .minute], from: scheduledTime)
        components.year = calendar.component(.year, from: now)
        components.month = calendar.component(.month, from: now)
        components.day = calendar.component(.day, from: now)
        
        return calendar.date(from: components)
    }
    
    func getNextScheduledRoutine() -> Routine? {
        var result: Routine?
        
        context.performAndWait { [weak self] in
            guard let self = self else { return }
            
            let calendar = Calendar.current
            let now = Date()
            let routines = self.fetchRoutines()
            
            var nextRoutines: [(Routine, Date)] = []
            
            for routine in routines {
                guard routine.isScheduled, let scheduledTime = routine.scheduledTime else { continue }
                
                guard let nextDate = self.calculateNextOccurrence(for: scheduledTime, from: now, using: calendar) else {
                    continue
                }
                
                nextRoutines.append((routine, nextDate))
            }
            
            result = nextRoutines.min(by: { $0.1 < $1.1 })?.0
        }
        
        return result
    }
    
    // MARK: - Routine Control
    func startRoutine(_ routine: Routine) {
        guard !isRoutineActive else {
            logger.warning("Attempted to start routine while another is active")
            return
        }
        guard !routine.cardsArray.isEmpty else {
            logger.warning("Attempted to start empty routine")
            return
        }
        
        currentRoutine = routine
        isRoutineActive = true
        currentCardIndex = 0
        
        context.perform { [weak self] in
            self?.resetAllTodos(for: routine)
        }
        
        startCurrentCard()
        logger.info("Started routine: \(routine.name)")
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
        logger.debug("Started card: \(card.title)")
    }
    
    func scheduleCardTimeout(for card: Card) {
        timer?.invalidate()
        
        let timeInterval = TimeInterval(card.durationMinutes * 60)
        let cardID = card.id
        
        timer = Timer.scheduledTimer(withTimeInterval: timeInterval, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                // Fetch card by ID to avoid stale reference
                guard let self = self,
                      let routine = self.currentRoutine,
                      let card = routine.cardsArray.first(where: { $0.id == cardID }) else {
                    return
                }
                self.cardTimeExpired(for: card)
            }
        }
    }
    
    func cardTimeExpired(for card: Card) {
        guard !isCardComplete(card) else {
            moveToNextCard()
            return
        }
        
        isAlarmSounding = true
        triggerAlarm(for: card)
        logger.info("Card time expired: \(card.title)")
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
        
        guard isCardComplete(card) else {
            logger.warning("Attempted to complete card with incomplete todos")
            return
        }
        
        isAlarmSounding = false
        cancelAlarm()
        moveToNextCard()
        logger.info("Completed card: \(card.title)")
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
        let routineName = currentRoutine?.name ?? "Unknown"
        
        currentRoutine = nil
        isRoutineActive = false
        currentCardIndex = 0
        currentCardStartTime = nil
        isAlarmSounding = false
        timer?.invalidate()
        cancelAlarm()
        
        logger.info("Completed routine: \(routineName)")
        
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
        
        UNUserNotificationCenter.current().add(request) { [weak self] error in
            if let error = error {
                self?.logger.error("Error showing notification: \(error.localizedDescription)")
            }
        }
        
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
        
        let snoozeInterval = TimeInterval(card.snoozeMinutes * 60)
        let cardID = card.id
        
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: snoozeInterval, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self,
                      let routine = self.currentRoutine,
                      let card = routine.cardsArray.first(where: { $0.id == cardID }) else {
                    return
                }
                self.cardTimeExpired(for: card)
            }
        }
        
        logger.debug("Snoozed card for \(card.snoozeMinutes) minutes")
    }
    
    // MARK: - Data Access
    func fetchRoutines() -> [Routine] {
        let request: NSFetchRequest<Routine> = Routine.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Routine.orderIndex, ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            logger.error("Error fetching routines: \(error.localizedDescription)")
            return []
        }
    }
    
    func fetchRoutinesSortedByNextOccurrence() -> [Routine] {
        var result: [Routine] = []
        
        context.performAndWait { [weak self] in
            guard let self = self else { return }
            
            let routines = self.fetchRoutines()
            let calendar = Calendar.current
            let now = Date()
            
            var routinesWithTime: [(Routine, Date?)] = routines.map { routine in
                guard routine.isScheduled, let scheduledTime = routine.scheduledTime else {
                    return (routine, nil)
                }
                
                let nextDate = self.calculateNextOccurrence(for: scheduledTime, from: now, using: calendar)
                return (routine, nextDate)
            }
            
            result = routinesWithTime.sorted { lhs, rhs in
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
        
        return result
    }
    
    func createDefaultRoutine() -> Routine {
        var result: Routine!
        
        context.performAndWait { [weak self] in
            guard let self = self else { return }
            
            let routine = Routine(context: self.context)
            routine.id = UUID()
            routine.name = "Bedtime Routine"
            routine.isEnabled = true
            routine.orderIndex = 0
            
            let calendar = Calendar.current
            var components = DateComponents()
            components.hour = 20
            components.minute = 0
            routine.scheduledTime = calendar.date(from: components)
            
            let card1 = Card(context: self.context)
            card1.id = UUID()
            card1.title = "Prepare for bed"
            card1.durationMinutes = 30
            card1.snoozeMinutes = 5
            card1.orderIndex = 0
            card1.alarmSoundName = "Sosumi"
            card1.routine = routine
            
            let todo1 = TodoItem(context: self.context)
            todo1.id = UUID()
            todo1.title = "Brush teeth"
            todo1.isCompleted = false
            todo1.orderIndex = 0
            todo1.card = card1
            
            let todo2 = TodoItem(context: self.context)
            todo2.id = UUID()
            todo2.title = "Wash face"
            todo2.isCompleted = false
            todo2.orderIndex = 1
            todo2.card = card1
            
            let card2 = Card(context: self.context)
            card2.id = UUID()
            card2.title = "Wind down"
            card2.durationMinutes = 20
            card2.snoozeMinutes = 5
            card2.orderIndex = 1
            card2.alarmSoundName = "Glass"
            card2.routine = routine
            
            let todo3 = TodoItem(context: self.context)
            todo3.id = UUID()
            todo3.title = "Read"
            todo3.isCompleted = false
            todo3.orderIndex = 0
            todo3.card = card2
            
            do {
                try self.context.save()
                self.logger.info("Created default routine")
            } catch {
                self.logger.error("Error creating default routine: \(error.localizedDescription)")
            }
            
            result = routine
        }
        
        return result
    }
    
    private func resetAllTodos(for routine: Routine) {
        let cards = routine.cardsArray
        for card in cards {
            for todo in card.todosArray {
                todo.isCompleted = false
            }
        }
        
        do {
            try context.save()
            logger.debug("Reset todos for routine: \(routine.name)")
        } catch {
            logger.error("Error resetting todos: \(error.localizedDescription)")
        }
    }
}
