#import "Store.h"
int main(){ @autoreleasepool {
    NSDictionary *(^key)(NSString*)=^NSDictionary*(NSString*bid){return @{@"bundle":@{@"_0":bid}};};
    NSArray *rows=@[key(@"dev.first"),@{@"isAllowed":@YES,@"x":@13},key(@"dev.second"),@{@"isAllowed":@NO},key(@"com.apple.Clock"),@{@"isAllowed":@YES},key(@"local.foldlet.Menu"),@{@"isAllowed":@YES},@{@"path":@{@"_0":@"/test"}},@{@"isAllowed":@YES}];
    NSData *d=encode(@{@"trackedApplications":encode(rows),@"keep":@"test"});
    MenuStore *s=[[MenuStore alloc]initWithData:d];
    assert(s.flags.count==2 && ![s.flags[@"dev.second"] boolValue]);
    assert(![s applying:@{@"unknown":@NO}]);
    assert(![s applying:@{@"com.apple.Clock":@NO}]);
    NSData *hidden=[s applying:@{@"dev.first":@NO}];
    MenuStore *h=[[MenuStore alloc]initWithData:hidden];
    assert([h.flags[@"dev.first"] isEqual:@NO] && [h.flags[@"dev.second"] isEqual:@NO]);
    MenuStore *restored=[[MenuStore alloc]initWithData:[h applying:@{@"dev.first":@YES}]];
    assert([restored.records isEqual:rows] && [restored.root[@"keep"] isEqual:@"test"]);
    assert(![[MenuStore alloc]initWithData:encode(@{})]);
    assert(![[MenuStore alloc]initWithData:encode(@{@"trackedApplications":encode(@[@1])})]);
    assert(![[MenuStore alloc]initWithData:[NSData data]]);
    puts("PASS: selection, hide, restore, preserved fields, excluded items, malformed settings");
}}
