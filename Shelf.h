#import <Cocoa/Cocoa.h>

// A narrow template image. The system tints it for the current menu bar.
static NSImage *arrowImage(CGFloat degrees) {
    NSImage *image=[NSImage imageWithSize:NSMakeSize(15,18) flipped:NO drawingHandler:^BOOL(NSRect bounds){
        NSAffineTransform *t=NSAffineTransform.transform;
        [t translateXBy:7.5 yBy:9]; [t rotateByDegrees:-degrees]; [t concat];
        NSBezierPath *p=NSBezierPath.bezierPath;
        [p moveToPoint:NSMakePoint(-2.5,5)];[p lineToPoint:NSMakePoint(2.5,0)];[p lineToPoint:NSMakePoint(-2.5,-5)];
        p.lineCapStyle=NSLineCapStyleRound;p.lineJoinStyle=NSLineJoinStyleRound;p.lineWidth=2.25;
        [NSColor.blackColor setStroke];[p stroke];return YES;
    }];
    image.template=YES;image.accessibilityDescription=@"Foldlet";return image;
}
@interface ShelfWindow:NSPanel @end
@implementation ShelfWindow
-(BOOL)canBecomeKeyWindow{return YES;}
-(BOOL)canBecomeMainWindow{return NO;}
@end
@interface Tile:NSButton
@property(nonatomic,strong) NSTrackingArea *hoverArea;
@property(nonatomic) BOOL hovered;
@end
@implementation Tile
-(BOOL)acceptsFirstMouse:(NSEvent*)event{return YES;}
-(void)updateTrackingAreas{
    [super updateTrackingAreas];
    if(_hoverArea)[self removeTrackingArea:_hoverArea];
    _hoverArea=[[NSTrackingArea alloc]initWithRect:NSZeroRect options:NSTrackingMouseEnteredAndExited|NSTrackingActiveAlways|NSTrackingInVisibleRect owner:self userInfo:nil];
    [self addTrackingArea:_hoverArea];
}
-(void)mouseEntered:(NSEvent*)event{_hovered=YES;[self setNeedsDisplay:YES];}
-(void)mouseExited:(NSEvent*)event{_hovered=NO;[self setNeedsDisplay:YES];}
-(void)drawRect:(NSRect)r{
    if(_hovered || self.highlighted){
        [[NSColor.labelColor colorWithAlphaComponent:self.highlighted?.18:.10]setFill];
        [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds,1,1) xRadius:9 yRadius:9]fill];
    }
    CGFloat n=self.tag==1?18:(_hovered?30:27);
    [self.image drawInRect:NSMakeRect(floor((self.bounds.size.width-n)/2),floor((self.bounds.size.height-n)/2),n,n) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
}
-(void)rightMouseDown:(NSEvent*)e{
    if(self.menu) [NSMenu popUpContextMenu:self.menu withEvent:e forView:self];
    else [super rightMouseDown:e];
}
@end

static NSRunningApplication *runningApp(NSString *key){
    return [NSRunningApplication runningApplicationsWithBundleIdentifier:key].firstObject;
}
// Ask only for the selected app's status item. Never synthesize a click at
// a guessed position. No screen recording, polling the desktop, or event taps.
static BOOL pressStatus(pid_t pid){
    if(pid<=0 || !AXIsProcessTrusted())return NO;
    AXUIElementRef app=AXUIElementCreateApplication(pid);
    AXUIElementSetMessagingTimeout(app,0.5);
    CFTypeRef extras=NULL,children=NULL;
    BOOL ok=NO;
    if(AXUIElementCopyAttributeValue(app,kAXExtrasMenuBarAttribute,&extras)==kAXErrorSuccess && extras &&
       CFGetTypeID(extras)==AXUIElementGetTypeID() &&
       AXUIElementCopyAttributeValue((AXUIElementRef)extras,kAXChildrenAttribute,&children)==kAXErrorSuccess && children &&
       CFGetTypeID(children)==CFArrayGetTypeID() && CFArrayGetCount(children)>0){
        AXUIElementRef icon=(AXUIElementRef)CFArrayGetValueAtIndex(children,0);
        if(icon && CFGetTypeID(icon)==AXUIElementGetTypeID()){
            AXUIElementSetMessagingTimeout(icon,0.8);
            AXError action=AXUIElementPerformAction(icon,kAXPressAction);
            ok=action==kAXErrorSuccess || action==kAXErrorCannotComplete;
        }
    }
    if(children) CFRelease(children);
    if(extras) CFRelease(extras);
    CFRelease(app);
    return ok;
}
static NSScreen *displayAt(NSPoint point){
    for(NSScreen *s in NSScreen.screens)if(NSPointInRect(point,s.frame))return s;
    return NSScreen.mainScreen;
}
static NSRect shelfFrame(NSRect screen, CGFloat anchor, CGFloat top, NSUInteger count){
    CGFloat maxW=screen.size.width-24;
    NSInteger columns=MAX(1,MIN(16,(NSInteger)floor((maxW-60)/40)));
    NSInteger lines=MAX(1,((NSInteger)count+columns-1)/columns);
    CGFloat width=MAX(96,MIN(columns,(NSInteger)count)*40+60);
    if(!count)width=216;
    CGFloat height=lines*40+12;
    CGFloat x=MAX(NSMinX(screen)+12,MIN(anchor-width/2,NSMaxX(screen)-12-width));
    return NSMakeRect(round(x),round(top-height-5),width,height);
}
