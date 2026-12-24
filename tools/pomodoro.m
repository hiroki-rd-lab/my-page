#import <Cocoa/Cocoa.h>

@interface Pomodoro : NSObject <NSApplicationDelegate>
@property NSWindow *window;
@property NSTextField *timeLabel;
@property NSTextField *phaseLabel;
@property NSButton *toggleButton;
@property NSTimer *timer;
@property NSTimeInterval deadline;
@property BOOL resting;
@property BOOL running;
@property BOOL stretched;
@property CGFloat zoom;
@end
@implementation Pomodoro
- (void)drawCat {
    self.stretched = !self.stretched;
    NSString *cat = self.stretched ? @"ᓚᘏᗢ 〰" : @"ᓚᘏᗢ";
    self.phaseLabel.stringValue = [NSString stringWithFormat:@"%@   %@", self.resting ? @"やすみ" : @"しごと", self.resting ? cat : @"☕"];
}
- (void)tick:(NSTimer *)t {
    NSInteger remaining = self.running ? MAX(0, (NSInteger)ceil(self.deadline - NSProcessInfo.processInfo.systemUptime)) : (self.resting ? 300 : 1500);
    self.timeLabel.stringValue = [NSString stringWithFormat:@"%02ld:%02ld", (long)(remaining / 60), (long)(remaining % 60)];
    if (self.running && NSProcessInfo.processInfo.systemUptime >= self.deadline) {
        self.resting = !self.resting;
        NSUserNotification *n = [[NSUserNotification alloc] init];
        n.title = self.resting ? @"休憩の時間" : @"作業の時間";
        n.informativeText = self.resting ? @"猫もひと休み。5分間のびをしよう。" : @"5分休憩おしまい。25分作業しよう。";
        [[NSUserNotificationCenter defaultUserNotificationCenter] deliverNotification:n];
        [self drawCat];
        self.deadline = NSProcessInfo.processInfo.systemUptime + (self.resting ? 300 : 1500);
    }
}
- (void)toggle:(id)sender {
    if (self.running) self.running = NO;
    else { self.running = YES; self.deadline = NSProcessInfo.processInfo.systemUptime + (self.resting ? 300 : 1500); }
    [self.toggleButton setTitle:self.running ? @"一時停止" : @"はじめる"];
    [self tick:nil];
}
- (void)minimize:(id)sender { self.zoom = self.zoom == 1 ? 0.58 : 1; [self.window setFrame:NSMakeRect(self.window.frame.origin.x,self.window.frame.origin.y,220*self.zoom,170*self.zoom) display:YES animate:YES]; }
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    self.zoom=1;
    self.window=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,220,170) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
    self.window.title=@"ひとやすみ"; self.window.level=NSFloatingWindowLevel; self.window.releasedWhenClosed=NO;
    NSView *v=self.window.contentView;
    self.phaseLabel=[NSTextField labelWithString:@"しごと   ☕"]; self.phaseLabel.frame=NSMakeRect(12,116,196,24); self.phaseLabel.alignment=NSTextAlignmentCenter; [v addSubview:self.phaseLabel];
    self.timeLabel=[NSTextField labelWithString:@"25:00"]; self.timeLabel.frame=NSMakeRect(10,62,200,52); self.timeLabel.font=[NSFont monospacedDigitSystemFontOfSize:40 weight:NSFontWeightMedium]; self.timeLabel.alignment=NSTextAlignmentCenter; [v addSubview:self.timeLabel];
    self.toggleButton=[NSButton buttonWithTitle:@"はじめる" target:self action:@selector(toggle:)]; self.toggleButton.frame=NSMakeRect(30,20,105,30); [v addSubview:self.toggleButton];
    NSButton *small=[NSButton buttonWithTitle:@"小さく" target:self action:@selector(minimize:)]; small.frame=NSMakeRect(140,20,55,30); [v addSubview:small];
    [self.window center]; [self.window makeKeyAndOrderFront:nil];
    self.timer=[NSTimer scheduledTimerWithTimeInterval:0.2 target:self selector:@selector(tick:) userInfo:nil repeats:YES];
}
@end
int main(){ @autoreleasepool { NSApplication *a=NSApplication.sharedApplication; [a setActivationPolicy:NSApplicationActivationPolicyAccessory]; Pomodoro *d=[Pomodoro new]; a.delegate=d; [a run]; } return 0; }
