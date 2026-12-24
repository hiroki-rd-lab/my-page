#import <Cocoa/Cocoa.h>
#import <mach/mach_time.h>

static const NSTimeInterval hour = 60 * 60;
static NSString *const message = @"水を飲もう";

// メニューバーの色に合わせて反転する、透かし目の猫。
static NSImage *catImage(void) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(22, 18) flipped:NO
        drawingHandler:^BOOL(NSRect __unused bounds) {
        [NSColor.blackColor set];
        NSBezierPath *face = [NSBezierPath bezierPath];
        [face moveToPoint:NSMakePoint(2, 8)];
        [face lineToPoint:NSMakePoint(2.6, 16.1)];
        [face curveToPoint:NSMakePoint(4, 16.7)
             controlPoint1:NSMakePoint(2.7, 17) controlPoint2:NSMakePoint(3.2, 17.3)];
        [face lineToPoint:NSMakePoint(7.8, 14)];
        [face curveToPoint:NSMakePoint(14.2, 14)
             controlPoint1:NSMakePoint(10, 14.5) controlPoint2:NSMakePoint(12, 14.5)];
        [face lineToPoint:NSMakePoint(18, 16.7)];
        [face curveToPoint:NSMakePoint(19.4, 16.1)
             controlPoint1:NSMakePoint(18.8, 17.3) controlPoint2:NSMakePoint(19.3, 17)];
        [face lineToPoint:NSMakePoint(20, 8)];
        [face curveToPoint:NSMakePoint(2, 8)
             controlPoint1:NSMakePoint(20, -1) controlPoint2:NSMakePoint(2, -1)];
        [face closePath];
        face.windingRule = NSWindingRuleEvenOdd;
        for (int side = -1; side <= 1; side += 2) {
            [face appendBezierPathWithOvalInRect:NSMakeRect(9.8 + side * 3.8, 6.7, 2.4, 3.3)];
            for (int slope = -1; slope <= 1; slope += 2) {
                NSBezierPath *whisker = [NSBezierPath bezierPath];
                whisker.lineWidth = 1.2;
                whisker.lineCapStyle = NSLineCapStyleRound;
                [whisker moveToPoint:NSMakePoint(11 + side * 7, 6.5 + slope)];
                [whisker lineToPoint:NSMakePoint(11 + side * 10.3, 6.5 + slope * 1.9)];
                [whisker stroke];
            }
        }
        [face appendBezierPathWithOvalInRect:NSMakeRect(10, 5, 2, 1.5)];
        [face fill];
        return YES;
    }];
    image.template = YES;
    return image;
}

// 吹き出し全体が一つのボタン。ほかのアプリの入力を奪わない。
@interface WaterButton : NSButton
@end
@implementation WaterButton
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)event { return YES; }
- (void)drawRect:(NSRect)rect {
    NSBezierPath *card = [NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:18 yRadius:18];
    [(self.highlighted ? NSColor.selectedControlColor : NSColor.windowBackgroundColor) setFill];
    [card fill];
    [[NSColor colorWithSRGBRed:0.61 green:0.91 blue:0.90 alpha:1] setFill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(14, 14, 48, 48)] fill];
    [self.image drawInRect:NSMakeRect(21.5, 24.5, 33, 27) fromRect:NSZeroRect
                 operation:NSCompositingOperationSourceOver fraction:0.86 respectFlipped:YES hints:nil];
    [self.title drawAtPoint:NSMakePoint(75, 13) withAttributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:19 weight:NSFontWeightBold],
        NSForegroundColorAttributeName: NSColor.labelColor
    }];
    [@"押すと次は1時間後" drawAtPoint:NSMakePoint(76, 41) withAttributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:12],
        NSForegroundColorAttributeName: NSColor.secondaryLabelColor
    }];
}
@end

@interface Mizuneko : NSObject <NSApplicationDelegate>
@property NSStatusItem *cat;
@property NSPanel *note;
@property NSTimer *alarm;
@property NSTimer *dismiss;
@property NSTimeInterval deadline;
@end

@implementation Mizuneko
// スリープ中も進み、時刻設定を変えてもずれない時計。
- (NSTimeInterval)now {
    mach_timebase_info_data_t info;
    mach_timebase_info(&info);
    return (double)mach_continuous_time() * info.numer / info.denom / 1e9;
}

- (NSString *)nextTime {
    NSDateFormatter *format = [[NSDateFormatter alloc] init];
    format.dateFormat = @"HH:mm";
    NSDate *date = [NSDate dateWithTimeIntervalSinceNow:MAX(0, self.deadline - self.now)];
    return [@"次は " stringByAppendingString:[format stringFromDate:date]];
}

- (void)showNote {
    NSWindow *anchor = self.cat.button.window;
    NSScreen *screen = anchor.screen ?: NSScreen.mainScreen;
    NSRect area = NSInsetRect(screen.visibleFrame, 10, 10);
    CGFloat width = self.note.frame.size.width;
    CGFloat x = anchor.screen ? NSMidX(anchor.frame) - width / 2 : NSMaxX(area) - width;
    x = MAX(NSMinX(area), MIN(x, NSMaxX(area) - width));
    CGFloat top = MIN(NSMaxY(area), NSMaxY(screen.frame) - NSStatusBar.systemStatusBar.thickness - 8);
    [self.note setFrameTopLeftPoint:NSMakePoint(x, top)];
    [self.note orderFrontRegardless];
    [self.dismiss invalidate];
    self.dismiss = [NSTimer scheduledTimerWithTimeInterval:60 repeats:NO block:^(NSTimer * __unused timer) {
        [self.note orderOut:nil]; // メニューバーの文字は押すまで残す。
    }];
}

- (void)checkTime:(id)sender {
    [self.alarm invalidate];
    NSTimeInterval now = self.now;
    if (now >= self.deadline) {
        self.deadline = now + hour; // 長いスリープから戻っても、まとめて何度も出さない。
        self.cat.button.title = [@" " stringByAppendingString:message];
        [self showNote];
    }
    self.cat.button.toolTip = [self.nextTime stringByAppendingString:@"　クリックで1時間後に変更・右クリックで終了"];
    self.alarm = [NSTimer timerWithTimeInterval:self.deadline - now target:self
                                      selector:@selector(checkTime:) userInfo:nil repeats:NO];
    [NSRunLoop.mainRunLoop addTimer:self.alarm forMode:NSRunLoopCommonModes];
}

- (void)restart:(id)sender {
    self.deadline = self.now + hour;
    [self.dismiss invalidate];
    [self.note orderOut:nil];
    self.cat.button.title = @"";
    [self checkTime:nil];
    if (sender) {
        self.cat.button.title = @" ✓";
        self.dismiss = [NSTimer scheduledTimerWithTimeInterval:2 repeats:NO block:^(NSTimer * __unused timer) {
            self.cat.button.title = @"";
        }];
    }
}

- (NSMenu *)options {
    NSMenu *menu = [[NSMenu alloc] init];
    [menu addItemWithTitle:self.nextTime action:nil keyEquivalent:@""];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *quit = [menu addItemWithTitle:@"みずねこを終了" action:@selector(terminate:) keyEquivalent:@""];
    quit.target = NSApp;
    return menu;
}

- (void)catClicked:(id)sender {
    NSEvent *event = NSApp.currentEvent;
    if (event.type == NSEventTypeRightMouseUp || (event.modifierFlags & NSEventModifierFlagControl)) {
        [self.options popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, self.cat.button.bounds.size.height)
                                        inView:self.cat.button];
    } else {
        [self restart:sender];
    }
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.cat = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    self.cat.button.image = catImage();
    self.cat.button.imagePosition = NSImageLeft;
    self.cat.button.target = self;
    self.cat.button.action = @selector(catClicked:);
    [self.cat.button sendActionOn:NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp];
    [self.cat.button setAccessibilityLabel:@"みずねこ"];

    NSRect frame = NSMakeRect(0, 0, 216, 76);
    self.note = [[NSPanel alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskNonactivatingPanel |
        NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    self.note.opaque = NO;
    self.note.backgroundColor = NSColor.clearColor;
    self.note.hasShadow = YES;
    self.note.hidesOnDeactivate = NO;
    self.note.level = NSStatusWindowLevel + 1;
    self.note.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
        NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorTransient;
    WaterButton *button = [[WaterButton alloc] initWithFrame:frame];
    button.bordered = NO;
    button.image = self.cat.button.image;
    button.title = message;
    button.target = self;
    button.action = @selector(restart:);
    [button setAccessibilityLabel:@"水を飲もう。押すと次は1時間後"];
    self.note.contentView = button;
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(checkTime:)
        name:NSWorkspaceDidWakeNotification object:nil];
    [self restart:nil];
}
@end

#ifndef MIZUNEKO_TEST
int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        NS_VALID_UNTIL_END_OF_SCOPE Mizuneko *delegate = [[Mizuneko alloc] init];
        app.delegate = delegate;
        [app run];
        app.delegate = nil;
    }
    return 0;
}
#endif
