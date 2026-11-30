import Foundation

public enum GreetingTrigger { case click, preview, launch, idle, reminder }
public enum GreetingPolicy {
    public static func allows(_ trigger: GreetingTrigger, enabled: Bool, quiet: Bool, focusMuted: Bool) -> Bool {
        guard !quiet, !focusMuted else { return false }
        switch trigger {
        case .click: return enabled
        case .preview: return true
        case .launch, .idle, .reminder: return false
        }
    }
}
