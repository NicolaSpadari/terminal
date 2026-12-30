/* What a window needs of the system besides `pkg/ui`: being dragged by the header, light and dark, a background one can see through, files
 * dropped on it, the fonts there are, what the app uses. All on the main thread. */
#import <AppKit/AppKit.h>
#include <objc/runtime.h>
#include <unistd.h>

enum { DROPPED = -5, TURNED = -8 };

void term_tell(int what);
void term_pace(CALayer *layer);

static NSEvent *pressed;
static NSPoint place;
static NSString *dropped_on = @"";
static NSArray<NSString *> *dropped = nil;

static size_t put(NSString *text, uint8_t *out, size_t room) {
  NSData *bytes = [text dataUsingEncoding:NSUTF8StringEncoding];
  if (!bytes || bytes.length > room) return 0;
  memcpy(out, bytes.bytes, bytes.length);
  return bytes.length;
}

static NSArray<NSString *> *files_on(NSPasteboard *board) {
  NSMutableArray *all = [NSMutableArray new];
  for (NSURL *url in [board readObjectsForClasses:@[ NSURL.class ] options:@{NSPasteboardURLReadingFileURLsOnlyKey : @YES}]) [all addObject:url.path];
  return all;
}

static NSDragOperation entered(NSView *self, SEL name, id<NSDraggingInfo> info) {
  return files_on(info.draggingPasteboard).count ? NSDragOperationCopy : NSDragOperationNone;
}

static BOOL performed(NSView *self, SEL name, id<NSDraggingInfo> info) {
  dropped = files_on(info.draggingPasteboard);
  if (!dropped.count) return NO;
  place = [self convertPoint:info.draggingLocation fromView:nil];
  dropped_on = self.window.title;
  term_tell(DROPPED);
  return YES;
}

static void welcome(NSView *view, Class kind) {
  if ([view isKindOfClass:kind]) {
    [view registerForDraggedTypes:@[ NSPasteboardTypeFileURL ]];
    term_pace(view.layer);
  }
  for (NSView *inner in view.subviews) welcome(inner, kind);
}

@interface TermWatch : NSObject
@end
@implementation TermWatch
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context { term_tell(TURNED); }
@end

/* Every window from when it first has the keyboard. The header is ours: the system must not take a tab being dragged for the window. */
void term_welcome(void) {
  static TermWatch *watch;
  Class kind = objc_getClass("UiMetalView");
  if (watch || !kind) return;
  watch = [TermWatch new];
  [NSApp addObserver:watch forKeyPath:@"effectiveAppearance" options:0 context:NULL];
  [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown handler:^NSEvent *(NSEvent *event) { pressed = event; return event; }];
  class_addMethod(kind, @selector(draggingEntered:), (IMP)entered, "Q@:@");
  class_addMethod(kind, @selector(performDragOperation:), (IMP)performed, "c@:@");
  void (^greet)(NSWindow *) = ^(NSWindow *window) {
    if (!(window.styleMask & NSWindowStyleMaskTitled) || [window isKindOfClass:NSPanel.class]) return;
    window.movable = NO;
    welcome(window.contentView, kind);
  };
  for (NSWindow *window in NSApp.windows) greet(window);
  [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidBecomeKeyNotification object:nil queue:nil usingBlock:^(NSNotification *note) { greet(note.object); }];
}

void term_drag_window(void) {
  NSWindow *window = pressed.window;
  if (!window || !(NSEvent.pressedMouseButtons & 1)) return;
  [window performWindowDragWithEvent:pressed];
}

/* What a double click on a title bar does, as the user has it. */
void term_double_click(void) {
  NSString *what = [NSUserDefaults.standardUserDefaults stringForKey:@"AppleActionOnDoubleClick"];
  if ([what isEqualToString:@"None"]) return;
  if ([what isEqualToString:@"Minimize"]) [pressed.window performMiniaturize:nil]; else [pressed.window performZoom:nil];
}

void term_minimize(void) { [NSApp.keyWindow performMiniaturize:nil]; }

bool term_is_dark(void) {
  /* Before the app has started only the setting is there. */
  if (!NSApp) return [[NSUserDefaults.standardUserDefaults stringForKey:@"AppleInterfaceStyle"] isEqualToString:@"Dark"];
  NSAppearanceName best = [NSApp.effectiveAppearance bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
  return [best isEqualToString:NSAppearanceNameDarkAqua];
}

/* How the windows with a title look: `clear` lets what is behind show through, `blur` softens it. */
void term_backdrop(bool clear, bool blur) {
  static char behind;
  Class kind = objc_getClass("UiMetalView");
  for (NSWindow *window in NSApp.windows) {
    if (!(window.styleMask & NSWindowStyleMaskTitled) || [window isKindOfClass:NSPanel.class] || !window.contentView.subviews.count) continue;
    if (window.opaque == !clear && !clear) continue;
    window.opaque = !clear;
    window.backgroundColor = clear ? NSColor.clearColor : NSColor.windowBackgroundColor;
    NSVisualEffectView *soft = objc_getAssociatedObject(window, &behind);
    if (blur && clear && !soft) {
      soft = [[NSVisualEffectView alloc] initWithFrame:window.contentView.bounds];
      soft.material = NSVisualEffectMaterialUnderWindowBackground;
      soft.blendingMode = NSVisualEffectBlendingModeBehindWindow;
      soft.state = NSVisualEffectStateActive;
      soft.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
      [window.contentView addSubview:soft positioned:NSWindowBelow relativeTo:nil];
      objc_setAssociatedObject(window, &behind, soft, OBJC_ASSOCIATION_RETAIN);
    }
    soft.hidden = !(blur && clear);
    /* The plain view of `pkg/ui` that covers the desktop. */
    for (NSView *view in window.contentView.subviews) if (![view isKindOfClass:kind] && ![view isKindOfClass:NSVisualEffectView.class] && view.layer.opaque) view.hidden = clear;
  }
}

/* Files dropped: the title of the window first, then the files; nothing after the last. */
size_t term_dropped(size_t i, float *at, size_t n, uint8_t *out, size_t room) {
  if (n >= 2) { at[0] = (float)place.x; at[1] = (float)place.y; }
  return i > dropped.count ? 0 : put(i == 0 ? dropped_on : dropped[i - 1], out, room);
}

/* Opens a link or a file with its own app. */
void term_open(const uint8_t *what, size_t len) {
  NSString *s = [[NSString alloc] initWithBytes:what length:len encoding:NSUTF8StringEncoding];
  if (!s) return;
  NSURL *url = [s hasPrefix:@"/"] ? [NSURL fileURLWithPath:s] : [NSURL URLWithString:s];
  if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

/* A file with the user's editor of text, whatever its name ends with. */
void term_edit(const uint8_t *path, size_t len) {
  NSString *s = [[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding];
  if (s) [NSTask launchedTaskWithLaunchPath:@"/usr/bin/open" arguments:@[ @"-t", s ]];
}

/* The families with letters all as wide, one for each line. */
size_t term_fonts(uint8_t *out, size_t room) {
  NSMutableArray<NSString *> *all = [NSMutableArray new];
  NSFontManager *manager = NSFontManager.sharedFontManager;
  for (NSString *family in manager.availableFontFamilies) {
    if ([family hasPrefix:@"."]) continue;
    NSFont *font = [manager fontWithFamily:family traits:0 weight:5 size:12];
    if (font.fixedPitch || [family containsString:@"Mono"]) [all addObject:family];
  }
  return put([all componentsJoinedByString:@"\n"], out, room);
}

/* The process ends here, whatever its threads are doing. */
void term_end(void) { _exit(0); }
