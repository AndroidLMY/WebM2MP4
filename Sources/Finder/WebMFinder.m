#import <AppKit/AppKit.h>
#import <FinderSync/FinderSync.h>

@interface WebMFinder : FIFinderSync
@end

static BOOL isWebMSelection(NSArray<NSURL *> *files) {
    if (files.count == 0) return NO;
    for (NSURL *file in files) {
        if (!file.isFileURL || file.hasDirectoryPath || ![file.pathExtension.lowercaseString isEqualToString:@"webm"]) {
            return NO;
        }
    }
    return YES;
}

static NSArray<NSString *> *filePaths(NSArray<NSURL *> *urls) {
    NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithCapacity:urls.count];
    for (NSURL *url in urls) {
        if (!url.isFileURL || !url.path.isAbsolutePath) return nil;
        [paths addObject:url.path];
    }
    return paths;
}

static NSURL *textTarget(NSArray<NSURL *> *items, NSURL *target) {
    if (items.count == 1) return items.firstObject;
    // 多选只新建一个文件。访达可能返回当前目录，也可能返回右键点中的那一项。
    if (items.count > 1) {
        if (!target) return items.firstObject.URLByDeletingLastPathComponent;
        for (NSURL *item in items) {
            if ([item.path isEqualToString:target.path]) return item.URLByDeletingLastPathComponent;
        }
    }
    return target;
}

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

- (void)addItemToMenu:(NSMenu *)menu key:(NSString *)key icon:(NSString *)name action:(SEL)action {
    NSBundle *bundle = [NSBundle bundleForClass:self.class];
    NSString *title = [bundle localizedStringForKey:key value:nil table:nil];
    NSMenuItem *item = [menu addItemWithTitle:title action:action keyEquivalent:@""];
    NSImage *icon = [bundle imageForResource:name];
    icon.size = NSMakeSize(16, 16);
    icon.template = NO;
    item.image = icon;
}

- (NSMenu *)menuForMenuKind:(FIMenuKind)kind {
    BOOL items = kind == FIMenuKindContextualMenuForItems;
    if (!items && kind != FIMenuKindContextualMenuForContainer && kind != FIMenuKindContextualMenuForSidebar) return nil;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    if (items && isWebMSelection([FIFinderSyncController defaultController].selectedItemURLs)) {
        [self addItemToMenu:menu key:@"convert" icon:@"MenuIcon" action:@selector(convertSelected:)];
    }
    // 空白处和侧边栏只使用右键目标，不受窗口中残留选区影响。
    [self addItemToMenu:menu key:@"copyPath" icon:@"CopyPath"
                 action:items ? @selector(copySelected:) : @selector(copyFolder:)];
    [self addItemToMenu:menu key:@"newText" icon:@"NewText"
                 action:items ? @selector(newTextForSelection:) : @selector(newTextHere:)];
    return menu;
}

- (void)copySelected:(id)sender {
    NSArray<NSURL *> *items = [FIFinderSyncController defaultController].selectedItemURLs;
    if (items.count) [self copyPaths:items];
    else [self copyFolder:sender];
}

- (void)copyFolder:(id)sender {
    NSURL *folder = [FIFinderSyncController defaultController].targetedURL;
    if (folder) [self copyPaths:@[folder]];
}

- (void)copyPaths:(NSArray<NSURL *> *)urls {
    NSArray<NSString *> *paths = filePaths(urls);
    if (!paths.count) return;
    NSPasteboard *clipboard = NSPasteboard.generalPasteboard;
    [clipboard clearContents];
    [clipboard setString:[paths componentsJoinedByString:@"\n"] forType:NSPasteboardTypeString];
}

- (void)newTextForSelection:(id)sender {
    FIFinderSyncController *controller = FIFinderSyncController.defaultController;
    NSArray<NSURL *> *items = controller.selectedItemURLs;
    NSURL *target = textTarget(items, controller.targetedURL);
    if (target) [self sendJob:@"new-txt" urls:@[target] isItem:items.count == 1];
}

- (void)newTextHere:(id)sender {
    NSURL *folder = [FIFinderSyncController defaultController].targetedURL;
    if (folder) [self sendJob:@"new-txt" urls:@[folder] isItem:NO];
}

- (void)convertSelected:(id)sender {
    NSArray<NSURL *> *files = [FIFinderSyncController defaultController].selectedItemURLs;
    if (isWebMSelection(files)) [self sendJob:@"queue" urls:files isItem:NO];
}

- (void)sendJob:(NSString *)action urls:(NSArray<NSURL *> *)urls isItem:(BOOL)isItem {
    NSArray<NSString *> *paths = filePaths(urls);
    if (!paths.count) return;
    // 使用随机命名的独立交换区。链接只携带动作和一次性任务编号。
    NSString *token = [NSUUID UUID].UUIDString;
    NSString *name = [@"com.lmy.WebMToMP4.job." stringByAppendingString:token];
    NSPasteboard *job = [NSPasteboard pasteboardWithName:name];
    [job clearContents];
    NSString *type = @"com.lmy.webmtomp4.job";
    NSDictionary *payload = @{@"paths":paths, @"issued":@([[NSDate date] timeIntervalSince1970]), @"isItem":@(isItem)};
    if (![job setPropertyList:payload forType:type]) {
        [job releaseGlobally];
        return;
    }
    NSURL *link = [NSURL URLWithString:[NSString stringWithFormat:@"lmy-webm-to-mp4://%@/%@", action, token]];
    // 固定交给本扩展所属的应用，避免另一份安装接收任务。
    NSURL *appURL = [NSBundle bundleForClass:self.class].bundleURL;
    for (NSUInteger i = 0; i < 3; i++) appURL = appURL.URLByDeletingLastPathComponent;
    NSWorkspaceOpenConfiguration *config = [NSWorkspaceOpenConfiguration configuration];
    config.activates = [action isEqualToString:@"queue"];
    config.addsToRecentItems = NO;
    config.allowsRunningApplicationSubstitution = NO;
    [[NSWorkspace sharedWorkspace] openURLs:@[link] withApplicationAtURL:appURL configuration:config
                         completionHandler:^(NSRunningApplication *app, NSError *error) {
        if (error) {
            [job releaseGlobally];
            NSLog(@"打开应用失败 %@ %ld", error.domain, (long)error.code);
        }
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 90 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [job releaseGlobally];
    });
}

@end
