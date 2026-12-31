#import <FinderSync/FinderSync.h>

// 只替换访达提供的上下文。检查菜单绑定，测试中不执行会改动剪贴板的命令。
@interface TestController : NSObject
@property (copy) NSSet<NSURL *> *directoryURLs;
@property (copy) NSArray<NSURL *> *selectedItemURLs;
@property (copy) NSURL *targetedURL;
@end

@implementation TestController
+ (instancetype)defaultController {
    static TestController *controller;
    if (!controller) controller = [TestController new];
    return controller;
}
@end

#define FIFinderSyncController TestController
#import "../Sources/Finder/WebMFinder.m"
#undef FIFinderSyncController

static void check(BOOL ok, NSString *message) {
    if (ok) return;
    fprintf(stderr, "测试失败：%s\n", message.UTF8String);
    exit(1);
}

int main(void) {
    @autoreleasepool {
        NSURL *folder = [NSURL fileURLWithPath:@"/tmp/中文 目录" isDirectory:YES];
        NSURL *first = [folder URLByAppendingPathComponent:@"一.WEBM" isDirectory:NO];
        NSURL *second = [folder URLByAppendingPathComponent:@"录屏 2.webm" isDirectory:NO];
        NSURL *note = [folder URLByAppendingPathComponent:@"笔记.txt" isDirectory:NO];
        NSURL *subfolder = [folder URLByAppendingPathComponent:@"目录.webm" isDirectory:YES];
        NSURL *remote = [NSURL URLWithString:@"https://example.org/a.webm"];
        NSArray *videos = @[first, second], *mixed = @[first, note];
        check(isWebMSelection(videos) && !isWebMSelection(mixed) && !isWebMSelection(@[]) &&
              !isWebMSelection(@[remote]) && !isWebMSelection(@[subfolder]),
              @"转换应仅对纯 WebM 文件选区可用");
        check([[filePaths(mixed) componentsJoinedByString:@"\n"] isEqualToString:@"/tmp/中文 目录/一.WEBM\n/tmp/中文 目录/笔记.txt"] &&
              !filePaths(@[first, remote]), @"拷贝路径应保持原始顺序、中文和空格，并拒绝非文件 URL");
        check([textTarget(nil, folder) isEqual:folder] && !textTarget(nil, nil) &&
              [textTarget(@[note], folder) isEqual:note], @"空白处或单选的新建目标错误");
        check([textTarget(mixed, folder) isEqual:folder] && [textTarget(mixed, note) isEqual:folder] &&
              [textTarget(mixed, nil) isEqual:folder], @"多选应只在所在文件夹创建一个 TXT");
        NSURL *nested = [subfolder URLByAppendingPathComponent:@"子文件.txt" isDirectory:NO];
        check([textTarget(@[first, nested], nested) isEqual:subfolder], @"跨目录多选应使用点中的文件所在目录");

        WebMFinder *finder = [WebMFinder new];
        TestController.defaultController.selectedItemURLs = mixed;
        NSMenu *items = [finder menuForMenuKind:FIMenuKindContextualMenuForItems];
        check(items.numberOfItems == 2 && [items itemAtIndex:0].action == @selector(copySelected:) &&
              [items itemAtIndex:1].action == @selector(newTextForSelection:), @"混选菜单错误");
        TestController.defaultController.selectedItemURLs = videos;
        NSMenu *convert = [finder menuForMenuKind:FIMenuKindContextualMenuForItems];
        check(convert.numberOfItems == 3 && [convert itemAtIndex:0].action == @selector(convertSelected:), @"缺少转换命令");
        for (NSNumber *kind in @[@(FIMenuKindContextualMenuForContainer), @(FIMenuKindContextualMenuForSidebar)]) {
            NSMenu *menu = [finder menuForMenuKind:kind.unsignedIntegerValue];
            check(menu.numberOfItems == 2 && [menu itemAtIndex:0].action == @selector(copyFolder:) &&
                  [menu itemAtIndex:1].action == @selector(newTextHere:), @"空白处和侧边栏菜单不应使用残留选区");
        }
        puts("✓ 访达菜单、拷贝路径和新建 TXT 目标");
    }
}
