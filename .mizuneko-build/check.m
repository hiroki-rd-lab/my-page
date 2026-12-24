#define MIZUNEKO_TEST
#import "../tools/mizuneko.m"

#define check(condition) do { if (!(condition)) { fprintf(stderr, "FAIL %d: %s\n", __LINE__, #condition); exit(1); } } while(0)
@interface TestCat : Mizuneko
@property NSTimeInterval elapsed;
@property int reminders;
@end

@implementation TestCat
- (NSTimeInterval)now { return self.elapsed; }
- (void)showNote {
    self.reminders++;
    [super showNote];
}
- (void)exercise {
    NSStatusBarButton *cat = self.cat.button;
    WaterButton *bubble = (WaterButton *)self.note.contentView;
    check(cat != nil && cat.window != nil && cat.image.isTemplate && cat.action == @selector(catClicked:));
    check(self.deadline == 3600 && self.alarm.valid && self.reminders == 0);
    check(fabs(self.alarm.fireDate.timeIntervalSinceNow - 3600) < 3.0);
    printf("PASS start, cat %.0f x %.0f, button %.0f x %.0f, first alarm in %.1fs\n",
        cat.image.size.width,cat.image.size.height,cat.bounds.size.width,cat.bounds.size.height,self.alarm.fireDate.timeIntervalSinceNow);

    NSTimer *old = self.alarm;
    self.elapsed = 3599;
    [cat performClick:nil];
    check(!old.valid && self.deadline == 7199 && !self.note.isVisible);
    self.elapsed = 3600;
    [self checkTime:nil];
    check(self.reminders == 0 && self.deadline == 7199);
    [self.dismiss fire];
    check(cat.title.length == 0 && self.alarm.valid);
    puts("PASS click at 3599 cancels original alarm, no alert at 3600");

    self.elapsed = 7199;
    [self.alarm fire];
    check(self.reminders == 1 && self.note.visible && [cat.title containsString:@"水を飲もう"]);
    check([bubble.title isEqualToString:@"水を飲もう"] && bubble.action == @selector(restart:));
    check(self.deadline == 10799);
    check(NSContainsRect(self.note.screen.frame, self.note.frame));
    printf("PASS %s at 7199, card %.0f x %.0f\n", bubble.title.UTF8String, self.note.frame.size.width, self.note.frame.size.height);
    NSBitmapImageRep *rep = [bubble bitmapImageRepForCachingDisplayInRect:bubble.bounds];
    [bubble cacheDisplayInRect:bubble.bounds toBitmapImageRep:rep];
    NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    check([png writeToFile:@".mizuneko-build/reminder.png" atomically:NO]);

    old = self.alarm;
    self.elapsed = 7220;
    [bubble performClick:nil];
    check(!old.valid && !self.note.visible && self.deadline == 10820);
    self.elapsed = 10799;
    [self checkTime:nil];
    check(self.reminders == 1 && !self.note.visible);
    self.elapsed = 10820;
    [self.alarm fire];
    check(self.reminders == 2 && self.note.visible);
    puts("PASS bubble click at 7220 resets alarm to 10820");
    [self.dismiss fire];
    check(!self.note.visible && [cat.title containsString:@"水を飲もう"]);
    self.elapsed = 14420;
    [self.alarm fire];
    check(self.reminders == 3 && self.note.visible);
    puts("PASS hourly reminder repeats when unanswered");
    self.elapsed += 14000;
    [self checkTime:nil];
    [self checkTime:nil];
    check(self.reminders == 4 && self.deadline == self.elapsed + 3600);
    self.elapsed += 40;
    [cat performClick:nil];
    check(!self.note.visible && self.deadline == self.elapsed + 3600 && self.alarm.valid);
    puts("PASS one reminder after overdue wake check, cat click resets from now");
    NSMenu *menu = self.options;
    NSMenuItem *quit = menu.itemArray.lastObject;
    check(quit.action == @selector(terminate:) && quit.target == NSApp);
    printf("PASS %s -> terminate\n", quit.title.UTF8String);
    fflush(stdout);
    [menu performActionForItemAtIndex:menu.numberOfItems - 1];
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    [super applicationDidFinishLaunching:note];
    [self performSelector:@selector(exercise) withObject:nil afterDelay:0.15];
}
@end
int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        NS_VALID_UNTIL_END_OF_SCOPE TestCat *delegate = [[TestCat alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
