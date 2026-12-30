/* The caret that fades, over the one of the shell. The system fades it, as in `bars.m`. */
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#include <objc/runtime.h>

bool term_calm(void);

/* `at` is left, top, width and height in the window whose corner is at `x`, `y`; without a width it goes. Each call makes it whole again: it stays so
 * for half a second, then fades out and in, a fifth of a second each, every half second. */
void term_caret(float x, float y, const float *at, size_t n, uint32_t rgb) {
  static char key;
  if (n < 4) return;
  for (NSWindow *window in NSApp.windows) {
    if ((float)window.frame.origin.x != x || (float)window.frame.origin.y != y || !(window.styleMask & NSWindowStyleMaskTitled) || !window.visible) continue;
    NSView *root = window.contentView;
    CALayer *caret = objc_getAssociatedObject(window, &key);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (!caret) {
      caret = [CALayer layer];
      caret.zPosition = 999;
      caret.autoresizingMask = kCALayerMinYMargin;
      [root.layer addSublayer:caret];
      objc_setAssociatedObject(window, &key, caret, OBJC_ASSOCIATION_RETAIN);
    }
    [caret removeAnimationForKey:@"fade"];
    caret.hidden = at[2] <= 0;
    if (!caret.hidden) {
      caret.frame = CGRectMake(at[0], root.bounds.size.height - at[1] - at[3], at[2], at[3]);
      caret.backgroundColor = [NSColor colorWithSRGBRed:(rgb >> 16) / 255.0 green:(rgb >> 8 & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1].CGColor;
      double fade = term_calm() ? 0.001 : 0.2;
      CAKeyframeAnimation *go = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
      go.values = @[ @1, @0, @0, @1, @1 ];
      go.keyTimes = @[ @0, @(fade), @0.5, @(0.5 + fade), @1 ];
      go.timingFunctions = @[
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut], [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut], [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear]
      ];
      go.duration = 1;
      go.repeatCount = HUGE_VALF;
      go.removedOnCompletion = NO;
      go.beginTime = CACurrentMediaTime() + 0.5;
      [caret addAnimation:go forKey:@"fade"];
    }
    [CATransaction commit];
    return;
  }
}
