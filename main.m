#import "Store.h"
#import <Carbon/Carbon.h>
#import "Shelf.h"
#import "Language.h"
#define D NSUserDefaults.standardUserDefaults
#define Rect NSMakeRect
@interface Flipped:NSView @end
@implementation Flipped
-(BOOL)isFlipped{return YES;}
@end
static NSTextField *label(NSView *p,NSString *s,CGFloat x,CGFloat y,CGFloat w,CGFloat size,BOOL bold){
    NSTextField *l=[NSTextField labelWithString:s];l.frame=Rect(x,y,w,size+8);
    l.font=[NSFont systemFontOfSize:size weight:bold?NSFontWeightSemibold:NSFontWeightRegular];
    l.textColor=bold?NSColor.labelColor:NSColor.secondaryLabelColor;
    l.lineBreakMode=NSLineBreakByTruncatingTail;
    [p addSubview:l];return l;
}
static NSButton *btn(NSView *p,NSString *s,NSRect r,id target,SEL action){
    NSButton *v=[NSButton buttonWithTitle:s target:target action:action];
    v.bezelStyle=NSBezelStyleRounded;v.frame=r;[p addSubview:v];return v;
}
static NSImageView *picture(NSView *p,NSImage *image,NSRect r){
    NSImageView *v=[[NSImageView alloc]initWithFrame:r];v.image=image;v.imageScaling=NSImageScaleProportionallyUpOrDown;[p addSubview:v];return v;
}
// A reusable, appearance-aware cell. No layer retains a resolved light-mode color.
@interface AppCell : NSTableCellView
@property(nonatomic,strong) NSTextField *detail;
@property(nonatomic,strong) NSSwitch *toggle;
@end
@implementation AppCell
-(instancetype)initWithFrame:(NSRect)frame{
    if(!(self=[super initWithFrame:frame]))return nil;
    self.identifier=@"app";
    self.imageView=picture(self,nil,Rect(12,8,30,30));
    self.textField=label(self,@"",52,12,188,14,YES);
    self.textField.autoresizingMask=NSViewWidthSizable;
    _detail=label(self,@"",238,13,87,12,NO);
    _detail.alignment=NSTextAlignmentRight;_detail.autoresizingMask=NSViewMinXMargin;
    _toggle=[[NSSwitch alloc]initWithFrame:Rect(336,9,43,28)];
    _toggle.autoresizingMask=NSViewMinXMargin;
    [self addSubview:_toggle];
    return self;
}
-(void)viewDidChangeEffectiveAppearance{
    [super viewDidChangeEffectiveAppearance];[self setNeedsDisplay:YES];
}
-(void)drawRect:(NSRect)dirty{
    [NSColor.controlBackgroundColor setFill];NSRectFill(dirty);
    [NSColor.separatorColor setFill];NSRectFillUsingOperation(Rect(12,46,self.bounds.size.width-24,0.5),NSCompositingOperationSourceOver);
    if(_toggle.state==NSControlStateValueOn){
        [NSColor.systemIndigoColor setFill];
        [[NSBezierPath bezierPathWithRoundedRect:Rect(0,9,3,28) xRadius:1.5 yRadius:1.5]fill];
    }
}
@end
static OSStatus onKey(EventHandlerCallRef,EventRef,void*);
@interface Foldlet:NSObject<NSApplicationDelegate,NSWindowDelegate,NSSearchFieldDelegate,NSTableViewDataSource,NSTableViewDelegate>{
    NSWindow *window;
    ShelfWindow *shelf;
    NSPanel *notice;
    id globalClick,localClick;
    CGFloat angle;
    NSTimer *rotation;
    NSMutableDictionary<NSString*,NSTimer*> *temporary;
    NSStatusItem *item;
    Flipped *base;
    NSTableView *rows;
    NSTextField *empty;
    NSString *query;
    NSPoint savedOffset;
    NSArray<NSString*> *ordered,*matches;
    NSMutableDictionary<NSString*,NSRunningApplication*> *running;
    NSSearchField *search;
    NSTextField *summary,*hint;
    NSButton *peek;
    NSScrollView *scroll;
    NSURL *url;
    NSMutableSet<NSString*> *selected;
    NSMutableDictionary<NSString*,NSString*> *names;
    NSMutableDictionary<NSString*,NSURL*> *locations;
    NSDictionary *flags;
    BOOL expanded,ready,hotKeyOK,restoring;
    EventHotKeyRef shortcut;
}
@end
@implementation Foldlet
-(void)applicationDidFinishLaunching:(NSNotification*)note {
    loadLanguage();
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(localeChanged:)
        name:NSCurrentLocaleDidChangeNotification object:nil];
    temporary=[NSMutableDictionary dictionary];
    selected=[NSMutableSet setWithArray:[D stringArrayForKey:@"Folded"]?:@[]];
    restoring=[D boolForKey:@"Reapply"] && selected.count>0;
    item=[NSStatusBar.systemStatusBar statusItemWithLength:17];
    item.autosaveName=@"Foldlet";
    item.button.target=self;item.button.action=@selector(clicked:);
    [item.button sendActionOn:NSEventMaskLeftMouseUp|NSEventMaskRightMouseUp];
    [self arrow:NO];
    EventTypeSpec type={kEventClassKeyboard,kEventHotKeyPressed};
    InstallApplicationEventHandler(onKey,1,&type,(__bridge void*)self,NULL);
    hotKeyOK=RegisterEventHotKey(kVK_ANSI_M,controlKey|optionKey,(EventHotKeyID){'Fldt',1},GetApplicationEventTarget(),0,&shortcut)==noErr;
    NSData *bookmark=[D dataForKey:@"MenuFile"];
    if(bookmark){
        BOOL stale=NO;
        NSURL *candidate=[NSURL URLByResolvingBookmarkData:bookmark options:NSURLBookmarkResolutionWithoutUI|NSURLBookmarkResolutionWithSecurityScope relativeToURL:nil bookmarkDataIsStale:&stale error:nil];
        if(!candidate)candidate=[NSURL URLByResolvingBookmarkData:bookmark options:NSURLBookmarkResolutionWithoutUI relativeToURL:nil bookmarkDataIsStale:&stale error:nil];
        if([candidate.path isEqual:settingsURL().path]){
            [candidate startAccessingSecurityScopedResource]; url=candidate;
            if(stale)[self rememberURL];
        }
    }
    [self readStore];
    if(!ready || !selected.count || expanded){
        [self show:nil];
        if(expanded)hint.stringValue=Text(@"Couldn’t hide icons. Check Menu Bar settings.",@"图标未能重新收起。请检查系统菜单栏设置。");
    }
    else if([NSProcessInfo.processInfo.arguments containsObject:@"--shelf"]){
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,400*NSEC_PER_MSEC),dispatch_get_main_queue(),^{[self openShelf:nil];});
    }
    if(!ready && [NSProcessInfo.processInfo.arguments containsObject:@"--setup"]) [self choose:nil];
}
-(void)rememberURL{
    NSData *data=[url bookmarkDataWithOptions:NSURLBookmarkCreationWithSecurityScope includingResourceValuesForKeys:nil relativeToURL:nil error:nil];
    if(!data)data=[url bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:nil];
    if(data)[D setObject:data forKey:@"MenuFile"];
}
-(void)arrow:(BOOL)down{
    [rotation invalidate];rotation=nil;
    CGFloat goal=down?90:0;
    item.button.toolTip=down?Text(@"Close drawer · Right-click for settings",@"收起图标栏 · 右键设置"):Text(@"Open drawer · Right-click for settings",@"展开图标栏 · 右键设置");
    [item.button setAccessibilityLabel:down?Text(@"Foldlet Close Drawer",@"Foldlet 收起图标栏"):Text(@"Foldlet Open Drawer",@"Foldlet 展开图标栏")];
    if(NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion || angle==goal){
        angle=goal;item.button.image=arrowImage(goal);return;
    }
    CGFloat start=angle;double time=NSProcessInfo.processInfo.systemUptime;
    rotation=[NSTimer scheduledTimerWithTimeInterval:1.0/60 repeats:YES block:^(NSTimer *timer){
        double f=MIN(1,(NSProcessInfo.processInfo.systemUptime-time)/.14);
        self->angle=start+(goal-start)*(1-pow(1-f,3));
        self->item.button.image=arrowImage(self->angle);
        if(f>=1)[timer invalidate];
    }];
}
-(void)dismiss{
    if(globalClick){[NSEvent removeMonitor:globalClick];globalClick=nil;}
    if(localClick){[NSEvent removeMonitor:localClick];localClick=nil;}
    [shelf close];shelf=nil;
    [self arrow:NO];
}
-(void)clicked:(id)sender{
    if(NSApp.currentEvent.type==NSEventTypeRightMouseUp || (NSApp.currentEvent.modifierFlags & (NSEventModifierFlagControl|NSEventModifierFlagOption))){
        [self show:nil];return;
    }
    [self openShelf:sender];
}
-(void)openShelf:(id)sender{
    if(shelf.visible){[self dismiss];return;}
    [self readStore];if(!ready){[self show:nil];return;}
    NSPoint mouse=NSEvent.mouseLocation;
    NSScreen *s=displayAt(mouse);
    CGFloat top=NSMaxY(s.frame)-MAX(s.safeAreaInsets.top,NSStatusBar.systemStatusBar.thickness);
    CGFloat x=mouse.x;
    if(mouse.y<top-4){
        NSRect b=item.button.window.frame;
        if(NSPointInRect(NSMakePoint(NSMidX(b),NSMidY(b)),s.frame) && NSMaxY(b)>=top && b.size.width<100)x=NSMidX(b);
        else x=NSMaxX(s.frame)-MIN(325,s.frame.size.width/4);
    }
    if(window.visible && !window.miniaturized)[window close];
    NSMutableDictionary<NSString*,NSRunningApplication*> *active=[NSMutableDictionary dictionary];
    for(NSString *key in selected){
        NSRunningApplication *app=flags[key]?runningApp(key):nil;
        if(app)active[key]=app;
    }
    NSArray *apps=[active.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
        return [(active[a].localizedName?:a) localizedStandardCompare:active[b].localizedName?:b];
    }];
    BOOL trusted=AXIsProcessTrusted();
    NSRect f=shelfFrame(s.frame,x,top,apps.count);
    shelf=[[ShelfWindow alloc]initWithContentRect:f styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    shelf.title=Text(@"Foldlet Drawer",@"Foldlet 图标栏");shelf.releasedWhenClosed=NO;shelf.opaque=NO;shelf.hasShadow=YES;
    shelf.backgroundColor=NSColor.clearColor;shelf.level=NSPopUpMenuWindowLevel;
    shelf.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary|NSWindowCollectionBehaviorTransient;
    shelf.hidesOnDeactivate=NO;shelf.becomesKeyOnlyIfNeeded=NO;
    NSVisualEffectView *glass=[[NSVisualEffectView alloc]initWithFrame:Rect(0,0,f.size.width,f.size.height)];
    glass.material=NSVisualEffectMaterialPopover;glass.state=NSVisualEffectStateActive;glass.blendingMode=NSVisualEffectBlendingModeBehindWindow;
    glass.wantsLayer=YES;glass.layer.cornerRadius=16;glass.layer.masksToBounds=YES;glass.layer.borderWidth=0.75;
    glass.layer.borderColor=[NSColor.labelColor colorWithAlphaComponent:.16].CGColor;
    shelf.contentView=glass;
    NSInteger columns=MAX(1,(int)((f.size.width-60)/40));
    NSInteger i=0;
    for(NSString *key in apps){
        Tile *tile=[[Tile alloc]initWithFrame:Rect(6+(i%columns)*40,f.size.height-46-(i/columns)*40,40,40)];
        tile.title=@"";tile.bordered=NO;tile.imagePosition=NSImageOnly;tile.identifier=key;
        NSRunningApplication *app=active[key];
        NSString *title=app.localizedName?:key;
        tile.image=app.icon?:[NSImage imageWithSystemSymbolName:@"app" accessibilityDescription:nil];
        tile.target=self;tile.action=@selector(useTile:);
        [tile setAccessibilityLabel:title];
        tile.toolTip=[NSString stringWithFormat:Text(@"%@ · %@  /  Right-click for more",@"%@ · %@  /  右键更多"),title,trusted?Text(@"Show menu",@"显示菜单"):(app.activationPolicy==NSApplicationActivationPolicyRegular?Text(@"Open App",@"打开 App"):Text(@"Reveal icon",@"临时显示原图标"))];
        NSMenu *m=[NSMenu new];m.autoenablesItems=NO;
        for(NSArray *pair in @[@[Text(@"Open App",@"打开 App"),@"launch:"],@[Text(@"Show Icon for 15 Seconds",@"临时显示原图标（15 秒）"),@"reveal:"],@[Text(@"Move Back to Menu Bar",@"移回菜单栏"),@"pin:"]]){
            NSMenuItem *mi=[m addItemWithTitle:pair[0] action:NSSelectorFromString(pair[1]) keyEquivalent:@""];
            mi.target=self;mi.representedObject=key;
        }
        tile.menu=m;[glass addSubview:tile];i++;
    }
    if(!apps.count)label(glass,Text(@"No hidden apps running",@"暂无运行中的收起项"),11,15,154,12,NO);
    NSBox *line=[[NSBox alloc]initWithFrame:Rect(f.size.width-49,13,1,26)];line.boxType=NSBoxSeparator;[glass addSubview:line];
    Tile *settings=[[Tile alloc]initWithFrame:Rect(f.size.width-44,6,38,40)];settings.tag=1;settings.bordered=NO;settings.title=@"";
    settings.imagePosition=NSImageOnly;settings.image=[NSImage imageWithSystemSymbolName:@"gearshape" accessibilityDescription:Text(@"Settings",@"设置")];
    settings.toolTip=Text(@"Choose apps to hide",@"选择收起的 App");[settings setAccessibilityLabel:Text(@"Foldlet Settings",@"Foldlet 设置")];
    settings.target=self;settings.action=@selector(show:);[glass addSubview:settings];
    [self arrow:YES];[shelf setFrame:f display:YES];[shelf makeKeyAndOrderFront:nil];
    if(!NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion){
        shelf.alphaValue=.3;
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx){ctx.duration=.12;self->shelf.animator.alphaValue=1;} completionHandler:nil];
    }
    __weak Foldlet *weak=self;
    NSEventMask mask=NSEventMaskLeftMouseDown|NSEventMaskRightMouseDown|NSEventMaskOtherMouseDown;
    globalClick=[NSEvent addGlobalMonitorForEventsMatchingMask:mask handler:^(NSEvent *ev){
        // On 27 MenuBarAgent may own the down event for our status item.
        // Wait for its up action before treating a menu-bar click as outside.
        Foldlet *owner=weak;if(!owner)return;
        __weak NSPanel *previous=owner->shelf;
        NSPoint p=NSEvent.mouseLocation;
        if(p.y>=top && NSPointInRect(p,s.frame) && fabs(p.x-x)<22)return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,120*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            if(previous && previous==owner->shelf)[owner dismiss];
        });
    }];
    localClick=[NSEvent addLocalMonitorForEventsMatchingMask:mask|NSEventMaskKeyDown handler:^NSEvent*(NSEvent *ev){
        Foldlet *owner=weak;if(!owner)return ev;
        if(ev.type==NSEventTypeKeyDown){
            if(ev.keyCode==kVK_Escape){[owner dismiss];return nil;}
        }else if(ev.window && ev.window!=owner->shelf && ev.window!=owner->item.button.window && ev.window.level<NSStatusWindowLevel)[owner dismiss];
        return ev;
    }];
}
-(void)useTile:(Tile*)sender{
    NSString *key=sender.identifier;
    NSRunningApplication *app=runningApp(key);
    BOOL useAX=AXIsProcessTrusted() && !(NSApp.currentEvent.modifierFlags & NSEventModifierFlagOption);
    [self dismiss];
    if(!app)return;
    if(!useAX){
        if(app.activationPolicy==NSApplicationActivationPolicyRegular || (NSApp.currentEvent.modifierFlags & NSEventModifierFlagOption))[self launchKey:key];
        else [self revealKey:key];
        return;
    }
    pid_t pid=app.processIdentifier;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        BOOL ok=pressStatus(pid);
        if(!ok)dispatch_async(dispatch_get_main_queue(),^{
            if(runningApp(key).processIdentifier==pid && [self->selected containsObject:key])[self revealKey:key];
        });
    });
}
-(void)launch:(NSMenuItem*)m{[self dismiss];[self launchKey:m.representedObject];}
-(void)launchKey:(NSString*)key{
    NSURL *path=runningApp(key).bundleURL?:[NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:key];if(!path)return;
    [NSWorkspace.sharedWorkspace openApplicationAtURL:path configuration:NSWorkspaceOpenConfiguration.configuration completionHandler:^(NSRunningApplication *app,NSError *err){
        if(err)dispatch_async(dispatch_get_main_queue(),^{NSBeep();});
    }];
}
-(void)pin:(NSMenuItem*)m{
    NSString *key=m.representedObject;
    [self dismiss];
    if(!applyChanges(url,@{key:@YES})){[self show:nil];[self failed];return;}
    [selected removeObject:key];[self saveSelected];[self refresh:nil];
}
-(void)reveal:(NSMenuItem*)m{[self dismiss];[self revealKey:m.representedObject];}
-(void)revealKey:(NSString*)key{
    if(![selected containsObject:key] || !ready)return;
    if(!applyChanges(url,@{key:@YES})){[self show:nil];[self failed];return;}
    [temporary[key] invalidate];
    [self notify:[NSString stringWithFormat:Text(@"%@ is visible for 15 seconds",@"%@ 已临时显示在顶部，15 秒后收起"),runningApp(key).localizedName?:key]];
    temporary[key]=[NSTimer scheduledTimerWithTimeInterval:15 repeats:NO block:^(NSTimer *timer){
        [self->temporary removeObjectForKey:key];
        if([self->selected containsObject:key] && !self->expanded){
            if(!applyChanges(self->url,@{key:@NO})){[self show:nil];[self failed];return;}
            [self refresh:nil];
        }
    }];
}
-(void)notify:(NSString*)text{
    [notice orderOut:nil];
    NSScreen *s=displayAt(NSEvent.mouseLocation);
    CGFloat y=NSMaxY(s.frame)-MAX(s.safeAreaInsets.top,NSStatusBar.systemStatusBar.thickness)-48;
    notice=[[NSPanel alloc]initWithContentRect:Rect(NSMaxX(s.frame)-385,y,365,40) styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    notice.opaque=NO;notice.backgroundColor=NSColor.clearColor;notice.level=NSFloatingWindowLevel;
    notice.ignoresMouseEvents=YES;notice.hidesOnDeactivate=NO;notice.hasShadow=YES;
    NSVisualEffectView *v=[[NSVisualEffectView alloc]initWithFrame:Rect(0,0,365,40)];
    v.material=NSVisualEffectMaterialPopover;v.state=NSVisualEffectStateActive;v.wantsLayer=YES;v.layer.cornerRadius=12;v.layer.masksToBounds=YES;
    notice.contentView=v;label(v,text,8,9,349,13,YES).alignment=NSTextAlignmentCenter;
    [notice orderFrontRegardless];NSPanel *panel=notice;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,2200*NSEC_PER_MSEC),dispatch_get_main_queue(),^{[panel orderOut:nil];if(self->notice==panel)self->notice=nil;});
}
-(void)access:(id)sender{
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"]];
}
-(BOOL)applicationShouldHandleReopen:(NSApplication*)app hasVisibleWindows:(BOOL)flag{[self show:nil];return NO;}
-(void)show:(id)sender{
    if(shelf)[self dismiss];
    if(!window){
        NSWindowStyleMask style=NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|NSWindowStyleMaskMiniaturizable;
        window=[[NSWindow alloc]initWithContentRect:Rect(0,0,428,546) styleMask:style backing:NSBackingStoreBuffered defer:NO];
        window.title=@"Foldlet";window.titlebarAppearsTransparent=YES;window.titleVisibility=NSWindowTitleHidden;
        window.releasedWhenClosed=NO;window.delegate=self;
        window.collectionBehavior=NSWindowCollectionBehaviorMoveToActiveSpace|NSWindowCollectionBehaviorFullScreenNone;
        [window center];[window setFrameAutosaveName:@"FoldletPanel"];
    }
    [NSApp activateIgnoringOtherApps:YES];
    if(window.miniaturized)[window deminiaturize:nil];
    else [self refresh:nil];
    [window makeKeyAndOrderFront:nil];
}
-(void)windowDidDeminiaturize:(NSNotification*)notification{
    if(notification.object==window)[self refresh:nil];
}
-(void)clearViews{
    rows.delegate=nil;rows.dataSource=nil;search.delegate=nil;
    rows=nil;scroll=nil;base=nil;search=nil;summary=nil;hint=nil;peek=nil;empty=nil;
    names=nil;locations=nil;running=nil;ordered=nil;matches=nil;
}
-(void)windowWillClose:(NSNotification*)notification{
    if(notification.object!=window)return;
    if(search){query=search.stringValue;savedOffset=scroll.contentView.bounds.origin;}
    [self clearViews];
    window.delegate=nil;window.contentView=nil;window=nil;
}
-(void)choose:(id)sender{
    NSOpenPanel *panel=NSOpenPanel.openPanel;
    panel.directoryURL=settingsURL().URLByDeletingLastPathComponent;
    panel.title=Text(@"Choose Menu Bar Settings",@"选择菜单栏设置");panel.prompt=Text(@"Choose",@"选择");
    panel.message=Text(@"Choose group.com.apple.controlcenter.plist to manage menu bar icons.",@"只选择 group.com.apple.controlcenter.plist，用于读取和切换菜单栏图标。");
    panel.allowsMultipleSelection=NO;panel.canChooseDirectories=NO;panel.canChooseFiles=YES;
    panel.showsHiddenFiles=YES;
    panel.nameFieldStringValue=filename;
    [panel beginSheetModalForWindow:window completionHandler:^(NSModalResponse result){
        if(result!=NSModalResponseOK)return;
        NSURL *chosen=panel.URL;
        if(![chosen.path isEqual:settingsURL().path]){
            self->hint.stringValue=Text(@"Choose the Control Center file shown above.",@"文件不匹配。请选择指定的控制中心设置文件。");return;
        }
        [self->url stopAccessingSecurityScopedResource];
        self->url=chosen;[chosen startAccessingSecurityScopedResource];
        [self rememberURL];[self refresh:nil];
    }];
}
-(void)settings:(id)sender{
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.ControlCenter-Settings.extension"]];
}
-(void)applyLanguage{
    loadLanguage();
    if(shelf)[self dismiss];
    else [self arrow:NO];
    if(!window)return;
    if(search){query=search.stringValue;savedOffset=scroll.contentView.bounds.origin;}
    [self clearViews];
    if(!window.miniaturized)[self refresh:nil];
}
-(void)localeChanged:(NSNotification*)notification{
    if(languageChoice()==0 && chinese!=prefersChinese(NSLocale.preferredLanguages.firstObject))
        [self applyLanguage];
}
-(void)chooseLanguage:(NSPopUpButton*)sender{
    NSInteger choice=sender.indexOfSelectedItem;
    if(choice<0 || choice>2)return;
    if(choice==0)[D removeObjectForKey:LanguageKey];
    else [D setObject:choice==1?@"en":@"zh-Hans" forKey:LanguageKey];
    [self applyLanguage];
}
-(void)build{
    [self clearViews];
    base=[[Flipped alloc]initWithFrame:Rect(0,0,428,546)];window.contentView=base;
    picture(base,NSApp.applicationIconImage,Rect(16,4,54,54));
    label(base,@"Foldlet",77,6,123,21,YES);
    NSString *language=Text(@"Language",@"语言");
    NSImageView *globe=picture(base,[NSImage imageWithSystemSymbolName:@"globe" accessibilityDescription:language],Rect(206,19,17,17));
    globe.contentTintColor=NSColor.secondaryLabelColor;
    NSPopUpButton *picker=[[NSPopUpButton alloc]initWithFrame:Rect(226,12,120,32) pullsDown:NO];
    picker.identifier=@"language";picker.toolTip=language;[picker setAccessibilityLabel:language];
    [picker addItemsWithTitles:@[Text(@"System",@"跟随系统"),@"English",@"简体中文"]];
    [picker selectItemAtIndex:languageChoice()];
    picker.target=self;picker.action=@selector(chooseLanguage:);[base addSubview:picker];
    summary=label(base,Text(@"Menu bar manager",@"菜单栏图标管理"),78,34,143,12,NO);
    btn(base,Text(@"Quit",@"退出"),Rect(349,12,65,32),NSApp,@selector(terminate:));
    hint=label(base,@"",20,474,389,12,NO);
    btn(base,Text(@"Menu Bar Settings",@"系统菜单栏设置"),Rect(11,501,150,32),self,@selector(settings:));
    label(base,hotKeyOK?Text(@"⌃ ⌥ M   Toggle drawer",@"⌃ ⌥ M   显示图标栏"):Text(@"Reopen for settings",@"双击 App 打开设置"),272,508,138,12,NO).alignment=NSTextAlignmentRight;
    if(!ready){
        NSImageView *v=picture(base,[NSImage imageWithSystemSymbolName:@"menubar.rectangle" accessibilityDescription:Text(@"Menu bar",@"菜单栏")]?:[NSImage imageWithSystemSymbolName:@"macbook" accessibilityDescription:@"Mac"],Rect(175,103,78,65));
        v.contentTintColor=NSColor.systemIndigoColor;
        label(base,Text(@"Make room in your menu bar",@"给刘海旁边留点空间"),0,186,428,21,YES).alignment=NSTextAlignmentCenter;
        label(base,Text(@"Click the arrow for apps. Right-click it for settings.",@"点菜单栏的单箭头展开图标栏，右键打开设置。"),0,222,428,14,NO).alignment=NSTextAlignmentCenter;
        label(base,Text(@"To get started, select this file in the next window.",@"首次使用，请在弹窗中选择这个设置文件"),0,281,428,13,NO).alignment=NSTextAlignmentCenter;
        NSTextField *file=label(base,filename,0,307,428,13,YES);file.alignment=NSTextAlignmentCenter;file.selectable=YES;
        NSButton *pick=btn(base,Text(@"Choose Settings File…",@"选择菜单栏设置文件…"),Rect(108,350,212,39),self,@selector(choose:));
        pick.keyEquivalent=@"\r";pick.controlSize=NSControlSizeLarge;
        label(base,Text(@"Can’t find it? Press ⇧⌘G and paste the path below.",@"文件夹不对？在弹窗中按 ⇧⌘G，粘贴下方路径。"),0,410,428,12,NO).alignment=NSTextAlignmentCenter;
        NSTextField *path=label(base,[settingsURL().path stringByAbbreviatingWithTildeInPath],22,434,384,11,NO);
        path.selectable=YES;path.lineBreakMode=NSLineBreakByTruncatingMiddle;path.toolTip=path.stringValue;
        path.alignment=NSTextAlignmentCenter;
        hint.stringValue=(url && loadData(url))?Text(@"Unknown file format. Nothing changed.",@"设置格式无法识别，未作修改。"):(url?Text(@"Can’t read settings. Please choose the file again.",@"无法读取设置，请重新选取文件。"):@"");
        [self updateIcon];return;
    }
    search=[[NSSearchField alloc]initWithFrame:Rect(20,73,260,28)];search.placeholderString=Text(@"Search apps",@"搜索 App");search.delegate=self;
    search.stringValue=query?:@"";[base addSubview:search];
    peek=btn(base,Text(@"Open Drawer",@"查看图标栏"),Rect(285,68,129,36),self,@selector(openShelf:));
    label(base,Text(@"Menu bar apps",@"菜单栏应用"),23,116,220,12,YES);
    NSButton *access=btn(base,Text(@"Accessibility…",@"辅助功能…"),Rect(153,501,121,32),self,@selector(access:));
    access.toolTip=Text(@"Optional. Allow Foldlet to open app menus directly.",@"可选。允许 Foldlet 使用辅助功能后，点按图标会尝试打开对应菜单。");
    label(base,Text(@"Hide",@"收起"),350,116,47,12,YES).alignment=NSTextAlignmentCenter;
    scroll=[[NSScrollView alloc]initWithFrame:Rect(16,142,396,321)];
    scroll.hasVerticalScroller=YES;scroll.autohidesScrollers=YES;scroll.drawsBackground=NO;
    scroll.wantsLayer=YES;scroll.layer.cornerRadius=12;scroll.layer.masksToBounds=YES;
    [base addSubview:scroll];
    rows=[[NSTableView alloc]initWithFrame:scroll.bounds];
    rows.style=NSTableViewStylePlain;rows.headerView=nil;rows.rowHeight=47;
    rows.intercellSpacing=NSZeroSize;rows.selectionHighlightStyle=NSTableViewSelectionHighlightStyleNone;
    rows.backgroundColor=NSColor.clearColor;rows.focusRingType=NSFocusRingTypeNone;
    NSTableColumn *col=[[NSTableColumn alloc]initWithIdentifier:@"app"];
    col.width=396;col.resizingMask=NSTableColumnAutoresizingMask;
    [rows addTableColumn:col];rows.columnAutoresizingStyle=NSTableViewLastColumnOnlyAutoresizingStyle;
    rows.dataSource=self;rows.delegate=self;scroll.documentView=rows;
    empty=label(base,@"",16,272,396,14,NO);empty.alignment=NSTextAlignmentCenter;
}
-(void)readStore{
    MenuStore *store=url?[[MenuStore alloc]initWithData:loadData(url)]:nil;
    flags=store.flags;ready=store!=nil;
    if(restoring && ready){
        restoring=NO;
        [selected intersectSet:[NSSet setWithArray:flags.allKeys]];
        for(NSString *key in selected.copy) if(![flags[key] boolValue]) [selected removeObject:key];
        [self saveSelected];
        if(![self setExpanded:NO]) expanded=YES;
        else{
            flags=[[MenuStore alloc]initWithData:loadData(url)].flags;
            ready=flags!=nil;
        }
    }
}
-(void)refresh:(id)sender{
    [self readStore];
    if(!window || window.miniaturized)return;
    BOOL rebuild=!base || (ready!=(rows!=nil));
    if(rebuild)[self build];
    if(!ready)return;
    names=[NSMutableDictionary dictionary];locations=[NSMutableDictionary dictionary];running=[NSMutableDictionary dictionary];
    for(NSString *key in flags){
        NSRunningApplication *app=runningApp(key);
        NSURL *path=app.bundleURL?:[NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:key];
        if(!path && !app && ![selected containsObject:key])continue;
        if(app)running[key]=app;
        if(path)locations[key]=path;
        names[key]=app.localizedName?:path.lastPathComponent.stringByDeletingPathExtension?:key;
    }
    ordered=[names.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
        BOOL ar=self->running[a]!=nil,br=self->running[b]!=nil;
        if(ar!=br)return ar?NSOrderedAscending:NSOrderedDescending;
        return [self->names[a] localizedStandardCompare:self->names[b]];
    }];
    [self updateIcon];[self drawRows];
    if(rebuild)[rows scrollPoint:savedOffset];
}
-(void)updateIcon{
    if(!ready)return;
    peek.enabled=selected.count>0;
    summary.stringValue=(!chinese && selected.count==1)?@"1 app hidden":[NSString stringWithFormat:Text(@"%lu apps hidden",@"已收起 %lu 个 App"),(unsigned long)selected.count];
    hint.stringValue=AXIsProcessTrusted()?Text(@"Click for the app menu. Right-click for more options.",@"点按图标打开菜单，右键可将它移回菜单栏。"):Text(@"Enable Accessibility to open app menus directly.",@"开启辅助功能后，点图标可尝试直接打开原菜单。");
}
-(void)drawRows{
    NSString *text=search.stringValue;
    NSMutableArray *filtered=[NSMutableArray array];
    for(NSString *key in ordered){
        if(!text.length || [names[key] localizedCaseInsensitiveContainsString:text] ||
           [key localizedCaseInsensitiveContainsString:text])[filtered addObject:key];
    }
    matches=filtered;
    empty.hidden=matches.count>0;
    empty.stringValue=text.length?Text(@"No matching apps",@"没有匹配的 App"):Text(@"No menu bar apps found",@"暂未找到可管理的菜单栏应用");
    [rows reloadData];
}
-(NSInteger)numberOfRowsInTableView:(NSTableView*)table{return matches.count;}
-(BOOL)tableView:(NSTableView*)table shouldSelectRow:(NSInteger)row{return NO;}
-(NSView*)tableView:(NSTableView*)table viewForTableColumn:(NSTableColumn*)column row:(NSInteger)index{
    AppCell *cell=[table makeViewWithIdentifier:@"app" owner:self];
    if(!cell)cell=[[AppCell alloc]initWithFrame:Rect(0,0,396,47)];
    NSString *key=matches[index];
    BOOL marked=[selected containsObject:key],allowed=[flags[key] boolValue];
    cell.toolTip=key;
    cell.imageView.image=running[key].icon?:(locations[key]?[NSWorkspace.sharedWorkspace iconForFile:locations[key].path]:[NSImage imageWithSystemSymbolName:@"app" accessibilityDescription:nil]);
    cell.textField.stringValue=names[key];
    cell.detail.stringValue=!running[key]?Text(@"Not running",@"未运行"):(!allowed?(marked?Text(@"Hidden",@"已收起"):Text(@"Hidden by OS",@"系统已隐藏")):(marked?Text(@"Visible",@"已展开"):@""));
    NSSwitch *sw=cell.toggle;sw.identifier=key;sw.target=self;sw.action=@selector(change:);
    sw.state=marked?NSControlStateValueOn:NSControlStateValueOff;
    sw.enabled=marked||allowed;[sw setAccessibilityLabel:[Text(@"Hide ",@"收起 ") stringByAppendingString:names[key]]];
    [cell setNeedsDisplay:YES];return cell;
}
-(void)controlTextDidChange:(NSNotification*)note{[self drawRows];[rows scrollPoint:NSZeroPoint];}
-(void)saveSelected{
    [D setBool:NO forKey:@"Reapply"];
    [D setObject:selected.allObjects forKey:@"Folded"];
    [D synchronize];
}
-(void)failed{
    [self refresh:nil];hint.stringValue=Text(@"Couldn’t verify the change. Check Menu Bar settings.",@"未能确认更改。请在系统菜单栏设置中检查图标。");
    NSBeep();
}
-(void)change:(NSSwitch*)sender{
    NSString *key=sender.identifier;
    BOOL fold=sender.state==NSControlStateValueOn;
    [temporary[key] invalidate];[temporary removeObjectForKey:key];
    NSMutableDictionary *changes=[NSMutableDictionary dictionary];
    if(expanded)for(NSString *k in selected)if(flags[k])changes[k]=@NO;
    changes[key]=@(!fold);
    if(!applyChanges(url,changes)){
        MenuStore *latest=[[MenuStore alloc]initWithData:loadData(url)];
        if(fold && [latest.flags[key] isEqual:@NO]){[selected addObject:key];[self saveSelected];}
        [self failed];return;
    }
    if(fold)[selected addObject:key];else [selected removeObject:key];
    expanded=NO;[self saveSelected];[self refresh:nil];
}
-(BOOL)setExpanded:(BOOL)show{
    NSMutableDictionary *changes=[NSMutableDictionary dictionary];
    for(NSString *key in selected)if(flags[key]) changes[key]=@(show);
    if(!applyChanges(url,changes))return NO;
    expanded=show;return YES;
}

-(NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication*)app{
    if(!restoring && selected.count && !expanded && (!ready || ![self setExpanded:YES])){
        NSAlert *a=[NSAlert new];a.messageText=Text(@"Some icons could not be restored",@"尚未恢复全部图标");
        a.informativeText=Text(@"Cancel to try again, or restore the icons later in System Settings → Menu Bar.",@"可以取消退出并重试，或稍后从系统设置的「菜单栏」中恢复。");
        [a addButtonWithTitle:Text(@"Cancel",@"取消退出")];[a addButtonWithTitle:Text(@"Quit Anyway",@"仍然退出")];
        if([a runModal]==NSAlertFirstButtonReturn)return NSTerminateCancel;
    }else{
        [D setBool:selected.count>0 forKey:@"Reapply"];[D synchronize];
    }
    return NSTerminateNow;
}
-(void)applicationWillTerminate:(NSNotification*)note{
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self dismiss];[rotation invalidate];
    for(NSTimer *t in temporary.allValues)[t invalidate];
    if(shortcut)UnregisterEventHotKey(shortcut);
    [url stopAccessingSecurityScopedResource];
}
@end
static OSStatus onKey(EventHandlerCallRef next,EventRef event,void *ptr){
    [(__bridge Foldlet*)ptr openShelf:nil];return noErr;
}
int main(int argc,const char**argv){@autoreleasepool{
    NSApplication *app=NSApplication.sharedApplication;
    [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
    Foldlet *delegate=[Foldlet new];app.delegate=delegate;[app run];return 0;
}}
