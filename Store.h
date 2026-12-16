#import <Cocoa/Cocoa.h>

static NSString *const filename = @"group.com.apple.controlcenter.plist";
static NSURL *settingsURL(void) {
    return [NSURL fileURLWithPath:[@"~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist" stringByExpandingTildeInPath]];
}
static id parse(id data) {
    if (![data isKindOfClass:NSData.class]) return nil;
    return [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListMutableContainers format:nil error:nil];
}
static NSData *encode(id object) {
    if(!object) return nil;
    return [NSPropertyListSerialization dataWithPropertyList:object format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
}
static NSString *bundleFor(id key) {
    if(![key isKindOfClass:NSDictionary.class]) return nil;
    id b=key[@"bundle"];
    if([b isKindOfClass:NSDictionary.class]) b=b[@"_0"];
    if(![b isKindOfClass:NSString.class] || ![b length] || [b hasPrefix:@"com.apple."] || [b isEqual:@"local.foldlet.Menu"]) return nil;
    return b;
}
// Only change existing isAllowed flags. Unknown schemas are read-only.
@interface MenuStore : NSObject
@property(nonatomic,strong) NSMutableDictionary *root;
@property(nonatomic,strong) NSMutableArray *records;
@property(nonatomic,strong) NSMutableDictionary<NSString*,NSNumber*> *flags;
@end
@implementation MenuStore
- (instancetype)initWithData:(NSData *)data {
    if(!(self=[super init])) return nil;
    _root=parse(data);
    if(![_root isKindOfClass:NSMutableDictionary.class]) return nil;
    _records=parse(_root[@"trackedApplications"]);
    if(![_records isKindOfClass:NSMutableArray.class] || _records.count%2) return nil;
    _flags=[NSMutableDictionary dictionary];
    for(NSUInteger i=0;i<_records.count;i+=2){
        NSString *key=bundleFor(_records[i]);
        id row=_records[i+1];
        if(!key || ![row isKindOfClass:NSMutableDictionary.class]) continue;
        NSNumber *v=row[@"isAllowed"];
        if(![v isKindOfClass:NSNumber.class]) continue;
        if(_flags[key]) return nil;
        _flags[key]=v;
    }
    return self;
}
-(NSData*)applying:(NSDictionary*)changes {
    for(NSString *key in changes) if(!_flags[key] || ![changes[key] isKindOfClass:NSNumber.class]) return nil;
    for(NSUInteger i=0;i<_records.count;i+=2) {
        NSString *key=bundleFor(_records[i]);
        if(key && changes[key]) _records[i+1][@"isAllowed"]=@([changes[key] boolValue]);
    }
    NSData *inner=encode(_records);
    if(!inner) return nil;
    _root[@"trackedApplications"]=inner;
    return encode(_root);
}
@end

static NSData *loadData(NSURL *url){
    return [NSData dataWithContentsOfURL:url options:0 error:NULL];
}
// A path-based defaults import notifies the running menu bar without killing any processes.
static BOOL saveData(NSURL *url, NSData *data){
    if(!data || ![url.path isEqual:settingsURL().path]) return NO;
    NSTask *task=[NSTask new];
    task.executableURL=[NSURL fileURLWithPath:@"/usr/bin/defaults"];
    task.arguments=@[@"import",url.URLByDeletingPathExtension.path,@"-"];
    NSPipe *pipe=[NSPipe pipe];
    task.standardInput=pipe;
    task.standardError=NSFileHandle.fileHandleWithNullDevice;
    if(![task launchAndReturnError:nil]) return NO;
    BOOL sent=[pipe.fileHandleForWriting writeData:data error:nil];
    [pipe.fileHandleForWriting closeFile];
    [task waitUntilExit];
    return sent && task.terminationStatus==0;
}
static BOOL applyChanges(NSURL *url, NSDictionary *changes){
    if(!changes.count) return YES;
    for(int retry=0;retry<3;retry++){
        NSData *before=loadData(url);
        MenuStore *store=[[MenuStore alloc] initWithData:before];
        NSData *out=[store applying:changes];
        if(!out) return NO;
        if(![before isEqual:loadData(url)]) continue;
        if(!saveData(url,out)) return NO;
        MenuStore *check=[[MenuStore alloc] initWithData:loadData(url)];
        for(NSString *key in changes) if(![check.flags[key] isEqual:changes[key]]) return NO;
        return YES;
    }
    return NO;
}
