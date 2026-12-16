// Run in a logged-in macOS session. Only the disposable fixture is read.
#define main FoldletEntryPoint
#import "main.m"
#undef main
#include <assert.h>
static void pump(double seconds){
    NSDate *end=[NSDate dateWithTimeIntervalSinceNow:seconds];
    while(end.timeIntervalSinceNow>0){
        NSEvent *event=[NSApp nextEventMatchingMask:NSEventMaskAny untilDate:end inMode:NSDefaultRunLoopMode dequeue:YES];
        if(event)[NSApp sendEvent:event];
        [NSApp updateWindows];
    }
}
static void checkAppearance(NSWindow *w,NSTableView *table,NSAppearanceName name,NSString *imagePath){
    w.appearance=[NSAppearance appearanceNamed:name];
    pump(.2);
    AppCell *cell=[table viewAtColumn:0 row:0 makeIfNecessary:YES];
    assert(cell.textField.stringValue.length && cell.toggle.enabled);
    NSView *v=w.contentView;
    NSBitmapImageRep *rep=[v bitmapImageRepForCachingDisplayInRect:v.bounds];
    [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
    if(imagePath)[[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:imagePath atomically:YES];
    NSRect text=[cell.textField convertRect:cell.textField.bounds toView:v];
    CGFloat scale=rep.pixelsWide/v.bounds.size.width;
    CGFloat lo=1,hi=0;
    for(int x=NSMinX(text)*scale;x<NSMaxX(text)*scale;x+=2)
        for(int y=NSMinY(text)*scale;y<NSMaxY(text)*scale;y+=2){
            NSColor *c=[[rep colorAtX:x y:y] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
            lo=MIN(lo,c.greenComponent);hi=MAX(hi,c.greenComponent);
        }
    fprintf(stderr,"contrast %s %.2f - %.2f\n",name.UTF8String,lo,hi);
    assert(hi-lo>.45);
}
static void chooseLanguage(Foldlet *owner,NSInteger choice){
    NSWindow *w=[owner valueForKey:@"window"];
    for(NSView *view in w.contentView.subviews){
        if(![view.identifier isEqual:@"language"])continue;
        NSPopUpButton *picker=(NSPopUpButton*)view;
        [picker selectItemAtIndex:choice];
        [picker sendAction:picker.action to:picker.target];
        pump(.12);
        assert(languageChoice()==choice);
        return;
    }
    assert(0 && "No language picker");
}
int main(int argc,const char **argv){@autoreleasepool{
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    [NSApp finishLaunching];
    assert(prefersChinese(@"zh-Hans-CN") && prefersChinese(@"zh-TW"));
    assert(!prefersChinese(@"en-US") && !prefersChinese(@"fr-FR") && !prefersChinese(nil));
    [D removeObjectForKey:LanguageKey];loadLanguage();
    assert(languageChoice()==0 && chinese==prefersChinese(NSLocale.preferredLanguages.firstObject));
    Foldlet *owner=[Foldlet new];
    [owner show:nil];pump(.1);
    chooseLanguage(owner,2);
    assert([[[owner valueForKey:@"summary"] stringValue] isEqual:@"菜单栏图标管理"]);
    chooseLanguage(owner,1);
    assert([[[owner valueForKey:@"summary"] stringValue] isEqual:@"Menu bar manager"]);
    [[owner valueForKey:@"window"] close];
    NSString *tmp=[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    NSMutableArray *records=[NSMutableArray array];
    NSMutableSet *selection=[NSMutableSet set];
    for(NSString *key in @[@"com.google.Chrome",@"com.tencent.xinWeChat",@"com.openai.codex",@"com.wiheads.paste",@"com.microsoft.Outlook",@"com.microsoft.VSCode",@"com.moomoo.mm-mac",@"org.lightsnap.capture",@"com.colliderli.iina",@"com.example.Absent"]){
        [selection addObject:key];[records addObjectsFromArray:@[@{@"bundle":key},@{@"isAllowed":@NO}]];
    }
    assert([encode(@{@"trackedApplications":encode(records)}) writeToFile:tmp atomically:YES]);
    [owner setValue:[NSURL fileURLWithPath:tmp] forKey:@"url"];
    [owner setValue:selection forKey:@"selected"];
    [owner readStore];assert(![owner valueForKey:@"window"]);
    [owner show:nil];pump(.3);
    NSWindow *w=[owner valueForKey:@"window"];
    NSTableView *table=[owner valueForKey:@"rows"];
    assert(w.visible && table.numberOfRows==10);
    assert([w standardWindowButton:NSWindowMiniaturizeButton].enabled);
    assert(![w standardWindowButton:NSWindowZoomButton].enabled);
    checkAppearance(w,table,NSAppearanceNameAqua,argc>1?@(argv[1]):nil);
    checkAppearance(w,table,NSAppearanceNameDarkAqua,argc>2?@(argv[2]):nil);
    checkAppearance(w,table,NSAppearanceNameAqua,nil);
    [table scrollRowToVisible:9];pump(.1);
    assert([table viewAtColumn:0 row:9 makeIfNecessary:NO]);
    NSSearchField *field=[owner valueForKey:@"search"];
    field.stringValue=@"com.example.";[owner controlTextDidChange:[NSNotification notificationWithName:NSControlTextDidChangeNotification object:field]];
    assert(table.numberOfRows==1);
    chooseLanguage(owner,2);
    assert([[[owner valueForKey:@"search"] placeholderString] isEqual:@"搜索 App"]);
    assert([[owner valueForKey:@"rows"] numberOfRows]==1);
    chinese=NO;loadLanguage();assert(chinese);
    chooseLanguage(owner,1);
    assert([[[owner valueForKey:@"search"] placeholderString] isEqual:@"Search apps"]);
    assert([[[owner valueForKey:@"search"] stringValue] isEqual:@"com.example."]);
    table=[owner valueForKey:@"rows"];
    [w performMiniaturize:nil];pump(.7);assert(w.miniaturized);
    [owner show:nil];pump(.7);assert(!w.miniaturized && w.visible && table.numberOfRows==1);
    [w close];pump(.1);assert(![owner valueForKey:@"window"] && ![owner valueForKey:@"rows"]);
    [owner openShelf:nil];pump(.3);assert([[owner valueForKey:@"shelf"] isVisible] && ![owner valueForKey:@"rows"]);
    assert([[[owner valueForKey:@"shelf"] title] isEqual:@"Foldlet Drawer"]);
    [owner dismiss];[owner show:nil];pump(.1);
    chooseLanguage(owner,0);
    assert(![D objectForKey:LanguageKey]);
    assert([[owner valueForKey:@"rows"] numberOfRows]==1);
    [[owner valueForKey:@"window"] close];
    [NSFileManager.defaultManager removeItemAtPath:tmp error:NULL];
    puts("PASS: English, Simplified Chinese, system default, live appearance changes, scroll, search, minimize, restore, lazy drawer, reopen");
    return 0;
}}
