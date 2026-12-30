/* The pictures of a window, one for each turn of the screen. The loop draws at each event, more often than that: waiting for the screen each
 * time, what is drawn falls behind (a program that redraws its whole screen, in a terminal); not waiting, half of a picture is shown with half
 * of the next. So a picture that finds two on their way is left out, and the loop draws again when one of those is shown. */
#import <QuartzCore/CAMetalLayer.h>
#include <objc/runtime.h>

enum { MISSED = -7, MOST = 2 };
/* A picture that nobody shows, as of a covered window, may never say so. */
static const double LOST = 0.1;

void term_tell(int what);

/* Only the main thread touches it. */
@interface TermPace : NSObject
@property int going;
@property double last;
@property bool missed;
@end
@implementation TermPace
@end

static void again(TermPace *pace) {
  if (!pace.missed) return;
  pace.missed = false;
  term_tell(MISSED);
}

@interface TermLayer : CAMetalLayer
@end
@implementation TermLayer
- (id<CAMetalDrawable>)nextDrawable {
  TermPace *pace = objc_getAssociatedObject(self, @selector(nextDrawable));
  double now = CACurrentMediaTime();
  if (now - pace.last > LOST) pace.going = 0;
  /* While the window changes size its pictures go with its edges. */
  if (pace.going >= MOST && !self.presentsWithTransaction) {
    if (pace.missed) return nil;
    pace.missed = true;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(LOST * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ again(pace); });
    return nil;
  }
  id<CAMetalDrawable> next = [super nextDrawable];
  if (!next) return nil;
  pace.going++;
  pace.last = now;
  [next addPresentedHandler:^(id<MTLDrawable> shown) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (pace.going > 0) pace.going--;
      again(pace);
    });
  }];
  return next;
}
@end

void term_pace(CALayer *layer) {
  if (![layer isMemberOfClass:CAMetalLayer.class]) return;
  objc_setAssociatedObject(layer, @selector(nextDrawable), [TermPace new], OBJC_ASSOCIATION_RETAIN);
  object_setClass(layer, TermLayer.class);
}
