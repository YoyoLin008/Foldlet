#import "Shelf.h"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        NSRect screens[] = {NSMakeRect(0, 0, 1512, 982), NSMakeRect(-504, 982, 2560, 1440)};
        for (int i = 0; i < 2; i++) {
            NSRect screen = screens[i];
            CGFloat top = NSMaxY(screen) - 32;
            for (int count = 0; count < 50; count++) {
                for (int x = 0; x <= 2560; x += 20) {
                    NSRect drawer = shelfFrame(screen, NSMinX(screen) + x, top, count);
                    assert(NSContainsRect(screen, drawer));
                    assert(NSMaxY(drawer) < top);
                    assert(drawer.size.width >= 60 + 40 * MIN(16, count));
                }
            }
        }
        puts("PASS: drawer bounds on two displays, 50 item counts, 129 anchors");
    }
}
