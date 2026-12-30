/* The icon of the app: a prompt, light gray on Bolt's dark gray tile. Makes the pictures `iconutil` wants.
 * Usage: app-icon OUT.iconset */
#import <AppKit/AppKit.h>

static NSColor *color(int rgb) { return [NSColor colorWithSRGBRed:(rgb >> 16) / 255.0 green:(rgb >> 8 & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1]; }

int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc < 2) return 1;
    NSString *out = @(argv[1]);
    [NSFileManager.defaultManager createDirectoryAtPath:out withIntermediateDirectories:YES attributes:nil error:nil];
    for (int size = 16; size <= 512; size *= 2) for (int scale = 1; scale <= 2; scale++) {
      int px = size * scale;
      NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:px pixelsHigh:px bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
      rep = [rep bitmapImageRepByRetaggingWithColorSpace:NSColorSpace.sRGBColorSpace];
      NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
      CGContextRef c = NSGraphicsContext.currentContext.CGContext;
      /* Apple's grid: a tile of 824 in the middle of 1024. */
      CGContextScaleCTM(c, px / 1024.0, px / 1024.0);
      NSBezierPath *tile = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(100, 100, 824, 824) xRadius:185 yRadius:185];
      [[[NSGradient alloc] initWithStartingColor:color(0x353b45) endingColor:color(0x0f1115)] drawInBezierPath:tile angle:-90];
      CGContextSaveGState(c);
      [tile addClip];
      [[[NSGradient alloc] initWithStartingColor:[NSColor colorWithWhite:1 alpha:0.1] endingColor:[NSColor colorWithWhite:1 alpha:0]] drawInRect:NSMakeRect(100, 512, 824, 412) angle:-90];
      CGContextRestoreGState(c);
      [color(0xacb2be) setStroke];
      CGContextSetLineCap(c, kCGLineCapRound);
      CGContextSetLineJoin(c, kCGLineJoinRound);
      CGContextSetLineWidth(c, 46);
      CGContextAddLines(c, (CGPoint[]){{316, 672}, {492, 512}, {316, 352}}, 3);
      CGContextStrokePath(c);
      CGContextSetLineWidth(c, 40);
      CGContextAddLines(c, (CGPoint[]){{588, 346}, {718, 346}}, 2);
      CGContextStrokePath(c);
      NSString *name = [NSString stringWithFormat:@"icon_%dx%d%@.png", size, size, scale == 2 ? @"@2x" : @""];
      [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[out stringByAppendingPathComponent:name] atomically:YES];
    }
  }
  return 0;
}
