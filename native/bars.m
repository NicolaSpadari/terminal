/* The line of a program at work, over its pane. The system moves it, at the pace of the screen: drawn by us, each step of it would cost a
 * picture of the whole window. */
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#include <objc/runtime.h>

/* There and back in 3.4 seconds, a little less than a quarter of the pane, slower at the ends. */
static const CGFloat PART = 0.22, HIGH = 2;
static const CFTimeInterval WAY = 1.7;

static void move(CALayer *track, CGFloat w, CFTimeInterval since) {
  CALayer *bar = track.sublayers.firstObject;
  bar.frame = CGRectMake(0, 0, w * PART, HIGH);
  CABasicAnimation *go = [CABasicAnimation animationWithKeyPath:@"position.x"];
  go.fromValue = @(w * PART / 2);
  go.toValue = @(w - w * PART / 2);
  go.duration = WAY;
  go.autoreverses = YES;
  go.repeatCount = HUGE_VALF;
  go.removedOnCompletion = NO;
  go.beginTime = since;
  go.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
  go.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
  [bar addAnimation:go forKey:@"go"];
}

/* The lines of the window whose corner is at `x`, `y`: for each a number that stays its own, left, top and width. One that was there already goes on
 * from where it is. */
void term_bars(float x, float y, const float *lines, size_t n, uint32_t rgb) {
  static char key;
  for (NSWindow *window in NSApp.windows) {
    if ((float)window.frame.origin.x != x || (float)window.frame.origin.y != y || !(window.styleMask & NSWindowStyleMaskTitled) || !window.visible) continue;
    NSView *root = window.contentView;
    NSMutableDictionary<NSNumber *, CALayer *> *all = objc_getAssociatedObject(window, &key);
    if (!all) { all = [NSMutableDictionary new]; objc_setAssociatedObject(window, &key, all, OBJC_ASSOCIATION_RETAIN); }
    NSMutableSet *old = [NSMutableSet setWithArray:all.allKeys];
    CGColorRef ink = [NSColor colorWithSRGBRed:(rgb >> 16) / 255.0 green:(rgb >> 8 & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1].CGColor;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (size_t i = 0; i + 3 < n; i += 4) {
      NSNumber *id = @(lines[i]);
      [old removeObject:id];
      CALayer *track = all[id];
      if (!track) {
        track = [CALayer layer];
        track.zPosition = 1000;
        track.masksToBounds = YES;
        [track setValue:@(CACurrentMediaTime()) forKey:@"since"];
        [track addSublayer:[CALayer layer]];
        [root.layer addSublayer:track];
        all[id] = track;
      }
      CGFloat w = lines[i + 3], was = track.bounds.size.width;
      track.frame = CGRectMake(lines[i + 1], root.bounds.size.height - lines[i + 2] - HIGH, w, HIGH);
      /* It stays at the top while the window changes height. */
      track.autoresizingMask = kCALayerMinYMargin;
      track.sublayers.firstObject.backgroundColor = ink;
      if (w != was) move(track, w, [[track valueForKey:@"since"] doubleValue]);
    }
    for (NSNumber *id in old) { [all[id] removeFromSuperlayer]; [all removeObjectForKey:id]; }
    [CATransaction commit];
    return;
  }
}
