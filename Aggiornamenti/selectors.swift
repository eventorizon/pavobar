import AppKit
import Sparkle
@main struct Check {
 static func main() {
    let c=Updates()
    for name in ["supportsGentleScheduledUpdateReminders","standardUserDriverShouldHandleShowingScheduledUpdate:andInImmediateFocus:","standardUserDriverWillHandleShowingUpdate:forUpdate:state:","standardUserDriverDidReceiveUserAttentionForUpdate:","standardUserDriverWillFinishUpdateSession"]{
        precondition(c.responds(to:NSSelectorFromString(name)),name)
    }
 }
}
