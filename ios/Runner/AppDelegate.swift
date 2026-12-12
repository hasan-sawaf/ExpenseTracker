import CoreText
import Flutter
import ObjectiveC.runtime
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    ExpenseTrackerAppFont.registerBundledFontsIfNeeded()
    ExpenseTrackerTabBarSwizzle.installIfNeeded()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    ExpenseTrackerAppFont.registerBundledFontsIfNeeded()
    ExpenseTrackerTabBarSwizzle.installIfNeeded()
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    ExpenseTrackerLiquidGlassPlugin.register(with: engineBridge.applicationRegistrar)
    ExpenseTrackerTabBarSwizzle.attachMethodChannel(
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    ExpenseTrackerBackdropSnapshot.attach(
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    ExpenseTrackerAppInfoChannel.attach(
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
  }
}

// MARK: - Native App Font Registry (PlusJakartaSans + Cairo with CoreText Cascade)

fileprivate enum ExpenseTrackerAppFont {
  private static var didRegisterFonts = false

  static func registerBundledFontsIfNeeded() {
    guard !didRegisterFonts else { return }
    didRegisterFonts = true

    var candidateDirs: [URL] = [
      Bundle.main.bundleURL.appendingPathComponent(
        "Frameworks/App.framework/flutter_assets/assets/fonts",
        isDirectory: true
      ),
      Bundle.main.bundleURL.appendingPathComponent(
        "flutter_assets/assets/fonts",
        isDirectory: true
      ),
    ]

    for bundle in Bundle.allFrameworks {
      candidateDirs.append(
        bundle.bundleURL.appendingPathComponent(
          "flutter_assets/assets/fonts",
          isDirectory: true
        )
      )
      candidateDirs.append(
        bundle.bundleURL.appendingPathComponent(
          "assets/fonts",
          isDirectory: true
        )
      )
    }

    var seenUrls = Set<URL>()
    let fm = FileManager.default
    for dir in candidateDirs {
      guard let files = try? fm.contentsOfDirectory(
        at: dir,
        includingPropertiesForKeys: nil,
        options: [.skipsHiddenFiles]
      ) else { continue }
      for url in files where url.pathExtension.lowercased() == "ttf" {
        if seenUrls.insert(url).inserted {
          CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
      }
    }
  }

  static func containsArabic(_ text: String) -> Bool {
    for scalar in text.unicodeScalars {
      let v = scalar.value
      if (v >= 0x0600 && v <= 0x06FF) ||
          (v >= 0x0750 && v <= 0x077F) ||
          (v >= 0x0870 && v <= 0x08FF) ||
          (v >= 0xFB50 && v <= 0xFDFF) ||
          (v >= 0xFE70 && v <= 0xFEFF) {
        return true
      }
    }
    return false
  }

  static func font(
    size: CGFloat,
    weight: UIFont.Weight,
    isArabic: Bool,
    text: String? = nil
  ) -> UIFont {
    registerBundledFontsIfNeeded()

    let preferCairo = isArabic || (text.map(containsArabic) ?? false)
    let suffix: String
    if weight.rawValue >= UIFont.Weight.heavy.rawValue {
      suffix = "ExtraBold"
    } else if weight.rawValue >= UIFont.Weight.bold.rawValue {
      suffix = "Bold"
    } else if weight.rawValue >= UIFont.Weight.semibold.rawValue {
      suffix = "SemiBold"
    } else if weight.rawValue >= UIFont.Weight.medium.rawValue {
      suffix = "Medium"
    } else {
      suffix = "Regular"
    }

    let primaryName = preferCairo ? "Cairo-\(suffix)" : "PlusJakartaSans-\(suffix)"
    let fallbackName = preferCairo ? "PlusJakartaSans-\(suffix)" : "Cairo-\(suffix)"

    if let primary = UIFont(name: primaryName, size: size) {
      if let fallback = UIFont(name: fallbackName, size: size) {
        let cascaded = primary.fontDescriptor.addingAttributes([
          UIFontDescriptor.AttributeName.cascadeList: [fallback.fontDescriptor]
        ])
        return UIFont(descriptor: cascaded, size: size)
      }
      return primary
    }

    if let fallback = UIFont(name: fallbackName, size: size) {
      return fallback
    }
    return UIFont.systemFont(ofSize: size, weight: weight)
  }
}

// MARK: - Native iOS 26 / iOS 27 Liquid Glass PlatformView Registration

fileprivate enum ExpenseTrackerLiquidGlassPlugin {
  private static var registeredMessengers = NSHashTable<AnyObject>.weakObjects()

  static func register(with registrar: FlutterBaseRegistrar) {
    let messenger = registrar.messenger()
    let messengerObj = messenger as AnyObject
    if registeredMessengers.contains(messengerObj) {
      return
    }
    registeredMessengers.add(messengerObj)

    registrar.register(
      ExpenseTrackerLiquidGlassButtonFactory(messenger: messenger),
      withId: "expense_tracker/liquid_glass_button"
    )
    registrar.register(
      ExpenseTrackerLiquidGlassSegmentedFactory(messenger: messenger),
      withId: "expense_tracker/liquid_glass_segmented"
    )
  }

  static func colorFromARGB(_ argb: Int) -> UIColor {
    let a = CGFloat((argb >> 24) & 0xFF) / 255.0
    let r = CGFloat((argb >> 16) & 0xFF) / 255.0
    let g = CGFloat((argb >> 8) & 0xFF) / 255.0
    let b = CGFloat(argb & 0xFF) / 255.0
    return UIColor(red: r, green: g, blue: b, alpha: a)
  }
}

// MARK: - Native Liquid Glass Button (UIButton.Configuration.glass / .prominentGlass)

fileprivate final class ExpenseTrackerLiquidGlassButtonFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    ExpenseTrackerLiquidGlassButtonPlatformView(
      frame: frame,
      viewId: viewId,
      args: args,
      messenger: messenger
    )
  }
}

/// Synchronously sizes its hosted native UIKit control inside
/// `UIView.performWithoutAnimation` the instant Flutter assigns non-zero
/// PlatformView bounds — eliminating AutoLayout deferral and Frame-0 black
/// `CABackdropLayer` artifacts when `UiKitView` starts at `CGRect.zero`.
fileprivate final class _ImmediateLayoutContainer: UIView {
  weak var hostedControl: UIView?
  var clipToCapsule: Bool = false

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let hosted = hostedControl else { return }
    guard bounds.width > 0, bounds.height > 0 else {
      hosted.isHidden = true
      return
    }
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    defer { CATransaction.commit() }
    UIView.performWithoutAnimation {
      if clipToCapsule {
        clipsToBounds = true
        if #available(iOS 26.0, *) {
          cornerConfiguration = .capsule()
        } else {
          layer.cornerCurve = .continuous
          layer.cornerRadius = min(bounds.width, bounds.height) * 0.5
        }
      }
      if hosted.frame != bounds {
        hosted.frame = bounds
        hosted.layoutIfNeeded()
      }
      if hosted.isHidden {
        hosted.isHidden = false
      }
    }
  }
}

fileprivate final class ExpenseTrackerLiquidGlassButtonPlatformView: NSObject, FlutterPlatformView {
  private let channel: FlutterMethodChannel
  private let container: _ImmediateLayoutContainer
  private let button: UIButton

  private var label: String = ""
  private var sfSymbol: String?
  private var variant: String = "prominent"
  private var filledDestructive: Bool = false
  private var isIconOnly: Bool = false
  private var isCompact: Bool = false
  private var isEnabled: Bool = true
  private var isLoading: Bool = false
  private var isDark: Bool = false
  private var isRtl: Bool = false
  private var isArabic: Bool = false
  private var fontSize: CGFloat = 15.0
  private var iconSize: CGFloat = 17.0
  private var horizontalPadding: CGFloat?
  private var tint: UIColor?

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    self.channel = FlutterMethodChannel(
      name: "expense_tracker/liquid_glass_button_\(viewId)",
      binaryMessenger: messenger
    )
    self.container = _ImmediateLayoutContainer(frame: frame)
    self.button = UIButton(type: .system)
    super.init()

    container.backgroundColor = .clear
    container.isOpaque = false
    container.clipsToBounds = true
    container.hostedControl = button

    button.backgroundColor = .clear
    button.isOpaque = false
    button.frame = container.bounds
    button.isHidden = container.bounds.width <= 0 || container.bounds.height <= 0
    button.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    button.addTarget(self, action: #selector(handleTap), for: .touchUpInside)
    container.addSubview(button)

    if let dict = args as? [String: Any] {
      applyParams(dict)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "update":
        if let dict = call.arguments as? [String: Any] {
          self.applyParams(dict)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { container }

  @objc private func handleTap() {
    guard isEnabled && !isLoading else { return }
    channel.invokeMethod("pressed", arguments: nil)
  }

  private func applyParams(_ dict: [String: Any]) {
    let prevIsDark = isDark
    if let v = dict["label"] as? String { label = v }
    if dict.keys.contains("sfSymbol") {
      sfSymbol = dict["sfSymbol"] as? String
    }
    if let v = dict["variant"] as? String { variant = v }
    if let v = dict["filledDestructive"] as? NSNumber { filledDestructive = v.boolValue }
    if let v = dict["isIconOnly"] as? NSNumber { isIconOnly = v.boolValue }
    if let v = dict["isCompact"] as? NSNumber { isCompact = v.boolValue }
    if let v = dict["enabled"] as? NSNumber { isEnabled = v.boolValue }
    if let v = dict["isLoading"] as? NSNumber { isLoading = v.boolValue }
    if let v = dict["isDark"] as? NSNumber { isDark = v.boolValue }
    if let v = dict["isRtl"] as? NSNumber { isRtl = v.boolValue }
    if let v = dict["isArabic"] as? NSNumber {
      isArabic = v.boolValue
    } else {
      isArabic = isRtl
    }
    if let v = dict["fontSize"] as? NSNumber { fontSize = CGFloat(truncating: v) }
    if let v = dict["iconSize"] as? NSNumber { iconSize = CGFloat(truncating: v) }
    if dict.keys.contains("horizontalPadding") {
      if let v = dict["horizontalPadding"] as? NSNumber {
        horizontalPadding = CGFloat(truncating: v)
      } else {
        horizontalPadding = nil
      }
    }
    if dict.keys.contains("tint") {
      if let n = dict["tint"] as? NSNumber {
        tint = ExpenseTrackerLiquidGlassPlugin.colorFromARGB(n.intValue)
      } else {
        tint = nil
      }
    }

    CATransaction.begin()
    CATransaction.setDisableActions(true)
    defer { CATransaction.commit() }

    UIView.performWithoutAnimation {
      let shouldClip = variant != "plain"
      container.clipToCapsule = shouldClip
      container.clipsToBounds = shouldClip
      if shouldClip {
        if #available(iOS 26.0, *) {
          container.cornerConfiguration = .capsule()
        } else if container.bounds.width > 0, container.bounds.height > 0 {
          container.layer.cornerCurve = .continuous
          container.layer.cornerRadius = min(container.bounds.width, container.bounds.height) * 0.5
        }
      }
      if prevIsDark != isDark {
        // Cancel any in-flight old-theme glass press highlight before switching
        // UIUserInterfaceStyle so iOS 26/27 never flashes a square backdrop
        // artifact underneath circular buttons like the Moon/Sun theme toggle.
        button.isHighlighted = false
      }
      if #available(iOS 13.0, *) {
        let nextStyle: UIUserInterfaceStyle = isDark ? .dark : .light
        if container.overrideUserInterfaceStyle != nextStyle || prevIsDark != isDark {
          container.overrideUserInterfaceStyle = nextStyle
        }
      }
      let nextSemantic: UISemanticContentAttribute = isRtl ? .forceRightToLeft : .forceLeftToRight
      if button.semanticContentAttribute != nextSemantic {
        button.semanticContentAttribute = nextSemantic
      }
      let nextEnabled = isEnabled && !isLoading
      if button.isEnabled != nextEnabled {
        button.isEnabled = nextEnabled
      }
      rebuildConfiguration()
      button.layoutIfNeeded()
    }
  }

  private func rebuildConfiguration() {
    if #available(iOS 15.0, *) {
      let isProminent = variant == "prominent" || (variant == "destructive" && filledDestructive)
      var config: UIButton.Configuration

      if #available(iOS 26.0, *) {
        switch variant {
        case "prominent":
          config = .prominentGlass()
        case "destructive":
          config = filledDestructive ? .prominentGlass() : .glass()
        case "tinted":
          config = .glass()
        case "plain":
          config = .plain()
        default:
          config = .glass()
        }
      } else {
        switch variant {
        case "prominent":
          config = .filled()
        case "destructive":
          config = filledDestructive ? .filled() : .tinted()
        case "plain":
          config = .plain()
        default:
          config = .tinted()
        }
      }

      config.cornerStyle = .capsule

      if isProminent {
        if let t = tint {
          config.baseBackgroundColor = t
        }
        config.baseForegroundColor = .white
      } else {
        if let t = tint {
          config.baseForegroundColor = t
          if variant == "tinted" {
            config.baseBackgroundColor = t.withAlphaComponent(0.14)
          }
        } else if #available(iOS 13.0, *) {
          config.baseForegroundColor = .label
        }
      }

      if isIconOnly {
        config.title = nil
        config.contentInsets = .zero
      } else {
        config.title = isLoading ? nil : label
        config.titleLineBreakMode = .byTruncatingTail
        let weight: UIFont.Weight = isProminent ? .bold : .semibold
        let resolvedFont = ExpenseTrackerAppFont.font(
          size: fontSize,
          weight: weight,
          isArabic: isArabic,
          text: label
        )
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
          var outgoing = incoming
          outgoing.font = resolvedFont
          return outgoing
        }
        let hPad = horizontalPadding ?? (variant == "plain" ? 8.0 : (isCompact ? 12.0 : 16.0))
        if variant == "plain" {
          config.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: hPad, bottom: 4, trailing: hPad)
        } else if isCompact {
          config.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: hPad, bottom: 5, trailing: hPad)
        } else {
          config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: hPad, bottom: 10, trailing: hPad)
        }
      }

      if !isLoading, let symbolName = sfSymbol, !symbolName.isEmpty {
        if symbolName == "brand.google" {
          config.image = Self.renderGoogleMark(size: max(18, iconSize))
          config.preferredSymbolConfigurationForImage = nil
          config.imagePadding = 10
          config.imagePlacement = .leading
        } else if let symbolImg = UIImage(systemName: symbolName) {
          config.image = symbolImg
          config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(
            pointSize: iconSize,
            weight: .semibold
          )
          config.imagePadding = isIconOnly ? 0 : 6
          config.imagePlacement = .leading
        } else {
          config.image = nil
        }
      } else {
        config.image = nil
      }

      config.showsActivityIndicator = isLoading
      button.configuration = config
      button.titleLabel?.adjustsFontForContentSizeCategory = false
      button.titleLabel?.adjustsFontSizeToFitWidth = true
      button.titleLabel?.minimumScaleFactor = 0.72
      button.titleLabel?.allowsDefaultTighteningForTruncation = true
    } else {
      button.setTitle(isIconOnly || isLoading ? nil : label, for: .normal)
      let isProminentLegacy = variant == "prominent" || (variant == "destructive" && filledDestructive)
      let weight: UIFont.Weight = isProminentLegacy ? .bold : .semibold
      button.titleLabel?.font = ExpenseTrackerAppFont.font(
        size: fontSize,
        weight: weight,
        isArabic: isArabic,
        text: label
      )
      button.titleLabel?.adjustsFontSizeToFitWidth = true
      button.titleLabel?.minimumScaleFactor = 0.72
      if let symbolName = sfSymbol, !symbolName.isEmpty {
        if symbolName == "brand.google" {
          button.setImage(Self.renderGoogleMark(size: max(18, iconSize)), for: .normal)
        } else {
          button.setImage(UIImage(systemName: symbolName), for: .normal)
        }
      }
    }
  }

  private static var googleMarkCache: [Int: UIImage] = [:]

  /// Renders the official 4-color Google "G" mark at native retina resolution
  /// with `.alwaysOriginal` so Apple's `UIButton.Configuration.glass()` keeps
  /// all four vivid brand colors intact on top of optical Liquid Glass.
  private static func renderGoogleMark(size: CGFloat) -> UIImage {
    let key = Int(size.rounded())
    if let cached = googleMarkCache[key] {
      return cached
    }

    let format = UIGraphicsImageRendererFormat.preferred()
    format.opaque = false
    let renderer = UIGraphicsImageRenderer(
      size: CGSize(width: size, height: size),
      format: format
    )
    let img = renderer.image { ctx in
      let cg = ctx.cgContext
      let center = CGPoint(x: size / 2, y: size / 2)
      let stroke = size * 0.21
      let radius = (size - stroke) / 2

      func drawArc(start: CGFloat, sweep: CGFloat, hex: UInt32) {
        let color = UIColor(
          red: CGFloat((hex >> 16) & 0xFF) / 255.0,
          green: CGFloat((hex >> 8) & 0xFF) / 255.0,
          blue: CGFloat(hex & 0xFF) / 255.0,
          alpha: 1.0
        )
        cg.saveGState()
        cg.setStrokeColor(color.cgColor)
        cg.setLineWidth(stroke)
        cg.setLineCap(.butt)
        cg.addArc(
          center: center,
          radius: radius,
          startAngle: start,
          endAngle: start + sweep,
          clockwise: false
        )
        cg.strokePath()
        cg.restoreGState()
      }

      // Red (top-left -> top-right)
      drawArc(start: -.pi * 0.84, sweep: .pi * 0.62, hex: 0xEA4335)
      // Yellow (left)
      drawArc(start: .pi * 0.78, sweep: .pi * 0.39, hex: 0xFBBC05)
      // Green (bottom)
      drawArc(start: .pi * 0.19, sweep: .pi * 0.60, hex: 0x34A853)
      // Blue (right bottom curve)
      drawArc(start: -.pi * 0.03, sweep: .pi * 0.24, hex: 0x4285F4)

      // Blue horizontal crossbar of the "G"
      let blue = UIColor(
        red: 0x42 / 255.0,
        green: 0x85 / 255.0,
        blue: 0xF4 / 255.0,
        alpha: 1.0
      )
      cg.setFillColor(blue.cgColor)
      let barHeight = stroke * 0.96
      cg.fill(
        CGRect(
          x: center.x,
          y: center.y - barHeight / 2,
          width: size / 2 - stroke * 0.05,
          height: barHeight
        )
      )
    }.withRenderingMode(.alwaysOriginal)

    googleMarkCache[key] = img
    return img
  }
}

// MARK: - Native iOS 26/27 Liquid Glass Segmented Control (UIGlassEffect + UITabBar-Grade 120Hz Physics)

fileprivate final class ExpenseTrackerLiquidGlassSegmentedFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    ExpenseTrackerLiquidGlassSegmentedPlatformView(
      frame: frame,
      viewId: viewId,
      args: args,
      messenger: messenger
    )
  }
}

/// Weak proxy target for `CADisplayLink` so segmented controls never leak.
fileprivate final class _DisplayLinkProxy: NSObject {
  weak var owner: ExpenseTrackerLiquidGlassSegmentedControl?

  init(owner: ExpenseTrackerLiquidGlassSegmentedControl) {
    self.owner = owner
    super.init()
  }

  @objc func step(_ link: CADisplayLink) {
    owner?.handleDisplayLinkTick(link)
  }
}

/// Authentic native iOS 26/27 Liquid Glass segmented switch modeled directly on
/// Apple's `UITabBar` interactive glass lens:
/// - **Track**: `UIVisualEffectView(effect: UIGlassEffect(style: .regular))` capsule.
/// - **Resting selection**: Clean soft-tinted translucent Liquid Glass pill behind
///   razor-sharp labels/SF Symbols (matching `UITabBar`'s resting tab pill).
/// - **Hold & swipe lens**: Crystal-clear `UIGlassEffect(style: .clear)`
///   (`isInteractive = true`) magnifying glass bubble floating over the segments
///   with 120 FPS spring physics, velocity-driven elastic stretch, rubber-band
///   edge bounce, and continuous RGB color crossfade across colored segments.
/// - **Zero mid-drag jank**: Fires `onCommitIndex` only on touch release/tap so
///   Flutter never rebuilds pages mid-swipe.
fileprivate final class ExpenseTrackerLiquidGlassSegmentedControl: UIControl {
  var onCommitIndex: ((Int) -> Void)?

  private let trackView = UIVisualEffectView(effect: nil)
  private let trackTintOverlay = UIView()

  private let settledPillView = UIVisualEffectView(effect: nil)
  private let settledTintOverlay = UIView()

  private let itemsContainer = UIView()

  private let dragLensView = UIVisualEffectView(effect: nil)
  private let dragLensTintOverlay = UIView()

  private final class SegmentSlotView: UIView {
    let stack = UIStackView()
    let iconView = UIImageView()
    let label = UILabel()

    override init(frame: CGRect) {
      super.init(frame: frame)
      isUserInteractionEnabled = false
      backgroundColor = .clear

      stack.axis = .horizontal
      stack.alignment = .center
      stack.distribution = .fill
      stack.spacing = 5
      stack.isUserInteractionEnabled = false
      stack.translatesAutoresizingMaskIntoConstraints = false

      iconView.contentMode = .scaleAspectFit
      iconView.setContentHuggingPriority(.required, for: .horizontal)
      iconView.setContentCompressionResistancePriority(.required, for: .horizontal)

      label.textAlignment = .center
      label.numberOfLines = 1
      label.lineBreakMode = .byTruncatingTail
      label.adjustsFontSizeToFitWidth = true
      label.minimumScaleFactor = 0.78

      stack.addArrangedSubview(iconView)
      stack.addArrangedSubview(label)
      addSubview(stack)

      NSLayoutConstraint.activate([
        stack.centerXAnchor.constraint(equalTo: centerXAnchor),
        stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 6),
        stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -6),
      ])
    }

    required init?(coder: NSCoder) {
      fatalError("init(coder:) has not been implemented")
    }
  }

  private var slotViews: [SegmentSlotView] = []

  // Configuration state
  private var labels: [String] = []
  private var sfSymbols: [String] = []
  private var segmentTints: [UIColor?] = []
  private var committedLogicalIndex: Int = 0
  private var isDarkMode: Bool = false
  private var isRtlMode: Bool = false
  private var directionLocked: Bool = false
  private var fontSize: CGFloat = 13.0

  // Continuous 120 FPS spring & gesture state
  private var visualSlot: CGFloat = 0.0
  private var targetVisualSlot: CGFloat = 0.0
  private var visualSlotVelocity: CGFloat = 0.0

  private var holdAmount: CGFloat = 0.0
  private var targetHoldAmount: CGFloat = 0.0
  private var holdVelocity: CGFloat = 0.0

  private var tapBloomAmount: CGFloat = 0.0
  private var tapBloomVelocity: CGFloat = 0.0

  private var smoothedDragVelocityX: CGFloat = 0.0
  private var isTrackingTouch: Bool = false
  private var isHoldingLens: Bool = false
  private var touchDownPoint: CGPoint = .zero
  private var lastTouchPoint: CGPoint = .zero
  private var lastTouchTimestamp: CFTimeInterval = 0
  private var lastHapticVisualIndex: Int = -1

  private var holdDelayTimer: Timer?
  private var displayLink: CADisplayLink?
  private var lastFrameTimestamp: CFTimeInterval = 0
  private let selectionFeedback = UISelectionFeedbackGenerator()

  var isActivelyTracking: Bool { isTrackingTouch }

  private var effectiveRtl: Bool { !directionLocked && isRtlMode }

  private func logicalToVisual(_ logical: Int) -> Int {
    guard !labels.isEmpty else { return 0 }
    let clamped = max(0, min(labels.count - 1, logical))
    return effectiveRtl ? (labels.count - 1 - clamped) : clamped
  }

  private func visualToLogical(_ visual: Int) -> Int {
    guard !labels.isEmpty else { return 0 }
    let clamped = max(0, min(labels.count - 1, visual))
    return effectiveRtl ? (labels.count - 1 - clamped) : clamped
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    setupViews()
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  deinit {
    teardownTimers()
  }

  override func willMove(toWindow newWindow: UIWindow?) {
    super.willMove(toWindow: newWindow)
    if newWindow == nil {
      teardownTimers()
    }
  }

  private func teardownTimers() {
    holdDelayTimer?.invalidate()
    holdDelayTimer = nil
    displayLink?.invalidate()
    displayLink = nil
  }

  private func setupViews() {
    backgroundColor = .clear
    isOpaque = false
    clipsToBounds = false
    isMultipleTouchEnabled = false

    // 1. Liquid Glass Track Capsule
    trackView.isUserInteractionEnabled = false
    trackTintOverlay.isUserInteractionEnabled = false
    trackTintOverlay.clipsToBounds = true
    trackTintOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    trackView.contentView.addSubview(trackTintOverlay)
    addSubview(trackView)

    // 2. Settled Active Liquid Glass Pill (sits BEHIND crisp labels/icons)
    settledPillView.isUserInteractionEnabled = false
    settledTintOverlay.isUserInteractionEnabled = false
    settledTintOverlay.clipsToBounds = true
    settledTintOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    settledPillView.contentView.addSubview(settledTintOverlay)
    addSubview(settledPillView)

    // 3. Segment Labels + Optional SF Symbols
    itemsContainer.isUserInteractionEnabled = false
    itemsContainer.backgroundColor = .clear
    itemsContainer.clipsToBounds = false
    addSubview(itemsContainer)

    // 4. Crystal-Clear Magnifying Liquid Glass Drag Lens (sits ABOVE labels/icons)
    dragLensView.isUserInteractionEnabled = false
    dragLensView.alpha = 0.0
    dragLensTintOverlay.isUserInteractionEnabled = false
    dragLensTintOverlay.clipsToBounds = true
    dragLensTintOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    dragLensView.contentView.addSubview(dragLensTintOverlay)
    addSubview(dragLensView)

    // Configure authentic iOS 26/27 UIGlassEffect once (never reallocated mid-drag!)
    // Keep clipsToBounds = false on iOS 26+ glass views so native Apple specular
    // rims and glass elevation shadows render unclipped, while rounding inner
    // tint overlays to the exact capsule geometry.
    if #available(iOS 26.0, *) {
      trackView.clipsToBounds = false
      settledPillView.clipsToBounds = false
      dragLensView.clipsToBounds = false

      let trackGlass = UIGlassEffect(style: .regular)
      trackView.effect = trackGlass
      trackView.cornerConfiguration = .capsule()
      trackTintOverlay.cornerConfiguration = .capsule()

      let settledGlass = UIGlassEffect(style: .regular)
      settledPillView.effect = settledGlass
      settledPillView.cornerConfiguration = .capsule()
      settledTintOverlay.cornerConfiguration = .capsule()

      let clearLens = UIGlassEffect(style: .clear)
      clearLens.isInteractive = true
      dragLensView.effect = clearLens
      dragLensView.cornerConfiguration = .capsule()
      dragLensTintOverlay.cornerConfiguration = .capsule()
    } else if #available(iOS 13.0, *) {
      trackView.clipsToBounds = true
      settledPillView.clipsToBounds = true
      dragLensView.clipsToBounds = true
      trackView.effect = UIBlurEffect(style: .systemChromeMaterial)
      settledPillView.effect = UIBlurEffect(style: .systemThinMaterial)
      dragLensView.effect = UIBlurEffect(style: .systemUltraThinMaterial)
    }
  }

  func configure(
    labels: [String],
    sfSymbols: [String],
    segmentTints: [UIColor?],
    selectedIndex: Int,
    isDark: Bool,
    isRtl: Bool,
    directionLocked: Bool,
    enabled: Bool,
    fontSize: CGFloat,
    animated: Bool
  ) {
    let prevCount = self.labels.count
    let prevEffectiveRtl = self.effectiveRtl
    let prevSelected = self.committedLogicalIndex

    self.labels = labels
    self.sfSymbols = sfSymbols
    self.segmentTints = segmentTints
    self.isDarkMode = isDark
    self.isRtlMode = isRtl
    self.directionLocked = directionLocked
    self.isEnabled = enabled
    self.fontSize = fontSize
    self.alpha = enabled ? 1.0 : 0.48

    if #available(iOS 13.0, *) {
      let nextStyle: UIUserInterfaceStyle = isDark ? .dark : .light
      if overrideUserInterfaceStyle != nextStyle {
        overrideUserInterfaceStyle = nextStyle
      }
    }

    let safeSelected = labels.isEmpty ? 0 : max(0, min(labels.count - 1, selectedIndex))
    self.committedLogicalIndex = safeSelected

    if prevCount != labels.count {
      rebuildSlotViews()
    }
    syncSlotContent()
    applyTrackAppearance()

    let nextVisual = CGFloat(logicalToVisual(safeSelected))
    if !animated || prevCount != labels.count || prevEffectiveRtl != self.effectiveRtl {
      visualSlot = nextVisual
      targetVisualSlot = nextVisual
      visualSlotVelocity = 0
      layoutAllGeometry()
      updateColorsAndScales()
    } else if !isTrackingTouch && prevSelected != safeSelected {
      animateSelection(toVisual: Int(nextVisual), withTapBloom: true)
    } else {
      updateColorsAndScales()
    }
  }

  private func rebuildSlotViews() {
    for v in slotViews {
      v.removeFromSuperview()
    }
    slotViews.removeAll(keepingCapacity: true)
    for _ in 0..<labels.count {
      let slot = SegmentSlotView()
      itemsContainer.addSubview(slot)
      slotViews.append(slot)
    }
    setNeedsLayout()
  }

  private func syncSlotContent() {
    let count = labels.count
    guard slotViews.count == count else { return }

    let symbolCfg = UIImage.SymbolConfiguration(
      pointSize: max(11.5, fontSize - 0.5),
      weight: .semibold
    )

    for v in 0..<count {
      let logical = visualToLogical(v)
      let slot = slotViews[v]
      slot.label.text = labels[logical]
      slot.label.font = ExpenseTrackerAppFont.font(
        size: fontSize,
        weight: .semibold,
        isArabic: isRtlMode,
        text: labels[logical]
      )
      slot.stack.semanticContentAttribute = effectiveRtl ? .forceRightToLeft : .forceLeftToRight

      let symbolName = logical < sfSymbols.count ? sfSymbols[logical] : ""
      if !symbolName.isEmpty, let img = UIImage(systemName: symbolName, withConfiguration: symbolCfg) {
        slot.iconView.image = img.withRenderingMode(.alwaysTemplate)
        slot.iconView.isHidden = false
      } else {
        slot.iconView.image = nil
        slot.iconView.isHidden = true
      }
    }
  }

  private func applyTrackAppearance() {
    if isDarkMode {
      trackTintOverlay.backgroundColor = UIColor(white: 1.0, alpha: 0.06)
    } else {
      trackTintOverlay.backgroundColor = UIColor(red: 0.48, green: 0.55, blue: 0.66, alpha: 0.12)
    }
    if #unavailable(iOS 26.0) {
      trackView.layer.borderWidth = 0.65
      trackView.layer.borderColor = isDarkMode
        ? UIColor(white: 1.0, alpha: 0.14).cgColor
        : UIColor(white: 1.0, alpha: 0.72).cgColor
    }
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard bounds.width > 0, bounds.height > 0 else { return }

    trackView.frame = bounds
    trackTintOverlay.frame = trackView.bounds
    itemsContainer.frame = bounds

    if #unavailable(iOS 26.0) {
      let r = bounds.height * 0.5
      trackView.layer.cornerRadius = r
    }

    let count = slotViews.count
    if count > 0 {
      let slotW = bounds.width / CGFloat(count)
      for v in 0..<count {
        slotViews[v].frame = CGRect(
          x: slotW * CGFloat(v),
          y: 0,
          width: slotW,
          height: bounds.height
        )
      }
    }

    layoutAllGeometry()
    updateColorsAndScales()
  }

  private func layoutAllGeometry() {
    let count = labels.count
    guard count > 0, bounds.width > 0, bounds.height > 0 else { return }

    let slotW = bounds.width / CGFloat(count)
    let inset: CGFloat = 3.0
    let settledW = max(20.0, slotW - inset * 2.0)
    let settledH = max(18.0, bounds.height - inset * 2.0)

    let centerX = (visualSlot + 0.5) * slotW
    let centerY = bounds.height * 0.5

    // Active optical glass lift (combines hold-lift and subtle mid-tap bloom)
    let glassLift = max(holdAmount, tapBloomAmount)

    // Velocity-driven elastic liquid stretch while swiping
    let speedNorm = min(abs(smoothedDragVelocityX) / 2400.0, 0.10)
    let stretchX: CGFloat = 1.0 + speedNorm * holdAmount
    let stretchY: CGFloat = 1.0 / sqrt(stretchX)

    // 1. Settled pill (crisp resting indicator behind text/icons)
    settledPillView.bounds = CGRect(x: 0, y: 0, width: settledW, height: settledH)
    settledPillView.center = CGPoint(x: centerX, y: centerY)
    settledTintOverlay.frame = settledPillView.bounds
    if #unavailable(iOS 26.0) {
      settledPillView.layer.cornerRadius = settledH * 0.5
    }
    let settledAlpha = max(0.0, 1.0 - holdAmount * 1.15)
    settledPillView.alpha = settledAlpha
    settledPillView.isHidden = settledAlpha <= 0.005
    let settledScale = 1.0 + 0.04 * glassLift
    settledPillView.transform = CGAffineTransform(scaleX: settledScale * stretchX, y: settledScale * stretchY)

    // 2. Crystal-clear magnifying Liquid Glass lens (floats over text/icons when held/tapped)
    let lensW = slotW + 4.0 * holdAmount
    let lensH = bounds.height + 5.0 * holdAmount
    let currentLensW = settledW + (lensW - settledW) * glassLift
    let currentLensH = settledH + (lensH - settledH) * glassLift

    dragLensView.bounds = CGRect(x: 0, y: 0, width: currentLensW, height: currentLensH)
    dragLensView.center = CGPoint(x: centerX, y: centerY)
    dragLensTintOverlay.frame = dragLensView.bounds
    if #unavailable(iOS 26.0) {
      dragLensView.layer.cornerRadius = currentLensH * 0.5
    }
    dragLensView.transform = CGAffineTransform(scaleX: stretchX, y: stretchY)
    let lensAlpha = max(0.0, min(1.0, max(holdAmount, tapBloomAmount * 0.65)))
    dragLensView.alpha = lensAlpha
    dragLensView.isHidden = lensAlpha <= 0.005
  }

  // MARK: - Continuous Color Interpolation (120 FPS Clean Colors)

  private func updateColorsAndScales() {
    let count = labels.count
    guard count > 0, slotViews.count == count else { return }

    let inactiveFg = resolvedInactiveForeground()
    let activeNeutralFg = resolvedNeutralActiveForeground()
    let clampedSlot = max(0.0, min(CGFloat(count - 1), visualSlot))
    let liveAccent = interpolatedAccent(atVisualSlot: clampedSlot)

    // Update each segment's label + icon color & subtle refraction magnification
    // (keep font weight constant so AutoLayout never micro-shifts text mid-swipe).
    for v in 0..<count {
      let logical = visualToLogical(v)
      let slot = slotViews[v]
      let dist = abs(clampedSlot - CGFloat(v))
      let proximity = max(0.0, min(1.0, 1.0 - dist))

      let segAccent = logical < segmentTints.count ? segmentTints[logical] : nil
      let targetActiveFg = segAccent != nil
        ? readableAccentForeground(segAccent!)
        : activeNeutralFg
      let fg = Self.lerpColor(inactiveFg, targetActiveFg, t: proximity)

      slot.label.textColor = fg
      slot.iconView.tintColor = fg

      let zoom = 1.0 + 0.055 * holdAmount * proximity
      slot.stack.transform = CGAffineTransform(scaleX: zoom, y: zoom)
    }

    // Update settled pill & crystal-clear drag lens subtle tint smoothly in RGBA
    if let accent = liveAccent {
      // Soft, luminous translucent tinted glass pill — identical to UITabBar
      settledTintOverlay.backgroundColor = accent.withAlphaComponent(isDarkMode ? 0.28 : 0.16)
      // Crystal-clear magnifying glass lens with whisper chromatic edge shimmer
      dragLensTintOverlay.backgroundColor = accent.withAlphaComponent(isDarkMode ? 0.12 : 0.07)

      if #unavailable(iOS 26.0) {
        settledPillView.layer.borderWidth = 0.75
        settledPillView.layer.borderColor = accent.withAlphaComponent(isDarkMode ? 0.36 : 0.24).cgColor
        dragLensView.layer.borderWidth = 0.8
        dragLensView.layer.borderColor = accent.withAlphaComponent(isDarkMode ? 0.42 : 0.28).cgColor
      }
    } else {
      // Pure luminous neutral Liquid Glass pill
      settledTintOverlay.backgroundColor = isDarkMode
        ? UIColor(white: 1.0, alpha: 0.16)
        : UIColor(white: 1.0, alpha: 0.82)
      // Pure water-clear magnifying glass lens
      dragLensTintOverlay.backgroundColor = isDarkMode
        ? UIColor(white: 1.0, alpha: 0.06)
        : UIColor(white: 1.0, alpha: 0.12)

      if #unavailable(iOS 26.0) {
        settledPillView.layer.borderWidth = 0.65
        settledPillView.layer.borderColor = isDarkMode
          ? UIColor(white: 1.0, alpha: 0.20).cgColor
          : UIColor(white: 1.0, alpha: 0.94).cgColor
        dragLensView.layer.borderWidth = 0.8
        dragLensView.layer.borderColor = isDarkMode
          ? UIColor(white: 1.0, alpha: 0.28).cgColor
          : UIColor(white: 1.0, alpha: 0.88).cgColor
      }
    }
  }

  private func interpolatedAccent(atVisualSlot slot: CGFloat) -> UIColor? {
    let count = labels.count
    guard count > 0 else { return nil }
    let lo = max(0, min(count - 1, Int(floor(slot))))
    let hi = max(0, min(count - 1, Int(ceil(slot))))
    let frac = max(0.0, min(1.0, slot - CGFloat(lo)))

    let loLogical = visualToLogical(lo)
    let hiLogical = visualToLogical(hi)
    let c0 = loLogical < segmentTints.count ? segmentTints[loLogical] : nil
    let c1 = hiLogical < segmentTints.count ? segmentTints[hiLogical] : nil

    if c0 == nil && c1 == nil { return nil }
    if let a = c0, let b = c1 {
      return Self.lerpColor(a, b, t: frac)
    }
    if let a = c0 {
      return a.withAlphaComponent(1.0 - frac)
    }
    if let b = c1 {
      return b.withAlphaComponent(frac)
    }
    return nil
  }

  private func resolvedInactiveForeground() -> UIColor {
    return isDarkMode
      ? UIColor(red: 0.68, green: 0.75, blue: 0.84, alpha: 0.88)
      : UIColor(red: 0.28, green: 0.34, blue: 0.43, alpha: 0.86)
  }

  private func resolvedNeutralActiveForeground() -> UIColor {
    return isDarkMode
      ? UIColor(red: 0.97, green: 0.98, blue: 1.0, alpha: 1.0)
      : UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0)
  }

  private func readableAccentForeground(_ color: UIColor) -> UIColor {
    if isDarkMode {
      // Lift vibrant accents in dark mode so text/icons stay razor-sharp on dark glass
      return Self.lerpColor(color, .white, t: 0.28)
    }
    // Slightly deepen bright accents in light mode for crisp WCAG contrast on soft glass
    return Self.lerpColor(color, UIColor(red: 0.04, green: 0.08, blue: 0.14, alpha: 1.0), t: 0.08)
  }

  private static func rgba(_ color: UIColor) -> (CGFloat, CGFloat, CGFloat, CGFloat) {
    var r: CGFloat = 0
    var g: CGFloat = 0
    var b: CGFloat = 0
    var a: CGFloat = 0
    if color.getRed(&r, green: &g, blue: &b, alpha: &a) {
      return (r, g, b, a)
    }
    var w: CGFloat = 0
    if color.getWhite(&w, alpha: &a) {
      return (w, w, w, a)
    }
    return (0, 0, 0, 1)
  }

  private static func lerpColor(_ a: UIColor, _ b: UIColor, t: CGFloat) -> UIColor {
    let clamped = max(0.0, min(1.0, t))
    let (r0, g0, b0, a0) = rgba(a)
    let (r1, g1, b1, a1) = rgba(b)
    return UIColor(
      red: r0 + (r1 - r0) * clamped,
      green: g0 + (g1 - g0) * clamped,
      blue: b0 + (b1 - b0) * clamped,
      alpha: a0 + (a1 - a0) * clamped
    )
  }

  // MARK: - 120 FPS Spring Engine (CADisplayLink)

  private func ensureDisplayLinkRunning() {
    if displayLink == nil {
      let proxy = _DisplayLinkProxy(owner: self)
      let link = CADisplayLink(target: proxy, selector: #selector(_DisplayLinkProxy.step(_:)))
      if #available(iOS 15.0, *) {
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
      }
      link.add(to: .main, forMode: .common)
      displayLink = link
      lastFrameTimestamp = CACurrentMediaTime()
    } else if displayLink?.isPaused == true {
      lastFrameTimestamp = CACurrentMediaTime()
      displayLink?.isPaused = false
    }
  }

  fileprivate func handleDisplayLinkTick(_ link: CADisplayLink) {
    let now = link.timestamp
    let rawDt = lastFrameTimestamp > 0 ? (now - lastFrameTimestamp) : (1.0 / 120.0)
    lastFrameTimestamp = now
    let dt = CGFloat(min(max(rawDt, 1.0 / 240.0), 1.0 / 30.0))

    var stillMoving = false

    // 1. Visual slot spring (when NOT pinned directly to finger)
    if !isHoldingLens {
      let stiffness: CGFloat = 340.0
      let damping: CGFloat = 29.0
      let force = (targetVisualSlot - visualSlot) * stiffness
      visualSlotVelocity += (force - visualSlotVelocity * damping) * dt
      visualSlot += visualSlotVelocity * dt
      if abs(targetVisualSlot - visualSlot) > 0.0008 || abs(visualSlotVelocity) > 0.002 {
        stillMoving = true
      } else {
        visualSlot = targetVisualSlot
        visualSlotVelocity = 0
      }
    } else {
      // Gently decay horizontal velocity stretch when finger pauses mid-hold
      smoothedDragVelocityX *= pow(0.0015, dt)
      if abs(smoothedDragVelocityX) > 6.0 {
        stillMoving = true
      } else {
        smoothedDragVelocityX = 0
      }
    }

    // 2. Magnifying hold-lens spring (0 -> 1 on hold, 1 -> 0 on release)
    let holdStiffness: CGFloat = targetHoldAmount > holdAmount ? 420.0 : 310.0
    let holdDamping: CGFloat = targetHoldAmount > holdAmount ? 30.0 : 28.0
    let holdForce = (targetHoldAmount - holdAmount) * holdStiffness
    holdVelocity += (holdForce - holdVelocity * holdDamping) * dt
    holdAmount += holdVelocity * dt
    if abs(targetHoldAmount - holdAmount) > 0.001 || abs(holdVelocity) > 0.002 {
      stillMoving = true
    } else {
      holdAmount = targetHoldAmount
      holdVelocity = 0
    }
    holdAmount = max(0.0, min(1.08, holdAmount))

    // 3. Subtle optical glass bloom during quick taps
    if tapBloomAmount > 0.001 || abs(tapBloomVelocity) > 0.002 {
      let bloomForce = -tapBloomAmount * 220.0
      tapBloomVelocity += (bloomForce - tapBloomVelocity * 24.0) * dt
      tapBloomAmount = max(0.0, tapBloomAmount + tapBloomVelocity * dt)
      if tapBloomAmount > 0.001 || abs(tapBloomVelocity) > 0.002 {
        stillMoving = true
      } else {
        tapBloomAmount = 0
        tapBloomVelocity = 0
      }
    }

    layoutAllGeometry()
    updateColorsAndScales()

    if !stillMoving && !isHoldingLens {
      displayLink?.isPaused = true
    }
  }

  private func animateSelection(toVisual targetVisual: Int, withTapBloom: Bool) {
    targetVisualSlot = CGFloat(targetVisual)
    targetHoldAmount = 0.0
    if withTapBloom {
      tapBloomVelocity = 5.4
    }
    ensureDisplayLinkRunning()
  }

  // MARK: - Touch Handling (1:1 UITabBar Hold, Swipe & Tap Physics)

  private func visualIndex(forX x: CGFloat) -> Int {
    guard !labels.isEmpty, bounds.width > 0 else { return 0 }
    let slotW = bounds.width / CGFloat(labels.count)
    return max(0, min(labels.count - 1, Int(floor(x / slotW))))
  }

  private func continuousVisualSlot(forX x: CGFloat) -> CGFloat {
    let count = labels.count
    guard count > 1, bounds.width > 0 else { return 0.0 }
    let slotW = bounds.width / CGFloat(count)
    let raw = (x / slotW) - 0.5
    let maxSlot = CGFloat(count - 1)
    // Gentle Apple rubber-band overscroll at both ends
    if raw < 0 {
      return -rubberBand(-raw, limit: 0.14)
    } else if raw > maxSlot {
      return maxSlot + rubberBand(raw - maxSlot, limit: 0.14)
    }
    return raw
  }

  private func rubberBand(_ distance: CGFloat, limit: CGFloat) -> CGFloat {
    return (1.0 - (1.0 / ((distance * 0.55 / max(limit, 0.01)) + 1.0))) * limit
  }

  private func enterHoldMode(atX x: CGFloat) {
    holdDelayTimer?.invalidate()
    holdDelayTimer = nil
    guard !isHoldingLens else { return }
    isHoldingLens = true
    targetHoldAmount = 1.0
    tapBloomAmount = 0
    tapBloomVelocity = 0

    let slot = continuousVisualSlot(forX: x)
    visualSlot = slot
    targetVisualSlot = slot
    visualSlotVelocity = 0

    let nearest = max(0, min(labels.count - 1, Int(round(slot))))
    if nearest != lastHapticVisualIndex {
      lastHapticVisualIndex = nearest
      selectionFeedback.selectionChanged()
      selectionFeedback.prepare()
    }
    ensureDisplayLinkRunning()
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard isEnabled, !labels.isEmpty, let touch = touches.first else { return }
    let pt = touch.location(in: self)
    isTrackingTouch = true
    touchDownPoint = pt
    lastTouchPoint = pt
    lastTouchTimestamp = CACurrentMediaTime()
    smoothedDragVelocityX = 0
    selectionFeedback.prepare()

    let currentVisual = logicalToVisual(committedLogicalIndex)
    let touchedVisual = visualIndex(forX: pt.x)
    lastHapticVisualIndex = currentVisual

    if touchedVisual == currentVisual {
      // Pressing on the active pill lifts the clear magnifying Liquid Glass lens immediately!
      isHoldingLens = true
      targetHoldAmount = 1.0
      tapBloomAmount = 0
      tapBloomVelocity = 0
      visualSlot = CGFloat(currentVisual)
      targetVisualSlot = CGFloat(currentVisual)
      visualSlotVelocity = 0
      ensureDisplayLinkRunning()
    } else {
      // Pressing on an inactive segment: quick lift = crisp tap glide;
      // holding >= 85ms OR moving >= 4pt immediately enters 1:1 magnified drag!
      holdDelayTimer?.invalidate()
      holdDelayTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: false) { [weak self] _ in
        guard let self = self, self.isTrackingTouch, !self.isHoldingLens else { return }
        self.enterHoldMode(atX: self.lastTouchPoint.x)
      }
    }
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard isTrackingTouch, !labels.isEmpty, let touch = touches.first else { return }
    let pt = touch.location(in: self)
    let now = CACurrentMediaTime()
    let dt = max(now - lastTouchTimestamp, 1.0 / 240.0)
    let dxFromDown = pt.x - touchDownPoint.x
    let instantVx = (pt.x - lastTouchPoint.x) / CGFloat(dt)

    lastTouchPoint = pt
    lastTouchTimestamp = now

    if !isHoldingLens && abs(dxFromDown) >= 4.0 {
      enterHoldMode(atX: pt.x)
    }

    if isHoldingLens {
      smoothedDragVelocityX = smoothedDragVelocityX * 0.62 + instantVx * 0.38
      let slot = continuousVisualSlot(forX: pt.x)
      visualSlot = slot
      targetVisualSlot = slot
      visualSlotVelocity = 0

      let nearest = max(0, min(labels.count - 1, Int(round(slot))))
      if nearest != lastHapticVisualIndex {
        lastHapticVisualIndex = nearest
        selectionFeedback.selectionChanged()
        selectionFeedback.prepare()
      }

      layoutAllGeometry()
      updateColorsAndScales()
      ensureDisplayLinkRunning()
    }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    holdDelayTimer?.invalidate()
    holdDelayTimer = nil
    guard isTrackingTouch, !labels.isEmpty else { return }

    let pt = touches.first?.location(in: self) ?? lastTouchPoint
    let wasHolding = isHoldingLens
    isTrackingTouch = false
    isHoldingLens = false
    smoothedDragVelocityX = 0

    let targetVisual: Int
    if wasHolding {
      targetVisual = max(0, min(labels.count - 1, Int(round(visualSlot))))
    } else {
      targetVisual = visualIndex(forX: pt.x)
    }

    let targetLogical = visualToLogical(targetVisual)
    let didChange = targetLogical != committedLogicalIndex

    if !wasHolding && didChange {
      selectionFeedback.selectionChanged()
    }

    committedLogicalIndex = targetLogical
    animateSelection(toVisual: targetVisual, withTapBloom: !wasHolding && didChange)

    if didChange {
      onCommitIndex?(targetLogical)
    }
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
    holdDelayTimer?.invalidate()
    holdDelayTimer = nil
    guard isTrackingTouch else { return }
    isTrackingTouch = false
    isHoldingLens = false
    smoothedDragVelocityX = 0
    animateSelection(toVisual: logicalToVisual(committedLogicalIndex), withTapBloom: false)
  }
}

fileprivate final class ExpenseTrackerLiquidGlassSegmentedPlatformView: NSObject, FlutterPlatformView {
  private let channel: FlutterMethodChannel
  private let container: _ImmediateLayoutContainer
  private let control: ExpenseTrackerLiquidGlassSegmentedControl

  private var labels: [String] = []
  private var sfSymbols: [String] = []
  private var segmentTints: [UIColor?] = []
  private var selectedIndex: Int = 0
  private var isDark: Bool = false
  private var isRtl: Bool = false
  private var directionLocked: Bool = false
  private var isEnabled: Bool = true
  private var fontSize: CGFloat = 13.0
  private var fallbackTint: UIColor?

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    self.channel = FlutterMethodChannel(
      name: "expense_tracker/liquid_glass_segmented_\(viewId)",
      binaryMessenger: messenger
    )
    self.container = _ImmediateLayoutContainer(frame: frame)
    self.control = ExpenseTrackerLiquidGlassSegmentedControl(frame: frame)
    super.init()

    container.backgroundColor = .clear
    container.isOpaque = false
    container.clipsToBounds = false
    container.hostedControl = control

    control.frame = container.bounds
    control.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    container.addSubview(control)

    control.onCommitIndex = { [weak self] idx in
      guard let self = self else { return }
      self.selectedIndex = idx
      self.channel.invokeMethod("valueChanged", arguments: ["index": idx])
    }

    if let dict = args as? [String: Any] {
      applyParams(dict, isInitial: true)
    }

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "update":
        if let dict = call.arguments as? [String: Any] {
          self.applyParams(dict, isInitial: false)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { container }

  private func applyParams(_ dict: [String: Any], isInitial: Bool) {
    let nextLabels = (dict["labels"] as? [String]) ?? labels
    let nextSymbols = (dict["sfSymbols"] as? [String]) ?? sfSymbols
    let nextSelected = (dict["selectedIndex"] as? NSNumber)?.intValue ?? selectedIndex
    if let v = dict["isDark"] as? NSNumber { isDark = v.boolValue }
    if let v = dict["isRtl"] as? NSNumber { isRtl = v.boolValue }
    if let v = dict["directionLocked"] as? NSNumber { directionLocked = v.boolValue }
    if let v = dict["enabled"] as? NSNumber { isEnabled = v.boolValue }
    if let v = dict["fontSize"] as? NSNumber { fontSize = CGFloat(truncating: v) }

    if dict.keys.contains("tint") {
      if let n = dict["tint"] as? NSNumber {
        fallbackTint = ExpenseTrackerLiquidGlassPlugin.colorFromARGB(n.intValue)
      } else {
        fallbackTint = nil
      }
    }

    var parsedSegmentTints: [UIColor?] = []
    if let rawTints = dict["segmentTints"] as? [NSNumber] {
      parsedSegmentTints = rawTints.map { num in
        let argb = num.intValue
        return argb == 0 ? nil : ExpenseTrackerLiquidGlassPlugin.colorFromARGB(argb)
      }
    } else {
      parsedSegmentTints = Array(repeating: fallbackTint, count: nextLabels.count)
    }

    labels = nextLabels
    sfSymbols = nextSymbols
    segmentTints = parsedSegmentTints
    if !control.isActivelyTracking {
      selectedIndex = nextSelected
    }

    if #available(iOS 13.0, *) {
      let nextStyle: UIUserInterfaceStyle = isDark ? .dark : .light
      if container.overrideUserInterfaceStyle != nextStyle {
        UIView.performWithoutAnimation {
          container.overrideUserInterfaceStyle = nextStyle
        }
      }
    }

    control.configure(
      labels: labels,
      sfSymbols: sfSymbols,
      segmentTints: segmentTints,
      selectedIndex: selectedIndex,
      isDark: isDark,
      isRtl: isRtl,
      directionLocked: directionLocked,
      enabled: isEnabled,
      fontSize: fontSize,
      animated: !isInitial
    )
  }
}

// MARK: - Native UITabBar Outline -> .fill SF Symbol Swizzle & Active-Tab Re-Tap Bridge

/// Forwarding proxy for `UITabBarDelegate` that preserves `cupertino_native`'s
/// normal tab-switching behavior while also notifying Flutter when the user
/// re-taps the already-selected tab (which `CNTabBar` filters out in Dart).
fileprivate final class ExpenseTrackerTabBarDelegateProxy: NSObject, UITabBarDelegate {
  weak var target: UITabBarDelegate?

  init(target: UITabBarDelegate) {
    self.target = target
    super.init()
  }

  override func responds(to aSelector: Selector!) -> Bool {
    guard let aSelector = aSelector else { return false }
    if aSelector == #selector(UITabBarDelegate.tabBar(_:didSelect:)) {
      return true
    }
    return target?.responds(to: aSelector) ?? false
  }

  override func forwardingTarget(for aSelector: Selector!) -> Any? {
    return target
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    let tappedIdx = tabBar.items?.firstIndex(of: item)
    let previousIdx = ExpenseTrackerTabBarSwizzle.lastSelectedIndex(for: tabBar)
    if let idx = tappedIdx {
      ExpenseTrackerTabBarSwizzle.setLastSelectedIndex(idx, for: tabBar)
    }

    target?.tabBar?(tabBar, didSelect: item)

    // Notify Flutter strictly on genuine same-tab re-taps so normal switches
    // never race with `CNTabBar`'s `valueChanged` callback.
    if let idx = tappedIdx, let prev = previousIdx, idx == prev {
      ExpenseTrackerTabBarSwizzle.notifyTabTapped(index: idx)
    }
  }
}

/// Ensures native `UITabBar` items mounted by `cupertino_native` (`CNTabBar`)
/// use outline SF Symbols for `image` (unselected) and `.fill` SF Symbols for
/// `selectedImage` (selected) natively in UIKit without replacing `bar.items`
/// mid-animation, preventing any Liquid Glass selection morph glitch.
fileprivate enum ExpenseTrackerTabBarSwizzle {
  static var symbolNameKey: UInt8 = 0
  static var delegateProxyKey: UInt8 = 0
  static var lastSelectedIndexKey: UInt8 = 0
  private static var didInstall = false
  private static var channel: FlutterMethodChannel?

  static func attachMethodChannel(binaryMessenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "com.expensetracker/native_tab_bar",
      binaryMessenger: binaryMessenger
    )
  }

  static func lastSelectedIndex(for tabBar: UITabBar) -> Int? {
    return (objc_getAssociatedObject(tabBar, &lastSelectedIndexKey) as? NSNumber)?.intValue
  }

  static func setLastSelectedIndex(_ index: Int?, for tabBar: UITabBar) {
    let boxed: NSNumber? = index.map { NSNumber(value: $0) }
    objc_setAssociatedObject(
      tabBar,
      &lastSelectedIndexKey,
      boxed,
      .OBJC_ASSOCIATION_RETAIN_NONATOMIC
    )
  }

  static func notifyTabTapped(index: Int) {
    let invoke: () -> Void = {
      channel?.invokeMethod("tabTapped", arguments: ["index": index])
    }
    if Thread.isMainThread {
      invoke()
    } else {
      DispatchQueue.main.async(execute: invoke)
    }
  }

  static func installIfNeeded() {
    guard !didInstall else { return }
    didInstall = true

    if let origMethod = class_getClassMethod(UIImage.self, NSSelectorFromString("systemImageNamed:")),
       let swizMethod = class_getClassMethod(UIImage.self, #selector(UIImage.et_systemImageNamed(_:))) {
      method_exchangeImplementations(origMethod, swizMethod)
    }

    if let origMethod = class_getInstanceMethod(UITabBar.self, #selector(UITabBar.setItems(_:animated:))),
       let swizMethod = class_getInstanceMethod(UITabBar.self, #selector(UITabBar.et_setItems(_:animated:))) {
      method_exchangeImplementations(origMethod, swizMethod)
    }

    if let origMethod = class_getInstanceMethod(UITabBar.self, #selector(setter: UITabBar.selectedItem)),
       let swizMethod = class_getInstanceMethod(UITabBar.self, #selector(UITabBar.et_setSelectedItem(_:))) {
      method_exchangeImplementations(origMethod, swizMethod)
    }

    if let origMethod = class_getInstanceMethod(UITabBar.self, #selector(setter: UITabBar.delegate)),
       let swizMethod = class_getInstanceMethod(UITabBar.self, #selector(UITabBar.et_setDelegate(_:))) {
      method_exchangeImplementations(origMethod, swizMethod)
    }
  }

  static func extractSymbolName(from image: UIImage?) -> String? {
    guard let image = image else { return nil }
    if let tagged = objc_getAssociatedObject(image, &symbolNameKey) as? String, !tagged.isEmpty {
      return tagged
    }
    let desc = image.description
    if let range = desc.range(of: "symbol(system: ") {
      let after = desc[range.upperBound...]
      if let endParen = after.firstIndex(of: ")") {
        let name = String(after[..<endParen]).trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { return name }
      }
    }
    return nil
  }

  static func configureTabBarItem(_ item: UITabBarItem, isArabic: Bool) {
    if let rawSymbol = extractSymbolName(from: item.image) ?? extractSymbolName(from: item.selectedImage) {
      let baseName = rawSymbol.hasSuffix(".fill")
        ? String(rawSymbol.dropLast(".fill".count))
        : rawSymbol
      let filledName = "\(baseName).fill"

      if let outlineImage = UIImage(systemName: baseName) {
        item.image = outlineImage
      }
      if let filledImage = UIImage(systemName: filledName) {
        item.selectedImage = filledImage
      }
    }

    let fontSize: CGFloat = isArabic ? 10.5 : 10.0
    let normalFont = ExpenseTrackerAppFont.font(
      size: fontSize,
      weight: .medium,
      isArabic: isArabic,
      text: item.title
    )
    let selectedFont = ExpenseTrackerAppFont.font(
      size: fontSize,
      weight: .bold,
      isArabic: isArabic,
      text: item.title
    )
    item.setTitleTextAttributes([.font: normalFont], for: .normal)
    item.setTitleTextAttributes([.font: selectedFont], for: .selected)
  }

  static func applyTabBarFontAppearance(to tabBar: UITabBar, items: [UITabBarItem]?) {
    let hasArabic = items?.contains(where: {
      ExpenseTrackerAppFont.containsArabic($0.title ?? "")
    }) ?? false
    let fontSize: CGFloat = hasArabic ? 10.5 : 10.0
    let normalFont = ExpenseTrackerAppFont.font(
      size: fontSize,
      weight: .medium,
      isArabic: hasArabic
    )
    let selectedFont = ExpenseTrackerAppFont.font(
      size: fontSize,
      weight: .bold,
      isArabic: hasArabic
    )

    if #available(iOS 13.0, *) {
      let appearance = UITabBarAppearance(barAppearance: tabBar.standardAppearance)
      for itemAp in [
        appearance.stackedLayoutAppearance,
        appearance.inlineLayoutAppearance,
        appearance.compactInlineLayoutAppearance,
      ] {
        var normalAttrs = itemAp.normal.titleTextAttributes
        normalAttrs[.font] = normalFont
        itemAp.normal.titleTextAttributes = normalAttrs

        var selectedAttrs = itemAp.selected.titleTextAttributes
        selectedAttrs[.font] = selectedFont
        itemAp.selected.titleTextAttributes = selectedAttrs
      }
      tabBar.standardAppearance = appearance
      if #available(iOS 15.0, *) {
        tabBar.scrollEdgeAppearance = appearance
      }
    }

    if let items = items {
      for item in items {
        configureTabBarItem(item, isArabic: hasArabic)
      }
    }
  }
}

extension UIImage {
  @objc class func et_systemImageNamed(_ name: String) -> UIImage? {
    guard let image = self.et_systemImageNamed(name) else { return nil }
    objc_setAssociatedObject(
      image,
      &ExpenseTrackerTabBarSwizzle.symbolNameKey,
      name,
      .OBJC_ASSOCIATION_COPY_NONATOMIC
    )
    return image
  }
}

extension UITabBar {
  @objc func et_setItems(_ items: [UITabBarItem]?, animated: Bool) {
    ExpenseTrackerTabBarSwizzle.applyTabBarFontAppearance(to: self, items: items)
    if let items = items {
      if let existing = self.items, !existing.isEmpty, existing.count == items.count {
        let hasArabic = items.contains(where: {
          ExpenseTrackerAppFont.containsArabic($0.title ?? "")
        })
        for i in 0..<existing.count {
          if existing[i].title != items[i].title {
            existing[i].title = items[i].title
          }
          ExpenseTrackerTabBarSwizzle.configureTabBarItem(existing[i], isArabic: hasArabic)
          if ExpenseTrackerTabBarSwizzle.extractSymbolName(from: existing[i].image) !=
             ExpenseTrackerTabBarSwizzle.extractSymbolName(from: items[i].image) {
            existing[i].image = items[i].image
          }
          if ExpenseTrackerTabBarSwizzle.extractSymbolName(from: existing[i].selectedImage) !=
             ExpenseTrackerTabBarSwizzle.extractSymbolName(from: items[i].selectedImage) {
            existing[i].selectedImage = items[i].selectedImage
          }
        }
        self.setNeedsLayout()
        return
      }
    }
    self.et_setItems(items, animated: animated)
  }

  @objc func et_setSelectedItem(_ selectedItem: UITabBarItem?) {
    if let item = selectedItem, let idx = self.items?.firstIndex(of: item) {
      ExpenseTrackerTabBarSwizzle.setLastSelectedIndex(idx, for: self)
    } else if selectedItem == nil {
      ExpenseTrackerTabBarSwizzle.setLastSelectedIndex(nil, for: self)
    }
    if self.selectedItem === selectedItem {
      return
    }
    self.et_setSelectedItem(selectedItem)
  }

  @objc func et_setDelegate(_ delegate: UITabBarDelegate?) {
    guard let delegate = delegate else {
      objc_setAssociatedObject(
        self,
        &ExpenseTrackerTabBarSwizzle.delegateProxyKey,
        nil,
        .OBJC_ASSOCIATION_RETAIN_NONATOMIC
      )
      self.et_setDelegate(nil)
      return
    }
    if delegate is ExpenseTrackerTabBarDelegateProxy {
      self.et_setDelegate(delegate)
      return
    }
    let proxy = ExpenseTrackerTabBarDelegateProxy(target: delegate)
    objc_setAssociatedObject(
      self,
      &ExpenseTrackerTabBarSwizzle.delegateProxyKey,
      proxy,
      .OBJC_ASSOCIATION_RETAIN_NONATOMIC
    )
    self.et_setDelegate(proxy)
  }
}

// MARK: - Native UIWindow Backdrop Snapshot for Seamless iOS 26/27 Modal Sheets

/// Captures a pixel-exact Retina snapshot of the active key `UIWindow`
/// (including live iOS 26/27 Liquid Glass `UIButton`, `UISegmentedControl`, and
/// `UITabBar` views) into raw RGBA8888 bytes so Flutter can freeze the native
/// background cleanly while unmounting all background `UiKitView`s behind modal
/// bottom sheets and dialogs (zero white floating squares, zero UI fallback swap).
fileprivate enum ExpenseTrackerBackdropSnapshot {
  private static var channel: FlutterMethodChannel?

  static func attach(binaryMessenger: FlutterBinaryMessenger) {
    let ch = FlutterMethodChannel(
      name: "expense_tracker/backdrop_snapshot",
      binaryMessenger: binaryMessenger
    )
    channel = ch
    ch.setMethodCallHandler { call, result in
      guard call.method == "capture" else {
        result(FlutterMethodNotImplemented)
        return
      }
      captureKeyWindowRGBA(result: result)
    }
  }

  private static func captureKeyWindowRGBA(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let window = activeKeyWindow() else {
        result(nil)
        return
      }
      let bounds = window.bounds
      guard bounds.width > 0, bounds.height > 0 else {
        result(nil)
        return
      }

      let scale = min(window.screen.scale, 2.0)
      let format = UIGraphicsImageRendererFormat()
      format.scale = scale
      format.opaque = true
      let renderer = UIGraphicsImageRenderer(bounds: bounds, format: format)
      let image = renderer.image { _ in
        window.drawHierarchy(in: bounds, afterScreenUpdates: false)
      }

      guard let cgImage = image.cgImage else {
        result(nil)
        return
      }

      let width = cgImage.width
      let height = cgImage.height
      let bytesPerPixel = 4
      let bytesPerRow = width * bytesPerPixel
      var rawBytes = Data(count: bytesPerRow * height)

      let colorSpace = CGColorSpaceCreateDeviceRGB()
      let bitmapInfo =
        CGImageAlphaInfo.premultipliedLast.rawValue |
        CGBitmapInfo.byteOrder32Big.rawValue

      let rendered: Bool = rawBytes.withUnsafeMutableBytes { ptr in
        guard let baseAddress = ptr.baseAddress,
              let ctx = CGContext(
                data: baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: bitmapInfo
              ) else {
          return false
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
      }

      guard rendered else {
        result(nil)
        return
      }

      result([
        "width": width,
        "height": height,
        "bytes": FlutterStandardTypedData(bytes: rawBytes),
      ])
    }
  }

  private static func activeKeyWindow() -> UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    if let flutterWindow = windows.first(where: {
      !$0.isHidden && $0.rootViewController is FlutterViewController
    }) {
      return flutterWindow
    }
    if let key = windows.first(where: { $0.isKeyWindow && !$0.isHidden }) {
      return key
    }
    return windows.first(where: { !$0.isHidden })
  }
}

// MARK: - Native App Version Channel (`expense_tracker/app_info`)

fileprivate enum ExpenseTrackerAppInfoChannel {
  private static var channels: [FlutterMethodChannel] = []

  static func attach(binaryMessenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "expense_tracker/app_info",
      binaryMessenger: binaryMessenger
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "getAppVersion":
        let version = Bundle.main.object(
          forInfoDictionaryKey: "CFBundleShortVersionString"
        ) as? String
        result(version)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    channels.append(channel)
  }
}
