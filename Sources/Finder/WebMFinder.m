#import <AppKit/AppKit.h>
#import <FinderSync/FinderSync.h>

@interface WebMFinder : FIFinderSync
@end

@implementation WebMFinder

- (instancetype)init {
    self = [super init];
    if (self) {
        // 只注册访达菜单的适用范围，不扫描目录、不设置文件标记。
        NSURL *root = [NSURL fileURLWithPath:@"/" isDirectory:YES];
        [FIFinderSyncController defaultController].directoryURLs = [NSSet setWithObject:root];
    }
    return self;
}

- (NSArray<NSURL *> *)webmSelection {
    NSArray<NSURL *> *files = [[FIFinderSyncController defaultController] selectedItemURLs];
    if (files.count == 0) return nil;
    for (NSURL *file in files) {
        if (!file.isFileURL || file.hasDirectoryPath || ![file.pathExtension.lowercaseString isEqualToString:@"webm"]) {
            return nil;
        }
    }
    return files;
}

- (NSMenu *)menuForMenuKind:(FIMenuKind)kind {
    if (kind != FIMenuKindContextualMenuForItems || !self.webmSelection.count) return nil;
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    NSString *title = [[NSBundle bundleForClass:self.class] localizedStringForKey:@"convert" value:nil table:nil];
    NSMenuItem *item = [menu addItemWithTitle:title action:@selector(convertSelected:) keyEquivalent:@""];
    // 使用主应用图标的高清小尺寸版本，保留原色，避免系统渲染成单色模板。
    NSURL *imageURL = [[NSBundle bundleForClass:self.class] URLForResource:@"MenuIcon" withExtension:@"png"];
    NSImage *icon = [[NSImage alloc] initWithContentsOfURL:imageURL];
    icon.size = NSMakeSize(16, 16);
    icon.template = NO;
    item.image = icon;
    return menu;
}

- (void)convertSelected:(id)sender {
    // 仅在用户选中命令后传递当前选择，应用负责统一排队和重名保护。
    NSArray<NSURL *> *files = self.webmSelection;
    if (files.count == 0) return;
    // 访达扩展只传一次性的任务编号，视频由主程序按用户的选择打开。
    NSString *token = [NSUUID UUID].UUIDString;
    NSString *name = [@"com.lmy.WebMToMP4.job." stringByAppendingString:token];
    NSPasteboard *job = [NSPasteboard pasteboardWithName:name];
    [job clearContents];
    NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithCapacity:files.count];
    for (NSURL *file in files) [paths addObject:file.path];
    NSString *type = @"com.lmy.webmtomp4.job";
    NSDictionary *payload = @{@"paths":paths, @"issued":@([[NSDate date] timeIntervalSince1970])};
    if (![job setPropertyList:payload forType:type]) {
        [job releaseGlobally];
        return;
    }
    // 使用独立、随机命名的交换区，不读写用户的通用剪贴板。
    NSURL *link = [NSURL URLWithString:[@"lmy-webm-to-mp4://queue/" stringByAppendingString:token]];
    NSWorkspaceOpenConfiguration *config = [NSWorkspaceOpenConfiguration configuration];
    config.activates = YES;
    [[NSWorkspace sharedWorkspace] openURL:link configuration:config
                         completionHandler:^(NSRunningApplication *app, NSError *error) {
        if (error) {
            [job releaseGlobally];
            NSLog(@"转换器打开失败 %@ %ld", error.domain, (long)error.code);
        }
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 90 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [job releaseGlobally];
    });
}

@end
