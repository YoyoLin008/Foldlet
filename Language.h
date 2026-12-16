#import <Foundation/Foundation.h>

// Resolve the language only at launch or when preferences change.
static NSString *const LanguageKey=@"InterfaceLanguage";
static BOOL chinese;
#define Text(en,zh) (chinese ? (zh) : (en))

static NSInteger languageChoice(void){
    NSString *value=[NSUserDefaults.standardUserDefaults stringForKey:LanguageKey];
    if([value isEqual:@"en"])return 1;
    if([value isEqual:@"zh-Hans"])return 2;
    return 0;
}
static BOOL prefersChinese(NSString *language){
    return [[NSLocale componentsFromLocaleIdentifier:language?:@"en"][NSLocaleLanguageCode] isEqual:@"zh"];
}
static void loadLanguage(void){
    NSInteger choice=languageChoice();
    chinese=choice==2 || (choice==0 && prefersChinese(NSLocale.preferredLanguages.firstObject));
}
