#import <Cocoa/Cocoa.h>
#import <EventKit/EventKit.h>

@interface YoteiNeko : NSObject <NSApplicationDelegate>
@property NSWindow *window;
@property NSTextField *nameLabel;
@property NSTextField *timeLabel;
@property NSTextField *catLabel;
@property EKEventStore *store;
@property NSTimer *timer;
@property BOOL fallback;
@end
@implementation YoteiNeko
- (void)show:(id)sender {
    NSArray<EKEvent *> *events = @[];
    if (!self.fallback && [EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent] == EKAuthorizationStatusFullAccess) {
        NSDate *now = NSDate.date;
        NSPredicate *p = [self.store predicateForEventsWithStartDate:now endDate:[now dateByAddingTimeInterval:86400*365] calendars:nil];
        events = [self.store eventsMatchingPredicate:p];
    }
    EKEvent *next = nil;
    for (EKEvent *e in events) if ([e.startDate compare:NSDate.date] == NSOrderedDescending && (!next || [e.startDate compare:next.startDate] == NSOrderedAscending)) next=e;
    if (!next) {
        self.fallback=YES;
        NSString *path=[[[NSFileManager defaultManager] currentDirectoryPath] stringByAppendingPathComponent:@"yotei.txt"];
        NSString *text=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        NSDateFormatter *f=[NSDateFormatter new]; f.dateFormat=@"yyyy-MM-dd HH:mm";
        for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
            NSArray *parts=[line componentsSeparatedByString:@" "];
            if(parts.count<3) continue;
            NSDate *date=[f dateFromString:[NSString stringWithFormat:@"%@ %@",parts[0],parts[1]]];
            if(date && [date compare:NSDate.date]==NSOrderedDescending && (!next || [date compare:next.startDate]==NSOrderedAscending)) {
                next=[EKEvent new]; next.startDate=date; next.title=[[parts subarrayWithRange:NSMakeRange(2,parts.count-2)] componentsJoinedByString:@" "];
            }
        }
    }
    if(next) {
        NSInteger minutes=MAX(0,(NSInteger)ceil([next.startDate timeIntervalSinceNow]/60.0));
        self.nameLabel.stringValue=next.title ?: @"予定";
        self.timeLabel.stringValue=[NSString stringWithFormat:@"あと %ld 分",(long)minutes];
    } else { self.nameLabel.stringValue=@"次の予定なし"; self.timeLabel.stringValue=self.fallback?@"yotei.txt を確認中":@"カレンダーを確認中"; }
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    self.store=[EKEventStore new];
    EKAuthorizationStatus s=[EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent];
    if(s==EKAuthorizationStatusNotDetermined) [self.store requestFullAccessToEventsWithCompletion:^(BOOL ok,NSError *e){ dispatch_async(dispatch_get_main_queue(),^{self.fallback=!ok; [self show:nil];}); }]; else self.fallback=(s!=EKAuthorizationStatusFullAccess);
    self.window=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,210,100) styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    self.window.level=NSFloatingWindowLevel; self.window.opaque=NO; self.window.backgroundColor=[NSColor colorWithWhite:0.12 alpha:0.88]; self.window.hasShadow=YES; self.window.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary;
    NSRect screen=NSScreen.mainScreen.visibleFrame; [self.window setFrameOrigin:NSMakePoint(NSMaxX(screen)-220,NSMinY(screen)+24)];
    NSView *v=self.window.contentView;
    self.catLabel=[NSTextField labelWithString:@"ᓚᘏᗢ"]; self.catLabel.frame=NSMakeRect(12,34,55,45); self.catLabel.font=[NSFont systemFontOfSize:28]; [v addSubview:self.catLabel];
    self.nameLabel=[NSTextField labelWithString:@"カレンダーを確認中"]; self.nameLabel.frame=NSMakeRect(70,54,130,25); self.nameLabel.textColor=NSColor.whiteColor; self.nameLabel.lineBreakMode=NSLineBreakByTruncatingTail; [v addSubview:self.nameLabel];
    self.timeLabel=[NSTextField labelWithString:@""]; self.timeLabel.frame=NSMakeRect(70,28,130,23); self.timeLabel.textColor=NSColor.whiteColor; [v addSubview:self.timeLabel];
    [self.window orderFrontRegardless]; [self show:nil];
    self.timer=[NSTimer scheduledTimerWithTimeInterval:60 target:self selector:@selector(show:) userInfo:nil repeats:YES];
}
@end
int main(){@autoreleasepool{NSApplication*a=NSApplication.sharedApplication;[a setActivationPolicy:NSApplicationActivationPolicyAccessory];YoteiNeko*d=[YoteiNeko new];a.delegate=d;[a run];}return 0;}
