#define MIZUNEKO_TEST
#import "../tools/mizuneko.m"

static void appendSize(NSMutableData *data, uint32_t size) {
    uint32_t value = CFSwapInt32HostToBig(size);
    [data appendBytes:&value length:4];
}
static NSData *render(int size) {
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:size
        pixelsHigh:size bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
        colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:rep]];
    NSAffineTransform *scale = [NSAffineTransform transform];
    [scale scaleBy:size / 128.0];
    [scale concat];
    NSBezierPath *bg = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(11,11,106,106) xRadius:24 yRadius:24];
    NSGradient *aqua = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.39 green:0.83 blue:0.87 alpha:1]
        endingColor:[NSColor colorWithSRGBRed:0.79 green:0.98 blue:0.93 alpha:1]];
    [aqua drawInBezierPath:bg angle:90];
    NSImage *cat = catImage();
    cat.template = NO;
    [cat drawInRect:NSMakeRect(20,21,88,72) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:0.85];
    NSBezierPath *drop = [NSBezierPath bezierPath];
    [drop moveToPoint:NSMakePoint(64,108)];
    [drop curveToPoint:NSMakePoint(55.5,93) controlPoint1:NSMakePoint(61,103) controlPoint2:NSMakePoint(55.5,98)];
    [drop curveToPoint:NSMakePoint(72.5,93) controlPoint1:NSMakePoint(55.5,81.5) controlPoint2:NSMakePoint(72.5,81.5)];
    [drop curveToPoint:NSMakePoint(64,108) controlPoint1:NSMakePoint(72.5,98) controlPoint2:NSMakePoint(67,103)];
    [NSColor.whiteColor setFill];
    [drop fill];
    [NSGraphicsContext restoreGraphicsState];
    return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}
int main(void) {
    @autoreleasepool {
        const char *names[] = {"icp4","icp5","icp6","ic07","ic08","ic09","ic10"};
        NSMutableData *icons = [NSMutableData data];
        for (int i=0; i<7; i++) {
            NSData *png = render(16 << i);
            if (!png.length) return 1;
            if (i == 3) [png writeToFile:@".mizuneko-build/icon.png" atomically:NO];
            [icons appendBytes:names[i] length:4];
            appendSize(icons,(uint32_t)png.length+8);
            [icons appendData:png];
        }
        NSMutableData *data = [NSMutableData dataWithBytes:"icns" length:4];
        appendSize(data,(uint32_t)icons.length+8);
        [data appendData:icons];
        return [data writeToFile:@"みずねこ.app/Contents/Resources/Mizuneko.icns" atomically:NO] ? 0 : 1;
    }
}
