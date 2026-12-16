#import <Cocoa/Cocoa.h>
static NSColor *rgb(double r,double g,double b){return [NSColor colorWithSRGBRed:r green:g blue:b alpha:1];}
int main(int argc,const char **argv){@autoreleasepool{
    for(int n=16;n<=512;n*=2){
        if(n==64) continue;
        for(int scale=1;scale<3;scale++){
            int dim=n*scale;
            NSBitmapImageRep *rep=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:dim pixelsHigh:dim bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            [NSGraphicsContext saveGraphicsState];
            NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
            NSAffineTransform *t=[NSAffineTransform transform];[t scaleBy:dim/1024.0];[t concat];
            NSBezierPath *bg=[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(98,98,828,828) xRadius:192 yRadius:192];
            NSGradient *g=[[NSGradient alloc] initWithStartingColor:rgb(.12,.11,.42) endingColor:rgb(.34,.39,.96)];
            [g drawInBezierPath:bg angle:76];
            for(int i=0;i<2;i++){
                NSBezierPath *p=[NSBezierPath bezierPath];
                int x=302+218*i;
                [p moveToPoint:NSMakePoint(x,706)];[p lineToPoint:NSMakePoint(x+185,512)];[p lineToPoint:NSMakePoint(x,318)];
                p.lineJoinStyle=NSLineJoinStyleRound;p.lineCapStyle=NSLineCapStyleRound;p.lineWidth=102;
                [(i?rgb(.41,1,.89):NSColor.whiteColor) setStroke];[p stroke];
            }
            [NSGraphicsContext restoreGraphicsState];
            NSString *path=[NSString stringWithFormat:@"%s/icon_%dx%d%@.png",argv[1],n,n,scale==2?@"@2x":@""];
            [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:path atomically:YES];
        }
    }
}}
