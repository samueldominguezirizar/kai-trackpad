import AppKit
import CoreAudio
import ApplicationServices
import QuartzCore

let application = NSApplication.shared
let controller = TrackpadApp()
application.setActivationPolicy(.regular)
application.delegate = controller
application.run()
