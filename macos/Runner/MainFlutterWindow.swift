import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()

    title = "金庸群侠世界"
    if let screen = screen ?? NSScreen.main {
      let available = screen.visibleFrame.size
      setContentSize(NSSize(width: min(1100, available.width * 0.92),
                            height: min(720, available.height * 0.88)))
      center()
    }
  }
}
