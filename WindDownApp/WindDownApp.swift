import SwiftUI
import UserNotifications

@main
struct WindDownApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    var routineManager: RoutineManager?
    var routineWindows: [UUID: NSWindow] = [:]  // Track windows by routine ID
    var activeRoutineWindow: NSWindow?  // Track active routine window
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon - this is a menu bar app
        NSApp.setActivationPolicy(.accessory)
        
        // Initialize routine manager
        routineManager = RoutineManager.shared
        
        // Create menu bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "moon.stars.fill", accessibilityDescription: "Wind Down")
            button.action = #selector(togglePopover)
            button.target = self
        }
        
        // Create popover with just the routine list
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(
            rootView: PopoverContentView(
                onRoutineTap: { [weak self] routine in
                    self?.openRoutineWindow(for: routine)
                },
                onStartRoutine: { [weak self] routine in
                    self?.startRoutineInWindow(routine)
                }
            )
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext as NSManagedObjectContext)
        )
        self.popover = popover
        
        // Request notification permissions
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
            } else if let error = error {
                print("Error requesting notification permission: \(error)")
            }
        }
        
        // Set notification delegate
        UNUserNotificationCenter.current().delegate = self
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        // Clean up timers and resources
        routineManager?.cleanup()
    }
    
    @objc func togglePopover() {
        if let button = statusItem?.button {
            if let popover = popover {
                if popover.isShown {
                    popover.performClose(nil)
                } else {
                    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                }
            }
        }
    }
    
    func openRoutineWindow(for routine: Routine) {
        print("Opening routine window for: \(routine.name)")
        
        // Close popover when opening a window
        popover?.performClose(nil)
        
        // Close all other routine windows and open this one
        for (id, window) in routineWindows {
            if id != routine.id {
                window.close()
            }
        }
        
        // If window already exists, bring it to front
        if let existingWindow = routineWindows[routine.id] {
            print("Window already exists, bringing to front")
            existingWindow.makeKeyAndOrderFront(nil)
            existingWindow.orderFrontRegardless()
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        print("Creating new window")
        
        // Create new window for editing routine
        let contentView = RoutineDetailView(routine: routine)
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
        
        let hostingController = NSHostingController(rootView: contentView)
        
        let window = NSWindow(contentViewController: hostingController)
        window.title = routine.name
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 500, height: 600))
        window.center()
        window.isReleasedWhenClosed = false
        window.level = .floating
        
        // Capture the ID value (not the routine object)
        let routineID = routine.id
        
        // Store window reference
        routineWindows[routineID] = window
        
        // Remove window when closed
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            print("Window closed")
            self?.routineWindows.removeValue(forKey: routineID)
        }
        
        print("Making window visible")
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        print("Window should be visible now")
    }
    
    func startRoutineInWindow(_ routine: Routine) {
        // Close popover
        popover?.performClose(nil)
        
        // Start the routine on main actor
        Task { @MainActor [weak self] in
            self?.routineManager?.startRoutine(routine)
        }
        
        // Create window for active routine
        let contentView = ActiveRoutineView(showingAllRoutinesEdit: .constant(false))
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext as NSManagedObjectContext)
        
        let hostingController = NSHostingController(rootView: contentView)
        
        let window = NSWindow(contentViewController: hostingController)
        window.title = "\(routine.name) - Active"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.setContentSize(NSSize(width: 400, height: 600))
        window.center()
        window.isReleasedWhenClosed = false
        
        // Close active window when closed
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            self?.activeRoutineWindow = nil
        }
        
        activeRoutineWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// Handle notification actions
extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, 
                              didReceive response: UNNotificationResponse, 
                              withCompletionHandler completionHandler: @escaping () -> Void) {
        if response.actionIdentifier == "SNOOZE_ACTION" {
            Task { @MainActor [weak self] in
                self?.routineManager?.snoozeCurrentCard()
            }
        } else if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            // Notification tapped - show window
            Task { @MainActor [weak self] in
                self?.togglePopover()
            }
        }
        completionHandler()
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                              willPresent notification: UNNotification,
                              withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }
}
